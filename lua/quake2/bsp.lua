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

	--[[local gmod_contents = {}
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
	end]]

end

-- FAST READER
local str_byte, ldexp = string.byte, math.ldexp
local str_sub = string.sub
local str_find = string.find
local lshift, rshift, band, bor, bnot = bit.lshift, bit.rshift, bit.band, bit.bor, bit.bnot
local m_ptr, m_size, m_data, m_stack

local function skip_data( n ) m_ptr = m_ptr + n end
local function seek_data( pos ) m_ptr = pos + 1 end
local function tell_data() return m_ptr - 1 end
local function array_of( f, count )
	local t = {} for i=1, count do t[#t+1] = f() end 
	return t
end

local function float32()
	local a,b,c,d = str_byte(m_data, m_ptr, m_ptr + 4) m_ptr = m_ptr + 4
	local fr = bor( lshift( band(c, 0x7F), 16), lshift(b, 8), a )
	local exp = bor( band( d, 0x7F ) * 2, rshift( c, 7 ) )
	if exp == 0 then return 0 end
	return ldexp( ( ldexp(fr, -23) + 1 ) * (d > 127 and -1 or 1), exp - 127 )
end

local function uint32()
    local a,b,c,d = str_byte(m_data, m_ptr, m_ptr + 4) m_ptr = m_ptr + 4
    local n = bor( lshift(d,24), lshift(c,16), lshift(b, 8), a )
    if n < 0 then n = (0x1p32) - 1 - bnot(n) end
    return n
end

local function uint16()
    local a,b = str_byte(m_data, m_ptr, m_ptr + 2) m_ptr = m_ptr + 2
    return bor( lshift(b, 8), a )
end

local function uint8()
    local a = str_byte(m_data, m_ptr, m_ptr) m_ptr = m_ptr + 1
    return a
end

local function int32()
    local a,b,c,d = str_byte(m_data, m_ptr, m_ptr + 4) m_ptr = m_ptr + 4
    local n = bor( lshift(d,24), lshift(c,16), lshift(b, 8), a )
    return n
end

local function int16()
    local a,b = str_byte(m_data, m_ptr, m_ptr + 2) m_ptr = m_ptr + 2
    local n = bor( lshift(b, 8), a )
    if band( b, 0x80 ) ~= 0 then n = -(0x1p16) + n end
    return n
end

local function charstr(n)
    local a = str_sub(m_data, m_ptr, m_ptr + n - 1)
    m_ptr = m_ptr + n
    return a
end

local function vcharstr(n)
    local str = charstr(n)
    local k = str_find(str, "\0", 0, true)
    if k then str = str_sub(str, 1, k-1) end
    return str
end

local function point3f()
	return Vector(float32(), float32(), float32())
end

local function point3s()
	return Vector(int16(), int16(), int16())
end

local function lump()
	return { offset = uint32(), length = uint32() }
end

local function header()
	return {
		magic = uint32(),
		version = uint32(),
		lumps = array_of(lump, 19)
	}
end

local function plane()
	return {
		normal = point3f(),
		dist = float32(),
		type = uint32(),
	}
end

local function node()
	return {
		plane = uint32(),
		front = int32(),
		back = int32(),
		bbox_min = point3s(),
		bbox_max = point3s(),
		first_face = uint16(),
		num_faces = uint16(),
	}
end

local function texinfo()
	return {
		u_axis = point3f(),
		u_offset = float32(),
		v_axis = point3f(),
		v_offset = float32(),
		flags = uint32(),
		value = uint32(),
		name = vcharstr(32),
		next = uint32(),
	}
end

local function face()
	return {
		plane = uint16(),
		plane_side = uint16(),
		first_edge = uint32(),
		num_edges = uint16(),
		tex_info = uint16(),
		light_styles = array_of(uint8, 4),
		light_offset = uint32(),
	}
end

local function leaf()
	return {
		contents = int32(),
		cluster = int16(),
		area = int16(),
		bbox_min = point3s(),
		bbox_max = point3s(),
		first_leaf_face = uint16(),
		num_leaf_faces = uint16(),
		first_leaf_brush = uint16(),
		num_leaf_brushes = uint16(),
	}
end

local function model()
	return {
		bbox_min = point3f(),
		bbox_max = point3f(),
		origin = point3f(),
		head = int32(),
		first_face = uint32(),
		num_faces = uint32(),
	}
end

local function brush()
	return {
		first_brushside = uint32(),
		num_brushsides = uint32(),
		contents = uint32(),
	}
end

local function brushside()
	return {
		plane = uint16(),
		texinfo = uint16(),
	}
end

local function areaportal()
	return {
		portalnum = int32(),
		otherarea = int32(),
	}
end

local function area()
	return {
		num_areaportals = int32(),
		first_areaportal = int32(),
	}
end

local function edge()
	return array_of(uint16, 2)
end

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

function BSP_Load(path)

	local stream, base, size = FS_Open(path)
	assert(stream ~= nil, "BSP does not exist: " .. path)

	m_ptr, m_stack = 1, {}
	m_size = size
	m_data = stream:Read(size)
	stream:Close()

	local bsp = header()
	local lsize = function(x) return bsp.lumps[x+1].length end
	local lseek = function(x, size)
		if type(size) == "table" then size = size.sizeof end
		local l = bsp.lumps[x+1]
		m_ptr = l.offset + 1
		local num = l.length / (size or 1)
		assert(num == math.floor(num), "Bad lump size " .. num .. " on lump " .. x)
		return num
	end

	return {
		name = string.GetFileFromFilename(path):gsub("%..*", ""),
		entities = charstr(lseek(LUMP_ENTITIES)),
		planes = array_of(plane, lseek(LUMP_PLANES, 20)),
		verts = array_of(point3f, lseek(LUMP_VERTICES, 12)),
		texinfo = array_of(texinfo, lseek(LUMP_TEXTURE, 76)),
		brushes = array_of(brush, lseek(LUMP_BRUSHES, 12)),
		brushsides = array_of(brushside, lseek(LUMP_BRUSHSIDES, 4)),
		models = array_of(model, lseek(LUMP_MODELS, 48)),
		nodes = array_of(node, lseek(LUMP_NODES, 28)),
		leafs = array_of(leaf, lseek(LUMP_LEAFS, 28)),
		leaffaces = array_of(uint16, lseek(LUMP_LEAFFACES, 2)),
		leafbrushes = array_of(uint16, lseek(LUMP_LEAFBRUSHES, 2)),
		lightmaps = charstr(lseek(LUMP_LIGHTMAPS)),
		edges = array_of(edge, lseek(LUMP_EDGES, 4)),
		faces = array_of(face, lseek(LUMP_FACES, 20)),
		faceedges = array_of(int32, lseek(LUMP_FACEEDGES, 4)),
		areaportals = array_of(areaportal, lseek(LUMP_AREAPORTALS, 8)),
		areas = array_of(area, lseek(LUMP_AREAS, 8)),
		visdata = charstr(lseek(LUMP_VISIBILITY)),
	}

end

--TBD, Not used
function BSP_LinkData(bspdata)

	-- Old code that doesn't work, but keeping around for reference for now
	--[[
	local _num_clusters, _bitofs, _vis_read, _visbuff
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

	for k, v in ipairs(_bitofs) do
		v[1] = (v[1] - _vis_read)+1
		v[2] = (v[2] - _vis_read)+1
	end

	for k, v in ipairs(_nodes) do
		v.back = v.back >= 0 and _nodes[ v.back+1 ] or _leafs[ -v.back ]
		v.front = v.front >= 0 and _nodes[ v.front+1 ] or _leafs[ -v.front ]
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
	]]

end

function BSP_ParseEntities(bspdata, scale)

	scale = scale or 1

	local entity_text = bspdata.entities
	local worldspawn_entity = nil
    local current = nil
    local lines = string.Explode("\n", entity_text)
    local entities = {}
    for _,v in ipairs(lines) do

        if v[1] == "{" then current = {}
        elseif v[1] == "}" then 
            entities[#entities+1] = current 
            if current.classname == "worldspawn" then
                worldspawn_entity = current
            end
            current = nil
        else
            local k,v = v:match([[%"([^%"]+)%"%s+%"([^%"]+)%"]])
            if k and v then
                if k == "angles" then
                    current["angles"] = Angle(v)
                elseif k == "angle" then
                    current["angle"] = Angle(0, tonumber(v), 0)
                elseif k == "origin" then
                    current[k] = Vector(v)
                    current[k]:Mul(scale)
                else
                    current[k] = v
                end
            end
        end

    end

	return entities, worldspawn_entity

end