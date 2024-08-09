module("polylib", package.seeall)

local __vtab = FindMetaTable("Vector")
local __vdot = __vtab.Dot
local __vcross = __vtab.Cross
local __vlen = __vtab.Length
local __vdistsqr = __vtab.DistToSqr
local __vset = __vtab.Set
local __vsub = __vtab.Sub
local __vadd = __vtab.Add
local __vunpack = __vtab.Unpack
local __vsetunpacked = __vtab.SetUnpacked
local __abs = math.abs
local __min = math.min
local __max = math.max
local __clamp = math.Clamp

local debug_vis = false

function enable_debug(b)

    debug_vis = b

end

local function clip_line( p0, p1, normal, dist, out )

    local a,b,c = __vunpack(p0)
    local d,e,f = __vunpack(p1)
    local g,h,i = __vunpack(normal)

    local dp0 = (a*g + b*h + c*i)
    local denom = (d*g + e*h + f*i) - dp0

    if __abs(denom) < 0.00001 then return p0 end
    local s = __min( __max((dist - dp0) / denom, 0), 1)

    out = out or Vector()
    __vsetunpacked(out,
        a*(1-s) + d * s,
        b*(1-s) + e * s,
        c*(1-s) + f * s
    )

    return out

end

local __remove = table.remove
local __insert = table.insert
local clip_funcs = {
    [0] = function(poly, i, p, c, n, normal, dist) end,
    [1] = function(poly, i, p, c, n, normal, dist) end,
    [2] = function(poly, i, p, c, n, normal, dist) 
        __insert(poly, i, clip_line(p, c, normal, dist, c))
    end,
    [3] = function(poly, i, p, c, n, normal, dist) 
        __insert(poly, clip_line(p, c, normal, dist, c))
    end,
    [4] = function(poly, i, p, c, n, normal, dist)
        __insert(poly, i, clip_line(c, n, normal, dist, c))
    end,
    [5] = function(poly, i, p, c, n, normal, dist)
        __insert(poly, clip_line(c, n, normal, dist, c))
    end,
    [6] = function(poly, i, p, c, n, normal, dist)
        __insert(poly, i, clip_line(c, n, normal, dist))
        __insert(poly, i, clip_line(p, c, normal, dist, c))
    end,
    [7] = function(poly, i, p, c, n, normal, dist)
        __insert(poly, clip_line(p, c, normal, dist))
        __insert(poly, clip_line(c, n, normal, dist, c))
    end,
}

