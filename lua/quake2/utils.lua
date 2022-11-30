module("quake2", package.seeall)

function EntDebugMarker( ENT, text, color )

    print("DEF DEBUG MARKER: " .. tostring(ENT))
    ENT.Type = "anim"
    ENT.UpdateTransmitState = function()
        return TRANSMIT_PVS
    end

    local pdraw = ENT.Draw
    ENT.Draw = function(ent)
        if pdraw then pdraw(ent) end
        ent:DrawDebugMarker( text, color )
    end

end

if SERVER then

    function G_SetMoveDir(angles, movedir)

        angles = angles or Angle(0,0,0)
    
        if angles.y == -1 then
            movedir:Set( Vector(0,0,1) )
        elseif angles.y == -2 then
            movedir:Set( Vector(0,0,-1) )
        else
            movedir:Set( angles:Forward() )
        end
    
    end

    local locks = {}

    function G_UseTargets( ent, activator )

        if not IsValid(activator) then return end

        if ent.delay ~= nil and ent.delay ~= 0 then

            level_timer(level.time + ent.delay, function()
            
                local prev_delay = ent.delay
                ent.delay = 0
                G_UseTargets(ent, activator)
                ent.delay = prev_delay

            end)
            return

        end

        if ent.message ~= nil and activator.client then

            gi.centerprintf(activator, "%s", ent.message)
            --TODO: play appropriate sounds
            activator:EmitSound("quake2/misc/talk1.wav")

        end

        if ent.killtargets ~= nil then

            for _,v in ipairs(ents.FindByName(ent.killtargets)) do

                if v:GetClass() == "q2_target_secret" then

                    level.total_secrets = level.total_secrets - 1

                elseif v:GetClass() == "q2_target_goal" then

                    level.total_goals = level.total_goals - 1

                end

                v:Remove()

            end

        end

        if ent.target ~= nil then

            --print("USE TARGET: " .. tostring(ent.target))

            locks[ent] = true

            local found = false
            for _,v in ipairs(ents.FindByName(ent.target)) do

                if v == ent or locks[v] then MsgC(Color(255,20,20), "!!!Re-entrant target: " .. tostring(ent) .. " -> " .. tostring(v) .. "\n") continue end

                if v.QUse then
                    if v.IsPlaceholder then
                    print( tostring(ent) .. " -> " .. tostring(v) .. " [" .. tostring(activator) .. "]" )
                    end
                    v:QUse(ent, activator)
                    found = true
                elseif v:GetClass() == "func_door" then
                    v:Fire("Open")
                    --print( tostring(ent) .. " -> " .. tostring(v) .. " [" .. tostring(activator) .. "]" )
                    found = true
                else
                    print( "No use func for: " .. tostring(ent) .. " -> " .. tostring(v) .. " [" .. tostring(activator) .. "]" )
                end

            end

            if not found then
                print( "No use target for: " .. tostring(ent) .. " -> " .. tostring(ent.target) )
            end

            locks[ent] = nil

        else

            print( "No target for: " .. tostring(ent))

        end

    end

    function G_PickTarget(targetname)

        if targetname == nil then
            print("G_PickTarget called with NULL targetname")
            return
        end

        local choices = {}

        for _,v in ipairs(ents.FindByName(targetname)) do

            choices[#choices+1] = v

        end

        if #choices == 0 then
            print("G_PickTarget: target " .. targetname .. " not found")
            return
        end

        return choices[math.random(1, #choices)]

    end

    function G_TouchTriggers(ent)

        if not IsValid(ent) then return end

        if ent.client or HasFlagSV(ent, SVF_MONSTER) then
            if ent:Health() <= 0 then return end
        end

        local pos = ent:GetPos()
        local mins, maxs = ent:GetCollisionBounds()
        local absmin, absmax = pos + mins, pos + maxs

        local touches = ents.FindInBox(absmin, absmax)
        for _,v in ipairs(touches) do

            if bit.band(v:GetSolidFlags(), FSOLID_TRIGGER) ~= 0 then

                if v.touch then
                    v.touch(v, ent, nil, nil)
                end

            end

        end

    end

end