module("quake2", package.seeall)

image_cache = image_cache or {}
image_atlas = image_atlas or {}
atlas_draw_materials = atlas_draw_materials or {}
atlas_unlit_materials = atlas_unlit_materials or {}

local band = bit.band
local bor = bit.bor
local lshift = bit.lshift
local rshift = bit.rshift

function PCX_LoadAtlas( key, filename )

	image_atlas[key] = util.JSONToTable( file.Read("gamemodes/quake2/" .. filename, "THIRDPARTY") )
	print("Loaded atlas for : " .. key)

	atlas_draw_materials[key] = CreateMaterial(
		"atlas_color_alpha_" .. key,
		"UnlitGeneric", {
			["$basetexture"] = "quake2/" .. key,
			["$vertexcolor"] = "1",
			["$vertexalpha"] = "1",
			["$alphatest"] = "1",
			["$alphatestreference"] = "0.5",
		})

	atlas_unlit_materials[key] = CreateMaterial(
		"atlas_unlit_" .. key, 
		"UnlitGeneric", {
			["$basetexture"] = "quake2/" .. key,
			["$translucent"] = "1",
		})

	local atlas = image_atlas[key]
	local w,h = atlas.width, atlas.height
	for _,v in pairs(atlas.tiles) do
		v.u0 = v.x / w
		v.v0 = v.y / h
		v.u1 = (v.x + v.w) / w
		v.v1 = (v.y + v.h) / h
	end

	-- remove folder prefix for easier access
	for k,v in pairs(image_atlas[key].tiles) do
		local s = string.gsub(k, "^pics/", "")
		image_atlas[key].tiles[s] = v
	end

end

function PCX_AtlasSize( key, name )

	local atlas = image_atlas[key]
	if not atlas then return 0,0 end
	local entry = atlas.tiles[name]
	if entry then
		return entry.w, entry.h
	end
	return 0,0

end

function PCX_AtlasCoords( key, name )

	local atlas = image_atlas[key]
	if not atlas then return 0,0,0,0 end
	local entry = atlas.tiles[name]
	if entry ~= nil then
		return entry.u0, entry.v0, entry.u1, entry.v1
	end
	return 0,0,0,0

end

if CLIENT then

	function PCX_GetUnlitMaterial( key )

		return atlas_unlit_materials[key]

	end

	function PCX_AtlasDraw( x, y, key, name, scale, u0, v0, u1, v1 )

		scale = scale or 1

		local atlas = image_atlas[key]
		if not atlas then return end

		local entry = atlas.tiles[name]
		if entry == nil then return end

		u0 = u0 or 0
		v0 = v0 or 0
		u1 = u1 or 1
		v1 = v1 or 1

		local lu0 = (entry.u1 * u0) + (entry.u0 * (1-u0))
		local lv0 = (entry.v1 * v0) + (entry.v0 * (1-v0))
		local lu1 = (entry.u1 * u1) + (entry.u0 * (1-u1))
		local lv1 = (entry.v1 * v1) + (entry.v0 * (1-v1))

		surface.SetMaterial( atlas_draw_materials[key] )
		surface.DrawTexturedRectUV(
			x, 
			y, 
			entry.w * scale, 
			entry.h * scale, 
			lu0, 
			lv0, 
			lu1, 
			lv1)

	end

	function PCX_AtlasDrawScaled( x, y, width, height, key, name )

		scale = scale or 1

		local atlas = image_atlas[key]
		if not atlas then return end

		local entry = atlas.tiles[name]
		if entry == nil then return end

		local u0,v0,u1,v1

		u0 = u0 or 0
		v0 = v0 or 0
		u1 = u1 or 1
		v1 = v1 or 1

		local lu0 = (entry.u1 * u0) + (entry.u0 * (1-u0))
		local lv0 = (entry.v1 * v0) + (entry.v0 * (1-v0))
		local lu1 = (entry.u1 * u1) + (entry.u0 * (1-u1))
		local lv1 = (entry.v1 * v1) + (entry.v0 * (1-v1))

		surface.SetMaterial( atlas_draw_materials[key] )
		surface.DrawTexturedRectUV(
			x, 
			y, 
			width, 
			height, 
			lu0, 
			lv0, 
			lu1, 
			lv1)

	end

end

