module("ivp", package.seeall)

-- POINT
local meta = {}
meta.__index = meta

function meta:Init(point_num)
    self.v = Vector(0,0,0)
    self.point_num = point_num
    self.was_reached = false
    self.line_ref = nil
    return self
end

function meta:Set(x,y,z)
    self.v:Set(x,y,z)
end

local function P_Sur_2D_Point(point_num)

    return setmetatable({}, meta):Init(point_num)

end

-- LINE
local meta = {}
meta.__index = meta

function meta:Init(start_point, end_point)
    self.next = nil
    self.prev = nil
    self.start_point = start_point
    self.end_point = end_point
    self.delta_x = 0
    self.delta_y = 0
    return self
end

local function P_Sur_2D_Line(start_point, end_point)

    return setmetatable({}, meta):Init(start_point, end_point)

end

-- TRIANGLE
local function P_Sur_2D_Triangle(pn0, pn1, pn2)
    return 
    {
        next = nil,
        prev = nil,
        point_nums = {pn0, pn1, pn2},
    }
end

local meta = {}
meta.__index = meta

function meta:Init( tetra, surf )
    self.tetra = tetra
    self.surf = surf
    self.first_line = nil
    self.first_triangle = nil

    return self
end

function meta:CalcLineRepresentation()

    local points = {}
    local tetra = self.tetra
    local surf = self.surf
    local norm = surf.normal
    local max_coord = 1
    local max_coord_val = math.abs( norm.x )
    if math.abs( norm.y ) > max_coord_val then
        max_coord_val = math.abs( norm.y )
        max_coord = 2
    end
    if math.abs( norm.z ) > max_coord_val then
        max_coord_val = math.abs( norm.z )
        max_coord = 3
    end

    local k0,k1 = 2,3
    if max_coord == 2 then k0,k1 = 1,3 end
    if max_coord == 3 then k0,k1 = 1,2 end

    local is_mirrored = 0
    if norm[max_coord] < 0.0 then is_mirrored = 1

    if max_coord == 2 then is_mirrored = 1-is_mirrored end

    for i=#surf.lines, 1, -1 do

        local line_num = surf.lines[i]
        local line = tetra.template.lines[line_num]
        local reverse = surf.reverse_line[i]
        if is_mirrored ~= 0 then reverse = 1-reverse end
        local start_point_num = line[ reverse + 1 ]
        local end_point_num = line[ (1-reverse) + 1 ]

        local start_point = points[start_point_num]
        if start_point == nil then
            start_point = P_Sur_2D_Point(start_point_num)
            points[start_point_num] = start_point
        end
        start_point:Set( 
            tetra.points[start_point_num].v[k0],
            tetra.points[start_point_num].v[k1],
            0)

        local end_point = points[end_point_num]
        if end_point == nil then
            end_point = P_Sur_2D_Point(end_point_num)
            points[end_point_num] = end_point
        end
        end_point:Set( 
            tetra.points[end_point_num].v[k0],
            tetra.points[end_point_num].v[k1],
            0)

        local td_line = P_Sur_2D_Line(start_point, end_point)
        start_point.line_ref = td_line

        td_line.next = self.first_line
        if self.first_line then self.first_line.prev = td_line end
        self.first_line = td_line

    end

end

function meta:CalcTriangleRepresentation()

end

function P_Sur_2D( tetra, surf )

    return setmetatable({}, meta):Init( tetra, surf )

end