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

local function PlanesToPoint(p1, p2, p3)

    local epsilon = 0.0001
    local n23 = p2.normal:Cross(p3.normal)
    local n31 = p3.normal:Cross(p1.normal)
    local n12 = p1.normal:Cross(p2.normal)

    if n23:LengthSqr() > epsilon and 
       n31:LengthSqr() > epsilon and
       n12:LengthSqr() > epsilon then

        local q = p1.normal:Dot(n23)
        if math.abs(q) > epsilon then

            q = -1 / q
            n23:Mul( p1.dist )
            n31:Mul( p2.dist )
            n12:Mul( p3.dist )

            return (n23 + n31 + n12 ) * q

        end
    end

end

-- Plane
local meta = {} meta.__index = meta
function meta:Dot( v )
    if getmetatable(v) == meta then return v.normal:Dot( self.normal ) end
    return v:Dot(self.normal)
end

function meta:Draw()

    render.DrawQuadEasy( self.normal * self.dist, self.normal, 128, 128, Color(80,80,255,100), 0 )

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
            print("Remote: " .. i)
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

local function PlaneConvexList()
    return setmetatable({ planes = {}, }, meta)
end

function ConvertConvexListToPhys( convex, merge )

    local points = convex:ToPoints( merge )
    return points

end

function ConvexFromPlanes( planes, merge ) --normal, dist

    local convex = PlaneConvexList()
    merge = HL2PHY( merge )

    local cplanes = {}
    for _,p in ipairs(planes) do
        
        local cplane = ConvertPlane( p.normal * -1, -p.dist )
        convex:Add(cplane)

    end

    local physconvex = ConvertConvexListToPhys( convex, merge )
    return physconvex, convex.planes

end

function ConvertConvexToCollide( convex_list )

end

if CLIENT then

    --if true then return end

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

    local function QuickLedge(shape)
        local points, cplanes = ConvexFromPlanes( shape, 0.01 )
        local ps_planes = ivp.GeneratePointSoupPlanes( points, cplanes )
        local template = ivp.PlanesToTemplate( points, ps_planes )
        local surface_builder = ivp.SurfaceBuilder_Polygon_Convex( template )
        return surface_builder:GetCompactLedge()
    end

    --local b,e = pcall( function()

        local s = SysTime()
        local ledge1 = QuickLedge(box)
        local ledge2 = QuickLedge(box2)
        print( "Ledge Gen Took: " .. (SysTime() - s) * 1000 .. "ms" )

        s = SysTime()
        local surf = ivp.SurfaceBuilder_Ledge_Soup()
        surf:AddLedge(ledge1)
        surf:AddLedge(ledge2)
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

        --hook.Remove("PostDrawOpaqueRenderables", "rendertest")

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