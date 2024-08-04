module("gmod", package.seeall)

local gma_ext = ".dat"

function GMA_DiskFile( filename, path )

    local tab = { 
        size = function()
            local f = file.Open( filename, "rb", path or "DATA" )
            local size = f:Size()
            f:Close()
            return size
        end,
        data = function()
            local f = file.Open( filename, "rb", path or "DATA" )
            local data = f:Read(f:Size())
            f:Close()
            return data
        end,
    }
    return tab

end

function GMA_BufferFile( data, data_size )

    local tab = { 
        size = function() return data_size end,
        data = function() return data end,
    }
    return tab

end

function GMA_StringFile( data )

    local tab = { 
        size = function() return #data end,
        data = function() return data end,
    }
    return tab

end

function GMA_Write( name, 
    package_files, 
    package_title, 
    package_desc, 
    package_type, 
    package_tags )

    local file_listing = {}
    for k,v in pairs(package_files) do
        if type(k) ~= "string" then
            error("Package file-keys must be strings")
        end
    
        if type(v) ~= "table" then 
            error("Invalid file entry, expected table") 
        end

        if not v.size or not v.data then
            error("File entry is not valid")
        end

        --print("Add File: " .. k)

        file_listing[#file_listing+1] = {
            name = string.lower(k), 
            size = v.size(),
            data = v.data(),
        }
    end

    binwrite.begin()

    -- ident / ver
    binwrite.uint32(0x44414D47)
    binwrite.uint8(3)
    
    -- steamid
    binwrite.raw("\x00\x00\x00\x00\x00\x00\x00\x00")
    
    -- timestamp
    binwrite.raw("\x00\x00\x00\x00\x00\x00\x00\x00")
    
    -- required
    binwrite.uint8(0)
    
    -- title
    binwrite.nullstr(package_title or "generated-gma")
    
    -- description
    local json = {
        description = package_desc or "A generated gma file from Lua",
        type = package_type or "map",
        tags = package_tags or { "build", "fun" },
    }
    binwrite.nullstr(util.TableToJSON(json))
    binwrite.nullstr("Your Computer")
    
    -- addon version
    binwrite.uint32(1)
    
    -- file index
    for k,v in ipairs(file_listing) do
        binwrite.uint32(k)                  -- file num
        binwrite.nullstr(v.name)            -- filename (lower case)
        binwrite.uint32(v.size)             -- uint64 lower bits
        binwrite.uint32(0)                  -- uint64 upper bits
        binwrite.uint32( util.CRC(v.data) ) -- crc
    end
    
    binwrite.uint32(0) -- zero for end of files
    
    -- file data
    for k,v in ipairs(file_listing) do
        binwrite.raw(v.data)
    end
    
    local gma_crc = util.CRC( binwrite.finish(true) )
    binwrite.uint32( tonumber(gma_crc) )
    local gma_data = binwrite.finish()

    -- append CRC
    local gma = file.Open(name .. gma_ext, "wb", "DATA")
    if not gma then 
        print("Failed to open GMA, probably mounted") 
        return false 
    end

    gma:Write( gma_data )
    gma:Close()

    return true

end

function GMA_Mount( name )

    local b,files = game.MountGMA( "data/" .. name .. gma_ext )
    if b then
        --PrintTable(files)
    else
        print("Error mounting GMA")
    end

end