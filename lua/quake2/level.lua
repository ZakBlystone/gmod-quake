module("quake2", package.seeall)

if SERVER then

    util.AddNetworkString("q2_level_sync")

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
    }

    function level_run_frame()

        level.framenum = level.framenum + 1
        level.time = level.framenum * FRAMETIME

        ai_set_sight_client()

        for _,v in ipairs(ents.GetAll()) do
            if not v.IsQuake2 then continue end

            v:QThink()
            v:QPostThink()
        end

        net.Start("q2_level_sync")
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
    }

    net.Receive("q2_level_sync", function()
        level.sync_time = RealTime()

        for _,v in ipairs(ents.GetAll()) do
            if not v.IsQuake2 then continue end
            v:BeginFrame()
        end
    end)

end