module("gmod", package.seeall)

if SERVER then

    util.AddNetworkString("__mapswitch")
    net.Receive("__mapswitch", function(len, ply)
        local map = net.ReadString()
        if not ply:IsAdmin() then
            print(tostring(ply) .. " has finished converting map: " .. map)
            return
        end
        RunConsoleCommand("changelevel", map)
    end)

else

    local function ListMaps()

        quake2.PAK_Load("quake2/pak0.pak")
        local maps = quake2.PAK_List("*.bsp")
        for _, map in ipairs(maps) do
            MsgC(Color(80,180,255), tostring(map) .. "\n")
        end

    end

    function TranscoderTest(qmap, mount)

        qmap = qmap or "base1"

        local co = coroutine.create( function()

            coroutine.yield("Loading Quake2 BSP: " .. qmap .. ".bsp")
            quake2.PAK_Load("quake2/pak0.pak")
            quake2.PCX_Load( "pics/colormap.pcx", true )
            local src_map = quake2.BSP_Load("maps/" .. qmap .. ".bsp", true)
            if src_map then print("bsp loaded") else print("bsp not found") return end

            gmod.Transcode_Quake2( src_map, "map_generation_" .. qmap .. ".dat" )

            if mount then
                gmod.GMA_Write(qmap, {
                    ["maps/" .. qmap .. ".bsp"] = GMA_DiskFile("map_generation_" .. qmap .. ".dat")
                })
                gmod.GMA_Mount(qmap)

                --player.GetAll()[1]:ConCommand("changelevel " .. qmap)
                net.Start("__mapswitch")
                net.WriteString(qmap)
                net.SendToServer()
            end

        end)
        
        hook.Add("DrawOverlay", "build_overlay", function()

            local b,state = coroutine.resume(co)
            print(tostring(state))

            surface.SetDrawColor(0,0,0,180)
            surface.DrawRect(0,0,ScrW(),ScrH())
            draw.SimpleText(tostring(state), "DermaLarge", ScrW()/2, ScrH()/2, Color(255,255,255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if coroutine.status(co) == "dead" then
                hook.Remove("DrawOverlay", "build_overlay")
                return
            end

        end)

    end

    concommand.Add("transcode_test", function(p,c,a)
        if not a[1] then ListMaps() return end
        TranscoderTest(a[1], false)
    end)

    concommand.Add("transcode", function(p,c,a)
        if not a[1] then ListMaps() return end
        TranscoderTest(a[1], true)
    end)

end

--if true then return end
if SERVER then return end

quake2.PAK_Load( "quake2/pak0.pak" )
quake2.PCX_Load( "pics/colormap.pcx", true )

function ConvertPCX( path, params )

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

function ConvertPCXAtlas( paths, filename, params )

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

        util.BlitTex(pix, pcx.width, pcx.height, atlas, atlas_width, atlas_height, n.x, n.y)

    end

    print("Atlas blit took: " .. (SysTime() - s) * 1000 .. "ms")

    s = SysTime()
    local vtf_data = VTF_Write(atlas, atlas_width, atlas_height, params)
    --file.Write(filename, vtf_data)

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

-- Convert and mount pic atlas
if not file.Exists("gamemodes/quake2/q2_mounted_pics.txt", "GAME") then

    local vtf_data, vtf_atlas = ConvertPCXAtlas(
        {"pics/*.pcx", "sprites/*.pcx"}, 
        "quake2_tex/picatlas.vtf", {
        resample = false, 
        mips = false, 
        alpha = true,
        point_sample = true,
    })
    local backtile = ConvertPCX("pics/backtile.pcx", 
        {resample = false, mips = false})

    GMA_Write("quake2_pics", {
        ["gamemodes/quake2/q2_mounted_pics.txt"] = GMA_StringFile("OK"),
        ["materials/quake2/q2_pics.vtf"] = GMA_StringFile(vtf_data),
        ["materials/quake2/q2_pics.vmt"] = GMA_StringFile([[
"UnLitGeneric"
{
    "$basetexture" "quake2/q2_pics"
    "$vertexcolor" 1
    "$vertexalpha" 1
    "$alphatest" 1
    "$alphatestreference" 0.5
}]]),
        ["materials/quake2/q2_backtile.vmt"] = GMA_StringFile([[
"UnLitGeneric"
{
    "$basetexture" "quake2/q2_backtile"
    "$vertexcolor" 1
    "$vertexalpha" 1
}]]),
        ["materials/quake2/q2_backtile.vtf"] = GMA_StringFile(backtile),
        ["gamemodes/quake2/q2_pics.txt"] = GMA_StringFile(vtf_atlas),
    })
    GMA_Mount("quake2_pics")

end

-- Convert and mount model atlas
if not file.Exists("gamemodes/quake2/q2_mounted_models.txt", "GAME") then

    local vtf_data, vtf_atlas = ConvertPCXAtlas(
        {"models/*.pcx"}, 
        "quake2_tex/modelatlas.vtf", {
        resample = false, 
        mips = false, 
        alpha = true,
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
        ["gamemodes/quake2/q2_models.txt"] = GMA_StringFile(vtf_atlas),
    }

    for _,v in ipairs(quake2.G_AABBMODEL_TABLE) do
        GenerateHitboxModel(v.id, v.min, v.max, models)
    end

    PrintTable(models)

    GMA_Write("quake2_models", models)
    GMA_Mount("quake2_models")

end

-- Convert and mount sounds
if not file.Exists("gamemodes/quake2/q2_mounted_sounds.txt", "GAME") then

    print("Converting Sounds")
    local files = quake2.PAK_List("*.wav")
    local virtual = {}
    for _, path in ipairs(files) do
        local out_path = path:gsub("^sound/", "sound/quake2/")
        --print(out_path)
        local stream, offset, size = quake2.PAK_Open(path)
        local data = stream:Read(size)
        virtual[out_path] = gmod.GMA_BufferFile(data, size)
    end

    virtual["gamemodes/quake2/q2_mounted_sounds.txt"] = GMA_StringFile("OK")

    GMA_Write("quake2_sounds", virtual)
    GMA_Mount("quake2_sounds")

end

if not Q2_LOADED_PICS then
    quake2.PCX_LoadAtlas( "q2_pics", "q2_pics.txt" )
    Q2_LOADED_PICS = true
end

if not Q2_LOADED_MODELS then
    quake2.PCX_LoadAtlas( "q2_models", "q2_models.txt" )
    Q2_LOADED_MODELS = true
end

local render_mtx = Matrix()
local icon_capture_rt = GetRenderTarget("icon_capture_rt", 128, 128)

local function CaptureIcon(modelname)

    local model = quake2.MD2_Load(modelname)
    if model == nil then return end

    local mins = Vector(model.frames[1].mins)
    local maxs = Vector(model.frames[1].maxs)
    local size = (maxs - mins)
    local center = (mins + maxs) / 2
    local width = 256
    local height = 256

    local angles = Angle(0,180,0)
    if size.y + 10 < size.x then angles.y = angles.y - 90 end

    angles:RotateAroundAxis(Vector(0,1,0), -30)
    render_mtx:SetAngles(angles)
    util.TransformAABB(mins, maxs, render_mtx)

    size = (maxs - mins)
    center = (mins + maxs) / 2
    center.x = center.x - size.x / 2

    local pad = 8
    local fov = 15
    local pos = Vector(-200,0,0)

    local t = 1 / math.tan( fov * 0.5 * (math.pi / 180) )
    pos.x = -math.max(t * size.y * 0.5, t * size.z * 0.5)

    cam.Start2D()

    surface.SetDrawColor(67,83,116)
    surface.DrawRect(0,0,width,height)

    cam.Start3D(pos, Angle(0,0,0), fov, pad, pad, width-pad*2, height-pad*2, 0.01, 1000)
    render.ClearDepth()
    render.SuppressEngineLighting(true)
    model:Draw(center*-1, angles, 0, 0, 0, 0)
    render.SuppressEngineLighting(false)
    cam.End3D()

    local data = render.Capture({
        format = "png",
        x = 0,
        y = 0,
        w = width,
        h = height,
    })

    cam.End2D()

    return data

end


local pending_icon_capture = not file.Exists("gamemodes/quake2/q2_mounted_entity_icons.txt", "GAME")
hook.Add("PreRender", "icon_capture", function()

    if pending_icon_capture then
        local s = SysTime()
        pending_icon_capture = false
        local mount = {}
        for _,it in ipairs(quake2.item_table) do
            if not it.world_model then continue end
            local data = CaptureIcon(it.world_model)
            local filename = "materials/entities/q2_" .. it.classname .. ".png"
            mount[filename] = GMA_StringFile(data)
        end
        mount["gamemodes/quake2/q2_mounted_entity_icons.txt"] = GMA_StringFile("OK")
        GMA_Write("quake2_entity_icons", mount)
        GMA_Mount("quake2_entity_icons")
        print("Icon capture took: " .. (SysTime() - s) * 1000)
    end

end)