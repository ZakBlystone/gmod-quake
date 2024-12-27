module("quake2", package.seeall)

local cvar_allow_backout = CreateConVar("q2_debug_backout", "0", bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED) )

if SERVER then return end

local menu_scale = 1
local menu_stack = {}
local menu_pages = {}

local menu_names = {
    "m_main_game",
    "m_main_multiplayer",
    "m_main_options",
    "m_main_video",
    "m_main_quit",
}

local menu_enabled = {
    true,
    false,
    false,
    false,
    true,
}

local function M_MenuSound(snd)

    sound.PlayFile("sound/" .. snd, "mono", function(chan) end)

end

local function M_Banner(state, name)

    local scale = menu_scale
    local w,h = PCX_AtlasSize("q2_pics", name)
    PCX_AtlasDraw((state.vidwidth - w*scale) / 2, (state.vidheight / 2) - 110 * scale,"q2_pics",name, scale)

end

local function M_DrawCursor(x,y,f)

    local scale = menu_scale
    PCX_AtlasDraw(x * scale, y * scale,"q2_pics","m_cursor" .. f, scale)

end

function M_Main_Draw(state)

    local page = M_ActivePage()
    menu_pages[page]:draw(state)

end

local trap_keys = {}
local trap_repeat = 0.05
local trap_delay = 0.5
local function M_TrapKey(key)

    if input.IsKeyDown(key) then
        local t = SysTime()
        if trap_keys[key] == nil or (t - trap_keys[key]) > trap_repeat then
            trap_keys[key] = t + (trap_keys[key] == nil and trap_delay or 0)
            return true
        end
    else
        trap_keys[key] = nil
    end
    return false

end

function M_IsKeyTrapped(key)

    if not input.IsKeyDown(key) then
        trap_keys[key] = nil
        return false 
    end
    return trap_keys[key] ~= nil

end

function M_UpdateKeys()

    local page = M_ActivePage()
    if not page then return end

    if M_TrapKey(KEY_N) then menu_pages[page]:key("n") end
    if M_TrapKey(KEY_Y) then menu_pages[page]:key("y") end
    if M_TrapKey(KEY_ENTER) then
        menu_pages[page]:key("enter")
    end
    if M_TrapKey(KEY_DOWN) then
        M_MenuSound("quake2/misc/menu2.wav")
        menu_pages[page]:key("down")
    end
    if M_TrapKey(KEY_UP) then
        M_MenuSound("quake2/misc/menu2.wav")
        menu_pages[page]:key("up")
    end
    if M_TrapKey(KEY_LEFT) then
        M_MenuSound("quake2/misc/menu2.wav")
        menu_pages[page]:key("left")
    end
    if M_TrapKey(KEY_RIGHT) then
        M_MenuSound("quake2/misc/menu2.wav")
        menu_pages[page]:key("right")
    end

end

function M_MenuIsOpen()

    return #menu_stack > 0

end

