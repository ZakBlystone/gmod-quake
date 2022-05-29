module("quake2", package.seeall)

if SERVER then

    util.AddNetworkString("q2_level_sync")
    util.AddNetworkString("q2_level_lightstyle")

    local FRAMETIME = 0.1

    level = level or {
        sight_client = nil,
        sight_entity_framenum = 0,
        sound_entity_framenum = 0,
        sound2_entity_framenum = 0,
        sight_entity = nil,
        framenum = 0,
        sound_entity = nil,
        sound2_entity = nil,
        time = 0,
        loop_safe = 0,
        frametime = FRAMETIME,
        total_secrets = 0,
        found_secrets = 0,
        total_goals = 0,
        found_goals = 0,
        total_monsters = 0,
        killed_monsters = 0,
        current_entity = nil,
        mapname = game.GetMap(),
        intermissiontime = 0,
        timers = {},
        pause = false, --pause all level logic
    }

    hook.Add("PlayerSelectSpawn", "q2_level_player_spawn", function()
    
        local spawns = ents.FindByClass("q2_info_player_start")
        local coop_spawns = ents.FindByClass("q2_info_player_coop")
        local dm_spawns = ents.FindByClass("q2_info_player_deathmatch")

        for _, spot in ipairs(spawns) do
            if spot.targetname ~= nil then continue end
            return spot
        end

    end)

    hook.Add("InitPostEntity", "q2_level_init", function()
    
        local tg = ents.FindByName("ai_temp_goal")
        if not IsValid(tg) then
            tg = ents.Create("q2_base_entity")
            tg:SetPos(Vector(0,0,0))
            tg:Spawn()
            level.ai_temp_goal = tg
        end
        level.ai_temp_goal = tg
        level.is_quake2 = #ents.FindByClass("q2_worldspawn") > 0

    end)

    hook.Add("PreCleanupMap", "q2_level_preclean", function()
        level.time = 0
        level.framenum = 0
        level.sight_entity_framenum = 0
        level.sound_entity_framenum = 0
        level.sound2_entity_framenum = 0
        level.sight_entity = nil
        level.sound_entity = nil
        level.sound2_entity = nil
        level.current_entity = nil
        level.total_secrets = 0
        level.found_secrets = 0
        level.total_goals = 0
        level.found_goals = 0
        level.total_monsters = 0
        level.killed_monsters = 0
        level.timers = {}
    end)

    local pending_lightstyle_transmit = false
    local lightstyle_cache = {}

    hook.Add("PostCleanupMap", "q2_level_postclean", function()

        print("RECREATE TEMP GOAL")
        local tg = ents.FindByName("ai_temp_goal")
        if not IsValid(tg) then
            tg = ents.Create("q2_base_entity")
            tg:SetPos(Vector(0,0,0))
            tg:Spawn()
            level.ai_temp_goal = tg
        end
        level.ai_temp_goal = tg

    end)

    local indent = 0
    local t_idx = 0


    function level_update_lightstyle(style, str)

        if lightstyle_cache[style] ~= str then

            lightstyle_cache[style] = str

            engine.LightStyle(style, str)
            pending_lightstyle_transmit = true

        end

    end

    function level_timer(time, func)

        --print( string.rep("\t", indent) .. "CREATE TIMER: " .. tostring(t_idx))


        level.timers[#level.timers+1] = {
            func = func,
            time = time,
            idx = t_idx,
        }

        t_idx = t_idx + 1

    end

    function loop_safe()
        level.loop_safe = level.loop_safe + 1
        if level.loop_safe > 1000 then
            error("INFINITE LOOP DETECTED!")
        end
    end

    function level_run_think(ent)

        local thinktime = ent.nextthink or 0

        if thinktime <= 0 then return true end
        if thinktime > level.time + 0.001 then return true end

        ent.nextthink = 0

        ent:QThink()
        ent:QPostThink()
        return false
    end

    local function level_run_entity(ent)
        
        level.current_entity = ent

        if ent:GetEvent() ~= EV_NONE then
            ent:SetEvent(EV_NONE) -- clear active event
        end
        --if ent.is_monster then return end

        level_run_think(ent)

        if ent.movetype == MOVETYPE_PUSH or ent.movetype == MOVETYPE_STOP then
            phys_pusher(ent)
        end
        if ent.movetype == MOVETYPE_BOUNCE or ent.movetype == MOVETYPE_FLYMISSILE then
            phys_toss(ent)
        end

        ent:QPostFrame()
    end

    local function level_run_player(ply)

        --TODO: temporary lava burning
        if not IsValid(ply) then return end
        if ply:Alive() and ply:Health() > 0 then
            if ply.next_burn == nil or ply.next_burn < level.time then
                ply.next_burn = level.time + 0.1
                local pc = util.PointContents(ply:GetPos())
                if bit.band(pc, CONTENTS_SLIME) ~= 0 then
                    local d = DamageInfo()
                    d:SetAttacker(ply)
                    d:SetInflictor(ply)
                    d:SetDamageType(DMG_BURN)
                    d:SetDamageForce( Vector(0,0,0) )
                    d:SetDamage(10)
                    ply:TakeDamageInfo(d)
                    --ply:Ignite(1, 0.1)
                end
            end
        end

    end

    function level_run_frame()

        if level.pause then 
            net.Start("q2_level_sync")
            net.WriteUInt( collectgarbage("count") * 1024, 32 )
            net.Broadcast()
            return 
        end

        if pending_lightstyle_transmit then
            print("Transmit updated lightstyles")
            net.Start("q2_level_lightstyle")
            net.Broadcast()
            pending_lightstyle_transmit = false
        end

        --print("NUM TIMERS: " .. tostring(#level.timers))

        for i=#level.timers, 1, -1 do
            local t = level.timers[i]
            if t.time <= level.time then
                --print(string.rep("\t", indent) .. "EXEC TIMER[" .. i .. "]: " .. tostring(t.idx))
                --indent = indent + 1
                t.func()
                --indent = indent - 1
                table.remove(level.timers,i)
            else
                --print("remain: " .. t.idx .. " " .. t.time - level.time)
            end
        end

        level.loop_safe = 0

        level.framenum = level.framenum + 1
        level.time = level.framenum * FRAMETIME

    
        for _,v in ipairs(player.GetAll()) do
            local off = v:GetViewOffset()
            if v:Crouching() then off = v:GetViewOffsetDucked() end
            v.__old_velocity = v:GetVelocity()
            v.velocity = v:GetVelocity()
            v.viewheight = off.z
            v.takedamage = true
            v.groundentity = v:GetGroundEntity()
            v.show_hostile = v.show_hostile or 0
            level_run_player(v)
        end

        ai_set_sight_client()

        for _,v in ipairs(ents.GetAll()) do
            if not v.IsQuake2 then continue end

            level_run_entity(v)
        end

        for _,v in ipairs(player.GetAll()) do
            if v.velocity ~= v.__old_velocity then
                v:SetVelocity(v.velocity)
                print("Player Pushed: ", tostring(v.velocity))
            end
        end

        net.Start("q2_level_sync")
        net.WriteUInt( collectgarbage("count") * 1024, 32 )
        net.Broadcast()

    end

    local ptime = CurTime()
    hook.Add("Think", "q2_level_think", function()

        if CurTime() - ptime > 0.1 then
            ptime = CurTime()
            level_run_frame()
        end

    end)

else

    level = level or {
        sync_time = 0,
        frame = 0,
        gckb_p = 0,
        gckb = 0,
    }

    net.Receive("q2_level_sync", function()
        level.sync_time = RealTime()
        level.gckb_p = level.gckb
        level.gckb = net.ReadUInt(32)
        level.frame = level.frame + 1

        for _,v in ipairs(ents.GetAll()) do
            if not v.IsQuake2 then continue end
            v:BeginFrame()
        end

        hook.Run("level_begin_frame")

        --print("Receive Sync: " .. level.sync_time)
    end)

    net.Receive("q2_level_lightstyle", function()
        
        render.RedownloadAllLightmaps()
        level.is_quake2 = true --TODO: kinda hacky

    end)

    hook.Add("HUDPaint", "q2_debug_groundentity", function()
    

        if true then return end
        local ply = LocalPlayer()
        local cvec = render.GetSurfaceColor(ply:EyePos() + ply:GetAimVector() * 100, ply:EyePos() + ply:GetAimVector() * 10000)

        surface.SetDrawColor(cvec.x * 255, cvec.y * 255, cvec.z * 255, 255)
        surface.DrawRect(0,0,128,128)

        
        local ent = LocalPlayer():GetGroundEntity()
        local v = IsValid(ent) and ent:GetVelocity() or Vector(0,0,0)
        draw.SimpleText( tostring(ent) .. " : " .. tostring(v), "DermaLarge", 0, 500 )

    end)

    hook.Add("NotifyShouldTransmit", "q2_handle_transmit", function(ent, should)
    
        --print("TRANSMIT UPDATE: " .. tostring(ent) .. " : " .. tostring(should))
        ent.transmit_state = should

    end)

end