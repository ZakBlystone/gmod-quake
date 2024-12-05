module("quake2", package.seeall)

----------------
-- WAL LOADER --
----------------
WAL = {}
WAL.MipTex = Struct({
	CHAR.name[32],
	UINT32.width,
	UINT32.height,
	UINT32.offsets[4],
	CHAR.animname[32],
	INT32.flags,
	INT32.contents,
	INT32.value,
})

function WAL_Info( path )

	local tobyte = string.byte
	local stream, base, size = FS_Open( path )
	if not stream then return nil end

	local wal = WAL.MipTex.read(stream)
	return wal

end

function WAL_Load( path )

	--if image_cache[path] then return image_cache[path] end

	local tobyte = string.byte
	local stream, base, size = FS_Open( path )
	if not stream then return nil end

	local wal = WAL.MipTex.read(stream)

	local image = {}
	image.width = wal.width
	image.height = wal.height
	image.path = path
	image.data = {}

	stream:Seek(base + wal.offsets[1])
	local data = stream:Read( image.width * image.height )
	--print( #data, image.width * image.height )
	for i=1, image.width * image.height do
		image.data[i] = tobyte(data[i])
	end

	stream:Close()
	image_cache[path] = image

	return image

end