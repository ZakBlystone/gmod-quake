module("ivp", package.seeall)

local lshift = bit.lshift
local bor = bit.bor

local EPS_TOO_FLAT = 0.0021
local EPS_CROSS = 0.0001
local EPS_CROSS_SQR = EPS_CROSS * EPS_CROSS
local EPS_OVERLAP = 1E-8
local EPS_DOUBLE = 1E-10
local EPS_DET = 0.000000001

local function Sgn(x) return x > 0 and 1 or -1 end
local function PointDistSqr( p0, p1 )

    return (p1.x - p0.x) ^ 2 + (p1.y - p0.y) ^ 2

end

local function ClassifyPointLeft(line, point)

    local ldx = line.p1.x - line.p0.x
    local ldy = line.p1.y - line.p0.y
    local d = ldy * ( line.p0.x - point.x ) + ldx * ( point.y - line.p0.y )
    if d <= EPS_DOUBLE then return 0 end
    if d <= EPS_TOO_FLAT then return 2 end
    return 1

end

local function LineHasPoints(line, p0, p1)

    return (line.p0 == p0 and line.p1 == p1)
        or (line.p1 == p0 and line.p0 == p1)

end

local function LinesOverlap(l0, l1)

    local ldx = l0.p1.x - l0.p0.x
    if math.abs( ldx ) > EPS_OVERLAP then
        local min = math.min(l0.p0.x, l0.p1.x) + EPS_OVERLAP
        local max = math.max(l0.p0.x, l0.p1.x) - EPS_OVERLAP
        return (l1.p0.x > min or l1.p1.x > min) 
           and (l1.p0.x < max or l1.p1.x < max)
    end

    local ldy = l0.p1.y - l0.p0.y
    if math.abs( ldy ) > EPS_OVERLAP then
        local min = math.min(l0.p0.y, l0.p1.y) + EPS_OVERLAP
        local max = math.max(l0.p0.y, l0.p1.y) - EPS_OVERLAP
        return (l1.p0.y > min or l1.p1.y > min) 
           and (l1.p0.y < max or l1.p1.y < max)
    end

    local ldx = l1.p1.x - l1.p0.x
    local abs_delta = math.abs( ldx )
    if abs_delta > EPS_DOUBLE then
        local pdelta = (l0.p0.x - l1.p0.x) * Sgn(ldx)
        return pdelta > EPS_CROSS and pdelta < abs_delta - EPS_CROSS
    end

    local ldy = l1.p1.y - l1.p0.y
    local abs_delta = math.abs( ldy )
    if abs_delta > EPS_DOUBLE then
        local pdelta = (l0.p0.y - l1.p0.y) * Sgn(ldy)
        return pdelta > EPS_CROSS and pdelta < abs_delta - EPS_CROSS
    end

    return false

end

local function LinesCross(l0, l1)

    local u_dx = l0.p1.x - l0.p0.x
    local u_dy = l0.p1.y - l0.p0.y
    local v_dx = l1.p1.x - l1.p0.x
    local v_dy = l1.p1.y - l1.p0.y

    local d = v_dx * u_dy - u_dx * v_dy
    if math.abs(d) < EPS_DET then

        local dist = 0
        local ldx = l0.p1.x - l0.p0.x
        local ldy = l0.p1.y - l0.p0.y
        local norm = ldy ^ 2 + ldx ^ 2
        if norm < EPS_DOUBLE then
            local dx = l0.p0.x - l1.p0.x
            local dy = l0.p0.y - l1.p0.y
            dist = math.abs( dx ^ 2 + dy ^ 2 )
        else
            dist = math.abs(
            ldy * ( l0.p0.x - l1.p0.x ) +
            ldx * ( l1.p0.y - l0.p0.y ) ) / math.sqrt(norm)
        end
        return dist < EPS_CROSS_SQR and LinesOverlap( l0, l1 )

    end

    if l0.p0 == l1.p1 or l0.p0 == l1.p0 or
       l0.p1 == l1.p0 or l0.p1 == l1.p1 then
        return false 
    end

    local o_dx = l1.p0.x - l0.p0.x
    local o_dy = l1.p0.y - l0.p0.y
    local left = math.min(-d, 0)
    local right = math.min(d, 0)

    local u_t = v_dx * o_dy - v_dy * o_dx
    local v_t = u_dx * o_dy - u_dy * o_dx
    if u_t < left or u_t > right then return false end
    if v_t < left or v_t > right then return false end

    return true

