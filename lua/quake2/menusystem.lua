module("quake2", package.seeall)

if SERVER then return end

local menu_names = {
    "m_main_game",
    --"m_main_multiplayer",
    "m_main_options",
    "m_main_video",
    "m_main_quit",
}

local menu_state = {
    cursor = 0,
    scale = 1,
}

local function M_DrawCursor(x,y,f)

    local scale = menu_state.scale
    quake2.PCX_AtlasDraw(x * scale, y * scale,"q2_pics","m_cursor" .. f, scale)

end

function M_Main_Draw(state)

    local scale = menu_state.scale
    local widest = 0
    local total_height = 0
    for _,v in ipairs(menu_names) do
        local w,h = PCX_AtlasSize("q2_pics", v)
        widest = math.max(widest, w)
        total_height = total_height + (h + 12)
    end

    local ystart = state.vidheight / (2 * scale) - 110
    local xoffset = (state.vidwidth / scale - widest + 70) / 2

    for k,v in ipairs(menu_names) do
        local selected = (k == menu_state.cursor+1) and "_sel" or ""
        quake2.PCX_AtlasDraw(xoffset * scale, (ystart + (k-1) * 40 + 13) * scale,"q2_pics",v .. selected,scale)
    end

    M_DrawCursor(xoffset-25, ystart + menu_state.cursor * 40 + 11, math.floor(RealTime() * 10) % 15)

    local w,h = PCX_AtlasSize("q2_pics", "m_main_plaque")
    quake2.PCX_AtlasDraw((xoffset-30-w) * scale, ystart * scale,"q2_pics","m_main_plaque", scale)
    quake2.PCX_AtlasDraw((xoffset-30-w) * scale, (ystart + h + 5) * scale,"q2_pics","m_main_logo", scale)

end

function M_MenuIsOpen()

    return false

end

function M_MenuSystem_Draw(state)

    --surface.SetDrawColor(0,0,0,200)
    --surface.DrawRect(0,0,state.vidwidth,state.vidheight)

    surface.SetDrawColor(255,255,255)

    M_Main_Draw(state)

end