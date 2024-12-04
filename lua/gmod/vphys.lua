module("vphys", package.seeall)

print("PHYS")

local unit_scale_meters = 0.0254
local unit_scale_meters_inv = 1/unit_scale_meters

cvar_debug_vphys_gen = CreateConVar("ivp_debug_gen", "0", FCVAR_ARCHIVE)

Plane = nil
G_REPORT = {}

function PHY2HL(x) return x * unit_scale_meters_inv end
function HL2PHY(x) return x * unit_scale_meters end
function Pos2HL(v) return Vector( PHY2HL(v.x), PHY2HL(v.z), -PHY2HL(v.y) ) end
function Pos2PHY(v) return Vector( HL2PHY(v.x), -HL2PHY(v.z), HL2PHY(v.y) ) end
function Dir2HL(v) return Vector( v.x, v.z, -v.y) end
function Dir2PHY(v) return Vector( v.x, -v.z, v.y) end


function ConvertPlane(normal, dist)
    return { normal = Dir2PHY(normal), dist = -HL2PHY(dist) }
end

-- For debugging purposes
hook.Add("PostDrawOpaqueRenderables", "polytopes", function()

    if not cvar_debug_vphys_gen:GetBool() then return end

    if polylib.current_polygon_list or G_REPORT.polygons then

        render.OverrideDepthEnable(true, true)

        render.CullMode(MATERIAL_CULLMODE_CW)
        for i,v in ipairs(polylib.current_polygon_list or G_REPORT.polygons) do
            polylib.draw(v, i)
        end

        render.CullMode(MATERIAL_CULLMODE_CCW)
        for i,v in ipairs(polylib.current_polygon_list or G_REPORT.polygons) do
            polylib.draw(v, i)
        end

        render.OverrideDepthEnable(false, false)

    end

    if polylib.current_polygon then

        render.OverrideDepthEnable(true, true)
        render.CullMode(MATERIAL_CULLMODE_CW)
        polylib.draw(polylib.current_polygon, 0)
        render.CullMode(MATERIAL_CULLMODE_CCW)
        polylib.draw(polylib.current_polygon, 0)

        render.OverrideDepthEnable(false, false)

    end

    if G_REPORT.tetra then

        local tetra = G_REPORT.tetra
        local points = {}
        for k,v in ipairs(tetra.points) do
            points[k] = Pos2HL(v.v) / quake2.QUAKE2_SCALE
        end

        --[[for _,v in ipairs(points) do
            render.DrawLine(Vector(0,0,0), v, Color(255,80,80) )
        end]]

        if G_REPORT.printout then
            print("Tetra points:")
            PrintTable(points)
        end

    end

    if G_REPORT.tri then

        local tri = G_REPORT.tri
        local points = {
            tri.edges[1].start_point.v,
            tri.edges[1].next.start_point.v,
            tri.edges[1].prev.start_point.v,
        }
        for k,v in ipairs(points) do
            points[k] = Pos2HL(v) / quake2.QUAKE2_SCALE
            render.DrawLine(Vector(0,0,0), points[k], Color(80,80,80))
        end

        if G_REPORT.printout then
            print("Triangle points:")
            PrintTable(points)
        end

        --polylib.draw(poly, 0)

        render.DrawLine(Vector(0,0,0), points[1], Color(255,0,255))
        render.DrawLine(points[1], points[2], Color(255,0,255))
        render.DrawLine(points[2], points[3], Color(255,0,255))
        render.DrawLine(points[3], points[1], Color(255,0,255))

    end

    G_REPORT.printout = false

end)



-----------------------------------------------------------------------------

