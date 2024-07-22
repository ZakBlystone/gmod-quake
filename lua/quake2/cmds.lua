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

end


if CLIENT then

    hook.Remove("Tick", "q2_keyinput_tick")
    hook.Add("CreateMove", "q2_keyinput_tick", function(cmd)

        --print("CL TICK")
        if input.IsKeyDown(KEY_LBRACKET) then
            --print("INV PREV")
            cmd:AddKey(IN_Q2INV_PREV)
        elseif input.IsKeyDown(KEY_RBRACKET) then
            --print("INV NEXT")
            cmd:AddKey(IN_Q2INV_NEXT)
        elseif input.IsKeyDown(KEY_ENTER) then
            --print("INV USE")
            cmd:AddKey(IN_Q2INV_USE)
        end


    end)

end