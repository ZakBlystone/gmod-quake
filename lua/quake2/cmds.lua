module("quake2", package.seeall)

IN_Q2INV_PREV = 0x1p29
IN_Q2INV_NEXT = 0x1p30
IN_Q2INV_USE = 0x1p31

if SERVER then

    function SelectNextItem(ent, itflags)

        if not IsValid(ent) then return end

        local cl = ent.client
        for i=1, MAX_ITEMS do
            local index = 1 + ((cl.pers.selected_item - 1) + i) % MAX_ITEMS
            if cl.pers.inventory[index] == nil or cl.pers.inventory[index] <= 0 then
                continue
            end

            local it = item_table[index]
            if not it.use then continue end
            if bit.band(it.flags, itflags) == 0 then continue end

            cl.pers.selected_item = index
            return
        end

        cl.pers.selected_item = 0

    end

    function SelectPrevItem(ent, itflags)

        if not IsValid(ent) then return end

        local cl = ent.client
        for i=1, MAX_ITEMS do
            local index = 1 + ((cl.pers.selected_item - 1) - i) % MAX_ITEMS
            if cl.pers.inventory[index] == nil or cl.pers.inventory[index] <= 0 then
                continue
            end

            local it = item_table[index]
            if not it.use then continue end
            if bit.band(it.flags, itflags) == 0 then continue end

            cl.pers.selected_item = index
            return
        end

        cl.pers.selected_item = 0

    end

    function ValidateSelectedItem(ent)

        if not IsValid(ent) then return end

        local cl = ent.client
        if cl.pers.inventory[cl.pers.selected_item] and cl.pers.inventory[cl.pers.selected_item] > 0 then
            print("SELECTED ITEM STILL OK")
            return
        end

        SelectNextItem(ent, 0xFFFFFFFF)

    end

    function Cmd_InvUse_f(ent)

        ValidateSelectedItem(ent)

        local cl = ent.client
        if cl.pers.selected_item <= 0 then
            print("No item to use.")
            return
        end

        local item = item_get_by_index( cl.pers.selected_item )

        if not item.use then
            print("Item is not usable.")
            return
        end

        item.use(ent, item)

    end

    hook.Remove("StartCommand", "q2_keyinput")
    hook.Add("SetupMove", "q2_keyinput", function(ply, mv, cmd)
    
        if mv:KeyPressed(IN_Q2INV_PREV) then
            print("INV PREV")
            SelectPrevItem(ply, 0xFFFFFFFF)
        elseif mv:KeyPressed(IN_Q2INV_NEXT) then
            print("INV NEXT")
            SelectNextItem(ply, 0xFFFFFFFF)
        elseif mv:KeyPressed(IN_Q2INV_USE) then
            print("INV USE")
            Cmd_InvUse_f(ply)
        end

    end)

    local skills = {
        ["easy"] = SKILL_EASY,
        ["medium"] = SKILL_MEDIUM,
        ["hard"] = SKILL_HARD,
        ["nightmare"] = SKILL_HARDPLUS,
    }

    concommand.Add("q2_newgame", function(p,c,a)
    
        print("NEW GAME: " .. table.concat(a, ","))

        session_reset()
        
        local skill = skills[a[1]] or SKILL_EASY

        local session = session_get()
        session.skill = skill

        level_change_map("base1")

    end)

    concommand.Add("q2_loadslot", function(p,c,a)
    
        local slot = tonumber(a[1])
        if slot == nil then return end

        level_load_game(slot)

    end)

    concommand.Add("q2_saveslot", function(p,c,a)
    
        local slot = tonumber(a[1])
        if slot == nil then return end

        level_save_game(slot)

    end)

end


if CLIENT then

    local latch_view_angle = Angle()
    local last_alive_time = 0

    hook.Remove("Tick", "q2_keyinput_tick")
    hook.Add("CreateMove", "q2_keyinput_tick", function(cmd)

        if M_MenuIsOpen() then
            cmd:ClearButtons()
            cmd:ClearMovement()
            cmd:SetViewAngles(latch_view_angle)
            return true
        else
            latch_view_angle = cmd:GetViewAngles()
        end

        if LocalPlayer():Alive() == false then
            if cmd:KeyDown(IN_ATTACK) then
                if SysTime() - last_alive_time > 2 then
                    if not M_MenuIsOpen() then
                        M_OpenMenu("m_loadgame")
                    end
                end
                cmd:ClearButtons()
                return true
            end
        else
            last_alive_time = SysTime()
        end

        if not gui.IsConsoleVisible() then

            --print("CL TICK")
            local enter_trapped = M_IsKeyTrapped(KEY_ENTER)
            if input.IsKeyDown(KEY_LBRACKET) then
                --print("INV PREV")
                cmd:AddKey(IN_Q2INV_PREV)
            elseif input.IsKeyDown(KEY_RBRACKET) then
                --print("INV NEXT")
                cmd:AddKey(IN_Q2INV_NEXT)
            elseif input.IsKeyDown(KEY_ENTER) then
                --print("INV USE")
                if not enter_trapped then
                    cmd:AddKey(IN_Q2INV_USE)
                end
            end

        end

    end)

end