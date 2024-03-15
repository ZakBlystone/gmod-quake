module("quake2", package.seeall)

if SERVER then return end

local svc_strings = {
    [0] = "svc_bad",
    [1] = "svc_muzzleflash",
    [2] = "svc_muzzleflash2",
    [3] = "svc_temp_entity",
    [4] = "svc_layout",
    [5] = "svc_inventory",
    [6] = "svc_nop",
    [10] = "svc_print",
    [13] = "svc_configstring",
    [15] = "svc_centerprint",
    [17] = "svc_playerinfo",
}

net.Receive("q2_message", function(len)

    local cmd = MSG_ReadByte()

    if cmd == svc_centerprint then
        local str = MSG_ReadString()
        --LocalPlayer():ChatPrint("C: '" .. str .. "'")
        SCR_CenterPrint( str )
        return
    elseif cmd == svc_temp_entity then
        CL_ParseTEnt()
        return
    elseif cmd == svc_muzzleflash then
        CL_AddMuzzleFlash()
        return
    elseif cmd == svc_muzzleflash2 then
        CL_AddMuzzleFlash2()
        return
    elseif cmd == svc_playerinfo then
        CL_ParsePlayerInfo()
        return
    elseif cmd == svc_layout then
        local s = MSG_ReadString()
        level.layout = s
        return
    end

    print( "Unhandled MSG: " .. tostring( svc_strings[cmd] ) .. " : " .. cmd )

end)