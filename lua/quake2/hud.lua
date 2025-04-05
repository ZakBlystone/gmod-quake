module("quake2", package.seeall)

local help_computer_message = [[
    xv 32 yv 8 picn help
    xv 202 yv 12 string2 '%s' /* skill */
    xv 0 yv 24 cstring2 '%s' /* level name */
    xv 0 yv 54 cstring2 '%s' /* help 1 */
    xv 0 yv 110 cstring2 '%s' /* help 2 */
    xv 50 yv 164 string2 ' kills     goals    secrets'
    xv 50 yv 172 string2 '%3i/%3i     %i/%i       %i/%i'
]]

if SERVER then

    function HelpComputerMessage( ent )

        local session = session_get()
        local skill = session.skill
        local sk = nil

        if skill == SKILL_EASY then
            sk = "easy"
        elseif skill == SKILL_MEDIUM then
            sk = "medium"
        elseif skill == SKILL_HARD then
            sk = "hard"
        elseif skill == SKILL_HARDPLUS then
            sk = "hard+"
        end

        local formatted_computer_message = help_computer_message:format(
            sk, 
            level.level_name, 
            level.helpmessage1,
            level.helpmessage2,
            level.killed_monsters,level.total_monsters,
            level.found_goals,level.total_goals,
            level.found_secrets,level.total_secrets)

        gi.WriteByte(svc_layout)
        gi.WriteString(formatted_computer_message)

    end

    function InventoryMessage( ent )

        gi.WriteByte(svc_inventory)
        
        for i=0, MAX_ITEMS-1 do
            gi.WriteShort(ent.client.pers.inventory[i])
        end

    end

    function G_SetStats( ent )

        local client = ent.client
        local ps = client.ps

        ps.stats[STAT_HEALTH_ICON] = gi.imageindex("i_health")
        ps.stats[STAT_HEALTH] = ent:Health()

        if client.ammo_index == 0 then

            ps.stats[STAT_AMMO_ICON] = 0
            ps.stats[STAT_AMMO] = 0

        else

            local item = item_get_by_index( client.ammo_index )
            ps.stats[STAT_AMMO_ICON] = gi.imageindex(item.icon)
            ps.stats[STAT_AMMO] = client.pers.inventory[client.ammo_index]

        end

        local power_armor_type = PowerArmorType( ent )
        local cells = 0

        if power_armor_type ~= 0 then

            cells = client.pers.inventory[ item_find("cells").index ]
            if cells == 0 then

                ent.flags = bit.band(ent.flags or 0, bit.bnot(FL_POWER_ARMOR))
                ent:EmitSound("quake2/misc/power2.wav", 75, 100, 1, CHAN_ITEM)
                power_armor_type = 0

            end

        end

        local index = ArmorIndex(ent)

        if power_armor_type ~= 0 and (index == 0 or bit.band(level.framenum, 8) ~= 0 ) then

            ps.stats[STAT_ARMOR_ICON] = gi.imageindex("i_powershield")
            ps.stats[STAT_ARMOR] = cells

        elseif index ~= 0 then

            local item = item_get_by_index(index)
            ps.stats[STAT_ARMOR_ICON] = gi.imageindex(item.icon)
            ps.stats[STAT_ARMOR] = client.pers.inventory[index]
        
        else

            ps.stats[STAT_ARMOR_ICON] = 0
            ps.stats[STAT_ARMOR] = 0

        end

        if level.time > client.pickup_msg_time then

            ps.stats[STAT_PICKUP_ICON] = 0
            ps.stats[STAT_PICKUP_STRING] = 0

        end

        if client.quad_framenum > level.framenum then

            ps.stats[STAT_TIMER_ICON] = gi.imageindex("p_quad")
            ps.stats[STAT_TIMER] = (client.quad_framenum - level.framenum) / 10

        elseif client.invincible_framenum > level.framenum then

            ps.stats[STAT_TIMER_ICON] = gi.imageindex("p_invulnerability")
            ps.stats[STAT_TIMER] = (client.invincible_framenum - level.framenum) / 10

        elseif client.enviro_framenum > level.framenum then

            ps.stats[STAT_TIMER_ICON] = gi.imageindex("p_envirosuit")
            ps.stats[STAT_TIMER] = (client.enviro_framenum - level.framenum) / 10

        elseif client.breather_framenum > level.framenum then

            ps.stats[STAT_TIMER_ICON] = gi.imageindex("p_rebreather")
            ps.stats[STAT_TIMER] = (client.breather_framenum - level.framenum) / 10

        else

            ps.stats[STAT_TIMER_ICON] = 0
            ps.stats[STAT_TIMER] = 0

        end

        local item = item_get_by_index( client.pers.selected_item )
        if item ~= nil then
            ps.stats[STAT_SELECTED_ICON] = gi.imageindex( item.icon )
        else
            ps.stats[STAT_SELECTED_ICON] = 0
        end

        ps.stats[STAT_SELECTED_ITEM] = client.pers.selected_item
        ps.stats[STAT_LAYOUTS] = 0

        if session_get().deathmatch ~= 0 then

            if client.pers.health <= 0 or level.intermissiontime ~= 0 or client.showscores then
                ps.stats[STAT_LAYOUTS] = bit.bor(ps.stats[STAT_LAYOUTS], 1)
            end

            if client.showinventory and client.pers.health > 0 then
                ps.stats[STAT_LAYOUTS] = bit.bor(ps.stats[STAT_LAYOUTS], 2)
            end

        else

            if client.showscores or client.showhelp then
                ps.stats[STAT_LAYOUTS] = bit.bor(ps.stats[STAT_LAYOUTS], 1)
            end

            if client.showinventory and client.pers.health > 0 then
                ps.stats[STAT_LAYOUTS] = bit.bor(ps.stats[STAT_LAYOUTS], 2)
            end

        end

        ps.stats[STAT_FRAGS] = client.resp.score

        if client.pers.helpchanged ~= 0 and bit.band(level.framenum, 8) ~= 0 then

            ps.stats[STAT_HELPICON] = gi.imageindex("i_help")

            --MISSING: gun handedness

        else

            ps.stats[STAT_HELPICON] = 0

        end

        ps.stats[STAT_SPECTATOR] = 0

    end

    function G_SetSpectatorStats( ent )

    end

