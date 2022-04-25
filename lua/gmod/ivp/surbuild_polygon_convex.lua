module("ivp", package.seeall)

local meta = {}
meta.__index = meta

function meta:Init( template )
    self.point_hash = {}
    self.tetras = Object_Polygon_Tetra( template )
    self:InitSurfaceManagerPolygon()
    return self
end

function meta:GetCompactLedge()
    return self.compact_ledge
end

function meta:InitSurfaceManagerPolygon()

    self.tetras:MakeTriangles()

    local triangles = {}
    local tri = self.tetras.first_triangle
    while tri ~= nil do
        tri:CalcHesse()
        tri = tri.next
    end

    self.tetras:InsertPierceInfo()
    self.tetras:CheckTriangles()

    tri = self.tetras.first_triangle
    while tri ~= nil do
        triangles[#triangles+1] = tri
        tri = tri.next
    end

    local gen = Compact_Ledge_Generator()
    gen:Prepare( triangles )
    
    local c_ledge = gen:Generate()
    self.compact_ledge = c_ledge

    return gen

end

function SurfaceBuilder_Polygon_Convex( template )

    return setmetatable({}, meta):Init(template)

end