end

local function ComputeLines2D( template, in_points, surf )

    local lines_2d = {}
    local points = {}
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
    if norm[max_coord] < 0.0 then is_mirrored = 1 end
    if max_coord == 2 then is_mirrored = 1-is_mirrored end

    for i=#surf.lines, 1, -1 do

        local line = template.lines[ surf.lines[i] ]
        local reverse = surf.reverse_line[i]
        if is_mirrored ~= 0 then reverse = 1-reverse end
        local idx_p0 = line[ reverse + 1 ]
        local idx_p1 = line[ (1-reverse) + 1 ]

        assert(idx_p0 ~= 0 and idx_p1 ~= 0)

        points[idx_p0] = points[idx_p0] or {point_num = idx_p0}
        points[idx_p1] = points[idx_p1] or {point_num = idx_p1}

        local p0 = points[idx_p0]
        local p1 = points[idx_p1]

        p0.x = in_points[idx_p0].v[k0]
        p0.y = in_points[idx_p0].v[k1]
        p0.orig = in_points[idx_p0].v

        p1.x = in_points[idx_p1].v[k0]
        p1.y = in_points[idx_p1].v[k1]
        p1.orig = in_points[idx_p1].v

        lines_2d[i] = { p0 = p0, p1 = p1 }

    end

    return lines_2d

end

