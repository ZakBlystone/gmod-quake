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

function meta:WriteToBuf()

    local offsets = {}
    local base_addr = binwrite.tell()

    for k,f in ipairs(self.files) do

        offsets[k] = binwrite.tell() - base_addr

        binwrite.raw("PK\x03\x04\x0A\x00\x00\x00") --10, 0 (version, flags)
        binwrite.uint16(0) -- compression method
        binwrite.raw("\x00\x00\x00\x00") -- 0, 0 modified values
        binwrite.uint32( f.crc )
        binwrite.uint32( f.length ) -- compressed size
        binwrite.uint32( f.length ) -- uncompressed size
        binwrite.uint16( f.namelength ) -- filename length
        binwrite.uint16( 0 ) -- extra field length
        binwrite.raw( f.name )
        binwrite.raw( f.data )

    end

    local directory_start = binwrite.tell() - base_addr
    for k,f in ipairs(self.files) do

        binwrite.raw("PK\x01\x02\x14\x00\x0A\x00\x00\x00") --20, 10 (made, needed, flags)
        binwrite.uint16(0) -- compression method
        binwrite.raw("\x00\x00\x00\x00") -- 0, 0 modified values
        binwrite.uint32( f.crc )
        binwrite.uint32( f.length ) -- compressed size
        binwrite.uint32( f.length ) -- uncompressed size
        binwrite.uint16( f.namelength ) -- filename length
        binwrite.uint16( 0 ) -- extra field length
        binwrite.uint16( 0 ) -- file comment length
        binwrite.uint16( 0 ) -- disk number start
        binwrite.uint16( 0 ) -- internal file attribs
        binwrite.uint32( 0 ) -- external file attribs
        binwrite.uint32( offsets[k] ) -- offset
        binwrite.raw( f.name )

    end
    local directory_end = binwrite.tell() - base_addr

    binwrite.raw("PK\x05\x06\x00\x00\x00\x00") --0, 0 (disk, diskstart)
    binwrite.uint16( #self.files )
    binwrite.uint16( #self.files )
    binwrite.uint32( directory_end - directory_start )
    binwrite.uint32( directory_start )

    local comment = "XZP1 0" .. string.rep("\x00", 32-6)
    binwrite.uint16(#comment)
    binwrite.raw(comment)

end

function PakFile()

    return setmetatable({ files = {} }, meta)

end