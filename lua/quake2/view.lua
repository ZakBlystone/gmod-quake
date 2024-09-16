module("quake2", package.seeall)

cvar_player_sounds = CreateConVar("q2_player_sounds", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_computer_updated = CreateConVar("q2_player_computer_sound", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED)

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
    if level.time > ply.pain_debounce_time and 
    client.invincible_framenum <= level.framenum and
    ply.health > 0 then

        ply.pain_debounce_time = level.time + 0.7
        local r = math.random(1,2)
        local l = 100
        if ply.health < 25 then
            l = 25
        elseif ply.health < 50 then
            l = 50
        elseif ply.health < 75 then
            l = 75
        end

        if cvar_player_sounds:GetBool() then
            local snd = ("quake2/player/male/pain%i_%i.wav"):format(l, r)
            ply:EmitSound(snd, 75, 100, 1, CHAN_VOICE)
        end

    end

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
    if client.quad_framenum > level.framenum then

        local remaining = client.quad_framenum - level.framenum
        if remaining == 30 then
            ply:EmitSound("quake2/items/damage2.wav", 75, 100, 1, CHAN_ITEM)
        end

        if remaining > 30 or (remaining % 4) ~= 0 then
            AddBlend(0, 0, 1, 0.08, client.ps.blend)
        end

    elseif client.invincible_framenum > level.framenum then

        local remaining = client.invincible_framenum - level.framenum
        if remaining == 30 then
            ply:EmitSound("quake2/items/protect2.wav", 75, 100, 1, CHAN_ITEM)
        end

        if remaining > 30 or (remaining % 4) ~= 0 then
            AddBlend(1, 1, 0, 0.08, client.ps.blend)
        end

    elseif client.enviro_framenum > level.framenum then

        local remaining = client.enviro_framenum - level.framenum
        if remaining == 30 then
            ply:EmitSound("quake2/items/airout.wav", 75, 100, 1, CHAN_ITEM)
        end

        if remaining > 30 or (remaining % 4) ~= 0 then
            AddBlend(0, 1, 0, 0.08, client.ps.blend)
        end

    elseif client.breather_framenum > level.framenum then

        local remaining = client.breather_framenum - level.framenum
        if remaining == 30 then
            ply:EmitSound("quake2/items/airout.wav", 75, 100, 1, CHAN_ITEM)
        end

        if remaining > 30 or (remaining % 4) ~= 0 then
            AddBlend(0.4, 1, 0.4, 0.08, client.ps.blend)
        end

    end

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
        if cvar_computer_updated:GetBool() then
		    ent:EmitSound("quake2/misc/pc_up.wav", 75, 100, 1, CHAN_ITEM)
        end
    end

    --TODO: weapon looping sounds / environment looping sounds

end

function P_FallingDamage( ent )

    --print(ent.client.oldvelocity.z .. " -> " .. ent.velocity.z .. " " .. tostring(ent.groundentity))

    local delta = 0

    if ent:GetMoveType() == _G.MOVETYPE_NOCLIP then return end

    if ent.client.oldvelocity.z < 0 and
    ent.velocity.z > ent.client.oldvelocity.z and
    ent.client.oldgroundentity == NULL then

        delta = ent.client.oldvelocity.z

    else

        if ent.client.oldgroundentity == NULL then return end
        delta = ent.velocity.z - ent.client.oldvelocity.z
        if delta > 0 then return end

    end

    delta = delta / QUAKE2_SCALE
    delta = delta * delta * 0.0001

    if ent.waterlevel == 3 then return end
    if ent.waterlevel == 2 then delta = delta * 0.25 end
    if ent.waterlevel == 1 then delta = delta * 0.5 end
    if delta < 1 then return end
    if delta < 15 then
        -- TODO: Footstep
        return
    end

    if delta > 30 then
        if ent.health > 0 then
            if cvar_player_sounds:GetBool() then
                if delta >= 55 then
                    ent:EmitSound("quake2/player/male/fall1.wav", 75, 100, 1, CHAN_AUTO)
                else
                    ent:EmitSound("quake2/player/male/fall2.wav", 75, 100, 1, CHAN_AUTO)
                end
            end
        end

        ent.pain_debounce_time = level.time
        local damage = math.max((delta - 30) / 2, 1)
        local dir = Vector(0,0,1)
        
        if bit.band(session_get().dmflags, DF_NO_FALLING) == 0 then
            local world = game.GetWorld()
            T_Damage(ent, world, world, dir, ent.origin, vec3_origin, damage, 0, 0, MOD_FALLING)
        end

    else

        if cvar_player_sounds:GetBool() then
            ent:EmitSound("quake2/player/land1.wav", 75, 100, 1, CHAN_AUTO)
        end

    end

end

function P_WorldEffects( ent )

    local waterlevel = ent.waterlevel
    local old_waterlevel = ent.client.old_waterlevel

    local breather = ent.client.breather_framenum > level.framenum
    local envirosuit = ent.client.enviro_framenum > level.framenum

    if ent:GetMoveType() == _G.MOVETYPE_NOCLIP then
        ent.air_finished = level.time + 12
        return
    end

    local watertype = util.PointContents(ent.origin)
    if old_waterlevel == 0 and waterlevel ~= 0 then
        PlayerNoise(ent, ent.origin, PNOISE_SELF)
        if bit.band(watertype, CONTENTS_SLIME) ~= 0 and bit.band(watertype, CONTENTS_TRANSLUCENT) ~= 0 then
            ent:EmitSound("quake2/player/watr_in.wav", 75, 100, 1, CHAN_AUTO)
        elseif bit.band(watertype, CONTENTS_SLIME) ~= 0 then
            ent:EmitSound("quake2/player/lava_in.wav", 75, 100, 1, CHAN_AUTO)
        elseif bit.band(watertype, CONTENTS_WATER) ~= 0 then
            ent:EmitSound("quake2/player/watr_in.wav", 75, 100, 1, CHAN_AUTO)
        end
    end

    if old_waterlevel ~= 0 and waterlevel == 0 then
        PlayerNoise(ent, ent.origin, PNOISE_SELF)
        ent:EmitSound("quake2/player/watr_out.wav", 75, 100, 1, CHAN_AUTO)
    end

    if old_waterlevel ~= 3 and waterlevel == 3 then
        ent:EmitSound("quake2/player/watr_un.wav", 75, 100, 1, CHAN_AUTO)
    end

    if old_waterlevel == 3 and waterlevel ~= 3 then
        if ent.air_finished < level.time then
            if cvar_player_sounds:GetBool() then
                ent:EmitSound("quake2/player/gasp1.wav", 75, 100, 1, CHAN_AUTO)
            end
            PlayerNoise(ent, ent.origin, PNOISE_SELF)
        else
            if cvar_player_sounds:GetBool() then
                ent:EmitSound("quake2/player/gasp2.wav", 75, 100, 1, CHAN_AUTO)
            end
        end
    end

    if waterlevel == 3 then
        if breather or envirosuit then
            ent.air_finished = level.time + 10

            if (ent.client.breather_framenum - level.framenum) % 25 == 0 then
                if ent.client.breather_sound == 0 then
                    ent:EmitSound("quake2/player/u_breath1.wav", 75, 100, 1, CHAN_AUTO)
                else
                    ent:EmitSound("quake2/player/u_breath2.wav", 75, 100, 1, CHAN_AUTO)
                end
                ent.client.breather_sound = bit.bnot(ent.client.breather_sound)
                PlayerNoise(ent, ent.origin, PNOISE_SELF)
            end
        end

        if ent.air_finished < level.time then
            if ent.client.next_drown_time < level.time and ent.health > 0 then
                ent.client.next_drown_time = level.time + 1
                ent.dmg = math.min(ent.dmg + 2, 15)
                ent.pain_debounce_time = level.time
                local world = game.GetWorld()
                T_Damage(ent, world, world, vec3_origin, 
                ent.origin, vec3_origin, 
                ent.dmg, 0, DAMAGE_NO_ARMOR, MOD_WATER)

                if cvar_player_sounds:GetBool() then
                    if ent:Health() <= 0 then
                        ent:EmitSound("quake2/player/drown1.wav", 75, 100, 1, CHAN_AUTO)
                    elseif math.random(1,2) == 1 then
                        ent:EmitSound("quake2/player/male/gurp1.wav", 75, 100, 1, CHAN_AUTO)
                    else
                        ent:EmitSound("quake2/player/male/gurp2.wav", 75, 100, 1, CHAN_AUTO)
                    end
                end

            end
        end
    else
        ent.air_finished = level.time + 12
        ent.dmg = 2
    end

    if waterlevel ~= 0 and bit.band(watertype, CONTENTS_SLIME) ~= 0 then
        local world = game.GetWorld()
        if bit.band(watertype, CONTENTS_SLIME) ~= 0 and bit.band(watertype, CONTENTS_TRANSLUCENT) ~= 0 then
            -- Slime
            if not envirosuit then
                T_Damage(ent, world, world, vec3_origin, ent.origin, 
                vec3_origin, waterlevel, 0, 0, MOD_SLIME)
            end

        elseif bit.band(watertype, CONTENTS_SLIME) ~= 0 then
            -- Lava
            if ent.health > 0 and 
            ent.pain_debounce_time <= level.time and 
            ent.client.invincible_framenum < level.framenum and
            bit.band(ent.flags, FL_GODMODE) == 0 then

                if cvar_player_sounds:GetBool() then
                    if math.random(1,2) == 1 then
                        ent:EmitSound("quake2/player/burn1.wav", 75, 100, 1, CHAN_AUTO)
                    else
                        ent:EmitSound("quake2/player/burn2.wav", 75, 100, 1, CHAN_AUTO)
                    end
                end
                ent.pain_debounce_time = level.time + 1

            end

            local m = envirosuit and 1 or 3
            T_Damage(ent, world, world, vec3_origin, ent.origin, 
            vec3_origin, m * waterlevel, 0, 0, MOD_LAVA)
        end
    end

end

function ClientEndServerFrame( ent )

    P_WorldEffects( ent )
    P_FallingDamage( ent )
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

hook.Add("OnPlayerJump", "q2_player_jump", function(ply, speed)

    if not SERVER then return end
    if cvar_player_sounds:GetBool() then
        ply:EmitSound("quake2/player/male/jump1.wav", 75, 100, 1, CHAN_AUTO)
    end

    PlayerNoise(ply, ply.origin, PNOISE_SELF)

end)

hook.Add("PlayerDeathSound", "q2_player_death_sound", function(ply)

    if cvar_player_sounds:GetBool() then
        if ply.waterlevel == 3 and bit.band(util.PointContents(ply.origin), CONTENTS_SLIME) == 0 then return true end
        timer.Simple(0.01, function()
            ply:EmitSound("quake2/player/male/death" .. math.random(1,4) .. ".wav", 75, 100, 1, CHAN_VOICE)
        end)
        return true
    end

end)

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