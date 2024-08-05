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
    return Plane( Dir2PHY(normal), -HL2PHY(dist) )
end

local _vunpack = Vector().Unpack
local function PlanesToPoint(p1, p2, p3)

    local p1x, p1y, p1z = _vunpack(p1.normal)
    local p2x, p2y, p2z = _vunpack(p2.normal)
    local p3x, p3y, p3z = _vunpack(p3.normal)

    local q1x, q1y, q1z = 
        (p2y * p3z) - (p2z * p3y),
        (p2z * p3x) - (p2x * p3z),
        (p2x * p3y) - (p2y * p3x)

    local q2x, q2y, q2z = 
        (p3y * p1z) - (p3z * p1y),
        (p3z * p1x) - (p3x * p1z),
        (p3x * p1y) - (p3y * p1x)

    local q3x, q3y, q3z = 
        (p1y * p2z) - (p1z * p2y),
        (p1z * p2x) - (p1x * p2z),
        (p1x * p2y) - (p1y * p2x)


    local epsilon = 0.0001
    if (q1x * q1x + q1y * q1y + q1z * q1z) > epsilon and 
       (q2x * q2x + q2y * q2y + q2z * q2z) > epsilon and
       (q3x * q3x + q3y * q3y + q3z * q3z) > epsilon then

        local q = (p1x * q1x + p1y * q1y + p1z * q1z)
        if math.abs(q) <= epsilon then return end

        q = -1 / q
        local d1 = p1.dist
        local d2 = p2.dist
        local d3 = p3.dist
        return Vector(
            (q1x * d1 + q2x * d2 + q3x * d3) * q,
            (q1y * d1 + q2y * d2 + q3y * d3) * q,
            (q1z * d1 + q2z * d2 + q3z * d3) * q
        )

    end

end

-- Plane
local meta = {} meta.__index = meta
local plane_meta = meta
function meta:Dot( v )
    if getmetatable(v) == meta then return v.normal:Dot( self.normal ) end
    return v:Dot(self.normal)
end

function meta:Draw()

    if self.type == 0 then
        render.DrawQuadEasy( self.normal * self.dist, self.normal, 512*10, 512*10, Color(255,80,255,100), 0 )
    else
        render.DrawQuadEasy( self.normal * self.dist, self.normal, 512*10, 512*10, Color(80,80,255,100), 0 )
    end

end

function Plane(normal, dist)
    return setmetatable({normal = normal, dist = dist}, meta)
end

