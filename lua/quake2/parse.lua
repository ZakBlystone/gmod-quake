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
}

net.Receive("q2_message", function(len)

    local cmd = MSG_ReadByte()

    if cmd == svc_temp_entity then
        CL_ParseTEnt()
        return
    end

    print( "Unhandled MSG: " .. tostring( svc_strings[cmd] ) )

end)