local function addToPoints(v, point_hash, newpoints)
    local h = util.hash_vec(v)
    if point_hash[h] then return end
    point_hash[h] = true
    newpoints[#newpoints+1] = v
end

local plane_colinear_threshold = math.cos( math.rad(0.2) )

function ConvexFromPlanes( planes, scale, phase )

    G_REPORT.polygons = {}
    local polygons, new_planes = polylib.from_polytope(planes, 1)
    for i=#polygons, 1, -1 do
        polylib.fixup_dups(polygons[i], 0.1)
        polylib.fixup_colinear(polygons[i], plane_colinear_threshold)
        if #polygons[i] < 3 then 
            --print("***Degen polygon " .. #polygons[i] .. " verts, removing...") 
            table.remove(polygons, i)
            table.remove(new_planes, i)
        else
            G_REPORT.polygons[#G_REPORT.polygons+1] = polygons[i]
        end

        --if G_REPORT.is_failed then coroutine.yield(0.5) end
    end

    assert(#polygons == #new_planes)
    local weld_threshold = 1
    if phase == 2 then weld_threshold = 0.1 end

    local welded, points = polylib.weld_polygons(polygons, weld_threshold)

    G_REPORT.polygons = polylib.copy_all(polygons)

    for i=1, #points do
        points[i]:Set( Pos2PHY(points[i] * scale) )
    end

    local cplanes = {}
    for i=1, #new_planes do

        local p = new_planes[i]
        local plane = ConvertPlane( p.normal * -1, -p.dist * scale )
        cplanes[#cplanes+1] = {
            normal = plane.normal, 
            points = polygons[i],
        }

    end

    --print(#points, #cplanes)

    return points, cplanes

end

function BuildCompactLedge( template )

    local tetras = ivp.TetraSoup( template )
    tetras:MakeTriangles()
    tetras:CheckTriangles()

    return ivp.PackCompactLedge( tetras.triangles )

end

function CompactLedgeFromConvexPlanes( planes, scale, phase )

    G_REPORT.is_failed = G_REPORT.failed_brush == G_REPORT.brush_idx
    polylib.enable_debug(cvar_debug_vphys_gen:GetBool() and G_REPORT.is_failed)

    if G_REPORT.is_failed then
        print("Starting failed brush: " .. G_REPORT.brush_idx)
    end

    phase = phase or 1

    -- Try converting the planes directly
    local points, cplanes = ConvexFromPlanes( planes, scale, phase )

    local x,y = pcall( function()
        local ps_planes = cplanes
        local template = ivp.PlanesToTemplate( points, ps_planes )
        return BuildCompactLedge( template )
    end )
    if x then return y end

    -- Sometimes we get degenerate geometry, so try convex hull as a backup
    MsgC(Color(140,100,255), "Trying quickhull on " .. #points .. " points\n")

    local x,y = pcall( function()

        local qh = quickHull.new(points) qh:build()
        local tris = qh:collectFaces( true )
        local verts = qh.vertices
        local newpoints = {}
        local point_hash = {}
    
        local ps_planes = {}
        for i=1, #qh.faces do
    
            local ppoints = {}
            local face = qh.faces[i]
            local indices = face:collectIndices()
            for j=#indices, 1, -1 do
                --[[local a = verts[ indices[j] ].point
                local b = verts[ indices[1+j%#indices] ].point

                a,b = vphys.Pos2HL(a),vphys.Pos2HL(b)
                a,b = a/quake2.QUAKE2_SCALE, b/quake2.QUAKE2_SCALE

                a = a + Dir2HL(face.normal) * 10
                b = b + Dir2HL(face.normal) * 10

                local col = HSVToColor(i*20, 1, 1)
                debugoverlay.Line(a,b,30,col)]]

                local p = verts[ indices[j] ].point
                addToPoints( p, point_hash, newpoints )
                ppoints[#ppoints+1] = p
            end
            ps_planes[#ps_planes+1] = {
                normal = face.normal * -1,
                points = ppoints,
            }
    
        end

        local template = ivp.PlanesToTemplate( newpoints, ps_planes )
        return BuildCompactLedge( template )
    end)
    if x then return y end
    
    if phase == 1 then
        MsgC(Color(255,180,0), "Retry with lower weld threshold...\n")
        return CompactLedgeFromConvexPlanes( planes, scale, phase+1 )
    end

    MsgC(Color(255,100,100), "QUICKHULL FAILED: " .. tostring(y) .. "\n")

    print("Failed on brush: " .. tostring(G_REPORT.brush_idx))

    G_REPORT.failed_brush = G_REPORT.brush_idx
    G_REPORT.printout = true

    error("STOP")

    --[[local c = ColorRand()

    for _, plane in ipairs(ps_planes) do
        local c = ColorRand()
        local n = #plane.points
        for i=0, n do

            local normal = vphys.Dir2HL( plane.normal )
            local v0 = plane.points[(i%n)+1]
            local v1 = plane.points[((i+1)%n)+1]
            debugoverlay.Line(
                vphys.Pos2HL(v0) - normal * 10, 
                vphys.Pos2HL(v1) - normal * 10, 30, c, true )

        end
    end]]

end