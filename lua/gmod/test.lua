module("gmod", package.seeall)

local function list_q2_maps()

    quake2.PAK_Load("pak0.pak")
    local maps = quake2.PAK_List("*.bsp")
    for _, map in ipairs(maps) do
        MsgC(Color(80,180,255), tostring(map) .. "\n")
    end

end

if SERVER then

    function sv_execute_map_switch(map, transcode_if_missing)

        local key = file.Read("gamemodes/quake2/mk_" .. map .. ".txt", "GAME")
        if key then 
            map = map .. "_" .. key
        else
            if transcode_if_missing then
                sv_transcode_q2_map(map, true)
            end
            return
        end

        RunConsoleCommand("changelevel", map)

    end

    function sv_transcode_q2_map(qmap, mount, callback, out_files)

        qmap = qmap or "base1"
        co_request_stop = false

        local co = coroutine.create( function()

            SetGlobal2String("q2_con_header", "Transcode: " .. tostring(qmap) .. ".bsp")

            coroutine.yield("Loading Quake2 BSP: " .. qmap .. ".bsp")
            quake2.PAK_Load("pak0.pak")
            quake2.PCX_Load( "pics/colormap.pcx", true )
            local src_map = quake2.BSP_Load("maps/" .. qmap .. ".bsp", true)
            if src_map then print("bsp loaded") else print("bsp not found") return end

            local compiled = gmod.Transcode_Quake2( src_map, qmap, true )
            print("Compiled: " .. bit.rshift(#compiled, 10) .. "kb" )

            local pixels = {}
            local thumb = nil
            local rc = MapRaycaster(src_map):SetupCamera()
            rc:RenderMapIcon(0,0,128,128,pixels)
            local thumb = PNG_Write( pixels, 128, 128 )
            file.Write("thumb_test.png", thumb)

            local ain = "\x25\0\0\0\x7B\x0A\x22\x77\0\0\0\0\0\0\0\0"
            local crc = tonumber( util.CRC(compiled) )
            local key = util.BaseEncode( crc, util.LUT_ALPHANUMLC )

            if mount then

                gmod.GMA_Write(qmap, {
                    ["maps/graphs/" .. qmap .. "_" .. key .. ".ain"] = ain,
                    ["maps/" .. qmap .. "_" .. key .. ".bsp"] = compiled,
                    ["gamemodes/quake2/mk_" .. qmap .. ".txt"] = key,
                    ["maps/thumb/" .. qmap .. "_" .. key .. ".png"] = thumb,
                }, true)

                sv_execute_map_switch(qmap)

            elseif out_files then

                out_files["maps/graphs/" .. qmap .. "_" .. key .. ".ain"] = ain
                out_files["maps/" .. qmap .. "_" .. key .. ".bsp"] = compiled
                out_files["gamemodes/quake2/mk_" .. qmap .. ".txt"] = key
                out_files["maps/thumb/" .. qmap .. "_" .. key .. ".png"] = thumb

            end

        end)
        
        local hiber_think = GetConVar("sv_hibernate_think"):GetBool()
        if not hiber_think then 
            RunConsoleCommand("sv_hibernate_think", "1")
        end

        local co_state = nil
        local co_state_str = "Loading"
        local co_wait = 0
        local co_success = false
        hook.Add("Tick", "transcode_coroutine", function()

            if co_wait == 0 then
                co_success, co_state = coroutine.resume(co)
            else
                co_wait = math.max(co_wait - FrameTime(), 0)
            end
            if type(co_state) == "string" then
                co_state_str = co_state
                print(co_state_str)
            elseif type(co_state) == "number" then
                co_wait = co_state
                co_state = nil
            end

            SetGlobal2String("q2_con_status", tostring(co_state_str))

            if not co_success and callback then callback(false) end
            if coroutine.status(co) == "dead" or co_request_stop then
                if not hiber_think then 
                    RunConsoleCommand("sv_hibernate_think", "0")
                end
                hook.Remove("Tick", "transcode_coroutine")
                SetGlobal2String("q2_con_header", "")
                SetGlobal2String("q2_con_status", "")
                if callback then callback(true) end
                return
            end

        end)

    end

    concommand.Add("sv_transcode_all_gma", function(p,c,a)
        local maps = quake2.PAK_List("*.bsp")
        for k, map in ipairs(maps) do
            maps[k] = string.match(map, "^maps/([%w%d]+)%.bsp")
        end
        local files = {}
        local function Process(b)
            if b and #maps > 0 then
                local m = maps[1]
                table.remove(maps, 1)
                MsgC(Color(255,100,255), string.rep("*", 25) .. "\n")
                MsgC(Color(255,100,255), "Transcode map: " .. m .. " " .. #maps .. " remaining\n")
                MsgC(Color(255,100,255), string.rep("*", 25) .. "\n")

                sv_transcode_q2_map(m, false, function(b)
                    Process(b)
                end, files)
            else
                gmod.GMA_Write("quake2/server_maps", files, false, true, "Quake II Precompiled Maps")
            end
        end
        Process(true)
    end)

    concommand.Add("q2_changelevel", function(p,c,a)
        if not a[1] then return end
        sv_execute_map_switch(a[1], true)
    end)

    concommand.Add("sv_transcode", function(p,c,a)
        if not a[1] then list_q2_maps() return end
        sv_transcode_q2_map(a[1], true)
    end)

    concommand.Add("sv_transcode_test", function(p,c,a)
        if not a[1] then list_q2_maps() return end
        sv_transcode_q2_map(a[1], false)
    end)

    if game.SinglePlayer() then

        util.AddNetworkString("__mapswitch")
        net.Receive("__mapswitch", function(len, ply)
            local map = net.ReadString()
            if not ply:IsAdmin() then
                print(tostring(ply) .. " has finished converting map: " .. map)
                return
            end

            sv_execute_map_switch(map)
        end)

    end

else

    co_request_stop = false
    concommand.Add("transcode_stop", function()
        co_request_stop = true
    end)

    function cl_transcode_q2_map(qmap, mount, callback)

        qmap = qmap or "base1"
        co_request_stop = false

        local co = coroutine.create( function()

            coroutine.yield("Loading Quake2 BSP: " .. qmap .. ".bsp")
            quake2.PAK_Load("pak0.pak")
            quake2.PCX_Load( "pics/colormap.pcx", true )
            local src_map = quake2.BSP_Load("maps/" .. qmap .. ".bsp", true)
            if src_map then print("bsp loaded") else print("bsp not found") return end

            local compiled = gmod.Transcode_Quake2( src_map, qmap )
            print("Compiled: " .. bit.rshift(#compiled, 10) .. "kb" )

            local pixels = {}
            local thumb = nil
            local rc = MapRaycaster(src_map):SetupCamera()
            rc:RenderMapIcon(0,0,128,128,pixels)
            local thumb = PNG_Write( pixels, 128, 128 )
            file.Write("thumb_test.png", thumb)

            if mount then
                local ain = "\x25\0\0\0\x7B\x0A\x22\x77\0\0\0\0\0\0\0\0"
                local crc = tonumber( util.CRC(compiled) )
                local key = util.BaseEncode( crc, util.LUT_ALPHANUMLC )
                gmod.GMA_Write(qmap, {
                    ["maps/graphs/" .. qmap .. "_" .. key .. ".ain"] = ain,
                    ["maps/" .. qmap .. "_" .. key .. ".bsp"] = compiled,
                    ["gamemodes/quake2/mk_" .. qmap .. ".txt"] = key,
                    ["maps/thumb/" .. qmap .. "_" .. key .. ".png"] = thumb,
                }, true)

                -- don't do the map switch
                --player.GetAll()[1]:ConCommand("changelevel " .. qmap)
                --net.Start("__mapswitch")
                --net.WriteString(qmap)
                --net.SendToServer()
            end

        end)
        
        local co_state = nil
        local co_state_str = "Loading"
        local co_wait = 0
        local co_success = false
        hook.Add("DrawOverlay", "build_overlay", function()

            if co_wait == 0 then
                co_success, co_state = coroutine.resume(co)
            else
                co_wait = math.max(co_wait - FrameTime(), 0)
            end
            if type(co_state) == "string" then
                co_state_str = co_state
                print(co_state_str)
            elseif type(co_state) == "number" then
                co_wait = co_state
                co_state = nil
            end

            surface.SetDrawColor(0,0,0,180)
            surface.DrawRect(0,0,ScrW(),ScrH())
            draw.SimpleText(tostring(co_state_str), "DermaLarge", ScrW()/2, ScrH()/2, Color(255,255,255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if not co_success and callback then callback(false) end
            if coroutine.status(co) == "dead" or co_request_stop then
                hook.Remove("DrawOverlay", "build_overlay")
                if callback then callback(true) end
                return
            end

        end)

    end

    concommand.Add("cl_transcode_test_all", function(p,c,a)
        local maps = quake2.PAK_List("*.bsp")
        for k, map in ipairs(maps) do
            maps[k] = string.match(map, "^maps/([%w%d]+)%.bsp")
        end
        local function Process(b)
            if b and #maps > 0 then
                local m = maps[1]
                table.remove(maps, 1)
                MsgC(Color(255,100,255), string.rep("*", 25) .. "\n")
                MsgC(Color(255,100,255), "Transcode map: " .. m .. " " .. #maps .. " remaining\n")
                MsgC(Color(255,100,255), string.rep("*", 25) .. "\n")
                cl_transcode_q2_map(m, false, Process)
            end
        end
        Process(true)
    end)

    concommand.Add("cl_transcode_test", function(p,c,a)
        if not a[1] then list_q2_maps() return end
        cl_transcode_q2_map(a[1], false)
    end)

    --[[concommand.Add("transcode", function(p,c,a)
        if not a[1] then list_q2_maps() return end
        cl_transcode_q2_map(a[1], true)
    end)]]

end

Q2_CONTENT_MOUNTED = false

local function TryMount()
    local b,e = pcall(GenerateAndMountContent_Quake2)
    if not b then 
        print("Error mounting content: " .. tostring(e))
        hook.Run("Quake2ContentFailedToMount")
    else
        Q2_CONTENT_MOUNTED = true
        hook.Run("Quake2ContentMounted")
    end
end

if SERVER then

    concommand.Add("q2_sv_retry_mount", TryMount)
    TryMount()
    return

else

    function TryMountWithUI()

        TryMount()

        if not Q2_CONTENT_MOUNTED then

            surface.CreateFont("Q2ContentMsg", {
                font = "Courier New",
                size = 24,
                weight = 400,
                antialias = true,
            })

            local msg = {
                "Quake2 content missing...",
                "",
                "1. Locate your Quake II installation",
                "2. Copy the 'baseq2' folder",
                "3. Paste it into 'garrysmod/data/quake2'",
                "4. Click 'Retry'",
            }

            surface.SetFont("Q2ContentMsg")
            local max_width = 0
            for i=2, #msg do
                local w,h = surface.GetTextSize(msg[i])
                max_width = math.max(w, max_width)
            end

            gui.EnableScreenClicker(true)

            if IsValid(G_CONTENT_MSG_PNL) then G_CONTENT_MSG_PNL:Remove() end
            local tbl = vgui.RegisterTable({
                Init = function(self)
                    self:SetSize(ScrW(), ScrH())
                    self:SetKeyboardInputEnabled(true)
                    self:SetMouseInputEnabled(true)

                    self.opts = vgui.Create("EditablePanel", self)

                    local btn0 = vgui.Create("DButton", self.opts)
                    btn0:SetText("Retry")
                    btn0:SizeToContentsX(32)
                    btn0:SizeToContentsY(16)
                    btn0:Dock(TOP)
                    btn0.DoClick = function()
                        LocalPlayer():ConCommand("q2_sv_retry_mount")
                        TryMountWithUI()
                    end

                    local btn1 = vgui.Create("DButton", self.opts)
                    btn1:SetText("Disconnect")
                    btn1:SizeToContentsX(32)
                    btn1:SizeToContentsY(16)
                    btn1:Dock(BOTTOM)
                    btn1.DoClick = function()
                        LocalPlayer():ConCommand("disconnect")
                    end
                    self.opts:SetSize(200,100)
                    self.fade = 0
                end,
                PerformLayout = function(self, w, h)
                    self.opts:SetPos((w-self.opts:GetWide())/2,h*0.8)
                end,
                Paint = function(self, w, h)
                    self.fade = self.fade + FrameTime()
                    local f0 = math.Clamp(self.fade, 0, 1)
                    surface.SetDrawColor(45 + (1-f0) * 50,51,50)
                    surface.DrawRect(0,0,w,h)

                    local count = #msg
                    local offx = 0
                    for k,v in ipairs(msg) do
                        local head = (k == 1)
                        local y = ScrH()/2 - count * 30 + (k-1) * 30
                        local w,h = draw.SimpleText(v, 
                        head and "DermaLarge" or "Q2ContentMsg", 
                        ScrW()/2 - offx, y, 
                        Color(255,255,255), 
                        head and TEXT_ALIGN_CENTER or TEXT_ALIGN_LEFT, 
                        TEXT_ALIGN_CENTER)
                        if head then offx = max_width/2 end
                    end
                end,
            }, "EditablePanel")
            G_CONTENT_MSG_PNL = vgui.CreateFromTable(tbl)

        else

            gui.EnableScreenClicker(false)
            if IsValid(G_CONTENT_MSG_PNL) then
                G_CONTENT_MSG_PNL:Remove()
            end

            if game.GetMap() == "quake2_start" and not Q2_FIRST_MOUNTED then
                Q2_FIRST_MOUNTED = true
                hook.Add("Quake2CinematicComplete", "q2_cin2menu", function()
                    quake2.M_OpenMenu()
                    hook.Remove("Quake2CinematicComplete", "q2_cin2menu")
                end)

                hook.Add("HUDPaint", "q2_wait_for_paint", function()
                    hook.Remove("HUDPaint", "q2_wait_for_paint")
                    quake2.SCR_PlayCinematic("idlog")
                end)
            end

        end

    end
    TryMountWithUI()

end