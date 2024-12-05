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

    path = Q2PATH_BASEQ2 .. path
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

    local entry = library[string.lower(path)]
    if not entry then 
        ErrorNoHalt("file not found in pak files: " .. path .. "\n") 
        return nil
    end
    local stream = file.Open( entry.pak, "rb", "DATA" )
    stream:Seek( entry.offset )
    return stream, entry.offset, entry.size

end

function PAK_List( search )

    local path, wild = search:match("([^%*]*)(%**.*)")
    if wild and wild[1] == "*" then wild = wild:sub(2,-1) else wild = nil end
    local out = {}
    for k,v in pairs(library) do

        local matched = false
        if path and (wild and k:sub(1,#path) == path or k == path) then
            matched = true 
        end

        if matched and wild and wild ~= "" then
            matched = k:sub(-#wild, -1) == wild
        end

        if matched then out[#out+1] = k end

    end
    table.sort(out)
    return out

end

function FS_Open( path )

    local stream = file.Open( "quake2/baseq2/" .. path, "rb", "DATA" )
    if stream ~= nil then
        return stream, 0, stream:Size()
    end

    return PAK_Open(path)

end