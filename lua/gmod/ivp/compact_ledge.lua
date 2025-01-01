module("ivp", package.seeall)

local lshift = bit.lshift
local rshift = bit.rshift
local bor = bit.bor
local bnot = bit.bnot
local band = bit.band
local cvar_strict_vphys_compile = CreateConVar(
    "ivp_compile_strict", "0", bit.bor(FCVAR_REPLICATED, FCVAR_ARCHIVE))

COMPACT_SURFACE_SIZE = 48
COMPACT_EDGE_SIZE = 4
COMPACT_LEDGE_SIZE = 16
COMPACT_TRIANGLE_SIZE = 16
COMPACT_LEDGE_NODE_SIZE = 28
COMPACT_POINT_SIZE = 16

IVP_COMPACT_BOUNDINGBOX_STEP_SIZE = 1.0 / 250.0
EPS_FLOAT_RES = 1e-6

local function PointHash()

    local points = {}
    local hash = {}
    return {
        points = points,
        add = function(point)
            points[#points+1] = point
            hash[util.hash_vec(point.v)] = #points
        end,
        find = function(point)
            local idx = hash[util.hash_vec(point.v)] or -1
            if idx ~= -1 then return points[idx], idx end
        end,
        count = function() return #points end,
    }

end

local function GetCompactEdgeBits(edge)
    return bor(
        edge.idx_start, 
        lshift(bit.band(edge.idx_opposite, 0x7FFF), 16)
    )
end

local function GetCompactTriangleBits(tri, mtl)
    return bor(
        tri.idx_tri,
        lshift(tri.idx_pierce, 12),
        lshift(mtl or tri.idx_material, 24)
    )
end

function WriteCompactSurface( stream, surf )

    local base = stream:Tell()

    stream:WriteFloat( surf.mass_center.x )
    stream:WriteFloat( surf.mass_center.y )
    stream:WriteFloat( surf.mass_center.z )
    stream:WriteFloat( surf.rotation_inertia.x )
    stream:WriteFloat( surf.rotation_inertia.y )
    stream:WriteFloat( surf.rotation_inertia.z )
    stream:WriteFloat( surf.upper_limit_radius )
    stream:WriteULong( bor( 
        lshift(surf.size, 8), 
        band(surf.max_factor_surface_deviation, 0xFF) 
    ) )
    stream:WriteULong( surf.offset_ledgetree_root )
    stream:Write("\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00")

    for _, ledge in ipairs(surf.ledges) do

        local size = COMPACT_LEDGE_SIZE
                   + COMPACT_TRIANGLE_SIZE * ledge.n_triangles

        assert(size >= 0 and bit.band(size, 0xF) == 0)
    
        stream:WriteLong(ledge.ofs_points)
        stream:WriteLong(ledge.client_data or ledge.ofs_treenode)
        stream:WriteULong(bor( 0x04, lshift(size/16, 8) ))
        stream:WriteShort(ledge.n_triangles)
        stream:WriteShort(0)
    
        for _,tri in ipairs(ledge.tmp_triangles) do
            stream:WriteULong(GetCompactTriangleBits(tri, ledge.idx_material))
            stream:WriteULong(GetCompactEdgeBits(tri.edges[1]))
            stream:WriteULong(GetCompactEdgeBits(tri.edges[2]))
            stream:WriteULong(GetCompactEdgeBits(tri.edges[3]))
        end

    end

    for _, point in ipairs(surf.points) do

        local v = point.v
        stream:WriteFloat(v.x)
        stream:WriteFloat(v.y)
        stream:WriteFloat(v.z)
        stream:WriteFloat(0)

    end

    for _, node in ipairs(surf.nodes) do

        stream:WriteLong( node.offset_right_node )
        stream:WriteLong( node.offset_compact_ledge )
        stream:WriteFloat( node.center.x )
        stream:WriteFloat( node.center.y )
        stream:WriteFloat( node.center.z )
        stream:WriteFloat( node.radius )
        stream:WriteByte( node.box_size.x )
        stream:WriteByte( node.box_size.y )
        stream:WriteByte( node.box_size.z )
        stream:WriteByte( 0 )

    end

    assert( ((stream:Tell() - base) - surf.size) == 0, "Size mismatch!" )

end

local function SphereFromBox(mins, maxs, ledge)

    local center = (mins + maxs) / 2
    local side = maxs - center
    local radius = side:Length()
    local step = radius * IVP_COMPACT_BOUNDINGBOX_STEP_SIZE
    return {
        compact_ledge = ledge,
        center = center,
        radius = radius,
        box_size = Vector(
            1 + math.floor( side.x / step ),
            1 + math.floor( side.y / step ),
            1 + math.floor( side.z / step ))
    }

end

local function LedgesToSpheres(ledges)

    local spheres = {}
    for k, compact_ledge in ipairs(ledges) do

        assert(compact_ledge.n_triangles > 0)
        spheres[k] = SphereFromBox(
            compact_ledge.tmp_mins, 
            compact_ledge.tmp_maxs, 
            compact_ledge)

    end

    return spheres

end

local function AABBForSpheres(spheres)

    local mins = Vector(math.huge, math.huge, math.huge)
    local maxs = Vector(-math.huge, -math.huge, -math.huge)

    if #spheres == 0 then
        mins:SetUnpacked(0,0,0)
        maxs:SetUnpacked(0,0,0)
        return mins, maxs
    end

    for _, sphere in ipairs(spheres) do
        local step = sphere.radius * IVP_COMPACT_BOUNDINGBOX_STEP_SIZE
        util.v_min(mins, sphere.center - sphere.box_size * step)
        util.v_max(maxs, sphere.center + sphere.box_size * step)
    end

    return mins, maxs

end

local function RecurseSphereTree(spheres, depth)

    if depth > 20 then error("MAXXED OUT DEPTH!!!!") end
    assert(#spheres > 0)

    if #spheres == 1 then return spheres[1], 0 end

    local mins, maxs = AABBForSpheres(spheres)
    local new_sphere = SphereFromBox(mins, maxs, nil)

    if #spheres == 2 then
        local p1, c1 = RecurseSphereTree( { spheres[1] }, depth+1 )
        local p2, c2 = RecurseSphereTree( { spheres[2] }, depth+1 )
        new_sphere.child_1 = p1
        new_sphere.child_2 = p2
        return new_sphere, 1 + c1 + c2
    end

    local left_spheres = {{}, {}, {}}
    local right_spheres = {{}, {}, {}}
    local bounding_difference = {}
    local axis_medians = {0,0,0}
    local inv_count = 1 / #spheres
    for _, sphere in ipairs(spheres) do
        local x,y,z = sphere.center:Unpack()
        axis_medians[1] = axis_medians[1] + x * inv_count
        axis_medians[2] = axis_medians[2] + y * inv_count
        axis_medians[3] = axis_medians[3] + z * inv_count
    end

    -- Split on each axis
    local extents = maxs - mins
    local axes_order = util.v_orderaxes( extents )
    for _, axis in ipairs(axes_order) do

        local left, right = left_spheres[axis], right_spheres[axis]
        local median = axis_medians[axis]
        for k, sphere in ipairs(spheres) do

            if sphere.center[axis] < median - EPS_FLOAT_RES then
                left[#left+1] = sphere
            elseif sphere.center[axis] > median + EPS_FLOAT_RES then
                right[#right+1] = sphere
            else
                local other = (k == #spheres) and spheres[k-1] or spheres[k+1]
                if other.center[axis] < median - EPS_FLOAT_RES then
                    right[#right+1] = sphere
                elseif other.center[axis] > median + EPS_FLOAT_RES then
                    left[#left+1] = sphere
                elseif #left == 0 then
                    left[1] = sphere
                elseif #right == 0 then
                    right[1] = sphere
                else
                    if k % 2 == 1 then
                        left[#left+1] = sphere
                    else
                        right[#right+1] = sphere
                    end
                end
            end

        end

        local left_min, left_max = AABBForSpheres(left)
        local left_ext = util.v_abs(left_max - left_min)
        local left_vol = left_ext.x * left_ext.y * left_ext.z
        local right_min, right_max = AABBForSpheres(right)
        local right_ext = util.v_abs(right_max - right_min)
        local right_vol = right_ext.x * right_ext.y * right_ext.z
        bounding_difference[axis] = left_vol + right_vol

    end

    -- Find the best split
    local chosen = 0
    local best = math.huge
    for i=1, 3 do
        if bounding_difference[i] >= best then continue end
        if #left_spheres ~= 0 and #right_spheres ~= 0 then chosen = i end
        best = bounding_difference[i]
    end

    local p1, c1 = RecurseSphereTree( left_spheres[chosen], depth+1 )
    local p2, c2 = RecurseSphereTree( right_spheres[chosen], depth+1 )
    new_sphere.child_1 = p1
    new_sphere.child_2 = p2
    return new_sphere, 1 + c1 + c2

end

local function BuildSphereTree(spheres)

    local root, num_nodes = RecurseSphereTree(spheres, 0)
    return {
        root = root,
        num_nodes = num_nodes,
    }

end

local function LayoutCompactSurface(ledges, sphere_tree)

    local surf = {
        mass_center = Vector(),
        rotation_inertia = Vector(0.1, 0.1, 0.1),
        upper_limit_radius = 0,
        max_factor_surface_deviation = 0,
        size = 0,
        offset_ledgetree_root = 0,
        ledges = ledges,
        nodes = {},
        points = {},
    }

    local strict = cvar_strict_vphys_compile:GetBool()
    local num_triangles = 0
    local num_ledges = 0
    local num_points = 0
    local ptr = COMPACT_SURFACE_SIZE
    local lookup = { [surf] = 0 }

    local point_hash = PointHash()
    for _, source in ipairs(ledges) do

        local source_points = source.tmp_points
        for k, point in ipairs(source_points) do

            local p, idx = point_hash.find(point)
            if p ~= nil then point.compact_index = idx-1 continue end
            point.compact_index = point_hash.count()
            point_hash.add(point)
            num_points = num_points + 1

        end

        for _, v in ipairs(source.tmp_triangles) do

            for i=1, 3 do
                local edge = v.edges[i]
                local ipoint = edge.idx_start
                local remap = source_points[ipoint+1].compact_index
                assert(remap >= 0 and remap < 0x1p16)
                edge.idx_start = remap
            end

        end

        num_triangles = num_triangles + source.n_triangles
        num_ledges = num_ledges + 1

    end

    local cs_point_addr = COMPACT_SURFACE_SIZE +
        num_triangles * COMPACT_TRIANGLE_SIZE +
        num_ledges * COMPACT_LEDGE_SIZE

    local cs_ledgelist_size = 
        num_triangles * COMPACT_TRIANGLE_SIZE +
        num_ledges * COMPACT_LEDGE_SIZE +
        num_points * COMPACT_POINT_SIZE

    for _, source in ipairs(ledges) do

        local offset = cs_point_addr - ptr
        assert(band(offset, 0xF) == 0)
        source.ofs_points = offset
        lookup[source] = ptr
        ptr = ptr + COMPACT_LEDGE_SIZE

        if strict then
            for _, v in ipairs(source.tmp_triangles) do

                lookup[v] = ptr
                ptr = ptr + 4
                for i=1, 3 do
                    lookup[v.edges[i]] = ptr
                    ptr = ptr + COMPACT_EDGE_SIZE
                end

            end
        else
            ptr = ptr + COMPACT_TRIANGLE_SIZE * #source.tmp_triangles
        end

    end

    assert(point_hash.count() == num_points)
    ptr = COMPACT_SURFACE_SIZE + cs_ledgelist_size

    for k, point in ipairs(surf.points) do
        lookup[point] = cs_point_addr + (k-1) * COMPACT_POINT_SIZE
    end

    local function add_node()

        local node = {
            offset_right_node = 0,
            offset_compact_ledge = 0,
            radius = 0,
            center = Vector(),
            box_size = Vector(),
        }
        local base = ptr
        lookup[node] = ptr
        ptr = ptr + COMPACT_LEDGE_NODE_SIZE
        surf.nodes[#surf.nodes+1] = node
        return node, base

    end

    local function build_tree(node)

        local new_node, base = add_node()
        new_node.center:Set( node.center )
        new_node.box_size:Set( node.box_size )
        new_node.radius = node.radius

        if node.child_1 ~= nil then
            
            assert(node.child_2 ~= nil)
            assert(node.compact_ledge == nil)

            build_tree(node.child_1)
            local right = build_tree(node.child_2)

            new_node.offset_compact_ledge = 0
            new_node.offset_right_node = lookup[right] - base

        else

            new_node.tmp_compact_ledge = node.compact_ledge
            new_node.offset_compact_ledge = lookup[node.compact_ledge] - base
            new_node.offset_right_node = 0

        end

        return new_node

    end

    local root = sphere_tree.root
    build_tree(root)
    add_node()

    local center = root.center
    local radius = root.radius
    surf.mass_center = center
    surf.upper_limit_radius = radius

    local cs_ledge_tree_size = #surf.nodes * COMPACT_LEDGE_NODE_SIZE

    surf.size = COMPACT_SURFACE_SIZE + cs_ledgelist_size + cs_ledge_tree_size
    surf.offset_ledgetree_root = COMPACT_SURFACE_SIZE + cs_ledgelist_size
    surf.points = point_hash.points

    -- VALIDATE
    local pointaddr = cs_point_addr
    local size_tri = COMPACT_TRIANGLE_SIZE
    local size_ledge = COMPACT_LEDGE_SIZE
    local size_edge = COMPACT_EDGE_SIZE
    for ledgenum, ledge in ipairs(surf.ledges) do

        local ledgeptr = lookup[ledge]
        assert( bit.band(ledgeptr, 0xF) == 0, "Invalid ledge address " .. ledgenum .. " " .. ledgeptr )
        assert( ledgeptr + ledge.ofs_points == pointaddr, "Ledge does not index into point-array" )
        assert( ledge.n_triangles == #ledge.tmp_triangles, "Triangle count incorrect" )

        if not strict then continue end
        for k, tri in ipairs(ledge.tmp_triangles) do

            local idx_toledge = (lookup[tri] - tri.idx_tri * size_tri) - size_ledge
            local idx_off = idx_toledge - ledgeptr
            assert( idx_off == 0, "Triangle does not index properly: " .. k .. " on ledge# " .. ledgenum .. " (" .. idx_off .. ")" )
            assert( tri.idx_tri == k-1, "Triangle with invalid index: " .. tri.idx_tri .. " ~= " .. (k-1) .. " on ledge# " .. ledgenum )
            assert( tri.idx_pierce == ledge.tmp_triangles[tri.idx_pierce+1].idx_tri, "Triangle pierce index invalid" )

            for _, edge in ipairs(tri.edges) do
                local idx_off = lookup[edge] + edge.idx_opposite * size_edge - lookup[edge.opposite]
                assert( bit.band( lookup[edge], 0xFFFFFFF0 ) == lookup[tri], "Edge does not index to its triangle" )
                assert( idx_off == 0, "Edge does not index to opposite: " .. idx_off )
            end

        end

    end

    assert(surf.offset_ledgetree_root == lookup[surf.nodes[1]], "Root is not first node.")

    if not strict then return surf end
    for nodenum, node in ipairs(surf.nodes) do

        if node.offset_compact_ledge ~= 0 then
            assert(lookup[node] + node.offset_compact_ledge == lookup[node.tmp_compact_ledge], "Node does not point to child")
        end

    end

    return surf

end

function BuildCompactSurface( ledges )

    local spheres = LedgesToSpheres(ledges)
    local sphere_tree = BuildSphereTree(spheres)
    return LayoutCompactSurface(ledges, sphere_tree)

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
            local p, idx = point_hash.find(e.start) 
            if p == nil then
                e.start.compact_index = n_points
                n_points = n_points + 1
                point_hash.add(e.start)
                c_points[n_points] = e.start
                local v = e.start.v
                util.v_min(mins, v)
                util.v_max(maxs, v)
            else
                e.start.compact_index = idx-1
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
            local idx = e.start.compact_index
            assert(idx >= 0 and idx < 0x1p16)
            c_edge.idx_start = idx
            c_edge.tmp_edge = e
            e.compact_edge = c_edge
            assert(edge_hash[e] == nil)
            edge_hash[e] = ((k-1) * 4) + i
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
            e = e.next
        end

    end

    local ptr = COMPACT_LEDGE_SIZE + COMPACT_TRIANGLE_SIZE * n_triangles
    assert(band(ptr, 0xF) == 0)

    return {
        ofs_points = ptr,
        ofs_treenode = 0,
        n_triangles = n_triangles,
        tmp_triangles = c_triangles,
        tmp_points = c_points,
        tmp_mins = mins,
        tmp_maxs = maxs,
    }

end