-- Plane convex list
local meta = {} meta.__index = meta
function meta:Add( plane )

    local delete = {}
    for _,v in ipairs(self.planes) do
        local dot = v:Dot( plane )
        if dot > 1-0.0001 then
            if v.dist < plane.dist then return end
            delete[v] = true
        end
    end

    for i=#self.planes, 1, -1 do
        if delete[self.planes[i]] then
            --print("Remove: " .. i)
            table.remove(self.planes, i)
        end
    end

    self.planes[#self.planes+1] = plane

end

function meta:ToPoints( merge )

    local threshold = merge * merge
    local points = {}
    for i=1, #self.planes do
        for j=i+1, #self.planes do
            for k=j+1, #self.planes do
                
                local p0 = self.planes[i]
                local p1 = self.planes[j]
                local p2 = self.planes[k]

                local pos = PlanesToPoint(p0, p1, p2)
                if pos then

                    local skip = false

                    for l=1, #self.planes do
                        local p = self.planes[l]
                        if p.normal:Dot( pos ) + p.dist < -0.0001 then
                            skip = true
                            break
                        end
                    end

                    if not skip then
                        points[#points+1] = pos
                    else
                        --print("Skip point")
                    end
                end

            end
        end
    end

    for i,p in ipairs(points) do
        
        for j=#points, i+1, -1 do
            local p2 = points[j]
            if p2:DistToSqr(p) < threshold then
                table.remove(points, j)
            end
        end

    end
    return points

end

function PlaneConvexList()
    return setmetatable({ planes = {}, }, meta)
end

function ConvertConvexListToPhys( convex, merge )

    local points = convex:ToPoints( merge )
    return points

end

function ConvexFromPlanes( planes, merge, scale ) --normal, dist

    scale = scale or 1

    local convex = PlaneConvexList()
    merge = HL2PHY( merge )

    local cplanes = {}
    for _,p in ipairs(planes) do
        
        local cplane = ConvertPlane( p.normal * -1, -p.dist * scale )
        convex:Add(cplane)

    end

    local physconvex = ConvertConvexListToPhys( convex, merge )
    return physconvex, convex.planes

end

function ConvertConvexToCollide( convex_list )

end

local function addToPoints(v, point_hash, newpoints)
    local h = util.hash_vec(v)
    if point_hash[h] then return end
    point_hash[h] = true
    newpoints[#newpoints+1] = v
end

function CompactLedgeFromConvexPlanes( planes, scale )

    -- Try converting the planes directly
    local points, cplanes = vphys.ConvexFromPlanes( planes, 0.1, scale )

    local x,y = pcall( function()
        local ps_planes = ivp.GeneratePointSoupPlanes( points, cplanes )
        local template = ivp.PlanesToTemplate( points, ps_planes )
        local surface_builder = ivp.SurfaceBuilder_Polygon_Convex( template )
        return surface_builder:GetCompactLedge()
    end )
    if x then return y end
    
    -- Sometimes we get degenerate geometry, so try convex hull as a backup
    -- MsgC(Color(80,100,255), "Trying quickhull\n")

    local qh = quickHull.new(points) qh:build()
    local tris = qh:collectFaces( false )
    local verts = qh.vertices
    local newpoints = {}
    local point_hash = {}

    local ps_planes = {}
    for i=1, #qh.faces do

        local ppoints = {}
        local face = qh.faces[i]
        local indices = face:collectIndices()
        for j=#indices, 1, -1 do
            local p = verts[ indices[j] ].point
            addToPoints( p, point_hash, newpoints )
            ppoints[#ppoints+1] = p
        end
        ps_planes[#ps_planes+1] = ivp.PS_Plane( face.normal * -1, ppoints )

    end

    local x,y = pcall( function()
        local template = ivp.PlanesToTemplate( newpoints, ps_planes )
        local surface_builder = ivp.SurfaceBuilder_Polygon_Convex( template )
        return surface_builder:GetCompactLedge()
    end)
    if x then return y end
    MsgC(Color(255,100,100), "QUICKHULL FAILED: " .. tostring(y) .. "\n")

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

if CLIENT then

    if true then return end

    local box = {
        Plane( Vector(0,0,1), 10 ),
        Plane( Vector(0,0.2,-1):GetNormalized(), 30 ),
        Plane( Vector(1,0,0), 10 ),
        Plane( Vector(-1,0,0), 10 ),
        Plane( Vector(0,1,0), 50 ),
        Plane( Vector(0,-1,0), 50 ),
    }

    local box2 = {
        Plane( Vector(0,0,1), 10 ),
        Plane( Vector(0,0.2,-1):GetNormalized(), 30 ),
        Plane( Vector(1,0,0), 100 ),
        Plane( Vector(-1,0,0), -60 ),
        Plane( Vector(0,1,0), 50 ),
        Plane( Vector(0,-1,0), 50 ),
    }

    local temp_points = {}
    local temp_planes = {}
    local function QuickLedge(shape)
        temp_points = {}
        local points, cplanes = ConvexFromPlanes( shape, 0.01 )
        for _,p in ipairs(points) do temp_points[#temp_points+1] = p end
        local ps_planes = ivp.GeneratePointSoupPlanes( points, cplanes )
        local template = ivp.PlanesToTemplate( points, ps_planes )
        local surface_builder = ivp.SurfaceBuilder_Polygon_Convex( template )
        return surface_builder:GetCompactLedge()
    end

    local s = SysTime()
    quake2.PAK_Load("pak0.pak")
    G_LOADED_MAP = G_LOADED_MAP or quake2.BSP_Load("maps/base1.bsp", true)
    print("Map load took: " .. (SysTime() - s) * 1000 .. "ms")

    local src_map = G_LOADED_MAP

    local function GrabBrushes(model)

        local leafs = {}
        local function visit_node(id)
            if id >= 0 then -- node
                local node = src_map.nodes[ id + 1 ]
                local plane = src_map.planes[ node.plane + 1]
                visit_node( node.back )
                visit_node( node.front )
                return
            end
            leafs[#leafs+1] = src_map.leafs[ -(id+1)+1 ]
        end

        visit_node(model.head)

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

    local function BrushesToLedges(brushes)

        local ledges = {}
        local num_pass_brushes = 0
        for k, b in ipairs(brushes) do

            if k > 73 then continue end
            
            if bit.band(b.contents, 1) == 0 then continue end
            num_pass_brushes = num_pass_brushes + 1

            temp_planes = {}
            local planes = {}
            for i=b.first_brushside, b.first_brushside + b.num_brushsides-1 do
                local side = src_map.brushsides[i+1]
                local plane = src_map.planes[side.plane+1]
                planes[#planes+1] = setmetatable(plane, plane_meta)
                temp_planes[#temp_planes+1] = plane
            end

            local x,y = pcall( function()
                local ledge = QuickLedge(planes)
                ledges[#ledges+1] = ledge
            end)
            if not x then print(y) print("Generated: " .. #ledges .. "/" .. #brushes .. " ledges") end

        end

        print("Generated: " .. #ledges .. "/" .. num_pass_brushes .. " ledges")
        return ledges

    end

    hook.Add("PostDrawOpaqueRenderables", "rendertest", function()
        math.randomseed(0)
        render.SetMaterial(gmod.vcollide_mat)
        render.OverrideDepthEnable(true, true)
        for _,v in ipairs(temp_planes) do
            v:Draw()
        end
        render.OverrideDepthEnable(false, false)

        for _,v in ipairs(temp_points) do
            debugoverlay.Box( Pos2HL(v), Vector(-1,-1,-1), Vector(1,1,1), 0.1, Color(255,255,255))
        end
    end)

    local s = SysTime()
    local brushes = GrabBrushes(src_map.models[1])
    local brush_ledges = BrushesToLedges( brushes )
    print( "Ledge Gen Took: " .. (SysTime() - s) * 1000 .. "ms" )

    --if true then return end

    --local b,e = pcall( function()

        s = SysTime()
        local surf = ivp.SurfaceBuilder_Ledge_Soup()
        for _, ledge in ipairs(brush_ledges) do surf:AddLedge(ledge) end
        local compiled_surface = surf:Compile()
        print( "Surface Gen Took: " .. (SysTime() - s) * 1000 .. "ms" )


        local out = file.Open("temp_compact.dat", "wb", "DATA")
        out:WriteLong( compiled_surface.size + 8 )
        out:Write("VPHY")
        out:WriteShort(0x100)
        out:WriteShort(0)
        out:WriteULong( compiled_surface.size )
        out:WriteFloat(0) out:WriteFloat(0) out:WriteFloat(0)
        out:WriteULong(0)
        compiled_surface:Write(out)
        out:Close()

        local f = file.Open("temp_compact.dat", "rb", "DATA")
        local b,e = pcall(function()
            local vcollide = gmod.LoadVCollide(1, f, 0)

            hook.Add("PostDrawOpaqueRenderables", "rendertest", function()
                math.randomseed(0)
                render.SetMaterial(gmod.vcollide_mat)
                render.OverrideDepthEnable(true, true)
                gmod.DrawVCollide( vcollide )
                render.OverrideDepthEnable(false, false)
            end)

        end)
        f:Close()

        if not b then print(e) end

        --[[print("LOAD COMPACT LEDGE")
        local f = file.Open("temp_compact.dat", "rb", "DATA")
        local loaded_ledge = gmod.LoadCompactLedge(f, 0, true)
        f:Close()

        hook.Add("PostDrawOpaqueRenderables", "rendertest", function()
            math.randomseed(0)
            render.SetMaterial(gmod.vcollide_mat)
            render.OverrideDepthEnable(true, true)
            gmod.DrawCompactLedge(loaded_ledge)
            render.OverrideDepthEnable(false, false)
        end)]]

        hook.Remove("PostDrawOpaqueRenderables", "rendertest")

    --end)
    

    --if not b then print(e) end

    --[[local wpoints = {}
    for _,v in ipairs(points) do
        wpoints[#wpoints+1] = Pos2HL(v)
    end]]

    --local qh = quickHull.new(points)
    --qh:build()
    --local tris = qh:collectFaces( false )

    --PrintTable(tris)

    --for _,v in ipairs(points) do
        --print(v)
    --end

    --gmod.BuildSurfaceConvex( tris, points )

    --[[hook.Add("PostDrawOpaqueRenderables", "vphys_test", function()
    
        render.SetColorMaterial()

        if tris and #tris > 0 then

            local verts = qh.vertices
            local c = Color(80,255,80,255)

            mesh.Begin( MATERIAL_TRIANGLES, #tris )
            `
            local b,e = pcall( function()
                for i=1, #tris do

                    local v0,v1,v2 = verts[ tris[i][1] ].point, verts[ tris[i][2] ].point, verts[ tris[i][3] ].point

                    mesh.Position(v1) mesh.Color(c.r,c.g,c.b,255) mesh.TexCoord( 0, 1, 0 ) mesh.AdvanceVertex()
                    mesh.Position(v0) mesh.Color(c.r,c.g,c.b,255) mesh.TexCoord( 0, 0, 0 ) mesh.AdvanceVertex()
                    mesh.Position(v2) mesh.Color(c.r,c.g,c.b,255) mesh.TexCoord( 0, 1, 1 ) mesh.AdvanceVertex()


                end
            end)

            mesh.End()

            if not b then print(e) end

        end


        for _,p in ipairs(box) do
            p:Draw()
        end

        for _,p in ipairs(points) do
            local c = Pos2HL(p)
            render.DrawLine(c, c+Vector(0,0,5), Color(255,100,100))
        end
    
    end)]]

end