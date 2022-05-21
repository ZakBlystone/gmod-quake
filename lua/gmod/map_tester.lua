module("gmod", package.seeall)

if SERVER then return end

local SURFDRAW_NODE = 0x00000002
local SURFDRAW_PLANEBACK = 0x00000040

local color_mat = CreateMaterial( "color_mat", "UnLitGeneric", {
	["$basetexture"] = "color/white",
	["$model"] = 1,
	["$translucent"] = 1,
	["$ignorez"] = 1,
	["$vertexcolor"] = 1,
	["$vertexalpha"] = 1,
})

local color_mat_nocull = CreateMaterial( "color_mat_nocull", "UnLitGeneric", {
	["$basetexture"] = "color/white",
	["$model"] = 1,
	["$translucent"] = 1,
	["$ignorez"] = 1,
	["$vertexcolor"] = 1,
	["$vertexalpha"] = 1,
	["$nocull"] = 1,
})

local function TestBSPSurfaces( mapfile, path )

	local white_mat = color_mat_nocull

	local f, header = nil, nil
	local function loadLump( lumpid )
		return BSP.Readers[lumpid]( f, header )
	end

	f = file.Open( mapfile, "rb", path or "GAME" )
	header = BSP.Header_t.read(f)

	local planes = loadLump( LUMP_PLANES )
	local vertexes = loadLump( LUMP_VERTEXES )
	local edges = loadLump( LUMP_EDGES )
	local surfedges = loadLump( LUMP_SURFEDGES )
	local faces = loadLump( LUMP_FACES )
	local leafs = loadLump( LUMP_LEAFS )
	local leaffaces = loadLump( LUMP_LEAFFACES )
	local nodes = loadLump( LUMP_NODES )
	local models = loadLump( LUMP_MODELS )
    local physmodels = loadLump( LUMP_PHYSCOLLIDE )
	local drawn = {}
	local facenum = 0

	local function edge(i)

		local l = surfedges[i]
		if l > 0 then
			return vertexes[1+edges[l+1][1]], vertexes[1+edges[l+1][2]]
		else
			return vertexes[1+edges[-l+1][2]], vertexes[1+edges[-l+1][1]]
		end

	end

	for _,face in ipairs(faces) do
		face.flags = 0
		if face.onNode ~= 0 then face.flags = bit.bor(face.flags, SURFDRAW_NODE) end
		if face.side ~= 0 then face.flags = bit.bor(face.flags, SURFDRAW_PLANEBACK) end
		face.center = Vector()
		for i=face.firstedge+1, face.firstedge + face.numedges do
			local v0,v1 = edge(i)
			face.center = face.center + v0
		end

        assert(face.numedges > 1)
		local v0,v1 = edge(face.firstedge+1)
        local _,v2 = edge(face.firstedge+2)

        local a = (v1 - v0):GetNormalized()
        local b = (v2 - v1):GetNormalized()
        local axb = b:Cross(a):GetNormalized()
        face.winding_normal = axb
		face.center = face.center / face.numedges
	end

	local function VisitFace(f)
		if drawn[f] then return false end
		drawn[f] = true
		return true
	end

	local function DrawFace(f, pos, leaf)

		if not f then return end

		--if surfback ~= 0 then return end

		local c = ColorRand() --Color(facenum*4, 50, 50)
		--facenum = facenum + 1

		mesh.Begin( MATERIAL_TRIANGLES, f.numedges - 2 )
		for i=f.firstedge+2, f.firstedge + f.numedges do

			local v0, v1 = edge(f.firstedge+1)
			local v2, v3 = edge(i)

			mesh.Position(v0) mesh.Color(c.r,c.g,c.b,255) mesh.TexCoord( 0, 0, 0 ) mesh.AdvanceVertex()
			mesh.Position(v2) mesh.Color(c.r,c.g,c.b,255) mesh.TexCoord( 0, 1, 0 ) mesh.AdvanceVertex()
			mesh.Position(v3) mesh.Color(c.r,c.g,c.b,255) mesh.TexCoord( 0, 1, 1 ) mesh.AdvanceVertex()


		end
		mesh.End()

		--render.DrawLine(f.center, f.center + planes[f.planenum+1].normal * 20, Color(255,100,100))
        --render.DrawLine(f.center, f.center + f.winding_normal * 20, Color(100,255,100))

	end

	local function DrawLeaf(leaf, pos)

		if leaf == nil then print("NULL LEAF") return end
		if leaf.contents == 0x1 then return end
		for i=leaf.firstleafface+1, leaf.firstleafface + leaf.numleaffaces do

			local face = faces[ leaffaces[i]+1 ]
			--assert( bit.band(face.flags, SURFDRAW_NODE) ~= 0 )

			if not VisitFace(face) then continue end

			local plane = planes[face.planenum+1]
			if plane.normal:Dot(pos) - plane.dist < -0.01 then continue end

			DrawFace(face, pos, true)

		end

	end

	local function child(i)
		return i > 0 and nodes[i+1] or leafs[-i]
	end
	local function DrawNode(n, pos)

		if n == nil then return end
		if n.contents then DrawLeaf( n, pos ) return end

		local front = n.children[1]
		local back = n.children[2]

		local dot = 0
		local p = planes[n.planenum+1]
		if p.type <= 2 then
			dot = pos[p.type+1] - p.dist
		else
			dot = p.normal:Dot(pos) - p.dist
		end

		local side = dot >= 0 and 2 or 1

		DrawNode( child(n.children[side]), pos )

		for i=n.firstface+1, n.firstface + n.numfaces do
			local face = faces[i]
			if not VisitFace(face) then continue end

			assert( bit.band(face.flags, SURFDRAW_NODE) ~= 0 )

			local surfback = (bit.band(face.flags, SURFDRAW_PLANEBACK) ~= 0 and 1 or 0)
			if bit.bxor(face.side, surfback) ~= 0 then continue end

			DrawFace(faces[i], pos)
		end


		DrawNode( child(n.children[3-side]), pos )

	end

	local function DrawModel(m, pos)

		local head = nodes[m.headnode+1]
		DrawNode(head, pos)

	end

	local function RenderTest()

		drawn = {}
		facenum = 0
		local pos = EyePos()

		math.randomseed(0)

		render.SetMaterial( white_mat )
		DrawModel( models[1], pos )

        --local phys = physmodels[1]
        --gmod.DrawVCollide( phys )

	end
	hook.Add("PostDrawOpaqueRenderables", "mapcompiler_rendertest", RenderTest)


	f:Close()
	print("LOADING FOR TEST")

end

concommand.Add("maptest_bsp", function(p,c,a)

    TestBSPSurfaces("maps/" .. tostring(a[1]) .. ".bsp", "GAME")

end)

concommand.Add("maptest_gen", function(p,c,a)

    TestBSPSurfaces("map_generation.dat", "DATA")

end)

concommand.Add("maptest_stop", function(p,c,a)

    hook.Remove("PostDrawOpaqueRenderables", "mapcompiler_rendertest")

end)

--TestBSPSurfaces("map_generation.dat", "DATA")