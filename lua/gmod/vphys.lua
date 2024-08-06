module("vphys", package.seeall)

print("PHYS")

local unit_scale_meters = 0.0254
local unit_scale_meters_inv = 1/unit_scale_meters

Plane = nil

function PHY2HL(x) return x * unit_scale_meters_inv end
function HL2PHY(x) return x * unit_scale_meters end
function Pos2HL(v) return Vector( PHY2HL(v.x), PHY2HL(v.z), -PHY2HL(v.y) ) end
function Pos2PHY(v) return Vector( HL2PHY(v.x), -HL2PHY(v.z), HL2PHY(v.y) ) end
function Dir2HL(v) return Vector( v.x, v.z, -v.y) end
function Dir2PHY(v) return Vector( v.x, -v.z, v.y) end


function ConvertPlane(normal, dist)
    return { normal = Dir2PHY(normal), dist = -HL2PHY(dist) }
end

local draw_polygons = {}

-- For debugging purposes
if false then

    G_LOADED_MAP = quake2.BSP_Load("maps/base1.bsp", true)

    local function GrabLeafs(src_map, model)

        local leafs = {}
        local function visit_node(id)
            if id >= 0 then -- node
                local node = src_map.nodes[ id + 1 ]
                local plane = src_map.planes[ node.plane + 1]
                visit_node( node.back )
                visit_node( node.front )
                return
            end
            leafs[#leafs+1] = src_map.leafs[ -id ]
        end

        visit_node(model.head)
        return leafs

    end

    local function GrabBrushes(src_map, model)

        local leafs = GrabLeafs(src_map, src_map.models[model])
        local brushes = {}
        for _, leaf in ipairs(leafs) do
            for i=leaf.first_leaf_brush, leaf.first_leaf_brush + leaf.num_leaf_brushes-1 do
                local idx = src_map.leafbrushes[i+1]
                local brush = src_map.brushes[idx+1]
                if table.HasValue(brushes, brush) then continue end
                brushes[#brushes+1] = brush
            end
        end
        return brushes

    end

    local function GrabPlanes(src_map, brush)

        local surface_plane = nil
        local best_surface_plane = -1
        local planes = {}
        for i=brush.first_brushside, brush.first_brushside + brush.num_brushsides-1 do
            local side = src_map.brushsides[i+1]
            planes[#planes+1] = src_map.planes[side.plane+1]
        end
        return planes

    end

    local function DrawPoly( poly, i )

        if #poly < 3 then return end

        local col = HSVToColor((i or 0)*30, 1, 1)
        local r,g,b = col.r, col.g, col.b
        render.SetColorMaterial()
        mesh.Begin(MATERIAL_POLYGON, #poly)

        local b,e = pcall(function()

            for i=1, #poly do
                mesh.Position(poly[i])
                mesh.Color(r,g,b,255)
                mesh.AdvanceVertex()
            end

        end)

        if not b then print(e) end

        mesh.End()

    end

    local brushes = GrabBrushes(G_LOADED_MAP, 1)

    local function BrushToGeom(src_map, idx, brush)

        if bit.band(brush.contents, CONTENTS_SOLID) == 0 then return end

        --if idx ~= 1007 then return end

        local expand = 0
        local planes = GrabPlanes(src_map, brush)
        local polygons, new_planes = polylib.from_polytope(planes, 1)

        for i=#polygons, 1, -1 do
            polylib.fixup_dups(polygons[i], 0.1)
            if #polygons[i] < 3 then print("***Degen polygon " .. #polygons[i] .. " verts, removing...") table.remove(polygons, i) end
        end

        local welded, points = polylib.weld_polygons(polygons, 1)

        if #planes ~= #new_planes then
            print("Polygons reduced[" .. idx .. "]: " .. #polygons .. " [" .. #planes .. " planes -> " .. #new_planes .. "]")
        end
        local col = Color(0,255,255)
        MsgC(col, "Brush Polygons [" .. idx .. "][p: " .. #points .. "][w: " .. welded .. "]: ")
        for i=1, #polygons do MsgC(col, #polygons[i]) end MsgC("\n")
        for _,v in ipairs(polygons) do
            draw_polygons[#draw_polygons+1] = v

            if #v == 2 then
                debugoverlay.Line(v[1], v[2], 30, Color(255,0,0))
            end
        end

        local model = polylib.to_model(polygons)

    end

    --[[for k,v in ipairs(brushes) do
        BrushToGeom(G_LOADED_MAP, k, v)
    end]]

    hook.Add("PostDrawOpaqueRenderables", "polytopes", function()

        render.OverrideDepthEnable(true, true)

        for i,v in ipairs(draw_polygons) do
            polylib.draw(v, i)
        end

        render.OverrideDepthEnable(false, false)

    end)

end


-----------------------------------------------------------------------------

local function addToPoints(v, point_hash, newpoints)
    local h = util.hash_vec(v)
    if point_hash[h] then return end
    point_hash[h] = true
    newpoints[#newpoints+1] = v
end

local plane_colinear_threshold = math.cos( math.rad(0.2) )

function ConvexFromPlanes( planes, scale, phase )

    local polygons, new_planes = polylib.from_polytope(planes, 1)
    for i=#polygons, 1, -1 do
        polylib.fixup_dups(polygons[i], 0.1)
        polylib.fixup_colinear(polygons[i], plane_colinear_threshold)
        if #polygons[i] < 3 then 
            --print("***Degen polygon " .. #polygons[i] .. " verts, removing...") 
            table.remove(polygons, i)
            table.remove(new_planes, i)
        end
    end

    assert(#polygons == #new_planes)
    local weld_threshold = 1
    if phase == 2 then weld_threshold = 0.1 end

    local welded, points = polylib.weld_polygons(polygons, weld_threshold)

    --draw_polygons = polylib.copy_all(polygons)

    for i=1, #points do
        points[i]:Set( Pos2PHY(points[i] * scale) )
    end

    local cplanes = {}
    for i=1, #new_planes do

        local p = new_planes[i]
        local plane = ConvertPlane( p.normal * -1, -p.dist * scale )
        cplanes[#cplanes+1] = ivp.PS_Plane( plane.normal, polygons[i] )

    end

    --print(#points, #cplanes)

    return points, cplanes

end

function CompactLedgeFromConvexPlanes( planes, scale, phase )

    phase = phase or 1

    -- Try converting the planes directly
    local points, cplanes = ConvexFromPlanes( planes, scale, phase )

    local x,y = pcall( function()
        local ps_planes = cplanes
        local template = ivp.PlanesToTemplate( points, ps_planes )
        local surface_builder = ivp.SurfaceBuilder_Polygon_Convex( template )
        return surface_builder:GetCompactLedge()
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
            ps_planes[#ps_planes+1] = ivp.PS_Plane( face.normal * -1, ppoints )
    
        end

        local template = ivp.PlanesToTemplate( newpoints, ps_planes )
        local surface_builder = ivp.SurfaceBuilder_Polygon_Convex( template )
        return surface_builder:GetCompactLedge()
    end)
    if x then return y end
    
    if phase == 1 then
        MsgC(Color(255,180,0), "Retry with lower weld threshold...\n")
        return CompactLedgeFromConvexPlanes( planes, scale, phase+1 )
    end

    MsgC(Color(255,100,100), "QUICKHULL FAILED: " .. tostring(y) .. "\n")
    error("STOP")

    local c = ColorRand()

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
    end

end