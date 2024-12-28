module("ivp", package.seeall)

local lshift = bit.lshift
local rshift = bit.rshift
local bor = bit.bor
local bnot = bit.bnot
local band = bit.band

-- COMPACT LEDGE
local function GetCompactEdgeBits(edge)
    return bor(
        edge.idx_start, 
        lshift(edge.idx_opposite, 16),
        edge.is_virtual and 0x80000000 or 0
    )
end

local function GetCompactTriangleBits(tri, mtl)
    return bor(
        tri.idx_tri,
        lshift(tri.idx_pierce, 12),
        lshift(mtl or tri.idx_material, 24),
        tri.is_virtual and 0x80000000 or 0
    )
end

function GetCompactLedgeSize( ledge )

    return COMPACT_LEDGE_SIZE
    + COMPACT_TRIANGLE_SIZE * ledge.n_triangles
    + COMPACT_POINT_SIZE * #ledge.tmp_points

end

function WriteCompactLedge( stream, ledge )

    assert(bit.band(ledge.data, 0x0000000F) == 0x04)

    if ledge.client_data then ledge.ofs_treenode = ledge.client_data end

    local size = GetCompactLedgeSize( ledge )
    assert(size >= 0 and bit.band(size, 0xF) == 0)

    local size_and_data = bor( band(ledge.data, 0xFF),  lshift(rshift(size, 4), 8) )

    stream:WriteLong(ledge.ofs_points)
    stream:WriteLong(ledge.ofs_treenode)
    stream:WriteULong(size_and_data)
    stream:WriteShort(ledge.n_triangles)
    stream:WriteShort(0)

    for _,tri in ipairs(ledge.tmp_triangles) do
        stream:WriteULong(GetCompactTriangleBits(tri, ledge.idx_material))
        stream:WriteULong(GetCompactEdgeBits(tri.edges[1]))
        stream:WriteULong(GetCompactEdgeBits(tri.edges[2]))
        stream:WriteULong(GetCompactEdgeBits(tri.edges[3]))
    end

    for _,point in ipairs(ledge.tmp_points) do
        local v = point.v
        stream:WriteFloat(v.x)
        stream:WriteFloat(v.y)
        stream:WriteFloat(v.z)
        stream:WriteFloat(0)
    end

end

function TakePointsFromLedge( ledge )

    local t = ledge.tmp_points
    ledge.tmp_points = {}
    return t

end

function PackCompactLedge( triangles )

    local n_triangles = #triangles
    local n_points = 0
    local c_triangles = {}
    local c_points = {}

    local mins = Vector(math.huge, math.huge, math.huge)
    local maxs = Vector(-math.huge, -math.huge, -math.huge)

    local edge_hash = {}
    local point_hash = PointHash()
    for k, tri in ipairs(triangles) do

        tri.index = k-1
        local e = tri.edges[1]
        for i=1, 3 do
            local p, idx = point_hash:FindPoint(e.start_point) 
            if p == nil then
                e.start_point.compact_index = n_points
                n_points = n_points + 1
                point_hash:AddPoint(e.start_point)
                c_points[n_points] = e.start_point
                local v = e.start_point.v
                util.v_min(mins, v)
                util.v_max(maxs, v)
            else
                e.start_point.compact_index = idx-1
            end
            e = e.next
        end

    end

    for k, tri in ipairs(triangles) do

        local c_tri = {
            idx_tri = 0, --12
            idx_pierce = 0, --12
            idx_material = 0, --7
            edges = {
                { idx_start = 0, idx_opposite = 0 }, --16, 15
                { idx_start = 0, idx_opposite = 0 },
                { idx_start = 0, idx_opposite = 0 },
            }
        }
        
        assert(tri.index >= 0 and tri.index < 0x1p12)
        c_tri.idx_tri = tri.index
        if tri.pierced ~= nil then
            assert(tri.pierced.index >= 0 and tri.pierced.index < 0x1p12)
            c_tri.idx_pierce = tri.pierced.index
        else
            print("no valid pierce index")
        end

        local e = tri.edges[1]
        for i=1, 3 do
            local c_edge = c_tri.edges[i]
            local idx = e.start_point.compact_index
            assert(idx >= 0 and idx < 0x1p16)
            c_edge.idx_start = idx
            c_edge.tmp_edge = e
            e.compact_edge = c_edge
            assert(edge_hash[e] == nil)
            edge_hash[e] = ((k-1) * 4) + i
            --print(edge_hash[e])
            e = e.next
        end

        c_triangles[#c_triangles+1] = c_tri

    end

    for k, tri in ipairs(triangles) do

        local c_tri = c_triangles[k]
        local e = tri.edges[1]
        for i=1, 3 do
            local c_edge = c_tri.edges[i]
            local opp = e.opposite
            local opp_index = edge_hash[opp]
            local rel_index = opp_index - ((k-1) * 4 + i)
            assert(opp_index ~= nil and opp_index > 0)
            assert(rel_index >= -(0x1p14)+1 and rel_index < 0x1p14-1)
            c_edge.idx_opposite = rel_index
            c_edge.opposite = opp.compact_edge
            --print(c_edge.idx_start .. " -> " .. c_edge.idx_opposite .. " (" .. opp_index .. ")" .. " [" .. edge_hash[e])
            e = e.next
        end

    end


    local ptr = COMPACT_LEDGE_SIZE + COMPACT_TRIANGLE_SIZE * n_triangles
    assert(band(ptr, 0xF) == 0)

    local c_ledge = {
        ofs_points = ptr,
        ofs_treenode = 0,
        n_triangles = n_triangles,
        data = 0x04,
        tmp_triangles = c_triangles,
        tmp_points = c_points,
        tmp_mins = mins,
        tmp_maxs = maxs,
    }

    assert(c_ledge.n_triangles == #triangles, "Invalid triangle count")


    --print(#self.points .. " points")
    --print(self.n_triangles * 3 .. " edges")
    --print("SIZE: " .. size)

    return c_ledge

end