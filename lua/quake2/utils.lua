module("quake2", package.seeall)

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

    function G_UseTargets( ent, activator )

        if not IsValid(activator) then return end

        if ent.delay ~= nil and ent.delay ~= 0 then

            level_timer(level.time + ent.delay, function()
            
                G_UseTargets(ent, activator)

            end)
            return

        end

        if ent.message ~= nil and activator:IsPlayer() then

            --TODO Centerprint
            activator:ChatPrint(ent.message)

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

            for _,v in ipairs(ents.FindByName(ent.target)) do

                if v == ent then continue end

                if v.QUse then
                    print( tostring(ent) .. " -> " .. tostring(v) .. " [" .. tostring(activator) .. "]" )
                    v:QUse(v, activator)
                end

                if v:GetClass() == "func_door" then
                    v:Fire("Open")
                end

            end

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

end