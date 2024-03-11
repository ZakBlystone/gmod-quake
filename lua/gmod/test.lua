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

local dims = {}

--[[for _,f in ipairs(files) do

    local stream, base, size = quake2.PAK_Open( f )
	local wal = quake2.WAL.MipTex.read(stream)
    if not IsPowerOfTwo(wal.width) or not IsPowerOfTwo(wal.height) then
        local k = wal.width .. "x" .. wal.height .. " | " .. NextPowerOfTwo(wal.width) .. "x" .. NextPowerOfTwo(wal.height)
        dims[k] = dims[k] or {}
        dims[k][#dims[k]+1] = f
    end

end

for k, v in pairs(dims) do
    print(k)
    for _,f in ipairs(v) do
        print("\t" .. f)
    end
end]]

-- PCX CONVERSION TEST

function ConvertPCX( path, params )

    local pal = quake2.PCX_GetPalette()

    local images = {}
    local files = quake2.PAK_List(path)
    for _,f in ipairs(files) do
        local pcx = quake2.PCX_Load(f)
        if not pcx then continue end
        images[#images+1] = pcx
    end

    for _,pcx in ipairs(images) do

        local path = string.GetPathFromFilename(pcx.path)
        local out_file = pcx.path:gsub("%.pcx", "") .. ".vtf"
        out_file = out_file:gsub("%.%.", "_")
        path = path:gsub("%.%.", "_")

        local pix = {}
        for _, p in ipairs(pcx.data) do pix[#pix+1] = pal[p+1] end

        file.CreateDir("quake2_tex/" .. path)
        VTF_Write("quake2_tex/" .. out_file, 
            pix, pcx.width, pcx.height, params)

    end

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
    VTF_Write(filename, atlas, atlas_width, atlas_height, params)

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
    local vtf_atlas = filename:gsub("%.vtf", "%.dat")
    file.Write(vtf_atlas, util.TableToJSON(atlas_data))

end

function ConvertWAL( path )

    local pal = quake2.PCX_GetPalette()
    local files = quake2.PAK_List(path)
    for _,f in ipairs(files) do
    
        local path = string.GetPathFromFilename(f)
        local out_file = f:gsub("%.wal", "") .. ".vtf"
        print(path)
        file.CreateDir("quake2_tex/" .. path)
    
        local wal = quake2.WAL_Load(f)
        local pix = {}
        for _, p in ipairs(wal.data) do pix[#pix+1] = pal[p+1] end

        VTF_Write("quake2_tex/" .. out_file, 
            pix, wal.width, wal.height, {resample = true, mips = true})
    
    end

end

--[[local listing = {}
for _,f in ipairs( quake2.PAK_List("*.md2") ) do

    local stream, base, size = quake2.PAK_Open(f)
    local head = quake2.MD2.Model.read(stream)
    listing[#listing+1] = {
        file = f,
        tris = head.num_tris,
        verts = head.num_xyz,
    }

end

table.sort(listing, function(a,b) return a.verts > b.verts end)

for _,v in ipairs(listing) do
    print( ("%-48s : verts: %-5d, tris %-5d"):format(
        v.file,
        v.verts,
        v.tris
    ) )
end]]

--if true then return end

file.CreateDir("quake2_tex")

-- Convert and mount pic atlas
if not file.Exists("gamemodes/quake2/q2_mounted_pics.txt", "GAME") then

    ConvertPCXAtlas({"pics/*.pcx", "sprites/*.pcx"}, "quake2_tex/picatlas.vtf", {
        resample = false, 
        mips = false, 
        alpha = true,
        point_sample = true,
    })
    ConvertPCX("pics/backtile.pcx", {resample = false, mips = false})
    gmod.GMA_Write("quake2_pics", {
        ["gamemodes/quake2/q2_mounted_pics.txt"] = gmod.GMA_StringFile("OK"),
        ["materials/quake2/q2_pics.vtf"] = GMA_DiskFile("quake2_tex/picatlas.vtf"),
        ["materials/quake2/q2_pics.vmt"] = gmod.GMA_StringFile([[
"UnLitGeneric"
{
    "$basetexture" "quake2/q2_pics"
    "$vertexcolor" 1
    "$vertexalpha" 1
    "$alphatest" 1
    "$alphatestreference" 0.5
}]]),
        ["materials/quake2/q2_backtile.vmt"] = gmod.GMA_StringFile([[
"UnLitGeneric"
{
    "$basetexture" "quake2/q2_backtile"
    "$vertexcolor" 1
    "$vertexalpha" 1
}]]),
        ["materials/quake2/q2_backtile.vtf"] = GMA_DiskFile("quake2_tex/pics/backtile.vtf"),
        ["gamemodes/quake2/q2_pics.txt"] = GMA_DiskFile("quake2_tex/picatlas.dat"),
    })
    gmod.GMA_Mount("quake2_pics")

end

-- Convert and mount model atlas
if not file.Exists("gamemodes/quake2/q2_mounted_models.txt", "GAME") then

    ConvertPCXAtlas({"models/*.pcx"}, "quake2_tex/modelatlas.vtf", {
        resample = false, 
        mips = false, 
        alpha = true,
    })

    gmod.GMA_Write("quake2_models", {
        ["gamemodes/quake2/q2_mounted_models.txt"] = gmod.GMA_StringFile("OK"),
        ["materials/quake2/q2_models.vtf"] = gmod.GMA_DiskFile("quake2_tex/modelatlas.vtf"),
        ["materials/quake2/q2_models.vmt"] = gmod.GMA_StringFile([[
"VertexLitGeneric"
{
    "$basetexture" "quake2/q2_models"
    "$model" 1
}]]),
        ["materials/quake2/q2_models_unlit.vmt"] = gmod.GMA_StringFile([[
"UnLitGeneric"
{
    "$basetexture" "quake2/q2_models"
    "$model" 1
    "$vertexcolor" 1
    "$vertexalpha" 1
}]]),
        ["gamemodes/quake2/q2_models.txt"] = gmod.GMA_DiskFile("quake2_tex/modelatlas.dat"),
    })
    gmod.GMA_Mount("quake2_models")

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

    virtual["gamemodes/quake2/q2_mounted_sounds.txt"] = gmod.GMA_StringFile("OK")

    gmod.GMA_Write("quake2_sounds", virtual)
    gmod.GMA_Mount("quake2_sounds")

end

if not Q2_LOADED_PICS then
    quake2.PCX_LoadAtlas( "q2_pics", "q2_pics.txt" )
    Q2_LOADED_PICS = true
end

if not Q2_LOADED_MODELS then
    quake2.PCX_LoadAtlas( "q2_models", "q2_models.txt" )
    Q2_LOADED_MODELS = true
end

local function GetEntityTable(entities)

    local current = nil
    local lines = string.Explode("\n", entities)
    local entities = {}
    for _,v in ipairs(lines) do
        if v[1] == "{" then current = {}
        elseif v[1] == "}" then 
            entities[#entities+1] = current
            current = nil
        else
            local k,v = v:match([[%"([^%"]+)%"%s+%"([^%"]+)%"]])
            if k and v then current[k] = v end
        end
    end
    return entities

end

local function GetEntityClasses(entities)

    local classes = {}
    local counts = {}
    local mask = quake2.SPAWNFLAG_NOT_EASY + quake2.SPAWNFLAG_NOT_MEDIUM + quake2.SPAWNFLAG_NOT_HARD
    for _,v in ipairs(entities) do
        -- skip things that don't spawn in campaign
        if bit.band(tonumber(v.spawnflags or 0), mask) == mask then continue end
        if not counts[v.classname] then
            counts[v.classname] = 1
            classes[#classes+1] = v.classname
        else
            counts[v.classname] = counts[v.classname] + 1
        end
    end

    return classes, counts

end

local function GatherEntityFirsts(substr, docounts)

    substr = substr or ""
    local chrono = {
        "maps/base1.bsp",
        "maps/base2.bsp",
        "maps/base3.bsp",
        "maps/train.bsp",
        "maps/bunk1.bsp",
        "maps/ware1.bsp",
        "maps/ware2.bsp",
        "maps/jail1.bsp",
        "maps/jail2.bsp",
        "maps/jail3.bsp",
        "maps/jail4.bsp",
        "maps/jail5.bsp",
        "maps/security.bsp",
        "maps/mintro.bsp",
        "maps/mine1.bsp",
        "maps/mine2.bsp",
        "maps/mine3.bsp",
        "maps/mine4.bsp",
        "maps/fact1.bsp",
        "maps/fact2.bsp",
        "maps/fact3.bsp",
        "maps/power1.bsp",
        "maps/power2.bsp",
        "maps/cool1.bsp",
        "maps/waste1.bsp",
        "maps/waste2.bsp",
        "maps/waste3.bsp",
        "maps/biggun.bsp",
        "maps/hangar1.bsp",
        "maps/space.bsp",
        "maps/lab.bsp",
        "maps/hangar2.bsp",
        "maps/command.bsp",
        "maps/strike.bsp",
        "maps/city1.bsp",
        "maps/city2.bsp",
        "maps/city3.bsp",
        "maps/boss1.bsp",
        "maps/boss2.bsp",
    }

    local BSPLump = Struct({ UINT32.offset, UINT32.length })
    local BSPHeader = Struct({ UINT32.magic, UINT32.version, BSPLump.lump[19] })
    local hash = {}
    for _, path in ipairs(chrono) do
        local stream, base, size = quake2.PAK_Open(path)
        local bsp = BSPHeader.read(stream)
        local lseek = function(x, size)
            stream:Seek(base + bsp.lump[x+1].offset)
            return bsp.lump[x+1].length / (size or 1)
        end
        local _entities = stream:Read( lseek(LUMP_ENTITIES) )
        local entities = GetEntityTable(_entities)
        local classes, counts = GetEntityClasses(entities)
        MsgC(Color(180,200,255), path .. ":\n")
        for _, cl in ipairs(classes) do
            if not string.find(cl, substr) then continue end
            if not docounts then
                if not hash[cl] then
                    local converter = EntityClassGetConverter(cl)
                    if converter ~= nil then
                        MsgC(Color(232,145,235), " -" .. cl .. " ")
                        MsgC(Color(145,235,190), " > " .. tostring(converter) .. "\n")
                    else
                        MsgC(Color(255,0,0), " -" .. cl .. "\n")
                    end
                    hash[cl] = true
                end
            else
                hash[cl] = counts[cl]
            end
        end
        if docounts then
            for k,v in pairs(hash) do
                MsgC(Color(232,145,235), " -" .. k .. " x" .. v .. "\n")
            end
            hash = {}
        end
    end

end

concommand.Add("q2_print_firsts", function(p,c,a)
    GatherEntityFirsts(a[1] or "")
end)

concommand.Add("q2_print_counts", function(p,c,a)
    GatherEntityFirsts(a[1] or "", true)
end)

--ConvertPCX("env/*.pcx", {resample = false})
--ConvertWAL("textures/e1u1/dr02_1.wal")
ConvertWAL("textures/e1u1/wswall1_2.wal")

-- WAL CONVERSION TEST

--[[]]

hook.Add("HUDPaint", "gamma_test", function(arguments)
    --[[local gamma = 1.6
    local function boost(x)
        return math.pow(x/255, gamma) * 255
    end
    local function gcc(r,g,b,a)
        return boost(r), boost(g), boost(b), a
    end

    local pal = quake2.PCX_GetPalette()
    for i=1, 256 do
        local r,g,b,a = util.UnpackPix(pal[1+0xe0])
        surface.SetDrawColor( r, g, b, a )
        surface.DrawRect(10 * ((i-1) % 16), 10 * ( bit.band(i-1, 0xF0) / 16 ),10,10)

        local gr, gg, gb, ga = gcc(r,g,b,a)
        surface.SetDrawColor( gr, gg, gb, ga )
        surface.DrawRect(160 + 10 * ((i-1) % 16), 10 * ( bit.band(i-1, 0xF0) / 16 ),10,10)
    end]]

end)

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
            mount[filename] = gmod.GMA_StringFile(data)
        end
        mount["gamemodes/quake2/q2_mounted_entity_icons.txt"] = gmod.GMA_StringFile("OK")
        gmod.GMA_Write("quake2_entity_icons", mount)
        gmod.GMA_Mount("quake2_entity_icons")
        print("Icon capture took: " .. (SysTime() - s) * 1000)
    end

end)

if true then return end

local s = SysTime()
local models = {}
local files = quake2.PAK_List("models/*.md2")
for _,f in ipairs(files) do
    models[#models+1] = quake2.MD2_Load(f)
end
print( "Loaded all models in " .. (SysTime() - s) * 1000 .. "ms" )

local md2 = quake2.MD2_Load("models/monsters/boss3/jorg/tris.md2")
local t0 = CurTime()

hook.Add("PostDrawOpaqueRenderables", "draw_md2", function( depth, sky )

    local rate = 2
    local k = 1 + math.floor((CurTime() - t0) / rate ) % (#models-1)
    local f = math.fmod((CurTime() - t0) / rate, 1) * 24
    local m = models[ k ]
    local width = (m.maxs - m.mins).y
    for i=1, m.num_skins do
        m:Draw( Vector(0,width*(i-1),-m.mins.z), Angle(0,0,0), f, i-1 )
    end

    cam.Start2D()
    local y = 30
    draw.SimpleTextOutlined(m.path, "DermaLarge", 30, y, Color(72,182,226), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, Color(0,0,0))
    y = y + 30
    for k,sk in ipairs(m.skins) do
        draw.SimpleTextOutlined("[" .. k .. "]" .. sk, "DermaDefault", 40, y, Color(72,182,226), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 1, Color(0,0,0))
        y = y + 15
    end

    cam.End2D()

end)

local vheight = ScrH()/2
local vwidth = math.floor( vheight * (ScrW() / ScrH()) )

print(vwidth, vheight)

local rt = irt.New("q2_player_hud", vwidth, vheight)
:EnablePointSample(true)
:EnableDepth(false)
:SetAlphaBits(8)

local hudmtx = Matrix()
hudmtx:SetScale( Vector( ScrW() / vwidth, ScrH() / vheight ) )

hook.Add("PreRender", "hud_render", function()

    render.PushRenderTarget(rt:GetTarget())

        cam.Start2D()

        render.OverrideAlphaWriteEnable( true, true )
        render.Clear(0,0,0,0)

        --cam.PushModelMatrix(hudmtx)
        surface.SetDrawColor(255,255,255,255)
        for i=0, 9 do
            quake2.PCX_AtlasDraw(i*15,vheight-24,"q2_pics","pics/num_" .. i)
        end
        --cam.PopModelMatrix()
        render.OverrideAlphaWriteEnable( false )

        cam.End2D()

    render.PopRenderTarget()

end)

hook.Add("HUDPaint", "hudtest", function(arguments)




    surface.SetDrawColor(255,255,255,255)
    surface.SetMaterial( rt:GetUnlitMaterial() )
    surface.DrawTexturedRect(0,0,ScrW(),ScrH())

end)