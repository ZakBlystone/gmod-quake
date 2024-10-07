module("gmod", package.seeall)

local function ConvertPCX( path, params )

    local pal = quake2.PCX_GetPalette()

    local wild = string.find(path, "*", 0, true) ~= nil
    local images = {}
    local files = quake2.PAK_List(path)
    for _,f in ipairs(files) do
        local pcx = quake2.PCX_Load(f)
        if not pcx then continue end
        images[#images+1] = pcx
    end

    local output = {}
    for _,pcx in ipairs(images) do

        local path = string.GetPathFromFilename(pcx.path)
        local out_file = pcx.path:gsub("%.pcx", "") .. ".vtf"
        out_file = out_file:gsub("%.%.", "_")
        path = path:gsub("%.%.", "_")

        local pix = {}
        for _, p in ipairs(pcx.data) do pix[#pix+1] = pal[p+1] end

        local vtf_data = VTF_Write(pix, pcx.width, pcx.height, params)
        output[#output+1] = vtf_data

    end

    return wild and output or output[1]

end

local function ConvertPCXAtlas( paths, params )

    local atlas_width, atlas_height = 1024, 1024
    local pal = quake2.PCX_GetPalette()
    local s = SysTime()

    local images = {}
    for _,path in ipairs(paths) do
        local files = quake2.PAK_List(path)
        for _,f in ipairs(files) do
            if f == "pics/colormap.pcx" then continue end
            local pcx = quake2.PCX_Load(f)
            if not pcx then continue end
            images[#images+1] = pcx
        end
    end

    print("PCX Load took: " .. (SysTime() - s) * 1000 .. "ms")

    table.sort(images, function(a, b)
        if a.width == b.width then
            return a.height > b.height
        else
            return a.width > b.width
        end
    end)

    local packed = {}
    local function tryPack(w,h)
        local packer = util.AtlasPacker( w, h )
        for k,pcx in ipairs(images) do
            local n = packer(pcx.width, pcx.height)
            if not n then return false end
            packed[k] = n
        end
        return true
    end

    s = SysTime()
    if not tryPack( atlas_width, atlas_height ) then
        atlas_width = atlas_width * 2 
    end
    if not tryPack( atlas_width, atlas_height ) then
        atlas_height = atlas_height * 2 
    end
    if not tryPack( atlas_width, atlas_height ) then
        atlas_width = atlas_width * 2 
    end
    if not tryPack( atlas_width, atlas_height ) then
        atlas_height = atlas_height * 2 
    end
    if not tryPack( atlas_width, atlas_height ) then return false end

    print("Atlas pack took: " .. (SysTime() - s) * 1000 .. "ms")

    s = SysTime()

    local pixlist = {}
    for k,pcx in ipairs(images) do
        local pix = {}
        for _, p in ipairs(pcx.data) do pix[#pix+1] = pal[p+1] end
        pixlist[k] = pix
    end
    print("Palettize took: " .. (SysTime() - s) * 1000 .. "ms")

    s = SysTime()
    local atlas = util.AllocTex( atlas_width, atlas_height )
    for k,pcx in ipairs(images) do

        local path = string.GetPathFromFilename(pcx.path)
        local out_file = pcx.path:gsub("%.pcx", "") .. ".vtf"
        out_file = out_file:gsub("%.%.", "_")
        path = path:gsub("%.%.", "_")

        local n = packed[k]
        local pix = pixlist[k]
        n.path = pcx.path

        util.BlitTex(pix, 
            pcx.width, pcx.height, 
            atlas, 
            atlas_width, atlas_height, n.x, n.y)

    end

    print("Atlas blit took: " .. (SysTime() - s) * 1000 .. "ms")

    s = SysTime()
    local vtf_data = VTF_Write(atlas, atlas_width, atlas_height, params)

    print("VTF write took: " .. (SysTime() - s) * 1000 .. "ms")

    local packed_lookup = {}
    for _,p in ipairs(packed) do
        packed_lookup[p.path:gsub("%.pcx", "")] = p
        p.path = nil
    end

    local atlas_data = {
        width = atlas_width,
        height = atlas_height,
        tiles = packed_lookup,
    }
    local vtf_atlas = util.TableToJSON(atlas_data)

    return vtf_data, vtf_atlas

end

function GenerateAndMountContent_Quake2()

    file.CreateDir("quake2")

    local files = file.Find("quake2/cache/*.gma", "DATA")
    for _, filepath in ipairs(files) do
        if file.Delete("quake2/cache/" .. filepath) then
            print("delete cache entry: " .. filepath)
        end 
    end

    quake2.PAK_Load( "pak0.pak" )

    local b,e = pcall(quake2.PAK_Load, "pak1.pak" )
    if not b then print("Skip missing multiplayer content (pak1.pak)") end

    if SERVER and game.IsDedicated() then

        -- Dedicated servers need to mount box models
        if not file.Exists("gamemodes/quake2/q2_mounted_models.txt", "GAME") then
    
            local models = {
                ["gamemodes/quake2/q2_mounted_models.txt"] = GMA_StringFile("OK"),
            }
            for _,v in ipairs(quake2.G_AABBMODEL_TABLE) do
                GenerateHitboxModel(v.id, v.min, v.max, models)
            end
            GMA_Write("quake2_models", models, true)
    
        end

    end

    if SERVER then return true end

    quake2.PCX_Load( "pics/colormap.pcx", true )

    -- Convert and mount pic atlas
    if not file.Exists("gamemodes/quake2/q2_mounted_pics.txt", "GAME") then

        local zero = util.PackPix(0,0,0,0)
        local one = util.PackPix(0,0,0,255)
        local stipple = {
            zero, one, one, one,
            one, one, zero, one,
            zero, one, one, one,
            one, one, zero, one,
        }

        local stipple_vtf = VTF_Write(stipple, 4, 4, {
            resample = false,
            mips = false,
            alpha = true,
            point_sample = true,
        })

        local vtf_data, vtf_atlas = ConvertPCXAtlas(
            {"pics/*.pcx", "sprites/*.pcx"}, {
            resample = false, 
            mips = false, 
            alpha = true,
            point_sample = true,
        })
        local backtile = ConvertPCX("pics/backtile.pcx", 
            {resample = false, mips = false})

        GMA_Write("quake2_pics", {
            ["gamemodes/quake2/q2_mounted_pics.txt"] = GMA_StringFile("OK"),
            ["materials/quake2/q2_stipple.vtf"] = GMA_StringFile(stipple_vtf),
            ["materials/quake2/q2_pics.vtf"] = GMA_StringFile(vtf_data),
            ["materials/quake2/q2_backtile.vmt"] = GMA_StringFile([[
    "UnLitGeneric"
    {
        "$basetexture" "quake2/q2_backtile"
        "$vertexcolor" 1
        "$vertexalpha" 1
    }]]),
            ["materials/quake2/q2_backtile.vtf"] = GMA_StringFile(backtile),
            ["gamemodes/quake2/q2_pics.txt"] = GMA_StringFile(vtf_atlas),
        }, true)

    end

    -- Convert and mount model atlas
    if not file.Exists("gamemodes/quake2/q2_mounted_models.txt", "GAME") then

        local vtf_data, vtf_atlas = ConvertPCXAtlas(
            {"models/*.pcx"}, {
            resample = false, 
            mips = false, 
            alpha = false,
            format = IMAGE_FORMAT_BGR888,
        })

        local models = {
            ["gamemodes/quake2/q2_mounted_models.txt"] = GMA_StringFile("OK"),
            ["materials/quake2/q2_models.vtf"] = GMA_StringFile(vtf_data),
            ["materials/quake2/q2_models.vmt"] = GMA_StringFile([[
    "VertexLitGeneric"
    {
        "$basetexture" "quake2/q2_models"
        "$model" 1
    }]]),
            ["materials/quake2/q2_models_unlit.vmt"] = GMA_StringFile([[
    "UnLitGeneric"
    {
        "$basetexture" "quake2/q2_models"
        "$model" 1
        "$vertexcolor" 1
        "$vertexalpha" 1
    }]]),
            ["materials/models/quake2/hitbox_mat.vmt"] = GMA_StringFile([[
    "VertexLitGeneric"
    {
        "$basetexture" "color/white"
    }]]),
            ["gamemodes/quake2/q2_models.txt"] = GMA_StringFile(vtf_atlas),
        }

        for _,v in ipairs(quake2.G_AABBMODEL_TABLE) do
            GenerateHitboxModel(v.id, v.min, v.max, models)
        end

        GMA_Write("quake2_models", models, true)

    end

    -- Convert and mount sounds
    if not file.Exists("gamemodes/quake2/q2_mounted_sounds.txt", "GAME") then

        print("Converting Sounds")
        local files = quake2.PAK_List("*.wav")
        local sounds = {}
        for _, path in ipairs(files) do
            local out_path = path:gsub("^sound/", "sound/quake2/")
            --print(out_path)
            local stream, offset, size = quake2.FS_Open(path)
            local data = stream:Read(size)
            sounds[out_path] = gmod.GMA_BufferFile(data, size)
        end

        sounds["gamemodes/quake2/q2_mounted_sounds.txt"] = GMA_StringFile("OK")

        GMA_Write("quake2_sounds", sounds, true)

    end

    quake2.PCX_LoadAtlas( "q2_pics", "q2_pics.txt" )
    quake2.PCX_LoadAtlas( "q2_models", "q2_models.txt" )

    if not file.Exists("gamemodes/quake2/q2_mounted_entity_icons.txt", "GAME") then

        RenderAndMountAllIcons()

    end

    local function ConvertWAL( filename )

        local pal = quake2.PCX_GetPalette()
        local wal = quake2.WAL_Load( filename )
        local pix = {}
        for _, p in ipairs(wal.data) do pix[#pix+1] = pal[p+1] end
        return VTF_Write(pix, wal.width, wal.height, {
            resample = true, 
            mips = true, 
            format = IMAGE_FORMAT_BGR888
        })
        
    end
    
    local function ConvertWALChain( chain )
    
        if #chain == 1 then
            return ConvertWAL( "textures/" .. chain[1] .. ".wal" )
        end
    
        local pal = quake2.PCX_GetPalette()
        local frames = {}
        local width, height
        for _,v in ipairs(chain) do
            local wal = quake2.WAL_Load( "textures/" .. v .. ".wal" )
            if not width then width, height = wal.width, wal.height end
            assert(wal.width == width and wal.height == height)
            local pix = {}
            for _, p in ipairs(wal.data) do pix[#pix+1] = pal[p+1] end
            frames[#frames+1] = pix
        end
        return VTF_Write(frames, width, height, {
            resample = true, 
            mips = true, 
            format = IMAGE_FORMAT_BGR888,
            animation = true,
        })
    
    end

    local map_tex_key = "gamemodes/quake2/q2_mounted_tex_" .. game.GetMap() .. ".txt"
    local cached_instructions = nil
    local function LoadMapInstructions()

        if cached_instructions then return cached_instructions end
        local map = file.Open("maps/" .. game.GetMap() .. ".bsp", "rb", "GAME")
        if map == nil or map:Read(8) ~= "VBSP\x14\x00\x00\x00" then return {} end
        map:Seek(8 + LUMP_XZIPPAKFILE * 16)
        map:Seek(map:ReadULong())
        if map:Read(4) ~= "XDTI" then return {} end
        local version = map:ReadULong()
        local flags = map:ReadULong()
        local instructions = util.JSONToTable( map:Read(map:ReadULong()) )
        cached_instructions = instructions

        return instructions

    end

    local function DeferLoadMapTextures()

        local instructions = LoadMapInstructions()
        local mount_files = {}
        local material_assignments = {}
        local num_to_mount = 0
        for _,v in ipairs(instructions) do
            if v.type == "wal_chain" then
                local path = "materials/quake2/" .. v.target .. ".vtf"
                if file.Exists(path, "GAME") then continue end
    
                local vtf = ConvertWALChain( v.frames )
                num_to_mount = num_to_mount + 1
                mount_files[ path ] = vtf
            elseif v.type == "skybox" then
                local path = "materials/skybox/" .. v.target .. ".vtf"
                if file.Exists(path, "GAME") then continue end

                local pal = quake2.PCX_GetPalette()
                local pcx = quake2.PCX_Load( v.pcx )
                local pix = {}
                for _, p in ipairs(pcx.data) do pix[#pix+1] = pal[p+1] end
                local vtf = VTF_Write(pix, pcx.width, pcx.height, {
                    resample = true,
                    mipmaps = false,
                    clamp_s = true,
                    clamp_t = true,
                    nolod = true,
                    srgb = false,
                    format = gmod.IMAGE_FORMAT_BGR888,
                })

                num_to_mount = num_to_mount + 1
                mount_files[ path ] = vtf
            end
        end

        print("Mount " .. num_to_mount .. " new map textures")

        if num_to_mount > 0 then
            mount_files[map_tex_key] = GMA_StringFile("OK")
            GMA_Write("quake2_map_tex_" .. game.GetMap(), mount_files, true)
        end

    end

    local function DeferRemapMaterials()

        if _G.RETARGETTED_MAP_MATERIALS then return end

        local instructions = LoadMapInstructions()
        local material_assignments = {}
        for _,v in ipairs(instructions) do
            if v.type ~= "tex_set" then continue end
            material_assignments[#material_assignments+1] = {
                material = Material("quake2/" .. v.material),
                texture = "quake2/" .. v.texture,
            }
        end

        -- Defer re-assigning materials for next frame
        timer.Simple(0.0, function()

            print("Setup " .. #material_assignments .. " materials")
            for _,v in ipairs(material_assignments) do
                if v.material then 
                    v.material:SetTexture("$basetexture", v.texture)
                end
            end

            _G.RETARGETTED_MAP_MATERIALS = true

        end)

    end

    if not file.Exists(map_tex_key, "GAME") then

        print("Try mount deferred")
        DeferLoadMapTextures()

    end

    DeferRemapMaterials()

end