----------------
-- PCX LOADER --
----------------
PCX = {}
PCX.Header = Struct({
	UINT8.manufacturer,
	UINT8.version,
	UINT8.encoding,
	UINT8.bits_per_pixel,
	UINT16.xmin,
	UINT16.ymin,
	UINT16.xmax,
	UINT16.ymax,
	UINT16.res[2],
	UINT8.palette[48],
	UINT8.reserved,
	UINT8.color_planes,
	UINT16.bytes_per_line,
	UINT16.palette_type,
	UINT8.filler[58],
})

function PCX_Index( img, x, y )

	return img.data[y * img.width + x+1] or 60

end

function PCX_Draw( img, sx, sy, ps )

	sx = sx or 0
	sy = sy or 0
	ps = ps or 1
	for y=0, img.height-1 do
		for x=0, img.width-1 do
			local p = PCX_Index(img, x, y)
			surface.SetDrawColor( COLOR_PALETTE[p+1] )
			surface.DrawRect(sx+x*ps,sy+y*ps,ps,ps)
		end
	end

end

function PCX_GetPalette() return COLOR_PALETTE end

function PCX_Info( path )

	local stream, base, size = FS_Open( path )
	if stream == nil then error("PCX does not exist: " .. path) end

	local head = PCX.Header.read(stream)
	if head.version ~= 5 or 
		head.manufacturer ~= 0x0a or
		head.encoding ~= 1 or 
		head.bits_per_pixel ~= 8 or
		head.box[3] >= 640 or
		head.box[4] >= 480 then 
		print("Invalid PCX: " .. path)
		PrintTable(head)
		return nil
	end

	local image = {}
	image.width = head.box[3]+1
	image.height = head.box[4]+1
	image.path = path

	stream:Close()

	return image

end

function PCX_Load( path, pal )

	if image_cache[path] then return image_cache[path] end

	local stream, base, size = FS_Open( path )
	if stream == nil then error("PCX does not exist: " .. path) end

	local head = PCX.Header.read(stream)
	if head.version ~= 5 or 
		head.manufacturer ~= 0x0a or
		head.encoding ~= 1 or 
		head.bits_per_pixel ~= 8 or
		head.xmax >= 640 or
		head.ymax >= 480 then 
		print("Invalid PCX: " .. path)
		PrintTable(head)
		return nil
	end

	local image = {}
	local pcx_width = head.xmax - head.xmin
	local pcx_height = head.ymax - head.ymin

	image.width = pcx_width + 1
	image.height = pcx_height + 1
	image.path = path

	local full_size = (pcx_height + 1) * (pcx_width + 1)

	local remain = size - (stream:Tell() - base)
	local tobyte = string.byte
	local data = stream:Read( remain )

	if pal then
		local function boost(x)
			return math.pow(x/255, 1/GAMMA_CORRECTION) * 255
		end
		print("LOAD PALETTE")
		local palette = {}
		local off = #data-(767)
		for i=0, 255 do
			local p = i*3
			local r = tobyte(data[off+p])
			local g = tobyte(data[off+p+1])
			local b = tobyte(data[off+p+2])
			r,g,b = boost(r), boost(g), boost(b)
			local a = (i == 255 and 0 or 0xFF)
			palette[#palette+1] = util.PackPix(r,g,b,a)
		end
		image.palette = palette
		COLOR_PALETTE = palette
	end

	image.data = util.AllocTex(image.width, image.height)

	local dst_ptr = 1
	local ptr = 1
	local runLength = 0
	for y=0, pcx_height do
		local x = 0
		while x <= pcx_width do
			local byte = tobyte(data[ptr]) ptr = ptr + 1
			if not byte then 
				print("Failed to load byte: " .. ptr .. " / " .. #data .. " in " .. path .. " at " .. x .. "," .. y)
				byte = 0
				return image
			end
			if band(byte, 0xC0) == 0xC0 then
				runLength = band(byte, 0x3F)
				byte = tobyte(data[ptr]) ptr = ptr + 1
			else
				runLength = 1
			end

			while runLength > 0 do
				x = x + 1
				image.data[dst_ptr] = byte
				dst_ptr = dst_ptr + 1
				runLength = runLength - 1
			end
		end
	end

	stream:Close()
	image_cache[path] = image

	return image

end