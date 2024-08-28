module("quake2", package.seeall)

if CLIENT then return end

STEPSIZE = 18 * QUAKE2_SCALE
DI_NODIR = -1

function point_contents(origin)

    return util.PointContents(origin)

end

function move_check_ground(ent)

    if bit.band(ent.flags, bit.bor(FL_FLY, FL_SWIM)) ~= 0 then
        return
    end

    if ent.velocity.z > 100 then
        ent.groundentity = nil
        return
    end

    local point = ent.origin + Vector(0,0,-0.25)
    local trace = gi.trace(ent.origin, ent.mins, ent.maxs, point, ent, MASK_NPCSOLID)

    if trace.plane.normal.z < 0.7 and not trace.startsolid then
        ent.groundentity = nil
        return
    end

    if not trace.startsolid and not trace.allsolid then
        ent.groundentity = trace.ent
        ent.velocity.z = 0
    end

end

local move_trace = gi.trace
local v_move_check_bottom_stop = Vector()
local v_move_check_bottom_start = Vector()
local v_mcb_mins = Vector()
local v_mcb_maxs = Vector()
function move_check_bottom(ent)

    local mins, maxs = v_mcb_mins, v_mcb_maxs
    local origin = ent.origin
    local start = v_move_check_bottom_start

    mins:Set(ent.mins)
    mins:Add(origin)
    maxs:Set(ent.maxs)
    maxs:Add(origin)


    start.z = mins.z - 1
    for x=0, 1 do
        for y=0, 1 do
            start.x = (x == 1) and maxs.x or mins.x
            start.y = (y == 1) and maxs.y or mins.y

            if bit.band(point_contents(start), CONTENTS_SOLID) == 0 then
                goto realcheck
            end
        end
    end

    do return true end

::realcheck::

    local stop = v_move_check_bottom_stop
    start.z = mins.z
    start.x = (mins.x + maxs.x) / 2
    start.y = (mins.y + maxs.y) / 2
    stop:SetUnpacked(
        start.x,
        start.y,
        start.z - 2 * STEPSIZE
    )

    local trace = move_trace(start, nil, nil, stop, ent, MASK_NPCSOLID)
    if trace.fraction == 1 then return false end

    local mid, bottom = trace.endpos.z, trace.endpos.z
    for x=0, 1 do
        for y=0, 1 do

            start.x = (x == 1) and maxs.x or mins.x
            start.y = (y == 1) and maxs.y or mins.y

            stop.x = start.x
            stop.y = start.y

            local trace = move_trace(start, nil, nil, stop, ent, MASK_NPCSOLID)
            if trace.fraction ~= 1 and trace.endpos.z > bottom then
                bottom = trace.endpos.z
            end

            if trace.fraction == 1 and mid - trace.endpos.z > STEPSIZE then
                return false
            end
        end
    end

    return true

end

