module("gmod", package.seeall)

local meta = {}
meta.__index = meta

function meta:AddData(data, virtual)

    self.files[#self.files+1] = {
        name = virtual,
        data = data,
        crc = util.CRC(data),
        length = #data,
        namelength = #virtual
    }

end

function meta:AddFile(filename, virtual, path)

    virtual = virtual or filename

    local f = file.Open(filename, "rb", path or "DATA")
    if not f then 
        error("Failed to open: " .. tostring(filename) .. "for pak")
    end

    local data = f:Read(f:Tell())
    return self:AddData(data, virtual)

end

function meta:MakeGMA(name)

    local gma_files = {}
    for _,f in ipairs(self.files) do
        gma_files[f.name] = gmod.GMA_StringFile(f.data)
    end

    gmod.GMA_Write(name, gma_files)
    gmod.GMA_Mount(name)

end

function meta:WriteToStream(stream)

    local offsets = {}
    base_addr = stream:Tell()

    for k,f in ipairs(self.files) do

        offsets[k] = stream:Tell() - base_addr

        stream:Write("PK\x03\x04\x0A\x00\x00\x00") --10, 0 (version, flags)
        stream:WriteUShort(0) -- compression method
        stream:Write("\x00\x00\x00\x00") -- 0, 0 modified values
        stream:WriteULong( f.crc )
        stream:WriteULong( f.length ) -- compressed size
        stream:WriteULong( f.length ) -- uncompressed size
        stream:WriteUShort( f.namelength ) -- filename length
        stream:WriteUShort( 0 ) -- extra field length
        stream:Write( f.name )
        stream:Write( f.data )

    end

    local directory_start = stream:Tell() - base_addr
    for k,f in ipairs(self.files) do

        stream:Write("PK\x01\x02\x14\x00\x0A\x00\x00\x00") --20, 10 (made, needed, flags)
        stream:WriteUShort(0) -- compression method
        stream:Write("\x00\x00\x00\x00") -- 0, 0 modified values
        stream:WriteULong( f.crc )
        stream:WriteULong( f.length ) -- compressed size
        stream:WriteULong( f.length ) -- uncompressed size
        stream:WriteUShort( f.namelength ) -- filename length
        stream:WriteUShort( 0 ) -- extra field length
        stream:WriteUShort( 0 ) -- file comment length
        stream:WriteUShort( 0 ) -- disk number start
        stream:WriteUShort( 0 ) -- internal file attribs
        stream:WriteULong( 0 ) -- external file attribs
        stream:WriteULong( offsets[k] ) -- offset
        stream:Write( f.name )

    end
    local directory_end = stream:Tell() - base_addr

    stream:Write("PK\x05\x06\x00\x00\x00\x00") --0, 0 (disk, diskstart)
    stream:WriteUShort( #self.files )
    stream:WriteUShort( #self.files )
    stream:WriteULong( directory_end - directory_start )
    stream:WriteULong( directory_start )

    local comment = "XZP1 0" .. string.rep("\x00", 32-6)
    stream:WriteUShort(#comment)
    stream:Write(comment)

end

function PakFile()

    return setmetatable({ files = {} }, meta)

end

if CLIENT then

    local test = file.Open("packtest.dat", "wb", "DATA")
    local p = PakFile()
    
    p:AddData("Hello", "first.txt")
    p:AddData("World", "second.txt")
    p:WriteToStream( test )
    test:Close()
    print("Wrote")

end