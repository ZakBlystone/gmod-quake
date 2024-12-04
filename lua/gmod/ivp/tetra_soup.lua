module("ivp", package.seeall)

local lshift = bit.lshift
local bor = bit.bor

local function CalcNormalFromPoints(p0, p1, p2)

    local a = p1 - p0
    local b = p2 - p0
    local n = b:Cross(a)
    local area = n:Length()

    n:Normalize()
    return n, area * 0.5

end

local meta = {}
meta.__index = meta

function meta:Init( template )

    self.template = template
    self.points = {}
    
    for k, point in ipairs( template.points ) do
        assert(isvector(point), "Point is not vector")
        self.points[k] = {
            v = point,
            index = k,
            l_tetras = self,
            l_tetra_point = nil,
            compact_index = -1,
            point_num = -1,
        }
    end

    assert(#self.points < 0x10000) -- required for hash to work

    self.triangles = {}
    return self

end

function meta:MakeTriangles()

    local edge_hash = {}

    local function hash_key(a, b) return bor(lshift(a, 16),b) end
    local function check_for_opposite(p0, p1, edge)

        local key = nil
        if p0.index < p1.index then
            key = hash_key(p0.index, p1.index)
        else
            key = hash_key(p1.index, p0.index)
        end
        local edge2 = edge_hash[key]
        if not edge2 then
            edge_hash[key] = edge
        else
            edge.opposite = edge2
            edge2.opposite = edge
        end

    end

    for k, surf in ipairs( self.template.surfaces ) do

        local col = ColorRand()
        local td_sur = P_Sur_2D( self, surf )
        td_sur:CalcLineRepresentation()
        td_sur:CalcTriangleRepresentation()

        for _, td_tri in ipairs(td_sur.triangles) do

            local p0 = self.points[ td_tri.a ]
            local p1 = self.points[ td_tri.b ]
            local p2 = self.points[ td_tri.c ]

            -- swap for clockwise
            local v0 = p1.v - p0.v
            local v1 = p2.v - p0.v
            local cross = v1:Cross(v0) -- double check

            local scale = cross:Dot( surf.normal )
            if scale < 0 then p1,p2 = p2,p1 end

            local normal, area = CalcNormalFromPoints(p0.v, p2.v, p1.v)
            local edges = {{}, {}, {}}
            local tri = {
                is_terminal = true,
                is_hidden = false,
                edges = edges,
                normal = normal,
                area = area,
            }

            edges[1].start_point = p0
            edges[1].triangle = tri
            edges[1].next = edges[2]
            edges[1].prev = edges[3]
            check_for_opposite(p0, p1, edges[1])

            edges[2].start_point = p1
            edges[2].triangle = tri
            edges[2].next = edges[3]
            edges[2].prev = edges[1]
            check_for_opposite(p1, p2, edges[2])

            edges[3].start_point = p2
            edges[3].triangle = tri
            edges[3].next = edges[1]
            edges[3].prev = edges[2]
            check_for_opposite(p2, p0, edges[3])
        
            self.triangles[#self.triangles+1] = tri

        end

    end

    -- insert 'pierced' info
    for _, tri in ipairs(self.triangles) do

        if tri.is_hidden or tri.pierced ~= nil then continue end

        local min_scal_val = -0.000001
        local found_tri = nil
        for _, tri2 in ipairs(self.triangles) do

            if tri2.is_hidden then continue end
            local scal_val = tri.normal:Dot( tri2.normal )
            if scal_val < min_scal_val then
                min_scal_val = scal_val
                found_tri = tri2
            end

        end

        assert(found_tri ~= nil, "Failed to find triangle")
        tri.pierced = found_tri
        found_tri.pierced = tri

    end

    -- don't bother with backside triangles, we don't use them

end

function meta:CheckTriangles()

    vphys.G_REPORT.tetra = self

    for n, tri in ipairs(self.triangles) do

        vphys.G_REPORT.tri = tri

        for _, edge in ipairs(tri.edges) do
            assert(edge.opposite ~= nil, "Edge does not have opposite")
            assert(edge.opposite.opposite == edge, "Edge opposite invalid")
            assert(edge.start_point == edge.opposite.next.start_point, "Edge startpoint invalid")
            assert(edge.prev.start_point ~= edge.opposite.prev.start_point, "Edge startpoint invalid: " .. n)
            assert(edge.triangle ~= edge.opposite.triangle, "Edge opposite on same triangle")
            assert(edge.triangle == tri, "Edge belongs to wrong triangle")
        end

        local area = tri.area
        assert(area >= 1e-6, "Degenerate area size: " .. area)

    end

end

function TetraSoup( template )

    return setmetatable({}, meta):Init( template )

end