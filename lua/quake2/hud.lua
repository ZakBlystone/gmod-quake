module("quake2", package.seeall)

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

local help_computer_message = [[
    xv 32 yv 8 picn help
    xv 202 yv 12 string2 '%s' /* skill */
    xv 0 yv 24 cstring2 '%s' /* level name */
    xv 0 yv 54 cstring2 '%s' /* help 1 */
    xv 0 yv 110 cstring2 '%s' /* help 2 */
    xv 50 yv 164 string2 ' kills     goals    secrets'
    xv 50 yv 172 string2 '%3i/%3i     %i/%i       %i/%i'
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
            local token = parse()
            op(function(s) 
                s:draw_hud_string_scaled(token, s.x, s.y, 320, 0, s.scale)
            end) end,
        string = function()
            local token = parse()
            op(function(s) 
                s:draw_string_scaled(token, s.x, s.y, s.scale)
            end) end,
        cstring2 = function()
            local token = parse()
            op(function(s) 
                s:draw_hud_string_scaled(token, s.x, s.y, 320, 0x80, s.scale)
            end) end,
        string2 = function()
            local token = parse()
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
    stats = playerstate_make().stats,
    --[[stats = {
        [STAT_HEALTH_ICON] = "i_health",
        [STAT_HEALTH] = -1,
        [STAT_AMMO_ICON] = nil,
        [STAT_AMMO] = 2,
        [STAT_ARMOR_ICON] = nil,
        [STAT_ARMOR] = 100,
        [STAT_SELECTED_ICON] = "w_shotgun",
        [STAT_PICKUP_ICON] = "w_shotgun",
        [STAT_PICKUP_STRING] = "Shotgun",
        [STAT_TIMER_ICON] = 0,
        [STAT_TIMER] = 0,
        [STAT_HELPICON] = "i_help",
        [STAT_SELECTED_ITEM] = 0,
        [STAT_LAYOUTS] = 0,
        [STAT_FRAGS] = 0,
        [STAT_FLASHES] = 0,
        [STAT_CHASE] = 0,
        [STAT_SPECTATOR] = 0,
    }]]
}

local function update_stats()

    --[[local stats = state.stats

    stats[STAT_FLASHES] = 0
    stats[STAT_AMMO_ICON] = "a_bullets"
    stats[STAT_SELECTED_ICON] = "w_shotgun"
    stats[STAT_HELPICON] = bit.band(level.frame, 8) ~= 0 and "i_help"
    stats[STAT_PICKUP_STRING] = nil
    stats[STAT_PICKUP_ICON] = nil

    local ply = LocalPlayer()
    if not IsValid(ply) or ply.GetActiveWeapon == nil then return end

    local weap = ply:GetActiveWeapon()
    local hp = ply:Health()
    local armor = ply:Armor()
    local ammo = IsValid(weap) and weap:Clip1() or 0

    if hp < stats[STAT_HEALTH] then
        stats[STAT_FLASHES] = bit.bor(stats[STAT_FLASHES], 1)
    end

    if ammo < stats[STAT_AMMO] then
        stats[STAT_FLASHES] = bit.bor(stats[STAT_FLASHES], 4)
    end

    stats[STAT_HEALTH] = hp
    stats[STAT_AMMO] = ammo
    stats[STAT_ARMOR] = armor
    stats[STAT_ARMOR_ICON] = armor > 0 and "i_jacketarmor" or nil

    if hp <= 0 then
        stats[STAT_AMMO_ICON] = nil
        stats[STAT_SELECTED_ICON] = nil
        stats[STAT_ARMOR_ICON] = nil
        stats[STAT_HELPICON] = nil
        stats[STAT_FLASHES] = 0
    end]]

    local ps, old_ps = playerstate_get()
    state.stats = ps.stats

end

hook.Add("level_begin_frame", "q2_update_hud", update_stats)

local vheight = ScrH()/2
local vwidth = math.floor( vheight * (ScrW() / ScrH()) )

print(vwidth, vheight)

local rt = irt.New("q2_player_hud", vwidth, vheight)
:EnablePointSample(true)
:EnableDepth(false)
:SetAlphaBits(8)

local hudmtx = Matrix()
hudmtx:SetScale( Vector( ScrW() / vwidth, ScrH() / vheight ) )

local debug_fmt = "SVGC: %ikb\nCLGC: %ikb\nX: %0.2f\nY: %0.2f\nZ: %0.2f\nSVTime: %0.2f\nCLTime: %0.2f"
local debug_gckb_p = 0

hook.Add("PreRender", "q2_hud_render", function()

    state.x = 0
    state.y = 0
    state.vidwidth = vwidth
    state.vidheight = vheight

    render.PushRenderTarget(rt:GetTarget())

        cam.Start2D()

        render.OverrideAlphaWriteEnable( true, true )
        render.Clear(0,0,0,0)
        surface.SetDrawColor(255,255,255)

        local b,e = pcall(func, state)
        if not b then print(tostring(e)) end

        local b,e = pcall(function()
        
            local pos = LocalPlayer():GetPos()
            local gc = collectgarbage("count")
            local text = debug_fmt:format(
                math.floor(level.gckb - level.gckb_p) / 1024, 
                math.floor((gc - debug_gckb_p) * 1024) / 1024, 
                pos.x, pos.y, pos.z, level.servertime, level.time)
            state:draw_hud_string_scaled(text, 10, 10, 0, 0, 1)
            debug_gckb_p = gc

        end)

        --[[local x = math.fmod(level.time, 1000) / 5

        surface.SetDrawColor(255,255,255,255)
        surface.DrawRect( x, 400, 10, 10 )]]

        --computer(state)

        render.OverrideAlphaWriteEnable( false )

        cam.End2D()

    render.PopRenderTarget()

end)

hook.Add("HUDPaint", "q2_draw_hud", function()

    surface.SetDrawColor(255,255,255,255)
    surface.SetMaterial( rt:GetUnlitMaterial() )
    surface.DrawTexturedRect(0,0,ScrW(),ScrH())

end)

local hide_elements = {
    ["CHudHealth"] = true,
    ["CHudBattery"] = true,
    ["CHudAmmo"] = true,
    ["CHudDamageIndicator"] = true,
}

hook.Add("HUDShouldDraw", "q2_hud_hide", function(name)

    if hide_elements[name] then return false end

end)