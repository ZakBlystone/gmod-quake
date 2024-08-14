module("quake2", package.seeall)

--if true then return end
if SERVER then return end

local str_byte = string.byte
local lshift, rshift, band, bor = bit.lshift, bit.rshift, bit.band, bit.bor

local function ReadAudioFrame(cin, out_sampledata)

    local f = cin.handle
    local command = f:ReadULong()
    if command == 1 then f:Seek(f:Tell() + 768) end
    if command == 2 then return false end
    if command > 2 then error("MALFORMED AUDIO FRAME") return false end

    local size = f:ReadULong()
    f:Seek(f:Tell() + size)

    -- Grab audio samples
    local s_start = math.floor(cin.frame * cin.samplerate / 14)
    local s_end = math.floor((cin.frame + 1) * cin.samplerate / 14)
    local s_count = s_end - s_start
    local samples = f:Read(s_count * cin.samplewidth * cin.channels)
    cin.numsamples = cin.numsamples + s_count
    out_sampledata[#out_sampledata+1] = samples

    cin.frame = cin.frame + 1

    return true

end

local function color_boost(x)
    return math.pow(x/255, 1/GAMMA_CORRECTION) * 255
end
local function ReadFrame(cin)

    local f = cin.handle
    local command = f:ReadULong()
    --print("CMD: " .. command)

    if command == 1 then 
        local pal = f:Read(768) 
        for i=0, 255 do
            local r,g,b = str_byte(pal, 1+(i*3), 1+(i*3) + 2)
            cin.palette[1+(i*3)] = color_boost(r)
            cin.palette[2+(i*3)] = color_boost(g)
            cin.palette[3+(i*3)] = color_boost(b)
        end
    end
    if command == 2 then return false end

    local size = f:ReadULong()
    --print("SIZE: " .. size)

    if command > 2 then error("MALFORMED FRAME") return false end

    -- Read compressed data
    local compressed = f:Read(size)

    -- Skip audio samples
    local s_start = math.floor(cin.frame * cin.samplerate / 14)
    local s_end = math.floor((cin.frame + 1) * cin.samplerate / 14)
    local s_count = s_end - s_start
    f:Seek(f:Tell() + s_count * cin.samplewidth * cin.channels)

    -- Decode Huffman-compressed data
    local a,b,c,d = str_byte(compressed, 1, 4)
    local ccount = a + b*0x100 + c*0x10000 + d*0x1000000
    local nodenum = cin.nodecounts[0]
    local nodebase = -512
    local pnodes = nodebase
    local pixel = 1
    for i=1, 100000 do
        if ccount == 0 then break end
        local byte = str_byte(compressed, i+4)

        for j=1, 8 do
            if nodenum < 256 then
                pnodes = nodebase + lshift(nodenum, 9)

                -- write pixel
                local idx = 1 + nodenum * 3
                local r,g,b = cin.palette[idx], cin.palette[idx+1], cin.palette[idx+2]
                cin.pixels[pixel] = util.PackPix(r,g,b,255)
                pixel = pixel + 1

                ccount = ccount - 1
                if ccount == 0 then break end
                nodenum = cin.nodecounts[nodenum]
            end

            nodenum = cin.nodes[pnodes + nodenum*2 + band(byte,1)]
            byte = rshift(byte, 1)
        end
    end

    cin.frame = cin.frame + 1

    return true

end

local function SmallestNode1(h_used, h_count, numnodes)

    local best = 9999999
    local bestnode = -1

    for i=0, numnodes-1 do
        if h_used[i] then continue end
        if h_count[i] == 0 then continue end
        if h_count[i] < best then
            best = h_count[i]
            bestnode = i
        end
    end

    if bestnode == -1 then return -1 end
    h_used[bestnode] = true
    return bestnode

end

local function LoadCinematic(filename)

    local f = file.Open(filename, "rb", "DATA")
    if f == nil then return nil end

    local cin = {
        width = f:ReadULong(),
        height = f:ReadULong(),
        samplerate = f:ReadULong(),
        samplewidth = f:ReadULong(),
        channels = f:ReadULong(),
        palette = {},
        nodes = {},
        nodecounts = {},
        pixels = {},
        handle = f,
        numsamples = 0,
        frame = 0,
    }

    local hufftable = f:Read(65536)

    for i=1, 65536 * 2 do cin.nodes[i] = 0 end
    cin.pixels = util.AllocTex(cin.width, cin.height)

    --print("CIN: " .. cin.width .. "x" .. cin.height .. " @ " .. cin.samplerate .. " x " .. cin.samplewidth .. ":" .. cin.channels)

    -- Init Huffman table
    for p = 0, 255 do

        local h_used, h_count = {}, {}
        for j = 0, 255 do h_count[j] = str_byte(hufftable, 1 + p * 256 + j) end

        local numnodes = 256
        while numnodes ~= 511 do
            local idx = ((p * 256) + (numnodes - 256)) * 2

            cin.nodes[idx] = SmallestNode1(h_used, h_count, numnodes)
            if cin.nodes[idx] == -1 then break end
            cin.nodes[idx+1] = SmallestNode1(h_used, h_count, numnodes)
            if cin.nodes[idx+1] == -1 then break end

            h_count[numnodes] = h_count[cin.nodes[idx]] + h_count[cin.nodes[idx+1]]
            numnodes = numnodes + 1
        end

        cin.nodecounts[p] = numnodes - 1

    end

    local frame_start = cin.handle:Tell()

    local s_sampledata = {}
    for i=1, 100000 do
        if not ReadAudioFrame(cin, s_sampledata) then break end
    end

    cin.frame = 0

    --print("Loaded: " .. #s_sampledata .. " audio sample chunks")

    local wave_filename = filename:gsub(".cin",".wav")
    if true then
        local wave = file.Open(wave_filename, "wb", "DATA")
        if wave then
            wave:WriteULong(0x46464952)
            wave:WriteULong(36 + cin.channels * cin.numsamples * cin.samplewidth)
            wave:WriteULong(0x45564157)
            wave:WriteULong(0x20746d66)
            wave:WriteULong(16)
            wave:WriteUShort(1)
            wave:WriteUShort(cin.channels)
            wave:WriteULong(cin.samplerate)
            wave:WriteULong(cin.channels * cin.samplerate * cin.samplewidth)
            wave:WriteUShort(cin.channels * cin.samplewidth)
            wave:WriteUShort(cin.samplewidth * 8)
            wave:WriteULong(0x61746164)
            wave:WriteULong(cin.channels * cin.numsamples * cin.samplewidth)
            for _, chunk in ipairs(s_sampledata) do wave:Write(chunk) end
            wave:Close()
        end
    end

    cin.handle:Seek(frame_start)

    ReadFrame(cin)

    sound.PlayFile("data/" .. wave_filename, "noplay", function( channel, errcode, errstr )
        if IsValid(channel) then cin.channel = channel end
    end)

    --f:Close()
    
    return cin

end

local cin = nil
local cin_name = nil
local cin_finished = false

local cvar_novids = CreateConVar("q2_novids", "0", FCVAR_ARCHIVE, "Disable cinematics")

function SCR_PlayCinematic(name)

    if cvar_novids:GetBool() then
        hook.Run("Quake2CinematicComplete", cin_name, false)
        return
    end

    M_CloseMenu()

    cin = LoadCinematic(Q2PATH_BASEQ2 .. "video/" .. name .. ".cin")
    cin_name = name
    cin_finished = false

    if not cin then
        hook.Run("Quake2CinematicComplete", cin_name, false)
    end

end

function SCR_IsPlayingCinematic()

    return cin ~= nil and not cin_finished

end

concommand.Add("q2_playvid", function(p,c,a)

    local name = a[1]
    SCR_PlayCinematic(name)

end)

local draw_rect = surface.DrawRect
local draw_set_color = surface.SetDrawColor
local unpack_pix = util.UnpackPix
local frame = 0

local rtx = GetRenderTarget("cin_rtx", 512, 256)
local rtx_blit = GetRenderTarget("cin_rtx_blit", 512, 256)
local rtx_mat = CreateMaterial("cin_rtx_mat", "UnlitGeneric", {
    ["$basetexture"] = "cin_rtx_blit",
    ["$vertexcolor"] = 1,
})

local num_fields = 10
local fields_drawn = 0
local function DrawFrame()

    local field = frame % num_fields
    frame = frame + 1
    fields_drawn = fields_drawn + 1

    local wx = 1
    for y = 0, 240-1 do
        if y % num_fields ~= field then continue end
        for x = 0, 320-1 do

            local pel = 1 + (y * 320 + x)
            local pix = cin.pixels[pel]
            local r,g,b,a = unpack_pix(pix)
            draw_set_color(r,g,b,a)
            draw_rect((x*wx),(y*wx),wx,wx)

        end
    end

end

hook.Add("HUDPaint", "test_cin", function()

    if cin == nil or not IsValid(cin.channel) then return end
    if cin_finished then 
        cin = nil
        hook.Run("Quake2CinematicComplete", cin_name, true)
        return 
    end

    if cin.channel:GetState() == GMOD_CHANNEL_STOPPED and not cin.started then
        cin.channel:Play()
        cin.started = true
    end

    local want_frame = math.ceil(cin.channel:GetTime() * 14)
    local frame_queued = (want_frame + 1) > cin.frame


    render.SetColorMaterial()
    surface.SetDrawColor(0,0,0,255)
    surface.DrawRect(0,0,ScrW(),ScrH())

    render.PushRenderTarget(rtx, 0, 0, 512, 256)
    cam.Start2D()

    DrawFrame()
    while frame_queued and fields_drawn < num_fields do
        --print("draw dropped fields: " .. (num_fields - fields_drawn))
        DrawFrame()
    end

    cam.End2D()
    render.PopRenderTarget()

    if frame_queued then
        render.CopyTexture(rtx, rtx_blit)
        --render.ClearRenderTarget(rtx, Color(0,0,0))
        fields_drawn = 0

        if not ReadFrame(cin) then
            cin_finished = true
        end
    end

    local w = ScrW()
    local h = ScrH()
    local aspect = cin.width / cin.height
    local cx = 0
    local cy = 0
    local cw = w
    local ch = h
    local pad = 20

    if w > h then
        cw,ch = h*aspect-pad,h-pad
    else
        cw,ch = w*aspect-pad,w-pad
    end

    cx = (w-cw)/2
    cy = (h-ch)/2

    surface.SetMaterial(rtx_mat)
    surface.SetDrawColor(255,255,255,255)
    surface.DrawTexturedRectUV(cx,cy,cw,ch,0,0,(cin.width/512), (cin.height/256))


end)