end

local single_statusbar = [[
	"yb	-24 "

/* health */
	"xv	0 "
	"hnum "
	"xv	50 "
	"pic 0 "

/* ammo */
	"if 2 "
	"	xv	100 "
	"	anum "
	"	xv	150 "
	"	pic 2 "
	"endif "
/* armor */
	"if 4 "
	"	xv	200 "
	"	rnum "
	"	xv	250 "
	"	pic 4 "
	"endif "

/* selected item */
	"if 6 "
	"	xv	296 "
	"	pic 6 "
	"endif "

	"yb	-50 "

/* picked up item */
	"if 7 "
	"	xv	0 "
	"	pic 7 "
	"	xv	26 "
	"	yb	-42 "
	"	stat_string 8 "
	"	yb	-50 "
	"endif "

/* timer */
	"if 9 "
	"	xv	262 "
	"	num	2	10 "
	"	xv	296 "
	"	pic	9 "
	"endif "

/*  help / weapon icon */
	"if 11 "
	"	xv	148 "
	"	pic	11 "
	"endif "
]]

local formatted_computer_message = help_computer_message:format(
    "hard", 
    "test", 
    "do thing",
    "try again",
    10,20,
    1,3,
    1,5)

local function ParseLayoutString(str, dbg)

    if dbg then print(str) end
    local lines = {}
    local tokens = {}
    for line in str:gmatch("[^\n]+") do
        line = line:gsub("/%*.*", "")
        line = line:gsub("\"", "")
        line = line:gsub("\t", " ")
        if line == "" then continue end
        lines[#lines+1] = line

        local tok = ""
        local q = false
        for k=1, #line do
            if (line[k] == " ") and #tok > 0 and not q then
                tokens[#tokens+1] = tok
                tok = ""
            elseif line[k] == "'" then
                q = not q
                if not q then 
                    tokens[#tokens+1] = tok
                    tok = ""
                end
            elseif line[k] ~= " " or q then
                tok = tok .. line[k]
            end

            if k == #line then
                if tok ~= "" then tokens[#tokens+1] = tok end
                tok = ""
            end
        end
    end

    for k, tok in ipairs(tokens) do
        if tok:match("[%d-]+") == tok then
            tokens[k] = tonumber(tok)
        end
    end

    local ops = {}
    local jumps = {}
    
    local t = 0
    local function parse() t = t + 1 return tokens[t] end
    local function op(f) ops[#ops+1] = f end

    local last_if_op = nil
    local em = {
        xl = function() 
            local a = parse() 
            op(function(s) s.x = a * s.scale end) end,
        xr = function() 
            local a = parse() 
            op(function(s) s.x = s.vidwidth + a * s.scale end) end,
        xv = function() 
            local a = parse() 
            op(function(s) s.x = s.vidwidth / 2 - s.scale*160 + s.scale * a end) end,
        yt = function() 
            local a = parse() 
            op(function(s) s.y = a * s.scale end) end,
        yb = function() 
            local a = parse() 
            op(function(s) s.y = s.vidheight + a * s.scale end) end,
        yv = function() 
            local a = parse() 
            op(function(s) s.y = s.vidheight / 2 - s.scale*120 + s.scale * a end) end,
        pic = function()
            local idx = parse()
            op(function(s) 
                s:pic_scaled(s.x, s.y, configstrings[CS_IMAGES + s.stats[idx]], s.scale)
            end) end,
        client = function()
            local x = parse()
            local y = parse()
            local value = parse()
            local score = parse()
            local ping = parse()
            local time = parse()
            op(function(s) 
                --maybe
            end) end,
        ctf = function()
            local x = parse()
            local y = parse()
            local value = parse()
            local score = parse()
            local ping = parse()
            op(function(s) 
                --maybe
            end) end,
        picn = function()
            local token = parse()
            op(function(s) 
                s:pic_scaled(s.x, s.y, token, s.scale)
            end) end,
        num = function()
            local width = parse()
            local value = parse()
            op(function(s)
                s:draw_field(s.x, s.y, 0, width, s.stats[value], s.scale)
            end) end,
        hnum = function()
            local value = parse()
            op(function(s)
                local c = 0
                local hp = s.stats[STAT_HEALTH]
                if hp <= 25 then c = bit.rshift(level.frame, 2) % 2 end
                if hp <= 0 then c = 1 end
                if bit.band(s.stats[STAT_FLASHES], 1) ~= 0 then
                    s:pic_scaled(s.x, s.y, "field_3", s.scale)
                end
                s:draw_field(s.x, s.y, c, 3, hp, s.scale)
            end) end,
        anum = function()
            op(function(s)
                local c = 0
                local v = s.stats[STAT_AMMO]
                if v <= 5 then c = bit.rshift(level.frame, 2) % 2 end
                if v < 0 then return end
                if bit.band(s.stats[STAT_FLASHES], 4) ~= 0 then
                    s:pic_scaled(s.x, s.y, "field_3", s.scale)
                end
                s:draw_field(s.x, s.y, c, 3, s.stats[STAT_AMMO], s.scale)
            end) end,
        rnum = function()
            op(function(s)
                local armor = s.stats[STAT_ARMOR]
                if armor < 1 then return end
                if bit.band(s.stats[STAT_FLASHES], 2) ~= 0 then
                    s:pic_scaled(s.x, s.y, "field_3", s.scale)
                end
                s:draw_field(s.x, s.y, 0, 3, armor, s.scale)
            end) end,
        stat_string = function()
            local idx = parse()
            op(function(s) 
                s:draw_string_scaled(configstrings[s.stats[idx]], s.x, s.y, s.scale)
            end) end,
        cstring = function()
            local token = parse():gsub("\\n", "\n")
            op(function(s) 
                s:draw_hud_string_scaled(token, s.x, s.y, 320, 0, s.scale)
            end) end,
        string = function()
            local token = parse():gsub("\\n", "\n")
            op(function(s) 
                s:draw_string_scaled(token, s.x, s.y, s.scale)
            end) end,
        cstring2 = function()
            local token = parse():gsub("\\n", "\n")
            op(function(s) 
                s:draw_hud_string_scaled(token, s.x, s.y, 320, 0x80, s.scale)
            end) end,
        string2 = function()
            local token = parse():gsub("\\n", "\n")
            op(function(s) 
                s:draw_alt_string_scaled(token, s.x, s.y, s.scale)
            end) end,
        ["if"] = function()
            local token = parse()
            local idx = #ops+1
            jumps[idx] = 0
            op(function(s)
                s.jmp = (s.stats[token] == 0 or s.stats[token] == nil) and jumps[idx] or nil
            end)
            last_if_op = idx
            end,
        ["endif"] = function()
            jumps[last_if_op] = #ops+1
        end,
    }

    while t < #tokens do
        local tok = parse()
        local emx = em[tok]
        if emx then emx() continue end
    end

    return function(s)
        local i = 1
        while ops[i] ~= nil do
            ops[i](s)
            if s.jmp then
                i = s.jmp
                s.jmp = nil
            else
                i = i + 1
            end
        end
    end

end

if false then ParseLayoutString(
[[
    xv 32 yv 8 picn help
    xv 202 yv 12 string2 'hard+' /* skill */
    xv 0 yv 24 cstring2 'base3' /* level name */
    xv 0 yv 54 cstring2 '' /* help 1 */
    xv 0 yv 110 cstring2 'Locate communication center.' /* help 2 */
    xv 50 yv 164 string2 ' kills     goals    secrets'
    xv 50 yv 172 string2 '  0/ 49     0/2       0/2'
]]) return end

if SERVER then return end

ICON_WIDTH = 24
ICON_HEIGHT = 24
CHAR_WIDTH = 16
ICON_SPACE = 8

local num_pics = {
    color = {[0] = {}, [1] = {}}
}

num_pics.color[0]["-"] =  "pics/num_minus"
num_pics.color[1]["-"] =  "pics/anum_minus"
for i=0, 9 do num_pics.color[0][tostring(i)] = "pics/num_" .. i end
for i=0, 9 do num_pics.color[1][tostring(i)] = "pics/anum_" .. i end

local function draw_char(x, y, c, scale)

    local row = bit.rshift(c, 4)
    local col = bit.band(c, 15)
    local p = 1/16

    local u0 = col*p
    local v0 = row*p

    quake2.PCX_AtlasDraw(x,y,"q2_pics","pics/conchars", scale/16, u0, v0, u0+p, v0+p)

end

print("STATUSBAR")
local computer = ParseLayoutString(formatted_computer_message)
local func = ParseLayoutString(single_statusbar)
local state = {
    x = 0,
    y = 0,
    vidwidth = 640,
    vidheight = 480,
    scale = 1,
    center_lines = 1,
    center_string = "",
    center_time = 0,
    draw_field = function(self, x, y, color, width, value, scale)
        if value == nil or width < 1 then return end
        if width > 5 then width = 5 end
        local k = tostring(value)
        local l = #k
        if l > width then l = width end
        x = x + (2 + CHAR_WIDTH * (width - #k)) * scale
        for i=1, #k do
            quake2.PCX_AtlasDraw(x,y,"q2_pics",num_pics.color[color][k[i]], scale)
            x = x + CHAR_WIDTH * scale
            l = l - 1
            if l == 0 then break end
        end
        self.x = x
    end,
    draw_hud_string_scaled = function(self, str, x, y, centerwidth, xor, scale)
        local margin = x
        local line = {}
        local ptr = 1
        local len = #str
        while ptr <= len do
            local width = 0
            while ptr <= len and str[ptr] ~= "\n" do
                line[width] = str[ptr]
                ptr = ptr + 1
                width = width + 1
            end

            if centerwidth ~= 0 then
                x = margin + (centerwidth - width * 8) * scale / 2
            else
                x = margin
            end

            for i=0, width-1 do
                draw_char( x, y, bit.bxor(string.byte(line[i]), xor), scale )
                x = x + 8 * scale
            end

            if ptr ~= len then
                ptr = ptr + 1
                y = y + 8 * scale
            else
                ptr = ptr + 1
            end
        end

        self.x = x
        self.y = y
    end,
    draw_string_scaled = function(self, str, x, y, scale)
        for i=1, #str do
            draw_char(x, y, string.byte(str[i]), scale)
            x = x + 8 * scale
        end
    end,
    draw_alt_string_scaled = function(self, str, x, y, scale)
        for i=1, #str do
            draw_char(x, y, bit.bxor( string.byte(str[i]), 0x80 ), scale)
            x = x + 8 * scale
        end
    end,
    pic_scaled = function(self, x, y, name, scale)
        if type(name) ~= "string" then return end
        quake2.PCX_AtlasDraw(x,y,"q2_pics","pics/" .. name, scale)
    end,
    draw_center_string = function(self)
        local y = 0
        local scale = 1
        local str = self.center_string
        if self.center_lines <= 4 then
            y = (self.vidheight * 0.35) / scale
        else
            y = 48 / scale
        end
        local ptr = 1
        for m=0,100 do

            local l = 0
            for i=0, 40 do
                if (ptr + i) > string.len(str) then l = i break end
                if str[ptr + i] == '\n' then l = i break end
            end

            local x = ((self.vidwidth / scale) - (l * 8)) / 2

            for j=0, l-1 do
                draw_char(x * scale, y * scale, string.byte(str[ptr + j]), scale)
                x = x + 8
            end

            y = y + 8
            for i=ptr, string.len(str) do
                if str[i] ~= '\n' then ptr = ptr + 1 else break end
            end

            if ptr >= string.len(str) then break end
            ptr = ptr + 1

        end
    end,
    stats = playerstate_make().stats,
}

local function update_stats()

    local ps, old_ps = playerstate_get()
    state.stats = ps.stats

    if level.layout ~= state.cached_layout_str then
        state.cached_layout_str = level.layout
        state.layout = ParseLayoutString( level.layout )
    end

end

function SCR_CenterPrint( str )

    str = string.gsub(str, "\\n", "\n")

    state.center_time = 2.5
    state.center_string = str

end

local function CL_DrawInventory()

end

hook.Add("level_begin_frame", "q2_update_hud", update_stats)

local vheight = ScrH()/2
local vwidth = math.floor( vheight * (ScrW() / ScrH()) )

print(vwidth, vheight)

local rt_hud_main = irt.New("q2_player_hud", vwidth, vheight)
:EnablePointSample(true)
:EnableDepth(false)
:SetAlphaBits(8)

local rt_menu_system = irt.New("q2_player_menus", vwidth, vheight)
:EnablePointSample(true)
:EnableDepth(false)
:SetAlphaBits(8)

local rt_console = irt.New("q2_player_console", vwidth, vheight)
:EnablePointSample(true)
:EnableDepth(false)
:SetAlphaBits(8)

local debug_fmt = "SVGCT: %ikb / %imb\nSVGC: %ikb\nSVGCF: %ikb\nTRACEGC: %ikb\nCLGC: %ikb\nX: %0.2f\nY: %0.2f\nZ: %0.2f\nSVTime: %0.2f\nCLTime: %0.2f\nSpeed: %0.2f\nFrame: %i"
local debug_gckb_p = 0

cvar_hud_showdebugstats = CreateConVar("q2_debug_showstats", "0", FCVAR_ARCHIVE, "Show debug stats on HUD")

local function DrawDebugStats(state)

    if not cvar_hud_showdebugstats:GetBool() then return end

    local pos = LocalPlayer():GetPos()
    local gc = collectgarbage("count")
    local text = debug_fmt:format(
        math.floor(level.gckb) / 1024, math.floor(level.gckb) / 1024 / 1024,
        math.floor(level.gckb - level.gckb_p) / 1024, 
        math.floor(level.gckbf or 0) / 1024,
        math.floor(level.trace_gckb or 0) / 1024,
        math.floor((gc - debug_gckb_p) * 1024) / 1024, 
        pos.x, pos.y, pos.z, level.servertime or 0, level.time or 0,
        LocalPlayer():GetVelocity():Length(),
        level.serverframe or 0)
    state:draw_hud_string_scaled(text, 10, 10, 0, 0, 1)
    debug_gckb_p = gc

end

hook.Add("PreRender", "q2_hud_render", function()

    state.x = 0
    state.y = 0
    state.vidwidth = vwidth
    state.vidheight = vheight

    render.PushRenderTarget(rt_hud_main:GetTarget())

        cam.Start2D()

        render.OverrideAlphaWriteEnable( true, true )
        render.Clear(0,0,0,0)
        surface.SetDrawColor(255,255,255)

        local b,e = pcall(func, state)
        if not b then print(tostring(e)) end

        if bit.band(state.stats[STAT_LAYOUTS], 1) ~= 0 and state.layout ~= nil then
            local b,e = pcall(state.layout, state)
            if not b then print(tostring(e)) end
        end

        if bit.band(state.stats[STAT_LAYOUTS], 2) ~= 0 then
            local b,e = pcall(CL_DrawInventory)
            if not b then print(tostring(e)) end
        end

        local b,e = pcall(function()
        
            DrawDebugStats(state)

            if state.center_time > 0 then
                state:draw_center_string()
                state.center_time = state.center_time - FrameTime()
            end

        end)
        if not b then print(e) end


        --[[local x = 100 * (math.fmod(level.servertime, 1000) / 1000)
        local y = 100 * (math.fmod(level.time, 1000) / 1000)

        surface.SetDrawColor(255,255,255,255)
        surface.DrawRect( x, 390, 5, 10 )
        surface.DrawRect( y, 400, 5, 10 )
        surface.DrawRect( 0, 410, 110, 10 )]]

        --computer(state)

        render.OverrideAlphaWriteEnable( false )

        cam.End2D()

    render.PopRenderTarget()

    if M_MenuIsOpen() then

        render.PushRenderTarget(rt_menu_system:GetTarget())

            cam.Start2D()

            render.OverrideAlphaWriteEnable( true, true )
            render.Clear(0,0,0,M_AllowBackout() and 0 or 255)
            surface.SetDrawColor(255,255,255)

            local b,e = pcall(function()

                M_MenuSystem_Draw(state)

            end)
            if not b then print(e) end

            render.OverrideAlphaWriteEnable( false )

            cam.End2D()

        render.PopRenderTarget()

    end

    if Con_NeedsRender() then

        render.PushRenderTarget(rt_console:GetTarget())

            cam.Start2D()

            render.OverrideAlphaWriteEnable( true, true )
            render.Clear(0,0,0,0)
            surface.SetDrawColor(255,255,255)

            Con_DrawConsole(state)

            render.OverrideAlphaWriteEnable( false )

            cam.End2D()

        render.PopRenderTarget()

    end

end)

local stipple = CreateMaterial("q2_stipple"..CurTime(), "UnLitGeneric", {
    ["$basetexture"] = "quake2/q2_stipple",
    ["$translucent"] = "1",
    ["$vertexalpha"] = "1",
})

local cvar_hud_enabled = CreateConVar("q2_cl_hud", "1", FCVAR_ARCHIVE, "Draw Q2 HUD")

hook.Add("HUDPaint", "q2_draw_hud", function()

    if SCR_IsPlayingCinematic() then return end
	
	if cvar_hud_enabled:GetBool() then

		surface.SetDrawColor(255,255,255,255)
		surface.SetMaterial( rt_hud_main:GetUnlitMaterial() )
		surface.DrawTexturedRect(0,0,ScrW(),ScrH())
	
	end

    if M_MenuIsOpen() then

        M_UpdateKeys()

        local w, h = ScrW(),ScrH()
        local p = 0.5
        surface.SetMaterial(stipple)
        surface.DrawTexturedRectUV(0,0,w,h,0.0+p,0.0+p,w+p,h+p)

        surface.SetDrawColor(255,255,255,255)
        surface.SetMaterial( rt_menu_system:GetUnlitMaterial() )
        surface.DrawTexturedRect(0,0,ScrW(),ScrH())

    end

    if Con_NeedsRender() then

        surface.SetDrawColor(255,255,255,255)
        surface.SetMaterial( rt_console:GetUnlitMaterial() )
        surface.DrawTexturedRect(0,0,ScrW(),ScrH())

    end

end)

local hide_elements = {
    ["CHudHealth"] = true,
    ["CHudBattery"] = true,
    ["CHudAmmo"] = true,
    ["CHudDamageIndicator"] = true,
}

hook.Add("HUDShouldDraw", "q2_hud_hide", function(name)

    if hide_elements[name] then return false end
    if (M_MenuIsOpen() 
    or SCR_IsPlayingCinematic() 
    or bit.band(state.stats[STAT_LAYOUTS], 1) ~= 0)
    and name == "CHudCrosshair" then return false end

end)