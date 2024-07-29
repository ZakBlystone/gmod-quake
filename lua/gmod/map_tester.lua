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

local wall_mat = CreateMaterial( "wall_mat7", "UnLitGeneric", {
	["$basetexture"] = "wswall1_2",
	["$model"] = 1,
	["$translucent"] = 1,
	["$ignorez"] = 1,
	["$vertexcolor"] = 1,
	["$vertexalpha"] = 1,
})

local contents_list =  {
	{CONTENTS_SOLID, "CONTENTS_SOLID"},
	{CONTENTS_WINDOW, "CONTENTS_WINDOW"},
	{CONTENTS_AUX, "CONTENTS_AUX"},
	{CONTENTS_GRATE, "CONTENTS_GRATE"},
	{CONTENTS_SLIME, "CONTENTS_SLIME"},
	{CONTENTS_WATER, "CONTENTS_WATER"},
	{CONTENTS_BLOCKLOS, "CONTENTS_BLOCKLOS"},
	{CONTENTS_OPAQUE, "CONTENTS_OPAQUE"},
	{CONTENTS_TESTFOGVOLUME, "CONTENTS_TESTFOGVOLUME"},
	{CONTENTS_TEAM4, "CONTENTS_TEAM4"},
	{CONTENTS_TEAM3, "CONTENTS_TEAM3"},
	{CONTENTS_TEAM1, "CONTENTS_TEAM1"},
	{CONTENTS_TEAM2, "CONTENTS_TEAM2"},
	{CONTENTS_IGNORE_NODRAW_OPAQUE, "CONTENTS_IGNORE_NODRAW_OPAQUE"},
	{CONTENTS_MOVEABLE, "CONTENTS_MOVEABLE"},
	{CONTENTS_AREAPORTAL, "CONTENTS_AREAPORTAL"},
	{CONTENTS_PLAYERCLIP, "CONTENTS_PLAYERCLIP"},
	{CONTENTS_MONSTERCLIP, "CONTENTS_MONSTERCLIP"},
	{CONTENTS_CURRENT_0, "CONTENTS_CURRENT_0"},
	{CONTENTS_CURRENT_180, "CONTENTS_CURRENT_180"},
	{CONTENTS_CURRENT_270, "CONTENTS_CURRENT_270"},
	{CONTENTS_CURRENT_90, "CONTENTS_CURRENT_90"},
	{CONTENTS_CURRENT_DOWN, "CONTENTS_CURRENT_DOWN"},
	{CONTENTS_CURRENT_UP, "CONTENTS_CURRENT_UP"},
	{CONTENTS_DEBRIS, "CONTENTS_DEBRIS"},
	{CONTENTS_DETAIL, "CONTENTS_DETAIL"},
	{CONTENTS_HITBOX, "CONTENTS_HITBOX"},
	{CONTENTS_LADDER, "CONTENTS_LADDER"},
	{CONTENTS_MONSTER, "CONTENTS_MONSTER"},
	{CONTENTS_ORIGIN, "CONTENTS_ORIGIN"},
	{CONTENTS_TRANSLUCENT, "CONTENTS_TRANSLUCENT"},
}

local surfflag_list = {
	{"SURF_LIGHT", 0x0001},
	{"SURF_SKY2D", 0x0002},
	{"SURF_SKY", 0x0004},
	{"SURF_WARP", 0x0008},
	{"SURF_TRANS", 0x0010},
	{"SURF_NOPORTAL", 0x0020},
	{"SURF_TRIGGER", 0x0040},
	{"SURF_NODRAW", 0x0080},
	{"SURF_HINT", 0x0100},
	{"SURF_SKIP", 0x0200},
	{"SURF_NOLIGHT", 0x0400},
	{"SURF_BUMPLIGHT", 0x0800},
	{"SURF_NOSHADOWS", 0x1000},
	{"SURF_NODECALS", 0x2000},
	{"SURF_NOCHOP", 0x4000},
	{"SURF_HITBOX", 0x8000},
}

local function PrintContents(contents)

	for _,v in ipairs(contents_list) do
		if bit.band(contents, v[1]) ~= 0 then
			print(" -" .. v[2])
		end
	end

end

local function PrintSurfflags(flags)

	for _,v in ipairs(surfflag_list) do
		if bit.band(flags, v[2]) ~= 0 then
			print(" -" .. v[1])
		end
	end