-- TODO: figure out relink
local v_move_step_new_org = Vector()
local v_move_step_endp = Vector()
local v_old_org = Vector()
local v_test = Vector()
local v_testdelta = Vector()
function move_step(ent, move, relink)

    local stepsize = 0
    local new_org = v_move_step_new_org
    local water_level = ent.waterlevel or ent:WaterLevel()
    local mins, maxs = ent.mins, ent.maxs
    v_old_org:Set(ent.origin)
    new_org:Set(v_old_org)
    new_org:Add(move)

    if bit.band(ent.flags, bit.bor(FL_FLY, FL_SWIM)) ~= 0 then

        for i=1, 2 do
            
            if i == 1 and ent.enemy then

                if not IsValid(ent.goalentity) then
                    ent.goalentity = ent.enemy
                end

                if not IsValid(ent.goalentity) then continue end

                local dz = ent.origin.z - ent.goalentity:GetPos().z
                if ent.goalentity.client then
                    if dz > 40 then new_org.z = new_org.z - 8 end
                    if not (bit.band(ent.flags, FL_SWIM) ~= 0 and water_level < 2) then
                        if dz < 30 then
                            new_org.z = new_org.z + 8
                        end
                    end
                else
                    if dz > 8 then
                        new_org.z = new_org.z - 8
                    elseif dz > 0 then
                        new_org.z = new_org.z - dz
                    elseif dz < -8 then
                        new_org.z = new_org.z + 8
                    else
                        new_org.z = new_org.z + dz
                    end
                end

            end

            local trace = move_trace(ent.origin, mins, maxs, new_org, ent, MASK_NPCSOLID)

            -- fly monsters don't enter water voluntarily
            if bit.band(ent.flags, FL_FLY) ~= 0 then
                if water_level == 0 then
                    local test = trace.endpos + Vector(0,0, mins.z + 1 )
                    if bit.band(point_contents(test), MASK_WATER) ~= 0 then
                        return false
                    end
                end
            end

            -- swim monsters don't exit water voluntarily
            if bit.band(ent.flags, FL_SWIM) ~= 0 then
                if water_level < 2 then
                    local test = trace.endpos + Vector(0,0, mins.z + 1 )
                    if bit.band(point_contents(test), MASK_WATER) == 0 then
                        return false
                    end
                end
            end

            if trace.fraction == 1 then
                ent.origin:Set( trace.endpos )
                return true
            end

            if not IsValid(ent.enemy) then break end

        end

        return false

    end

    if bit.band(ent.info.ai_flags, AI_NOSTEP) == 0 then
        stepsize = STEPSIZE
    else
        stepsize = 1
    end

    new_org.z = new_org.z + stepsize
    local endp = v_move_step_endp
    endp:Set(new_org)
    endp.z = endp.z - stepsize * 2

    local trace = move_trace(new_org, mins, maxs, endp, ent, MASK_NPCSOLID)
    if trace.allsolid then return false end
    if trace.startsolid then
        new_org.z = new_org.z - stepsize
        trace = move_trace(new_org, mins, maxs, endp, ent, MASK_NPCSOLID)
        if trace.allsolid or trace.startsolid then return false end
    end

    -- don't go into water
    if water_level == 0 then
        v_testdelta:SetUnpacked(0,0, mins.z + 1)
        v_test:Set(trace.endpos)
        v_test:Sub(v_testdelta)
        if bit.band(point_contents(v_testdelta), MASK_WATER) ~= 0 then
            return false
        end
    end

    if trace.fraction == 1 then
        if HasFlag(ent, FL_PARTIALGROUND) then
            ent.origin:Add(move)
            ent.groundentity = nil
            return true
        else
            return false -- walked off an edge
        end
    end

    ent.origin:Set(trace.endpos)

    if not move_check_bottom(ent) then
        if HasFlag(ent, FL_PARTIALGROUND) then
            return true
        end

        ent.origin:Set(v_old_org)
        return false
    end

    if HasFlag(ent, FL_PARTIALGROUND) then
        ent.flags = bit.band(ent.flags, bit.bnot(FL_PARTIALGROUND))
    end

    ent.groundentity = trace.ent

    return true

end

local function anglemod(yaw)
    if yaw < 0 then yaw = yaw + 360 end
    return math.fmod(yaw, 360)
end

function move_change_yaw(ent)

    local angles = ent:GetAngles()

    local current = anglemod(angles.yaw)
    local ideal = ent.ideal_yaw

    if current == ideal then return end

    local move = ideal - current
    local speed = ent.yaw_speed

    if ideal > current then
        if move >= 180 then move = move - 360 end
    else
        if move <= -180 then move = move + 360 end
    end

    if move > 0 then
        if move > speed then move = speed end
    else
        if move < -speed then move = -speed end
    end

    ent:SetAngles(Angle(angles.pitch, anglemod(current + move), angles.roll))

end

local v_move_step_direction_prev = Vector()
local v_move_step_direction = Vector()
function move_step_direction(ent, yaw, dist)

    ent.ideal_yaw = yaw
    move_change_yaw(ent)

    yaw = math.rad(yaw)
    local vec = v_move_step_direction
    vec:SetUnpacked( math.cos(yaw) * dist, math.sin(yaw) * dist, 0 )
    v_move_step_direction_prev:Set( ent:GetPos() )

    if move_step(ent, vec, false) then

        local delta = ent:GetAngles().yaw - ent.ideal_yaw
        if delta > 45 and delta < 315 then
            ent:SetPos( v_move_step_direction_prev )
        end

        return true

    end

    return false

end

function move_fix_check_bottom(ent)

    ent.flags = bit.bor(ent.flags, FL_PARTIALGROUND)

end

