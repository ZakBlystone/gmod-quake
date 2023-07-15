module("quake2", package.seeall)

SURF_LIGHT = 0x1       --value will hold the light strength
SURF_SLICK = 0x2       --effects game physics
SURF_SKY = 0x4         --don't draw, but add to skybox
SURF_WARP = 0x8        --turbulent water warp
SURF_TRANS33 = 0x10
SURF_TRANS66 = 0x20
SURF_FLOWING = 0x40    --scroll towards angle
SURF_NODRAW = 0x80     --don't bother referencing the texture

CONTENTS_SOLID = 0x1
CONTENTS_WINDOW = 0x2
CONTENTS_AUX = 0x4
CONTENTS_LAVA = 0x8    --source doesn't have lava, use slime
CONTENTS_SLIME = 0x10
CONTENTS_WATER = 0x20
CONTENTS_MIST = 0x40   --source calls this BLOCKLOS
LAST_VISIBLE_CONTENTS = 0x40

CONTENTS_AREAPORTAL = 0x8000
CONTENTS_PLAYERCLIP = 0x10000
CONTENTS_MONSTERCLIP = 0x20000

CONTENTS_CURRENT_0 = 0x40000
CONTENTS_CURRENT_90 = 0x80000
CONTENTS_CURRENT_180 = 0x100000
CONTENTS_CURRENT_270 = 0x200000
CONTENTS_CURRENT_UP = 0x400000
CONTENTS_CURRENT_DOWN = 0x800000
CONTENTS_ORIGIN = 0x1000000
CONTENTS_MONSTER = 0x2000000
CONTENTS_DEADMONSTER = 0x4000000
CONTENTS_DETAIL = 0x8000000 -- OK
CONTENTS_TRANSLUCENT = 0x10000000 -- OK
CONTENTS_LADDER = 0x20000000 -- OK

CONTENTS_LIST = {}
for k,v in pairs(quake2) do
	if k:find("CONTENTS_") and k ~= "CONTENTS_LIST" then
		CONTENTS_LIST[v] = k
	end
end

if SERVER then

	local gmod_contents = {}
	for k,v in pairs(_G) do
		if k:find("CONTENTS_") then
			gmod_contents[k] = v
			gmod_contents[v] = k
		end
	end

	for k,v in pairs(quake2) do
		if k:find("CONTENTS_") then
			if gmod_contents[k] then
				if gmod_contents[k] == v then
					MsgC(Color(80,255,80), k .. " == " .. gmod_contents[v] .. "\n")
				else
					MsgC(Color(255,80,80), k .. " != " .. gmod_contents[v] .. "\n")
				end
			end
			if gmod_contents[v] and k ~= gmod_contents[v] then
				MsgC(Color(255,180,80), k .. " == " .. gmod_contents[v] .. "\n")
			end
		end
	end

end

----------------
-- BSP LOADER --
----------------
BSP = {}
BSP.Point3f = VECTOR --Struct({ FLOAT.x, FLOAT.y, FLOAT.z })
BSP.Point3s = Struct({ INT16.x, INT16.y, INT16.z })
BSP.Lump = Struct({ UINT32.offset, UINT32.length })
BSP.Header = Struct({ UINT32.magic, UINT32.version, BSP.Lump.lump[19] })
BSP.Plane = Struct({ BSP.Point3f.normal, FLOAT.dist, UINT32.type })
BSP.VisOffset = Struct({
	UINT32.numclusters,
	UINT32.bitofs[2]["numclusters"],
})

BSP.Node = Struct({
	UINT32.plane,
	INT32.front,
	INT32.back,
	BSP.Point3s.bbox_min,
	BSP.Point3s.bbox_max,
	UINT16.first_face,
	UINT16.num_faces,
})

BSP.Face = Struct({
	UINT16.plane,
	UINT16.plane_side,
	UINT32.first_edge,
	UINT16.num_edges,
	UINT16.tex_info,
	UINT8.light_styles[4],
	UINT32.light_offset,
})

BSP.TexInfo = Struct({
	BSP.Point3f.u_axis,
	FLOAT.u_offset,
	BSP.Point3f.v_axis,
	FLOAT.v_offset,
	UINT32.flags,
	UINT32.value,
	CHAR.name[32],
	UINT32.next,
})

BSP.Leaf = Struct({
	INT32.contents,
	INT16.cluster,
	INT16.area,
	BSP.Point3s.bbox_min,
	BSP.Point3s.bbox_max,
	UINT16.first_leaf_face,
	UINT16.num_leaf_faces,
	UINT16.first_leaf_brush,
	UINT16.num_leaf_brushes,
})