function M_OpenMenu( page )

    page = page or "m_main"

    if not menu_pages[page] then return end
    if page == menu_stack[#menu_stack] then return end
    menu_stack[#menu_stack+1] = page
    menu_pages[page]:init()

    M_MenuSound("quake2/misc/menu1.wav")

end

function M_AllowBackout()

    return game.GetMap() ~= "quake2_start" or cvar_allow_backout:GetBool()
    --return true

end

function M_CloseMenu( completely )

    if not M_AllowBackout() and menu_stack[#menu_stack] == "m_main" then 
        return 
    end

    if #menu_stack == 0 then return end
    M_MenuSound("quake2/misc/menu3.wav")
    if completely then
        if not M_AllowBackout() then
            menu_stack = {"m_main"}
        else
            menu_stack = {}
        end
    else
        table.remove(menu_stack, #menu_stack)
    end

    if not M_AllowBackout() and #menu_stack == 0 then
        menu_stack = {"m_main"}
    end

end

function M_MenuSystem_Draw(state)

    --surface.SetDrawColor(0,0,0,200)
    --surface.DrawRect(0,0,state.vidwidth,state.vidheight)

    surface.SetDrawColor(255,255,255)

    M_Main_Draw(state)

end

function M_ActivePage() return menu_stack[#menu_stack] end

hook.Add("OnPauseMenuShow", "q2_pausemenu", function()

    if M_MenuIsOpen() then
        M_CloseMenu()
    else
        M_OpenMenu()
    end
    return false

end)

local m_main = {}
menu_pages["m_main"] = m_main
function m_main:init()

    self.cursor = self.cursor or 0

end
function m_main:key(k)

    if k == "down" then 
        self.cursor = (self.cursor + 1) % #menu_names
    elseif k == "up" then
        self.cursor = (self.cursor - 1) % #menu_names
    elseif k == "enter" then
        local page = menu_names[self.cursor+1]
        M_OpenMenu(page)
    end

end
function m_main:draw(state)

    local scale = menu_scale
    local widest = 0
    local total_height = 0
    for _,v in ipairs(menu_names) do
        local w,h = PCX_AtlasSize("q2_pics", v)
        widest = math.max(widest, w)
        total_height = total_height + (h + 12)
    end

    local ystart = state.vidheight / (2 * scale) - 110
    local xoffset = (state.vidwidth / scale - widest + 70) / 2

    surface.SetDrawColor(255,255,255,255)

    for k,v in ipairs(menu_names) do
        local selected = (k == self.cursor+1) and "_sel" or ""
        if menu_enabled[k] then
            surface.SetDrawColor(255,255,255,255)
        else
            surface.SetDrawColor(127,127,127,255)
        end
        PCX_AtlasDraw(xoffset * scale, (ystart + (k-1) * 40 + 13) * scale,"q2_pics",v .. selected,scale)
    end

    surface.SetDrawColor(255,255,255,255)

    M_DrawCursor(xoffset-25, ystart + self.cursor * 40 + 11, math.floor(RealTime() * 10) % 15)

    local w,h = PCX_AtlasSize("q2_pics", "m_main_plaque")
    PCX_AtlasDraw((xoffset-30-w) * scale, ystart * scale,"q2_pics","m_main_plaque", scale)
    PCX_AtlasDraw((xoffset-30-w) * scale, (ystart + h + 5) * scale,"q2_pics","m_main_logo", scale)

end

local mu_options = {}
function mu_options:init()

    self.cursor = self.cursor or 0
    self.xoffset = self.xoffset or 0

end

function mu_options:key(k)

    if k == "down" then
        self.cursor = (self.cursor + 1) % #self.options
    elseif k == "up" then
        self.cursor = (self.cursor - 1) % #self.options
    elseif k == "enter" then
        local opt = self.options[self.cursor+1]
        if opt and opt[2] then opt[2]() end
    end

end

function mu_options:draw(state)

    local ms = math.floor(SysTime() * 1000)
    local blink = math.floor(ms / 250) % 2
    local cursor = string.char(12 + blink)
    local scale = menu_scale
    local ystart = state.vidheight / (2 * scale) - 50
    local xoffset = (state.vidwidth / scale + self.xoffset) / 2

    if self.banner then M_Banner(state, self.banner) end
    if not self.options then return end

    local y = ystart
    for k,v in ipairs(self.options) do
        local str = v[1]
        if type(str) == "function" then str = str() end
        state:draw_hud_string_scaled(str, xoffset, y, 0, 0, 1)

        if k == self.cursor + 1 then
            state:draw_hud_string_scaled(cursor, xoffset - 12, y, 0, 0, 1)
        end
        y = y + 10 * (1 + (v.space or 0))
    end

end

local function M_NewGame(skill)

    LocalPlayer():ConCommand("q2_newgame " .. skill)

end

local function M_LoadGame(slot)

    local name = "q2_sav" .. slot
    local data = GetGlobal2String(name)
    if data == "" then return end

    LocalPlayer():ConCommand("q2_loadslot " .. slot)
    M_CloseMenu(true)

end

local function M_SaveGame(slot)

    M_MenuSound("quake2/misc/menu2.wav")
    LocalPlayer():ConCommand("q2_saveslot " .. slot)

end

local m_game = table.Inherit({}, mu_options)
m_game.banner = "m_banner_game"
m_game.xoffset = -20
m_game.options = {
    {"easy", function() M_NewGame("easy") end},
    {"medium", function() M_NewGame("medium") end},
    {"hard", function() M_NewGame("hard") end},
    {"nightmare", function() M_NewGame("nightmare") end, space = 1},
    {"load game", function() M_OpenMenu("m_loadgame") end},
    {"save game", function() M_OpenMenu("m_savegame") end},
    {"credits", function() M_OpenMenu("m_credits") end},
}
menu_pages["m_main_game"] = m_game

local m_quit = {}
function m_quit:init() end
function m_quit:key(k) 
    if k == "n" then M_CloseMenu() end
    if k == "y" then LocalPlayer():ConCommand("disconnect") end
end

function m_quit:draw(state)

    local scale = menu_scale
    local w,h = PCX_AtlasSize("q2_pics", "quit")
    PCX_AtlasDraw((state.vidwidth - w*scale) / 2, (state.vidheight - h*scale)/2,"q2_pics","quit", scale)

end
menu_pages["m_main_quit"] = m_quit

local function slot_functor(i)
    local name = "q2_sav" .. i
    return function()
        local data = GetGlobal2String(name)
        if data == "" then return "<empty>" end
        return data
    end
end

local m_load_game = table.Inherit({}, mu_options)
m_load_game.banner = "m_banner_load_game"
m_load_game.xoffset = -250
m_load_game.options = {}

function m_load_game:init()

    self.BaseClass.init(self)

    self.options = {}

    for i=1, NUM_SAVE_SLOTS do
        self.options[#self.options+1] = {
            slot_functor(i), 
            function() M_LoadGame(i) end,
            space = (i == 1) and 1 or 0,
        }
    end

end
menu_pages["m_loadgame"] = m_load_game

local m_save_game = table.Inherit({}, mu_options)
m_save_game.banner = "m_banner_save_game"
m_save_game.xoffset = -250
m_save_game.options = {}

function m_save_game:init()

    self.BaseClass.init(self)

    self.options = {}

    for i=SAVE_SLOT_FIRSTUSER, NUM_SAVE_SLOTS do
        self.options[#self.options+1] = {
            slot_functor(i), 
            function() M_SaveGame(i) end
        }
    end

end
menu_pages["m_savegame"] = m_save_game

local id_credits = {
    "+QUAKE II BY ID SOFTWARE",
	"",
	"+PROGRAMMING",
	"John Carmack",
	"John Cash",
	"Brian Hook",
	"",
	"+ART",
	"Adrian Carmack",
	"Kevin Cloud",
	"Paul Steed",
	"",
	"+LEVEL DESIGN",
	"Tim Willits",
	"American McGee",
	"Christian Antkow",
	"Jennell Jaquays",
	"Brandon James",
	"",
	"+BIZ",
	"Todd Hollenshead",
	"Barrett (Bear) Alexander",
	"Donna Jackson",
	"",
	"",
	"+SPECIAL THANKS",
	"Ben Donges for beta testing",
	"",
	"",
	"",
	"",
	"",
	"",
	"+ADDITIONAL SUPPORT",
	"",
	"+LINUX PORT AND CTF",
	"Dave \"Zoid\" Kirsch",
	"",
	"+CINEMATIC SEQUENCES",
	"Ending Cinematic by Blur Studio - ",
	"Venice, CA",
	"",
	"Environment models for Introduction",
	"Cinematic by Karl Dolgener",
	"",
	"Assistance with environment design",
	"by Cliff Iwai",
	"",
	"+SOUND EFFECTS AND MUSIC",
	"Sound Design by Soundelux Media Labs.",
	"Music Composed and Produced by",
	"Soundelux Media Labs.  Special thanks",
	"to Bill Brown, Tom Ozanich, Brian",
	"Celano, Jeff Eisner, and The Soundelux",
	"Players.",
	"",
	"\"Level Music\" by Sonic Mayhem",
	"www.sonicmayhem.com",
	"",
	"\"Quake II Theme Song\"",
	"(C) 1997 Rob Zombie. All Rights",
	"Reserved.",
	"",
	"Track 10 (\"Climb\") by Jer Sypult",
	"",
	"Voice of computers by",
	"Carly Staehlin-Taylor",
	"",
	"+THANKS TO ACTIVISION",
	"+IN PARTICULAR:",
	"",
	"John Tam",
	"Steve Rosenthal",
	"Marty Stratton",
	"Henk Hartong",
	"",
	"+PATCHES AUTHORS",
	"eliasm",
	"",
    "",
	"+QUAKE II GMOD PORT BY",
	"Zachary (Kaz) Blystone",
    "",
    "With special thanks to Foohy",
    "for their support and motivation",
    "and for patiently listening to me nerd out",
    "about this stuff late into the evenings.",
	"",
    "",
	"Quake II(tm) (C)1997 Id Software, Inc.",
	"All Rights Reserved.  Distributed by",
	"Activision, Inc. under license.",
	"Quake II(tm), the Id Software name,",
	"the \"Q II\"(tm) logo and id(tm)",
	"logo are trademarks of Id Software,",
	"Inc. Activision(R) is a registered",
	"trademark of Activision, Inc. All",
	"other trademarks and trade names are",
	"properties of their respective owners.",
}

local id_credits_attr = {}

for k,v in ipairs(id_credits) do
    if v[1] == "+" then
        id_credits[k] = v:sub(2,-1)
        id_credits_attr[k] = 0x80
    else
        id_credits_attr[k] = 0
    end
end

local m_credits = {}
menu_pages["m_credits"] = m_credits

function m_credits:init() 

    self.start = SysTime()

end
function m_credits:key() end
function m_credits:draw(state)

    local scale = menu_scale
    local y = state.vidheight / scale - (SysTime() - self.start) * 1000 / 40
    for k,v in ipairs(id_credits) do

        local stringoffset = 0
        local x = state.vidwidth / scale - string.len(v) * 8 - stringoffset * 8
        x = x / 2
        state:draw_hud_string_scaled(v, x, y, 0, id_credits_attr[k], 1)
        y = y + 10
    end

    if y < 0 then self.start = SysTime() end

end