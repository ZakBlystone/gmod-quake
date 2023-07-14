module("quake2", package.seeall)

local hitsounds = {
    "physics/flesh/flesh_impact_bullet1.wav",
    "physics/flesh/flesh_impact_bullet2.wav",
    "physics/flesh/flesh_impact_bullet3.wav",
    "physics/flesh/flesh_impact_bullet4.wav",
    "physics/flesh/flesh_impact_bullet5.wav",
}

local blend_vec = Vector()
local power_color = Vector(0,1,0)
local acolor = Vector(1,1,1)
local bcolor = Vector(1,0,0)
function P_DamageFeedback(ply)

    if not IsValid(ply) then return end

    local client = ply.client
    local v = blend_vec

    client.ps.stats[STAT_FLASHES] = 0

    if client.damage_blood ~= 0 then
        client.ps.stats[STAT_FLASHES] = bit.bor(client.ps.stats[STAT_FLASHES], 1)
    end

    if client.damage_armor ~= 0 and not HasFlag(ply, FL_GODMODE) then
        client.ps.stats[STAT_FLASHES] = bit.bor(client.ps.stats[STAT_FLASHES], 2)
    end

    local count = client.damage_blood + client.damage_armor + client.damage_parmor

    if count == 0 then return end

    local realcount = count
    if count < 10 then count = 10 end

    -- pain sounds here
    -- view.c : 159

    if client.damage_alpha < 0 then client.damage_alpha = 0 end

    client.damage_alpha = client.damage_alpha + count * 0.01

    if client.damage_alpha < 0.2 then client.damage_alpha = 0.2 end
    if client.damage_alpha > 0.6 then client.damage_alpha = 0.6 end

    v:Mul(0)

    if client.damage_parmor ~= 0 then
        v:Add( power_color * (client.damage_parmor / realcount) )
    end

    if client.damage_armor ~= 0 then
        v:Add( acolor * (client.damage_armor / realcount) )
    end

    if client.damage_blood ~= 0 then
        v:Add( bcolor * (client.damage_blood / realcount) )
        --[[timer.Simple(math.random() * (1/30), function()
            ply:EmitSound(hitsounds[math.random(1,#hitsounds)], 75, 100, 0.3)
        end)]]
    end

    client.damage_blend:Set( v )

    local kick = math.abs( client.damage_knockback )

    if kick ~= 0 and ply:Health() > 0 then

        kick = kick * (100 / ply:Health())

        if kick < count * 0.5 then kick = count * 0.5 end
        if kick > 50 then kick = 50 end

        v:Set( client.damage_from )
        v:Sub( ply:GetPos() )
        v:Normalize()

        local side = v:Dot( ply:EyeAngles():Right() )
        client.v_dmg_roll = kick * side * 0.3

        local side = v:Dot( ply:EyeAngles():Forward() )
        client.v_dmg_pitch = kick * side * 0.3
        client.v_dmg_time = level.time + DAMAGE_TIME

    end

    client.damage_blood = 0
    client.damage_armor = 0
    client.damage_parmor = 0
    client.damage_knockback = 0

end

local function AddBlend(r,g,b,a, v_blend)

    if a <= 0 then return end

    local a2 = v_blend[4] + (1-v_blend[4]) * a
    local a3 = v_blend[4] / a2

    v_blend[1] = v_blend[1] * a3 + r * (1 - a3)
    v_blend[2] = v_blend[2] * a3 + g * (1 - a3)
    v_blend[3] = v_blend[3] * a3 + b * (1 - a3)
    v_blend[4] = a2

end

function P_CalcBlend(ply)

    if not IsValid(ply) then return end
    local client = ply.client

    local contents = util.PointContents( ply:EyePos() )

    client.ps.blend[1] = 0
    client.ps.blend[2] = 0
    client.ps.blend[3] = 0
    client.ps.blend[4] = 0


    --TODO: handle lava
    if bit.band(contents, CONTENTS_SLIME) ~= 0 and bit.band(contents, CONTENTS_TRANSLUCENT) ~= 0 then
        AddBlend(0.0, 0.1, 0.05, 0.6, client.ps.blend)
        --print("SLIME")
    elseif bit.band(contents, CONTENTS_SLIME) ~= 0 then
        AddBlend(1.0, 0.3, 0.0, 0.6, client.ps.blend) --this is lava
        --print("LAVA")
    elseif bit.band(contents, CONTENTS_WATER) ~= 0 then
        AddBlend(0.5, 0.3, 0.2, 0.4, client.ps.blend)
    end

    --TODO: powerups

    if client.damage_alpha > 0 then

        AddBlend(
            client.damage_blend[1],
            client.damage_blend[2],
            client.damage_blend[3],
            client.damage_alpha,
            client.ps.blend)

    end

    if client.bonus_alpha then

        AddBlend( 0.85, 0.7, 0.3, client.bonus_alpha, client.ps.blend )

    end

    client.damage_alpha = math.max(client.damage_alpha - 0.06, 0)
    client.bonus_alpha = math.max(client.bonus_alpha - 0.1, 0)

end

function G_SetClientSound( ent )

    if session_get().disable_computer then return end

	local client = ent.client
	if client.pers.game_helpchanged ~= level.helpchanged then
		client.pers.game_helpchanged = level.helpchanged
		client.pers.helpchanged = 1
	end

	if client.pers.helpchanged ~= 0 and client.pers.helpchanged <= 3 and bit.band(level.framenum, 63) == 0 then
		client.pers.helpchanged = client.pers.helpchanged + 1
		ent:EmitSound("quake2/misc/pc_up.wav", 75, 100, 1, CHAN_ITEM)
	end

	--TODO: weapon looping sounds / environment looping sounds

end

function ClientEndServerFrame( ent )

	P_DamageFeedback( ent )
	P_CalcBlend( ent )

	if ent.client.resp.spectator then
		G_SetSpectatorStats( ent )
	else
		G_SetStats( ent )
	end

	G_SetClientSound( ent )

	if bit.band(level.framenum, 31) == 0 then

		if ent.client.showscores then
			--TODO: deathmatch scoreboard message
		end

		if ent.client.showhelp then

			ent.client.helpchanged = 0
			HelpComputerMessage(ent)
			gi.unicast(ent, false)

		end

	end

	if ent.client.showinventory then

		InventoryMessage(ent)
		gi.unicast(ent, false)

	end

end

local tab = {
	[ "$pp_colour_addr" ] = 0,
	[ "$pp_colour_addg" ] = 0,
	[ "$pp_colour_addb" ] = 0,
	[ "$pp_colour_brightness" ] = 0,
	[ "$pp_colour_contrast" ] = 1,
	[ "$pp_colour_colour" ] = 1,
	[ "$pp_colour_mulr" ] = 0,
	[ "$pp_colour_mulg" ] = 0,
	[ "$pp_colour_mulb" ] = 0,
}

-- brightness = 0.1
-- contrast = 1.1

hook.Add("RenderScreenspaceEffects", "q2_color_modify", function()

    --if not level.is_quake2 then return end

	local ps = playerstate_get()

	local blend_r = ps.blend[1]
	local blend_g = ps.blend[2]
	local blend_b = ps.blend[3]
	local blend_a = ps.blend[4]

	--DrawColorModify( tab )

	surface.SetDrawColor(blend_r*255,blend_g*255,blend_b*255,blend_a*255)
	surface.DrawRect(-1,-1,ScrW(),ScrH())

end)