BSP.Model = Struct({
	BSP.Point3f.bbox_min,
	BSP.Point3f.bbox_max,
	BSP.Point3f.origin,
	INT32.head,
	UINT32.first_face,
	UINT32.num_faces,
})

BSP.Brush = Struct({
	UINT32.first_brushside,
	UINT32.num_brushsides,
	UINT32.contents,
})

BSP.BrushSide = Struct({
	UINT16.plane,
	UINT16.texinfo,
})

BSP.AreaPortal = Struct({
	INT32.portalnum,
	INT32.otherarea,
})

BSP.Area = Struct({
	INT32.num_areaportals,
	INT32.first_areaportal,
})

LUMP_ENTITIES = 0 			--DONE
LUMP_PLANES = 1   			--DONE
LUMP_VERTICES = 2 			--DONE
LUMP_VISIBILITY = 3			--DONE
LUMP_NODES = 4				--DONE
LUMP_TEXTURE = 5			--DONE
LUMP_FACES = 6				--DONE
LUMP_LIGHTMAPS = 7			--DONE
LUMP_LEAFS = 8				--DONE
LUMP_LEAFFACES = 9			--DONE
LUMP_LEAFBRUSHES = 10		--DONE
LUMP_EDGES = 11				--DONE
LUMP_FACEEDGES = 12			--DONE
LUMP_MODELS = 13			--DONE
LUMP_BRUSHES = 14			--DONE
LUMP_BRUSHSIDES = 15		--DONE
LUMP_POP = 16				
LUMP_AREAS = 17				--DONE
LUMP_AREAPORTALS = 18		--DONE