local function ComputeTriangles2D( lines )

    local out_triangles = {}
    local loop_counter = 0
    while #lines > 0 do

        local base_line = lines[1]
        local asc_lines = {}
        loop_counter = loop_counter + 1

        if loop_counter > 100 then error("Failed to convert") end

        local point_a = base_line.p0
        local point_b = base_line.p1
        for i=2, #lines do

            local line = lines[i]
            local point_c = line.p0
            local score = PointDistSqr(point_c, point_a) 
                        + PointDistSqr(point_c, point_b)
            asc_lines[#asc_lines+1] = { line, score }

        end
        table.sort(asc_lines, function(a,b) return a[2] < b[2] end)

        for i=1, #asc_lines do

            local point_line = asc_lines[i][1]
            if point_line.p0 == base_line.p1 then continue end
            if point_line.p0 == base_line.p0 then continue end

            local point_c = point_line.p0
            local dist_flag = ClassifyPointLeft(base_line, point_c)
            if dist_flag == 1 then continue end
            if dist_flag == 2 then
                local a,b = base_line.p0.orig, point_c.orig
                a,b = vphys.Pos2HL(a),vphys.Pos2HL(b)
                a,b = a/quake2.QUAKE2_SCALE, b/quake2.QUAKE2_SCALE
                debugoverlay.Line(a,b,30,Color(255,0,0))
                debugoverlay.Line(a,Vector(0,0,0),30,Color(255,0,0))
                print(a,b)
                error("Point lies too near to triangle: " .. i)
            end

            local skip_point = false

            assert(point_a ~= nil and point_b ~= nil and point_c ~= nil)

            local ca_line = { p0 = point_c, p1 = point_a }
            local bc_line = { p0 = point_b, p1 = point_c }

            for _, crossing in ipairs(lines) do

                if not LineHasPoints( crossing, point_c, point_a )
                and LinesCross( crossing, ca_line ) then
                    skip_point = true
                    break
                end

                if not LineHasPoints( crossing, point_b, point_c )
                and LinesCross( crossing, bc_line ) then
                    skip_point = true
                    break
                end

            end

            for _, inside_line in ipairs(lines) do

                if skip_point then break end
                local sp = inside_line.p0
                if ClassifyPointLeft(base_line, sp) ~= 0 
                and ClassifyPointLeft(bc_line, sp) ~= 0 
                and ClassifyPointLeft(ca_line, sp) ~= 0 then
                    skip_point = true
                    break
                end

            end

            if skip_point then
                assert(i ~= #asc_lines, "Couldn't find good point!")
                continue
            end

            out_triangles[#out_triangles+1] = {
                point_a.point_num,
                point_b.point_num, 
                point_c.point_num,
            }

            table.remove(lines, 1)

            local rmv_ca, rmv_bc
            for i=#lines, 1, -1 do

                if LineHasPoints( lines[i], point_c, point_a ) then
                    table.remove(lines, i)
                    rmv_ca = true
                elseif LineHasPoints( lines[i], point_c, point_b ) then
                    table.remove(lines, i)
                    rmv_bc = true
                end

            end

            if not rmv_ca then
                table.insert(lines, 1, { p0 = point_a, p1 = point_c })
            end

            if not rmv_bc then
                table.insert(lines, 1, { p0 = point_c, p1 = point_b })
            end

            break

        end

    end

    return out_triangles

end

local function CalcNormalFromPoints(p0, p1, p2)

    local a = p1 - p0
    local b = p2 - p0
    local n = b:Cross(a)
    local area = n:Length()

    n:Normalize()
    return n, area * 0.5

end

local l_edge_next = {2,3,1}
local l_edge_prev = {3,1,2}

function CreateTrianglesFromTemplate( template )

    local points = {}
    
    for k, point in ipairs( template.points ) do
        assert(isvector(point), "Point is not vector")
        points[k] = {
            v = point,
            index = k,
            compact_index = -1,
            point_num = -1,
        }
    end

    assert(#points < 0x10000) -- required for hash to work

    local triangles = {}
    local edge_hash = {}
    for k, surf in ipairs( template.surfaces ) do

        local surf_lines = ComputeLines2D( template, points, surf )
        local surf_triangles = ComputeTriangles2D( surf_lines )

        for _, surf_tri in ipairs(surf_triangles) do

            local p0 = points[ surf_tri[1] ]
            local p1 = points[ surf_tri[2] ]
            local p2 = points[ surf_tri[3] ]

            -- swap for clockwise
            if (p2.v - p0.v):Cross(p1.v - p0.v):Dot( surf.normal ) < 0 then 
                p1,p2 = p2,p1
            end

            local normal, area = CalcNormalFromPoints(p0.v, p2.v, p1.v)
            local tri = {
                is_terminal = true,
                is_hidden = false,
                edges = {{start = p0}, {start = p1}, {start = p2}},
                normal = normal,
                area = area,
            }

            triangles[#triangles+1] = tri

            for i, e in ipairs(tri.edges) do
                e.triangle = tri
                e.next = tri.edges[l_edge_next[i]]
                e.prev = tri.edges[l_edge_prev[i]]

                local i0, i1 = e.start.index, e.next.start.index
                if i0 > i1 then i0,i1 = i1,i0 end
                local key = bor(lshift(i0, 16), i1)
                local e2 = edge_hash[key]
                if not e2 then
                    edge_hash[key] = e
                else
                    e.opposite, e2.opposite = e2, e
                end
            end

        end

    end

    -- insert 'pierced' info
    for i, tri in ipairs(triangles) do

        if tri.is_hidden or tri.pierced ~= nil then continue end

        local min_dot = -0.000001
        local found = nil
        for j, tri2 in ipairs(triangles) do

            if j == i or tri2.is_hidden then continue end
            local dot = tri.normal:Dot( tri2.normal )
            if dot < min_dot then min_dot, found = dot, tri2 end

        end

        assert(found ~= nil, "Failed to find triangle: " .. i)
        tri.pierced, found.pierced = found, tri

    end

    vphys.G_REPORT.points = points

    for n, tri in ipairs(triangles) do

        vphys.G_REPORT.tri = tri

        for _, edge in ipairs(tri.edges) do
            assert(edge.opposite ~= nil, "Edge does not have opposite")
            assert(edge.opposite.opposite == edge, "Edge opposite invalid")
            assert(edge.start == edge.opposite.next.start, "Edge startpoint invalid")
            assert(edge.prev.start ~= edge.opposite.prev.start, "Edge startpoint invalid: " .. n)
            assert(edge.triangle ~= edge.opposite.triangle, "Edge opposite on same triangle")
            assert(edge.triangle == tri, "Edge belongs to wrong triangle")
        end

        assert(tri.area >= 1e-6, "Degenerate area size: " .. tri.area)

    end

    return triangles

end