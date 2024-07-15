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

            file.CreateDir("quake2")
            local msg = {
                "Quake2 content missing",
                "Copy .pak files from from 'quake2/baseq2' into 'garrysmod/data/quake2' folder",
                "and then press Retry",
                "",
                "You can also copy the 'video' folder over if you want cutscenes to work.",
            }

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
                    for k,v in ipairs(msg) do
                        local y = ScrH()/2 - count * 30 + (k-1) * 30
                        draw.SimpleText(v, "DermaLarge", ScrW()/2, y, 
                        Color(255,255,255), 
                        TEXT_ALIGN_CENTER, 
                        TEXT_ALIGN_CENTER)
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
                quake2.SCR_PlayCinematic("idlog")
            end

        end

    end
    TryMountWithUI()

end