end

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
	local brushes = loadLump(LUMP_BRUSHES)
	local leafbrushes = loadLump(LUMP_LEAFBRUSHES)
	local texinfos = loadLump(LUMP_TEXINFO)
	local texdatas = loadLump(LUMP_TEXDATA)
	local texnames = loadLump(LUMP_TEXDATA_STRING_DATA)
	local areas = loadLump(LUMP_AREAS)
	local areaportals = loadLump(LUMP_AREAPORTALS)
	local drawn = {}
	local facenum = 0

	PrintTable(areas)
	PrintTable(areaportals)


	local function GrabBrushes(model)

		local leafs_visited = {}
		local function visit_node(id)
			if id >= 0 then -- node
				local node = nodes[ id + 1 ]
				local plane = planes[ node.planenum + 1]
				visit_node( node.children[1] )
				visit_node( node.children[2] )
				return
			end
			leafs_visited[#leafs_visited+1] = leafs[ -(id+1)+1 ]
		end
	
		visit_node(model.headnode)
	
		local out_brushes = {}
		local out_faces = {}
		for _, leaf in ipairs(leafs_visited) do
			if leaf.numleafbrushes > 0 then
				PrintTable(leaf)
			end
			for i=leaf.firstleafbrush, leaf.firstleafbrush + leaf.numleafbrushes-1 do
				local idx = leafbrushes[i+1]
				local brush = brushes[idx+1]
				if table.HasValue(out_brushes, brush) then continue end
				out_brushes[#out_brushes+1] = brush
			end
			for i=leaf.firstleafface, leaf.firstleafface + leaf.numleaffaces-1 do
				local idx = leaffaces[i+1]
				local face = faces[idx+1]
				if table.HasValue(out_faces, face) then continue end
				out_faces[#out_faces+1] = face
			end
		end
		return out_brushes, out_faces
	
	end

	--[[print("***MODEL BRUSHES***")
	local model_brushes, model_faces = GrabBrushes(models[23] or models[2])
	PrintTable(model_brushes)
	local tex_info_ids = {}

	for k,v in ipairs(model_faces) do
		if not table.HasValue(tex_info_ids, v.texinfo) then 
			tex_info_ids[#tex_info_ids+1] = v.texinfo
		end
	end

	for k,v in ipairs(model_brushes) do
		print("BRUSH " .. k .. " : ")
		PrintContents(v.contents)
	end

	for k,v in ipairs(tex_info_ids) do
		local inf = texinfos[v+1]
		local data = texdatas[inf.texdata+1]
		data.name = texnames[data.nameStringTableID+1]
		PrintTable({info = inf, data = data})
		PrintSurfflags(inf.flags)
	end]]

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

	local mat_tex = wall_mat:GetTexture("$basetexture")
	local mat_width = mat_tex:GetMappingWidth()
	local mat_height = mat_tex:GetMappingHeight()
	local stretch = 1 --256/240

	local function UVMap(texinfo, v)
		local texdata = texdatas[texinfo.texdata+1]
		local texvec = texinfo.textureVecs
		local u0 = texvec.uaxis:Dot(v) * stretch + texvec.uoffs * stretch
		local v0 = texvec.vaxis:Dot(v) * stretch + texvec.voffs * stretch
		u0 = u0 / mat_width
		v0 = v0 / mat_height
		return u0, v0
	end

	local function DrawFace(f, pos, leaf)

		if not f then return end

		--if surfback ~= 0 then return end

		local c = ColorRand() --Color(facenum*4, 50, 50)
		--facenum = facenum + 1

		if bit.band(f.flags, SURFDRAW_PLANEBACK) ~= 0 then
			c.r = 255
			c.g = 0
			c.b = 0
		end

		local texinfo = texinfos[f.texinfo+1]

		mesh.Begin( MATERIAL_TRIANGLES, f.numedges - 2 )

		local b,e = pcall(function()

		for i=f.firstedge+2, f.firstedge + f.numedges do

			local v0, v1 = edge(f.firstedge+1)
			local v2, v3 = edge(i)

			local tu0, tv0 = UVMap(texinfo, v0)
			local tu2, tv2 = UVMap(texinfo, v2)
			local tu3, tv3 = UVMap(texinfo, v3)

			mesh.Position(v0) mesh.Color(c.r,c.g,c.b,255) mesh.TexCoord( 0, tu0, tv0 ) mesh.AdvanceVertex()
			mesh.Position(v2) mesh.Color(c.r,c.g,c.b,255) mesh.TexCoord( 0, tu2, tv2 ) mesh.AdvanceVertex()
			mesh.Position(v3) mesh.Color(c.r,c.g,c.b,255) mesh.TexCoord( 0, tu3, tv3 ) mesh.AdvanceVertex()


		end

		end)

		mesh.End()

		if not b then print(e) end

		--render.DrawLine(f.center, f.center + planes[f.planenum+1].normal * 20, Color(255,100,100))
        render.DrawLine(f.center, f.center + f.winding_normal * 20, Color(100,255,100))
		render.SetMaterial(wall_mat)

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

		--render.SetMaterial( white_mat )
		render.SetMaterial(wall_mat)
		--DrawModel( models[23] or models[2], pos )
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

	if a[1] then
		TestBSPSurfaces("map_generation_" .. a[1] .. ".dat", "DATA")
	else
    	TestBSPSurfaces("map_generation.dat", "DATA")
	end

end)

concommand.Add("maptest_stop", function(p,c,a)

    hook.Remove("PostDrawOpaqueRenderables", "mapcompiler_rendertest")

end)

--TestBSPSurfaces("map_generation.dat", "DATA")