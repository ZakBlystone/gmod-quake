module("gmod", package.seeall)

local cache_dir = "quake2/cache/"
local gma_ext = ".gma"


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

function GMA_Write( path, package_files, mount, release_file_list, addon_name )

    local file_listing = {}
    for k,v in pairs(package_files) do
        if type(k) ~= "string" then
            error("Package file-keys must be strings")
        end

        if type(v) == "string" then
            v = GMA_StringFile(v)
        end
    
        if type(v) ~= "table" then 
            error("Invalid file entry, expected table") 
        end

        if not v.size or not v.data then
            error("File entry is not valid")
        end

        file_listing[#file_listing+1] = {
            name = string.lower(k), 
            size = v.size(),
            data = v.data(),
        }
    end

    if release_file_list then

        local keys = {}
        for k,v in pairs(package_files) do
            keys[#keys+1] = k
        end
        for _,v in ipairs(keys) do
            package_files[v] = nil
        end
        collectgarbage("collect")

    end

    local temp_path = cache_dir .. "__blob.gma"
    local gma = file.Open(temp_path, "wb", "DATA")

    gma:WriteULong(0x44414D47) -- ident / ver
    gma:WriteByte(3)
    gma:Write( string.rep("\x00", 16 + 1) ) -- steamid, timestamp, requiredbyte
    gma:Write( (addon_name or path) .. "\0") -- title

    -- addon.json
    gma:Write(util.TableToJSON({
        description = "A generated gma file from the 'Quake II' addon\\n"
        .. "https://steamcommunity.com/sharedfiles/filedetails/?id=3302395737",
        type = "servercontent",
        tags = { "scenic", "fun" },
    }) .. "\0")
    gma:Write("Gmod Quake II\0") -- author
    gma:WriteULong(1) -- addon version

    -- file index
    for k,v in ipairs(file_listing) do
        gma:WriteULong(k)                  -- file num
        gma:Write(v.name .. "\0")          -- filename (lower case)
        gma:WriteULong(v.size)             -- uint64 lower bits
        gma:WriteULong(0)                  -- uint64 upper bits
        gma:WriteULong( util.CRC(v.data) ) -- crc
    end
    
    gma:WriteULong(0) -- zero for end of files
    
    -- file data
    for k,v in ipairs(file_listing) do gma:Write(v.data) end
    file_listing = nil

    gma:WriteULong(0) -- turns out we don't need to generate a CRC
    gma:Close()

    if mount then

        file.CreateDir(cache_dir)
        local gma_data = file.Read( temp_path )
        local sha = util.SHA1(gma_data)
        local filepath = cache_dir .. sha
        if file.Rename( temp_path, filepath .. gma_ext ) then
            return game.MountGMA( "data/" .. filepath .. gma_ext )
        else
            file.Delete( temp_path, "DATA" )
            return false
        end

    else

        file.Delete( path .. gma_ext, "DATA" )
        if file.Rename( temp_path, path .. gma_ext ) then
            return true
        else
            file.Delete( temp_path, "DATA" )
            return false
        end

    end

    return true

end

if CLIENT then
    GMA_Write( "quake2/test", {
        ["test.txt"] = string.rep("Hello", 4),
    }, false, false, "My Cool Addon" )
end