function clip( poly, plane, expand, epsilon )

    epsilon = epsilon or 0.0001
    local normal = plane.normal
    local dist = plane.dist + (expand or 0)
    local ti = 1
    for i=#poly, 1, -1 do

        local c = poly[i]
        if __vdot(normal, c) - dist < epsilon then ti = 0 continue end
        local n,p = poly[1+i%#poly], poly[1+(i-2)%#poly]
        local tp = (__vdot(normal, p) - dist < epsilon) and 2 or 0
        local tn = (__vdot(normal, n) - dist < epsilon) and 4 or 0        
        __remove(poly, i)
        clip_funcs[tp + tn + ti](poly, i, p, c, n, normal, dist)
        ti = 0

    end

end

function base( plane, expand )
    
    local normal = plane.normal
    local dist = plane.dist + (expand or 0)
    local origin = normal * dist
    local right = (__abs(normal.z) < __abs(normal.x) and 
        Vector(normal.y, -normal.x, 0) or
        Vector(0, -normal.z, normal.y)) * 100000

    local up = __vcross( normal, right )

    local points = {
        -right + up,
        right + up,
        right - up,
        -right - up,
    }

    for i=1, #points do __vadd(points[i], origin) end
    return points

end

function area( poly )

    local total = 0
    for i=3, #poly do

        local a = poly[i-1] - poly[1]
        local b = poly[i] - poly[1]
        total = total + __vlen( __vcross(a,b) )

    end
    return total

end

if CLIENT then

    local __rcolormaterial = render.SetColorMaterial
    local __mbegin = mesh.Begin
    local __mend = mesh.End
    local __mpos = mesh.Position
    local __mcolor = mesh.Color
    local __madvance = mesh.AdvanceVertex
    function draw( poly, i )

        if #poly < 3 then return end

        for i=1, #poly do
            debugoverlay.Cross(poly[i], 10, 0.5)
        end

        local col = HSVToColor((i or 0)*30, 1, 1)
        local r,g,b = col.r, col.g, col.b
        if i == 0 then r,g,b = 255,255,255 end
        __rcolormaterial()
        __mbegin(MATERIAL_POLYGON, #poly)

        for i=1, #poly do
            __mpos(poly[i])
            __mcolor(r,g,b,255)
            __madvance()
        end

        __mend()

    end

end

function fixup_dups(poly, threshold)

    threshold = math.pow(threshold or 0.01, 2)

    for i=#poly, 1, -1 do
        local n = poly[1+i%#poly]
        if __vdistsqr(poly[i], n) < threshold then
            table.remove(poly,i)
        end
    end

end

function fixup_colinear(poly, threshold)

    threshold = threshold or 0.99
    for i=#poly, 1, -1 do

        local c,n,p = poly[i], poly[1+i%#poly], poly[1+(i-2)%#poly]
        local v0 = (c-p)
        local v1 = (n-c)
        v0:Normalize()
        v1:Normalize()
        if __vdot(v0,v1) > threshold then table.remove(poly,i) end

    end

end

function remove_similar_planes(planes)

    for i=#planes, 1, -1 do
        local valid = true
        for j=#planes, 1, -1 do
            if j == i then continue end
            if math.abs(planes[i].dist - planes[j].dist) > 1 then continue end
            if __vdot(planes[i].normal, planes[j].normal) > 0.999 then
                valid = false
                break
            end
        end
        if not valid then table.remove(planes, i) end
    end

end

function from_polytope(in_planes, min_area, expand)

    local degen = nil
    local polygons = nil
    local planes = {}
    local passes = 0
    for i=1, #in_planes do planes[i] = in_planes[i] end

    remove_similar_planes(planes)

    repeat

        polygons, degen = {}, {}
        polylib.current_polygon_list = polygons

        for i=1, #planes do
            local poly = base( planes[i], expand )

            if debug_vis then
                polylib.current_polygon = poly
                if passes ~= 0 then coroutine.yield(0.2) end
            end

            for j=1, #planes do
                if j ~= i then
                    local prev = #poly
                    clip( poly, planes[j], expand)
                    if passes ~= 0 and debug_vis and prev ~= #poly then 
                        coroutine.yield(0.2)
                    end
                end
            end
            if area(poly) < min_area then degen[#degen+1] = i end
            if #poly >= 3 then polygons[#polygons+1] = poly end
        end

        for i=#degen, 1, -1 do table.remove(planes, degen[i]) end
        passes = passes + 1

    until #degen == 0

    polylib.current_polygon_list = nil

    return polygons, planes

end

local function point_allocator(threshold)

    threshold = math.pow(threshold or 0.01, 2)
    local points = {}
    return function(v)

        if v == nil then return points end
        for _,p in ipairs(points) do
            local d = __vdistsqr(v, p)
            if d < threshold then return p end
        end
        points[#points+1] = v
        return v

    end

end

function weld_2polygons(a, b, threshold, alloc)

    alloc = alloc or point_allocator(threshold)

    local count = 0
    threshold = math.pow(threshold or 0.01, 2)
    for i=1, #a do
        a[i] = alloc(a[i])
    end
    for i=1, #b do
        b[i] = alloc(b[i])
    end
    return count

end

function weld_polygons(polygons, threshold)

    local alloc = point_allocator(threshold)
    local count = 0
    for i=1, #polygons do
        for j=i+1, #polygons do
            count = count + weld_2polygons(
                polygons[i], 
                polygons[j], 
                threshold, 
                alloc)
        end
    end
    return count, alloc()

end

function copy(poly)

    local p = {}
    for i=1, #poly do p[i] = Vector(poly[i]) end
    return p

end

function copy_all(polygons)

    local out = {}
    for i=1, #polygons do
        out[#out+1] = copy(polygons[i])
    end
    return out

end