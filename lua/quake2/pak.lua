module("quake2", package.seeall)

library = library or {}
loaded_paks = loaded_paks or {}

----------------
-- PAK LOADER --
----------------
PAK = {}
PAK.Header = Struct({ CHAR.id[4], INT32.offset, INT32.size })
PAK.File = Struct({ CHAR.name[56], INT32.offset, INT32.size })

function PAK_Load( path )

    if loaded_paks[path] then return end

	local stream = file.Open( path, "rb", "DATA" )
	if stream == nil then error(path .. " not found") end

	local header = PAK.Header.read(stream)
	if header.id ~= "PACK" then error(path .. " is not a pak file") end

	stream:Seek(header.offset)
	local num = header.size / PAK.File.sizeof
	print( num .. " files in " .. path)

	for i=1, num do
		local file = PAK.File.read(stream)
		library[file.name:lower()] = { 
            offset = file.offset, 
            size = file.size, 
            pak = path }
	end
	stream:Close()

    loaded_paks[path] = true

end

function PAK_Open( path )

	local entry = library[path]
	if not entry then error("file not found in pak files: " .. path) end
	local stream = file.Open( entry.pak, "rb", "DATA" )
	stream:Seek( entry.offset )
	return stream, entry.offset, entry.size

end