local v_move_new_chase_dir_delta = Vector()
function move_new_chase_dir(actor, enemy, dist)

    if not IsValid(actor) or not IsValid(enemy) then return end

    local d = {0,0}

    --debugoverlay.Line( actor:GetPos() + Vector(0,0,30), actor:GetPos() + Vector( math.cos(actor.ideal_yaw / 57.3), math.sin(actor.ideal_yaw / 57.3), 1 ) * 30, 4, Color(255,100,100) )
    --debugoverlay.Line( actor:GetPos(), enemy:GetPos(), 4, Color(100,200,80) )

    -- TODO: might be negative, check for round-to-zero
    local olddir = anglemod( math.floor( actor.ideal_yaw / 45 ) * 45 )
    local turnaround = anglemod(olddir - 180)

    local tdir = 0
    local delta = v_move_new_chase_dir_delta
    v_move_new_chase_dir_delta:Set(enemy:GetPos())
    v_move_new_chase_dir_delta:Sub(actor:GetPos())

    if delta.x > 10 then
        d[1] = 0
    elseif delta.x < -10 then
        d[1] = 180 
    else
        d[1] = DI_NODIR
    end

    if delta.y < -10 then
        d[2] = 270
    elseif delta.y > 10 then
        d[2] = 90
    else
        d[2] = DI_NODIR
    end

    if d[1] ~= DI_NODIR and d[2] ~= DI_NODIR then
        if d[1] == 0 then
            tdir = d[2] == 90 and 45 or 315
        else
            tdir = d[2] == 90 and 135 or 215
        end

        if tdir ~= turnaround and move_step_direction(actor, tdir, dist) then
            return
        end
    end

    if bit.band(math.random(3), 1) ~= 0 or math.abs(delta.y) > math.abs(delta.x) then
        d[1], d[2] = d[2], d[1]
    end

    if d[1] ~= DI_NODIR and (d[1] ~= turnaround) and move_step_direction(actor, d[1], dist) then
        return
    end

    if d[2] ~= DI_NODIR and (d[2] ~= turnaround) and move_step_direction(actor, d[2], dist) then
        return
    end

    -- no direct path to player, pick another direction
    if olddir ~= DI_NODIR and move_step_direction(actor, olddir, dist) then
        return
    end

    if math.random(2) == 1 then

        for tdir = 0, 315, 45 do
            if tdir ~= turnaround and move_step_direction(actor, tdir, dist) then
                return
            end
        end

    else

        for tdir = 315, 0, -45 do
            if tdir ~= turnaround and move_step_direction(actor, tdir, dist) then
                return
            end
        end

    end

    if turnaround ~= DI_NODIR and move_step_direction(actor, turnaround, dist) then
        return
    end

    --print("CAN'T MOVE")
    actor.ideal_yaw = olddir -- can't move

    if not move_check_bottom(actor) then
        move_fix_check_bottom(actor)
    end

end

function move_close_enough(ent, goal, dist)

    if not IsValid(ent) or not IsValid(goal) then return false end

    local gmin, gmax = goal:GetCollisionBounds()
    local emin, emax = ent:GetCollisionBounds()
    local eorigin = ent:GetPos()
    local gorigin = goal:GetPos()

    emin:Add(eorigin)
    emax:Add(eorigin)

    gmin:Add(gorigin)
    gmax:Add(gorigin)

    for i=1, 3 do

        if gmin[i] > emax[i] + dist then return false end
        if gmax[i] < emin[i] - dist then return false end

    end

    return true

end

function move_to_goal(ent, dist)

    local goal = ent.goalentity
    if not IsValid(goal) then return end

    if not IsValid(ent.groundentity) and bit.band(ent.flags, bit.bor(FL_FLY, FL_SWIM)) == 0 then
        --return
    end

    if IsValid(ent.enemy) and move_close_enough(ent, ent.enemy, dist) then
        return
    end

    if math.random(3) == 1 or not move_step_direction(ent, ent.ideal_yaw, dist) then
        move_new_chase_dir(ent, goal, dist)
    end

end

local walk_vec = Vector()
function move_walk(ent, yaw, dist)

    local ground = ent.groundentity
    if not IsValid(ground) and bit.band(ent.flags, bit.bor(FL_FLY, FL_SWIM)) == 0 then -- TODO: Fix ground entity stuff :/
        --print("NOT ON GROUND")
        --return
    end

    yaw = math.rad(yaw)
    walk_vec:SetUnpacked(math.cos(yaw) * dist, math.sin(yaw) * dist, 0)

    move_step(ent, walk_vec, true)

end