module("ivp", package.seeall)

-- TEMPLATE_SURFACE
local meta = {}
meta.__index = meta

function meta:Init( line_count )
    self.normal = Vector(0,0,0)
    self.templ_poly = nil -- TEMPLATE_POLYGON
    self.lines = {}
    self.reverse_line = {}

    for i=1, line_count do
        self.lines[#self.lines+1] = 0
        self.reverse_line[#self.reverse_line+1] = 0
    end

    return self
end

function meta:SetLine(i, line_index, revert)
    self.lines[i] = line_index
    self.reverse_line[i] = revert
end

function Template_Surface( line_count )

    return setmetatable({}, meta):Init( line_count )

end

-- TEMPLATE_POLYGON
local meta = {}
meta.__index = meta

function meta:Init( template )
    self.points = {}
    self.lines = {}
    self.surfaces = {}
    return self
end

function Template_Polygon()

    return setmetatable({}, meta):Init()

end