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

function WAL_Load( path )

	if image_cache[path] then return image_cache[path] end

	local stream, base, size = PAK_Open( path )
	local wal = WAL.MipTex.read(stream)

	local image = {}
	image.width = wal.width
	image.height = wal.height
	image.path = path

	stream:Seek(base + wal.offsets[1])
	image.data = UINT8[ image.width * image.height ].read(stream)

	stream:Close()
	image_cache[path] = image

	return image

end