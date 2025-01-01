module("ivp", package.seeall)

local lshift = bit.lshift
local bor = bit.bor

local function hash_key(a, b) return bor(lshift(a, 16),b) end
local function GetOffsetFromLinelist( lines, point1, point2 )

    for k, v in ipairs(lines) do
        if point1 == v[1] and point2 == v[2] then return k, 0 end
        if point1 == v[2] and point2 == v[1] then return k, 1 end
    end
    return 0, 0

end

-- Each entry in 'planes' (normal, points) contains normal and 
-- list of points that define that plane
function PlanesToTemplate( points, planes )

    local template = {
        points = {},
        lines = {},
        surfaces = {},
    }
    
    local offset_hash = {}
    for _, point in ipairs( points ) do

        local hash = util.hash_vec(point)
        if not offset_hash[hash] then
            local n = #template.points + 1
            offset_hash[hash] = n
            template.points[n] = point
        end

    end

    assert(#template.points < 0x10000) -- for hash to work

    local line_hash = {}
    local lines = {}

    for k, plane in ipairs( planes ) do

        local face_vertex_count = #plane.points
        local surf = {
            normal = Vector(0,0,0),
            lines = {},
            reverse_line = {},
        }

        -- possibly not needed?
        for i=1, face_vertex_count do
            surf.lines[#surf.lines+1] = 0
            surf.reverse_line[#surf.reverse_line+1] = 0
        end

        template.surfaces[k] = surf

        for i=1, face_vertex_count do

            local point = plane.points[i]
            local offset_point_1 = offset_hash[util.hash_vec(point)]
            assert(offset_point_1, "O: Point not found in list")

            if i == face_vertex_count then
                point = plane.points[1]
            else
                point = plane.points[i+1]
            end

            local offset_point_2 = offset_hash[util.hash_vec(point)]
            assert(offset_point_2, "1: Point not found in list")

            local hash = nil
            if offset_point_2 < offset_point_1 then
                hash = hash_key(offset_point_1, offset_point_2)
            else
                hash = hash_key(offset_point_2, offset_point_1)
            end

            if not line_hash[hash] then
                line_hash[hash] = 1
                lines[#lines+1] = { offset_point_1, offset_point_2 }
            end

        end


    end

    template.lines = lines

    for k, plane in ipairs( planes ) do

        local pnum = k
        local surf = template.surfaces[k]
        surf.templ_poly = template
        surf.normal:Set( plane.normal )

        local count = #surf.lines
        local offset_points = {}
        for i=1, count do
            offset_points[i] = offset_hash[util.hash_vec(plane.points[i])]
        end
        offset_points[count+1] = offset_points[1]

        for i=1, count do
            local k, reverse = GetOffsetFromLinelist(
                template.lines, 
                offset_points[i], 
                offset_points[i+1])
            surf.lines[i] = k
            surf.reverse_line[i] = 1-reverse
        end

    end

    return template

end