local function BSP_GenerateFaceMesh( face, faceedges )

	if face.mesh then return end

	local tex = function(v)

		local ua = face.tex_info.u_axis
		local va = face.tex_info.v_axis
		local uo = face.tex_info.u_offset
		local vo = face.tex_info.v_offset
		local w = face.tex_info.img.width
		local h = face.tex_info.img.height

		mesh.TexCoord( 0, (v:Dot(ua) + uo) / w, (v:Dot(va) + vo) / h )

	end

	local obj = Mesh()
	mesh.Begin( obj, MATERIAL_TRIANGLES, face.num_tris )

	-- add triangles
	local b,e = pcall( function()

		for j=face.first_edge+1, face.first_edge+face.num_edges-1 do
			local e = faceedges[j+1]
			tex(faceedges[face.first_edge+1][1])
			mesh.Color(255,255,255,255)
			mesh.Position( faceedges[face.first_edge+1][1] )
			mesh.AdvanceVertex()
			tex(e[1])
			mesh.Color(255,255,255,255)
			mesh.Position( e[1] )
			mesh.AdvanceVertex()
			tex(e[2])
			mesh.Color(255,255,255,255)
			mesh.Position( e[2] )
			mesh.AdvanceVertex()
		end

	end)
	if not b then print(e) end

	mesh.End()
	face.mesh = obj

	generated_meshes[#generated_meshes+1] = obj

end

function BSP_Load(path, raw)

	local stream, base = PAK_Open(path)
	local bsp = BSP.Header.read(stream)
	local lsize = function(x) return bsp.lump[x+1].length end
	local lseek = function(x, size)
		if type(size) == "table" then size = size.sizeof end
		local l = bsp.lump[x+1]
		stream:Seek(base + l.offset)
		return l.length / (size or 1)
	end
	local structs = function(x, s) return s[ lseek(x, s) ].read( stream ) end

	local _entities = stream:Read( lseek(LUMP_ENTITIES) )
	local _planes = structs(LUMP_PLANES, BSP.Plane)
	local _verts = structs(LUMP_VERTICES, BSP.Point3f)

	local _num_clusters, _bitofs, _vis_read, _visbuff
	if not raw then
		local len, off = lseek(LUMP_VISIBILITY), stream:Tell()
		--local _vis = BSP.VisOffset.read( stream )
		_num_clusters = INT32.read( stream )--_vis.numclusters
		_bitofs = {}
		for i=1, _num_clusters do
			local pvs = INT32.read( stream )
			local phs = INT32.read( stream )
			_bitofs[#_bitofs+1] = {pvs, phs}
		end

		--local _bitofs = _vis.bitofs
		_vis_read = (stream:Tell() - off)
		_visbuff = UINT8[len - _vis_read].read( stream )
		print("VIS CLUSTERS: " .. _num_clusters)
		print("VIS BYTES: " .. (len - _vis_read))
	end

	local _nodes = structs(LUMP_NODES, BSP.Node)
	local _texinfo = structs(LUMP_TEXTURE, BSP.TexInfo)
	local _faces = structs(LUMP_FACES, BSP.Face)
	local _leafs = structs(LUMP_LEAFS, BSP.Leaf)
	local _lightmaps = stream:Read( lseek(LUMP_LIGHTMAPS) )
	local _leaffaces = structs(LUMP_LEAFFACES, UINT16)
	local _leafbrushes = structs(LUMP_LEAFBRUSHES, UINT16)
	local _edges = structs(LUMP_EDGES, UINT16[2])
	local _faceedges = structs(LUMP_FACEEDGES, INT32)
	local _models = structs(LUMP_MODELS, BSP.Model)
	local _brushes = structs(LUMP_BRUSHES, BSP.Brush)
	local _brushsides = structs(LUMP_BRUSHSIDES, BSP.BrushSide)
	local _areaportals = structs(LUMP_AREAPORTALS, BSP.AreaPortal)
	local _areas = structs(LUMP_AREAS, BSP.Area)

	local out = {}
	out.planes = _planes
	out.verts = _verts
	out.nodes = _nodes
	out.texinfo = _texinfo
	out.faces = _faces
	out.models = _models
	out.leafs = _leafs
	out.lightmaps = _lightmaps
	out.leaffaces = _leaffaces
	out.leafbrushes = _leafbrushes
	out.edges = _edges
	out.faceedges = _faceedges
	out.brushes = _brushes
	out.brushsides = _brushsides
	out.areaportals = _areaportals
	out.areas = _areas
	out.num_clusters = _num_clusters
	out.bitofs = _bitofs
	out.vis_data = _visbuff
	out.entities = _entities

	if raw then
		out.visdata = stream:Read( lseek(LUMP_VISIBILITY) )
	end

	stream:Close()

	if raw then return out end

	for k, v in ipairs(_bitofs) do
		v[1] = (v[1] - _vis_read)+1
		v[2] = (v[2] - _vis_read)+1
	end

	for k, v in ipairs(_nodes) do
		v.back = v.back >= 0 and _nodes[ v.back+1 ] or _leafs[ -(v.back+1)+1 ]
		v.front = v.front >= 0 and _nodes[ v.front+1 ] or _leafs[ -(v.front+1)+1 ]
		v.plane = _planes[ v.plane + 1 ]
		v.faces = {}
		for i=v.first_face, v.first_face+v.num_faces-1 do
			v.faces[#v.faces+1] = _faces[i+1]
		end
	end

	for k, v in ipairs(_models) do
		--print(v.head)
		if v.head < 0 then v.head = -v.head end
		v.head = _nodes[v.head+1]
		--assert(v.head ~= nil)
	end

	for k, v in ipairs(_texinfo) do
		v.name = ("textures/" .. v.name .. ".wal"):lower()
		v.img = LoadWAL( v.name )
	end

	for k, v in ipairs(_edges) do
		v[1] = _verts[v[1] + 1]
		v[2] = _verts[v[2] + 1]
	end

	for k, v in ipairs(_faceedges) do
		_faceedges[k] = v > 0 and _edges[v+1] or { _edges[-v+1][2], _edges[-v+1][1] }
	end

	for k, v in ipairs(_faces) do
		v.tex_info = _texinfo[v.tex_info+1]
		v.num_tris = v.num_edges - 1
	end

	for k, v in ipairs(_leafs) do
		v.num_tris = 0
		v.leaf = true
		v.faces = {}
		for i=v.first_leaf_face, v.first_leaf_face+v.num_leaf_faces-1 do
			local lf = _leaffaces[i+1]
			local f = _faces[lf+1]
			v.faces[#v.faces+1] = f
			v.num_tris = v.num_tris + f.num_tris
		end
	end

	for k, v in ipairs(_nodes) do

		v.generate = function()
			for _, f in ipairs(v.faces) do
				BSP_GenerateFaceMesh(f, _faceedges)
			end
		end

	end

	for k, v in ipairs(_leafs) do

		v.generate = function()
			for i=v.first_leaf_face, v.first_leaf_face+v.num_leaf_faces-1 do
				local lf = _leaffaces[i+1]
				local f = _faces[lf+1]
				BSP_GenerateFaceMesh(f, _faceedges)
			end
		end

	end
	return out

end