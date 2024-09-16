module("quake2", package.seeall)

if SERVER then return end

function Con_NeedsRender()

    local header = GetGlobal2String("q2_con_header")
    local status = GetGlobal2String("q2_con_status")
    if header == "" then return false end

    return true

end

function Con_DrawConsole(state)

    local header = GetGlobal2String("q2_con_header")
    local status = GetGlobal2String("q2_con_status")
    if header == "" then return end

    local frac = 0.25
    local lines = 32 --state.vidheight * frac
    local scale = 1
    PCX_AtlasDrawScaled(0, -state.vidheight + lines, state.vidwidth, state.vidheight, "q2_pics","conback")

    state:draw_hud_string_scaled(tostring(header), 4, lines - 24, 0, 0x80, 1)
    state:draw_hud_string_scaled(tostring(status), 4, lines - 16, 0, 0, 1)

end