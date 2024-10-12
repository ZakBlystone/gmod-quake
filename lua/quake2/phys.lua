module("quake2", package.seeall)

MAX_VELOCITY = 2000
PHYS_FRICTION = 6
PHYS_STOPSPEED = 100
PHYS_WATERFRICTION = 1

MAX_CLIP_PLANES = 5

cvar_debug_pushers = CreateConVar("q2_debug_pushers", "0", FCVAR_ARCHIVE)

local function q_gravity()
    return 800
end

function phys_add_gravity( ent )

    ent.velocity.z = ent.velocity.z - ent.gravity * q_gravity() * level.frametime

end

function phys_check_velocity( ent )

    if ent.velocity:Length() > MAX_VELOCITY then
        ent.velocity:Normalize()
        ent.velocity:Mul(MAX_VELOCITY)
    end

end

function phys_can_collide( e1, trace )

    if not IsValid(e1) or trace == nil then return false end

    local e2 = trace.ent
    if e2.CollisionFilter then
        if not e2:CollisionFilter(e1) then return false end
    end
    if e1.CollisionFilter then
        if not e1:CollisionFilter(e2) then return false end
    end

    return true

end

function phys_impact( e1, trace )

    if not IsValid(e1) or trace == nil then return end

    local e2 = trace.ent

    --print("TRACE IMPACT: " .. tostring(e1) .. "->" .. tostring(e2))

    if e1.touch ~= nil and (e1:GetSolid() ~= SOLID_NONE or e1.force_solid) then
        --print("E1 TOUCH: " .. tostring(e1))
        e1.touch(e1, e2, trace)
    end

    if e2.touch ~= nil and (e2:GetSolid() ~= SOLID_NONE or e2.force_solid) then
        --print("E2 TOUCH")
        e2.touch(e2, e1, nil)
    end

end

local v_phys_push_entity_endpos = Vector()
function phys_push_entity( ent, push )

    local ignored = {ent, ent:GetOwner(), ent.owner}
    local start = ent:GetPos()
    local endpos = v_phys_push_entity_endpos
    endpos:Set(start)
    endpos:Add(push)

::retry::

    loop_safe()
    local mask = MASK_SOLID
    if ent.clipmask ~= 0 then
        mask = ent.clipmask
    end

    local mins, maxs = ent:GetCollisionBounds()
    if mins:LengthSqr() == 0 and maxs:LengthSqr() == 0 then mins, maxs = nil, nil end
    local trace = gi.trace(start, mins, maxs, endpos, ignored, mask)
    --print(mins, maxs)

    if trace.startsolid or trace.allsolid then
        mask = bit.bxor(mask, CONTENTS_DEADMONSTER)
        trace = gi.trace(start, mins, maxs, endpos, ignored, mask)
        --print("Trace stuck on " .. tostring(trace.ent) .. " : " .. tostring(ent:GetOwner()))
    end

    ent:SetPos(trace.endpos)
    --print("Push entity: " .. tostring(start) .. " -> " .. tostring(trace.endpos) .. " [ " .. trace.fraction .. " ] ")

    if trace.fraction ~= 1 then

        if IsValid(trace.ent) and not phys_can_collide(ent, trace) then
            ignored[#ignored+1] = trace.ent
            ent:SetPos( start )
            goto retry
        end

        phys_impact(ent, trace)

        if not IsValid(trace.ent) and IsValid(ent) then
            --ent:SetPos( start )
            --goto retry
        end
    end

    if IsValid(ent) then
        --phys_touch_triggers(ent)
    end

    return trace

end

local function clip_velocity(v, normal, out, overbounce)

    local backoff = 0
    local blocked = 0

    if normal.z > 0 then
        blocked = bit.bor(blocked, 1)
    end

    if normal.z == 0 then
        blocked = bit.bor(blocked, 2)
    end

    backoff = v:Dot(normal) * overbounce

    local change = 0
    for i=1, 3 do
        change = normal[i] * backoff
        out[i] = v[i] - change

        if out[i] > -0.1 and out[i] < 0.1 then
            out[i] = 0
        end
    end

    return blocked

end

local v_phys_toss_move = Vector()
function phys_toss( ent )

    --print("BEGIN WITH GROUND ENTITY: " .. tostring(ent.groundentity))

    level_run_think(ent)

    if ent.velocity.z > 0 then
        ent.groundentity = nil
    end

    if not IsValid(ent.groundentity) and ent.groundentity ~= Entity(0) then
        ent.groundentity = nil
    end

    if IsValid(ent.groundentity) or ent.groundentity == Entity(0) then 
        return
    end

    local old_origin = ent:GetPos()
    phys_check_velocity(ent)

    if ent.movetype ~= MOVETYPE_FLY and ent.movetype ~= MOVETYPE_FLYMISSILE then
        phys_add_gravity(ent)
    end

    if ent.avelocity:LengthSqr() > 0 then
        ent.angles:Add( ent.avelocity * level.frametime )
    end

    if ent.velocity:LengthSqr() == 0 then return end
    local move = v_phys_toss_move
    move:Set(ent.velocity)
    move:Mul(level.frametime)

    local trace = phys_push_entity(ent, move)

    if not IsValid(ent) then return end

    if trace.fraction < 1 then
        local backoff = 1
        if ent.movetype == MOVETYPE_BOUNCE then
            backoff = 1.5
        end

        clip_velocity( ent.velocity, trace.plane.normal, ent.velocity, backoff)

        if trace.plane.normal.z > 0.7 then
            if ent.velocity.z < 60 or ent.movetype ~= MOVETYPE_BOUNCE then
                ent.groundentity = trace.ent or Entity(0)
                ent.velocity:SetUnpacked(0,0,0)
                ent.avelocity:SetUnpacked(0,0,0)
            end
        end
    end

end

local function phys_test_entity_pos( ent )

    local mask = 0
    if ent.clipmask ~= 0 then
        mask = ent.clipmask
    else
        mask = MASK_SOLID
    end

    if ent.mins == ent.maxs then return false end

    local trace = gi.trace( 
        ent.origin, 
        ent.mins, ent.maxs,
        ent.origin, ent.ent, mask, 
        COLLISION_GROUP_PLAYER )

    if trace.startsolid then
        if HasFlagSV(ent, SVF_DEADMONSTER) then
            if IsValid(trace.ent) and (trace.ent.client ~= nil or HasFlagSV(trace.ent, SVF_MONSTER)) then
                return false
            end
        end

        return true, trace.ent
    end

    return false

end

local pushed = {}
for i=1, 1024 do 
    pushed[i] = {
        ent = nil,
        origin = Vector(),
        angles = Vector(),
    }
end

local obstacle = nil
local num_pushed = 0
local angle_zero = Angle(0,0,0)
local skip_movetypes = {
    [MOVETYPE_PUSH] = true,
    [MOVETYPE_STOP] = true,
    [MOVETYPE_NONE] = true,
    [MOVETYPE_NOCLIP] = true,
}

local vmeta = FindMetaTable("Vector")
local __vlen = vmeta.Length
local __vset = vmeta.Set
local __vadd = vmeta.Add
local __vsub = vmeta.Sub
local __vmul = vmeta.Mul
local __vdot = vmeta.Dot
local __vsetunpacked = vmeta.SetUnpacked

local v_prev_origin = Vector()
local v_forward = Vector()
local v_right = Vector()
local v_up = Vector()
local v_org = Vector()
local v_org2 = Vector()
local v_move2 = Vector()
local a_temp = Angle()
local a_prev_angles = Angle()
function phys_push( pusher, move, amove )

    local dbg = cvar_debug_pushers:GetBool()

    __vset(v_prev_origin, pusher.origin )

    __vset(v_org, vec3_origin)
    __vsub(v_org, amove)
    AngleVectors(v_org, v_forward, v_right, v_up)

    num_pushed = num_pushed + 1
    local t = pushed[num_pushed]
    t.ent = pusher
    __vset(t.origin, pusher.origin )
    __vset(t.angles, pusher.angles )

    a_prev_angles:SetUnpacked( pusher.angles:Unpack() )

    __vadd(pusher.origin, move )
    __vadd(pusher.angles, amove )

    a_temp:SetUnpacked( pusher.angles:Unpack() )
    --a_prev_angles:Set(a_temp)
    pusher:QSetPos( pusher.origin )
    pusher:QSetAngles( a_temp )

    if not pusher.PhysVirtual then

        for _, v in ipairs(level.players) do
            if v.groundentity == pusher then
                --v:SetPos( v:GetPos() + move )
                --v:SetVelocity( move )
            end
        end

    end

    local p_origin = pusher.origin
    local p_mins = pusher.mins
    local p_maxs = pusher.maxs

    local psh_table = level.pushable_table
    for i=1, level.num_pushables do

        local check = psh_table[i]
        if check.groundentity ~= pusher then
            local overlap = util.IsOBBIntersectingOBB( 
                p_origin, a_temp, p_mins, p_maxs,
                check.origin, angle_zero, check.mins, check.maxs, 0 )
            if not overlap then continue end

            local block, blocked_by = phys_test_entity_pos(check)
            if not block then continue end
            if blocked_by ~= pusher and blocked_by ~= pusher.analog then continue end
            if blocked_by.client and check.IsPlayer then continue end
        end

        if pusher.movetype == MOVETYPE_PUSH or check.groundentity == pusher then

            num_pushed = num_pushed + 1
            local t = pushed[num_pushed]
            t.ent = check
            __vset(t.origin, check.origin )
            __vset(t.angles, check.angles )

            if check.IsPlayer and pusher.StopForPlayer then

            else
                __vadd(check.origin, move)

                __vset(v_org, check.origin)
                __vsub(v_org, p_origin)
                local rx = __vdot(v_org, v_forward)
                local ry = -__vdot(v_org, v_right)
                local rz = __vdot(v_org, v_up)
                __vsetunpacked(v_org2, rx, ry, rz)
                __vset(v_move2, v_org2)
                __vsub(v_move2, v_org)
                __vadd(check.origin, v_move2)
            end

            if check.groundentity ~= pusher then
                check.groundentity = nil
            end

            if check.IsItem then continue end

            local block, blocked_by = phys_test_entity_pos(check)
            if not block or blocked_by == pusher.analog then 

                if dbg then
                    print("PUSH: " .. tostring(check.ent) .. " : " .. tostring(move + v_move2))
                    debugoverlay.BoxAngles(t.origin, check.mins, check.maxs, angle_zero, 0.1, Color(255,120,0,20))
                    debugoverlay.BoxAngles(check.origin, check.mins, check.maxs, angle_zero, 0.1, Color(255,120,0,150))
                    debugoverlay.BoxAngles(p_origin - move, p_mins, p_maxs, a_prev_angles, 0.1, Color(0,255,0,20))
                    debugoverlay.BoxAngles(p_origin, p_mins, p_maxs, a_temp, 0.1, Color(0,255,0,150))
                end
                continue
            
            else

                if blocked_by.client and check.IsPlayer then continue end
                if dbg then
                    --level.pause = true
                    print("BLOCKING: " .. tostring(check.ent) .. " : " .. tostring(move + v_move2))
                    print("PUSHED ENTITY BLOCKED BY: " .. tostring(blocked_by))
                    debugoverlay.BoxAngles(t.origin, check.mins, check.maxs, angle_zero, 0.1, Color(255,0,0,20))
                    debugoverlay.BoxAngles(check.origin, check.mins, check.maxs, angle_zero, 0.1, Color(255,0,0,150))
                    debugoverlay.BoxAngles(p_origin - move, p_mins, p_maxs, a_prev_angles, 0.1, Color(0,255,0,20))
                    debugoverlay.BoxAngles(p_origin, p_mins, p_maxs, a_temp, 0.1, Color(0,255,0,150))
                end

            end

            __vsub(check.origin, move)
            block = phys_test_entity_pos(check)

            if not block then
                num_pushed = num_pushed - 1
                continue
            end

        end

        obstacle = check and check.ent or nil

        if dbg then print("BLOCKED BY: " .. tostring(obstacle)) end

        for i=num_pushed, 1, -1 do
            local t = pushed[i]

            if dbg then
                print("RESTORE: " .. tostring(t.ent) .. " " 
                .. tostring(t.ent.origin.z) .. " -> " 
                .. tostring(t.origin.z))
            end

            __vset(t.ent.origin, t.origin)
            __vset(t.ent.angles, t.angles)

            -- TODO: update client yaw??? (g_phys.c : 762)

        end

        pusher:QSetPos( v_prev_origin )
        pusher:QSetAngles( a_prev_angles )
        return false

    end

    -- TODO: touch triggers??? (g_phys.c : 776)
    return true

end

local v_dpos = Vector()
local v_dang = Vector()
function phys_pusher( ent )

    if HasFlag( ent, FL_TEAMSLAVE ) then return end

    num_pushed = 0

    local part = ent
    while part do
        if __vlen(part.velocity) ~= 0 or __vlen(part.avelocity) ~= 0 then
            __vset(v_dpos, part.velocity)
            __vmul(v_dpos, level.frametime)
            __vset(v_dang, part.avelocity)
            __vmul(v_dang, level.frametime)
            if not phys_push(part, v_dpos, v_dang ) then
                break -- blocked
            end
        end
        part = part.teamchain
    end

    if part ~= nil then

        local mv = ent
        while mv do
            if mv.nextthink > 0 then
                mv.nextthink = mv.nextthink + level.frametime
            end
            mv = mv.teamchain
        end

        if part.blocked then
            part.blocked(part, obstacle)
        else
            print("No block function for: " .. tostring(part))
        end

    else

        part = ent
        while part do
            level_run_think(part)
            part = part.teamchain
        end

    end

end

local flymove_planes = {Vector(),Vector(),Vector(),Vector(),Vector(),}
local fm_newvel = Vector()
local fm_oldvel = Vector()
local fm_primevel = Vector()
function phys_flymove( ent, time, mask )

    fm_oldvel:Set(ent.velocity)
    fm_primevel:Set(ent.velocity)

    local numbumps = 4
    local blocked = 0
    local new_velocity = fm_newvel
    local original_velocity = fm_oldvel
    local primal_velocity = fm_primevel
    local numplanes = 0
    local time_left = time
    local planes = flymove_planes
    
    ent.groundentity = nil

    for bumpcount = 1, numbumps do

        local endpos = ent.origin + ent.velocity * time_left
        local trace = gi.trace(ent.origin, ent.mins, ent.maxs, endpos, ent, mask)

        if trace.allsolid then
            --print("ENT STUCKSOLID 1 : " .. tostring(ent)) --TODO: FIX
            ent.velocity:SetUnpacked(0,0,0)
            return 3
        end

        if trace.fraction > 0 then
            ent.origin:Set(trace.endpos)
            ent.velocity:Set(original_velocity)
            numplanes = 0
        end

        if trace.fraction == 1 then
            break
        end

        local hit = trace.ent

        if trace.plane.normal.z > 0.7 then
            blocked = bit.bor(blocked, 1)
            if IsValid(hit) and (hit:GetSolid() == SOLID_VPHYSICS or hit:GetSolid() == SOLID_BSP) then -- TODO: Worldspawn?
                ent.groundentity = hit
            end
        end

        if trace.plane.normal.z == 0 then
            blocked = bit.bor(blocked, 2)
        end

        phys_impact(ent, trace)

        if not IsValid(ent) then break end

        time_left = time_left - time_left * trace.fraction

        if numplanes >= MAX_CLIP_PLANES then
            print("ENT STUCKSOLID 2 : " .. tostring(ent))
            ent.velocity:SetUnpacked(0,0,0)
            return 3
        end

        numplanes = numplanes + 1
        planes[numplanes]:Set(trace.plane.normal)

        local k = nil
        for i=1, numplanes do
            clip_velocity(original_velocity, planes[i], new_velocity, 1)
            local bad = false
            for j=1, numplanes do
                if j ~= i and planes[i] ~= planes[j] then
                    if new_velocity:Dot(planes[j]) < 0 then
                        bad = true
                        break
                    end
                end
            end
            if not bad then break end
            k = i
        end

        if k ~= numplanes then
            ent.velocity:Set(new_velocity)
        else
            if numplanes ~= 2 then
                --print("ENT STUCKSOLID 3 : " .. tostring(ent) .. " : " .. numplanes)
                ent.velocity:SetUnpacked(0,0,0)
                return 7
            end

            local dir = planes[1]:Cross(planes[2])
            local d = dir:Dot(ent.velocity)
            ent.velocity:Set(dir * d)
        end

        if ent.velocity:Dot(primal_velocity) <= 0 then
            ent.velocity:SetUnpacked(0,0,0)
            return blocked
        end

    end

    return blocked

end

function phys_step( ent )

    local water_level = ent:WaterLevel()
    if not ent.groundentity then
        move_check_ground(ent)
    end

    local groundentity = ent.groundentity

    -- TODO: maybe check max velocity here?

    local was_on_ground = false
    if util.IsValidOrWorld(groundentity) then
        was_on_ground = true
    else
        was_on_ground = false
    end

    if ent.avelocity.x ~= 0 or ent.avelocity.y ~= 0 or ent.avelocity.z ~= 0 then
        -- TODO: Add rotational friction
    end

    local hitsound = false
    if not was_on_ground then
        if bit.band(ent.flags, FL_FLY) == 0 then
            if not (bit.band(ent.flags, FL_SWIM) ~= 0 and water_level > 2) then
                if ent.velocity.z < -(800 * 0.1) then -- TODO: Actual sv_gravity value here
                    hitsound = true
                end

                if water_level == 0 then
                    phys_add_gravity(ent)
                end
            end
        end
    end

    if bit.band(ent.flags, FL_FLY) ~= 0 and ent.velocity.z ~= 0 then
        local speed = math.abs(ent.velocity.z)
        local control = math.min(speed, PHYS_STOPSPEED)
        local friction = PHYS_FRICTION / 3
        local newspeed = speed - level.frametime * control * friction
        newspeed = math.max(newspeed, 0)

        newspeed = newspeed / speed
        ent.velocity.z = ent.velocity.z * newspeed
    end

    if bit.band(ent.flags, FL_SWIM) ~= 0 and ent.velocity.z ~= 0 then
        local speed = math.abs(ent.velocity.z)
        local control = math.min(speed, PHYS_STOPSPEED)
        local newspeed = speed - level.frametime * control * PHYS_WATERFRICTION * water_level
        newspeed = math.max(newspeed, 0)

        newspeed = newspeed / speed
        ent.velocity.z = ent.velocity.z * newspeed
    end

    if ent.velocity:Length() ~= 0 then
        if was_on_ground or bit.band(ent.flags, bit.bor(FL_SWIM, FL_FLY)) ~= 0 then
            if not (ent:Health() <= 0 and not move_check_bottom(ent)) then
                local vel = ent.velocity
                local speed = math.sqrt(vel.x * vel.x + vel.y * vel.y)
                if speed ~= 0 then
                    local friction = PHYS_FRICTION
                    local control = math.min(speed, PHYS_STOPSPEED)
                    local newspeed = speed - level.frametime * control * friction
                    newspeed = math.max(newspeed, 0)

                    newspeed = newspeed / speed
                    ent.velocity.x = ent.velocity.x * newspeed
                    ent.velocity.y = ent.velocity.y * newspeed
                end
            end
        end

        local mask = MASK_NPCSOLID
        if not ent:HasFlagSV(SVF_MONSTER) then
            mask = MASK_SOLID
        end

        local oldorg = Vector(ent.origin)
        phys_flymove(ent, level.frametime, mask)

        if ent.origin ~= oldorg then
            local tr = gi.trace(ent.origin, ent.mins, ent.maxs, ent.origin, ent, mask)
            if tr.startsolid then
                print("STUCK SOLID: " .. tostring(ent))
                ent.origin:Set(oldorg)
            end
        end

        G_TouchTriggers(ent)

        if not IsValid(ent) then return end

        if util.IsValidOrWorld(ent.groundentity) then
            if not was_on_ground then
                if hitsound then
                    -- TODO: Play landing sound
                end
            end
        end

    end

    level_run_think(ent)

end

function phys_move_done(ent)

    --print("MOVE DONE")
    ent.velocity:SetUnpacked(0,0,0)
    ent.moveinfo.endfunc(ent)

end

function phys_move_final(ent)

    local move = ent.moveinfo
    --print("MOVE FINAL")
    if move.remaining_distance == 0 then phys_move_done(ent) return end

    ent.velocity = move.dir * (move.remaining_distance / level.frametime)

    ent.think = phys_move_done
    ent.nextthink = level.time + level.frametime

end

function phys_move_begin(ent)

    local move = ent.moveinfo
    if move.speed * level.frametime >= move.remaining_distance then
        phys_move_final(ent)
        return
    end

    ent.velocity = move.dir * move.speed
    local frames = math.floor( (move.remaining_distance / move.speed) / level.frametime )

    move.remaining_distance = move.remaining_distance - frames * move.speed * level.frametime
    ent.nextthink = level.time + (frames * level.frametime)
    ent.think = phys_move_final

    --print("BEGIN MOVE: " .. tostring(ent.velocity) .. " " .. tostring(move.dir) .. " " .. move.speed)
    --print("NEXT MOVE IN: " .. frames * level.frametime)

end

function phys_move_calc(ent, dest, func)

    local move = ent.moveinfo
    ent.velocity:SetUnpacked(0,0,0)
    move.dir:Set( dest - ent:GetPos() )
    move.remaining_distance = move.dir:Length()
    move.endfunc = func

    move.dir:Normalize()

    --[[if ent:GetClass() == "q2_func_door" then 
        print("MOVE DIR: " .. move.remaining_distance .. " : " .. tostring(move.dir.z) .. " : " .. tostring(dest.z) .. " : " .. tostring( ent:GetPos().z ) )
        print(move.start_origin)
        print(move.end_origin)
    end]]

    if move.speed == move.accel and 
    move.speed == move.decel then
        if level.current_entity == (ent:HasFlag(FL_TEAMSLAVE) and ent.teammaster or ent) then
            phys_move_begin(ent)
        else
            ent.nextthink = level.time + level.frametime
            ent.think = phys_move_begin
        end
    else
        move.current_speed = 0
        ent.think = phys_accel_move
        ent.nextthink = level.time + level.frametime
    end

end

function phys_accel_move(ent)

    local move = ent.moveinfo
    move.remaining_distance = move.remaining_distance - move.current_speed

    if move.current_speed == 0 then
        phys_calc_accel_move(ent.moveinfo)
    end

    phys_accelerate(ent.moveinfo)

    if move.remaining_distance <= move.current_speed then
        phys_move_final(ent)
        return
    end

    ent.velocity = move.dir * move.current_speed * 10
    ent.nextthink = level.time + level.frametime
    ent.think = phys_accel_move

end

function phys_calc_accel_move(move)

    local function AccelerationDistance(target, rate)
        return target * ((target / rate) + 1) / 2
    end

    move.move_speed = move.speed

    if move.remaining_distance < move.accel then
        move.current_speed = move.remaining_distance
        return
    end

    local accel_dist = AccelerationDistance(move.speed, move.accel)
	local decel_dist = AccelerationDistance(move.speed, move.decel)

    if move.remaining_distance - accel_dist - decel_dist < 0 then
        local f = (move.accel +
        move.decel) / (move.accel * move.decel)

        move.move_speed = (-2 + math.sqrt(4-4*f*(-2 * move.remaining_distance))) / (2 * f)
        decel_dist = AccelerationDistance(move.move_speed, move.decel)
    end

    move.decel_distance = decel_dist

end

function phys_accelerate(move)

	if move.remaining_distance <= move.decel_distance then

		if move.remaining_distance < move.decel_distance then

			if move.next_speed ~= 0 then
				move.current_speed = move.next_speed
				move.next_speed = 0
				return;
            end

			if move.current_speed > move.decel then
				move.current_speed = move.current_speed - move.decel
            end
		end

		return;
	end

	if move.current_speed == move.move_speed then

		if move.remaining_distance - move.current_speed <
        move.decel_distance then

			local p1_distance = move.remaining_distance - move.decel_distance
			local p2_distance = move.move_speed * (1.0 - (p1_distance / move.move_speed))
			local distance = p1_distance + p2_distance
			move.current_speed = move.move_speed
			move.next_speed = move.move_speed - move.decel * (p2_distance / distance)
			return
		end

	end

	if move.current_speed < move.speed then

		local old_speed = move.current_speed

		move.current_speed = move.current_speed + move.accel;

		if move.current_speed > move.speed then
			move.current_speed = move.speed;
        end

		if move.remaining_distance - move.current_speed >=
        move.decel_distance then
			return
		end

		local p1_distance = move.remaining_distance - move.decel_distance
		local p1_speed = (old_speed + move.move_speed) / 2.0
		local p2_distance = move.move_speed * (1.0 - (p1_distance / p1_speed))
		local distance = p1_distance + p2_distance
		move.current_speed =
			(p1_speed *
			 (p1_distance /
		 distance)) + (move.move_speed * (p2_distance / distance));
         move.next_speed = move.move_speed - move.decel *
							   (p2_distance / distance);
		return
	end

end

function phys_anglemove_done(ent)

    ent.avelocity:Mul(0)
    if ent.moveinfo.endfunc then ent.moveinfo.endfunc(ent) end

end

function phys_anglemove_final(ent)

    local move = nil
    if ent.moveinfo.state == STATE_UP then
        move = ent.moveinfo.end_angles - ent.angles
    else
        move = ent.moveinfo.start_angles - ent.angles
    end

    if move:Length() == 0 then
        phys_anglemove_done(ent)
        return
    end

    ent.avelocity:Set(move)
    ent.avelocity:Mul(1.0 / level.frametime)
    ent.think = phys_anglemove_done
    ent.nextthink = level.time + level.frametime

end

function phys_anglemove_begin(ent)

    local dest_delta = nil
    if ent.moveinfo.state == STATE_UP then
        dest_delta = ent.moveinfo.end_angles - ent.angles
    else
        dest_delta = ent.moveinfo.start_angles - ent.angles
    end

    local len = dest_delta:Length()
    local traveltime = len / ent.moveinfo.speed

    if traveltime < level.frametime then
        phys_anglemove_final(ent)
        return
    end

    local frames = math.floor(traveltime / level.frametime)

    ent.avelocity:Set(dest_delta)
    ent.avelocity:Mul(1.0 / traveltime)
    ent.nextthink = level.time + frames * level.frametime
    ent.think = phys_anglemove_final

end

function phya_anglemove_calc(ent, endfunc)

    ent.avelocity:Mul(0)
    ent.moveinfo.endfunc = endfunc

    if level.current_entity == (ent:HasFlag(FL_TEAMSLAVE) and ent.teammaster or ent) then
        phys_anglemove_begin(ent)
    else
        ent.nextthink = level.time + level.frametime
        ent.think = phys_anglemove_begin
    end

end

-- DOOR STUFF

function door_use_areaportals(self, open)

    if not IsValid(self) then return end
    if self.target == nil then return end
    local found = false

    for v in G_Find("targetname", self.target) do
        if v.classname == "q2_func_areaportal" then
            if open then v:Open() else v:Close() end
        end
    end

end

function door_spawn_trigger(ent)

    if HasFlag(ent, FL_TEAMSLAVE) then return end
    local teammaster = ent

    local trigger = ents.Create("q2_func_door_trigger")
    local lmins, lmaxs = 
        Vector(math.huge, math.huge, math.huge),
        Vector(-math.huge, -math.huge, -math.huge)

    local other = ent
    while other do
        local mins, maxs = Vector(other.mins), Vector(other.maxs)
        local omins, omaxs
        if other:GetClass() == "q2_func_door_rotating" then
            local center = other:QGetPos()
            omins = mins + center
            omaxs = maxs + center
        else
            omins = mins
            omaxs = maxs
        end
        AddPointToBounds(omins, lmins, lmaxs)
        AddPointToBounds(omaxs, lmins, lmaxs)
        other = other.teamchain
    end

    trigger:QSetPos( (lmins + lmaxs) / 2 )

    lmins.x = lmins.x - 60 * QUAKE2_SCALE
    lmins.y = lmins.y - 60 * QUAKE2_SCALE

    lmaxs.x = lmaxs.x + 60 * QUAKE2_SCALE
    lmaxs.y = lmaxs.y + 60 * QUAKE2_SCALE

    local center = (lmins + lmaxs) / 2
    lmins = lmins - center
    lmaxs = lmaxs - center

    trigger:SetSolid(SOLID_BBOX)
    trigger:SetMoveType(MOVETYPE_NONE)
    trigger:SetTrigger(true)
    trigger:Spawn()
    trigger.owner = teammaster
    trigger:SetCollisionBounds(lmins, lmaxs)

    if bit.band(teammaster.spawnflags, DOOR_START_OPEN) ~= 0 then
        door_use_areaportals(teammaster, true)
    end

    door_calc_move_speed(teammaster)

end

function door_calc_move_speed(self)

    if HasFlag(self, FL_TEAMSLAVE) then return end

    local min = math.abs(self.moveinfo.distance)

    local ent = self.teamchain
    while ent do
        min = math.min(math.abs(ent.moveinfo.distance), min)
        ent = ent.teamchain
    end

    local time = min / self.moveinfo.speed
    
    local ent = self.teamchain
    while ent do
        local newspeed = math.abs(ent.moveinfo.distance) / time
        local ratio = newspeed / ent.moveinfo.speed
        if ent.moveinfo.accel == ent.moveinfo.speed then
            ent.moveinfo.accel = newspeed
        else
            ent.moveinfo.accel = ent.moveinfo.accel * ratio
        end
        if ent.moveinfo.decel == ent.moveinfo.speed then
            ent.moveinfo.decel = newspeed
        else
            ent.moveinfo.decel = ent.moveinfo.decel * ratio
        end
        ent.moveinfo.speed = newspeed
        ent = ent.teamchain
    end

end

function door_hit_top(self)

    if not self:HasFlag(FL_TEAMSLAVE) then
        if self.DoorEndSound then
            self:DoSound( self.DoorEndSound, CHAN_AUTO, 70 )
        end
        -- TODO: stop looping sounds when implemented
    end

    self.moveinfo.state = STATE_TOP
    if bit.band(self.spawnflags, DOOR_TOGGLE) ~= 0 then
        return
    end

    if self.moveinfo.wait >= 0 then
        self.think = door_go_down
        self.nextthink = level.time + self.moveinfo.wait
    end

end

function door_hit_bottom(self)

    if not self:HasFlag(FL_TEAMSLAVE) then
        if self.DoorEndSound then
            self:DoSound( self.DoorEndSound, CHAN_AUTO, 70 )
        end
        -- TODO: stop looping sounds when implemented
    end

    self.moveinfo.state = STATE_BOTTOM
    door_use_areaportals(self, false)
    -- use areaportals

end

function door_go_down(self)

    if self.max_health ~= 0 then
        self.takedamage = DAMAGE_YES
        self.health = self.max_health
    end

    if not self:HasFlag(FL_TEAMSLAVE) then
        if self.DoorStartSound then
            self:DoSound( self.DoorStartSound, CHAN_AUTO, 70 )
        end
    end

    self.moveinfo.state = STATE_DOWN

    if self:GetClass() == "q2_func_door" then
        phys_move_calc(self, self.moveinfo.start_origin, door_hit_bottom)
    elseif self:GetClass() == "q2_func_water" then
        phys_move_calc(self, self.moveinfo.start_origin, door_hit_bottom)
    elseif self:GetClass() == "q2_func_door_rotating" then
        phya_anglemove_calc(self, door_hit_bottom)
    end

end

function door_go_up(self, activator)

    if not IsValid(activator) then return end

    if self.moveinfo.state == STATE_UP then return end
    if self.moveinfo.state == STATE_TOP then

        if self.moveinfo.wait >= 0 then
            self.nextthink = level.time + self.moveinfo.wait
        end

        return

    end

    if not self:HasFlag(FL_TEAMSLAVE) then
        if self.DoorStartSound then
            self:DoSound( self.DoorStartSound, CHAN_AUTO, 70 )
        end
    end

    self.moveinfo.state = STATE_UP

    if self:GetClass() == "q2_func_door" then
        phys_move_calc(self, self.moveinfo.end_origin, door_hit_top)
    elseif self:GetClass() == "q2_func_water" then
        phys_move_calc(self, self.moveinfo.end_origin, door_hit_top)
    elseif self:GetClass() == "q2_func_door_rotating" then
        phya_anglemove_calc(self, door_hit_top)
    end

    G_UseTargets(self, activator)
    door_use_areaportals(self, true)

end

function door_blocked(self, other)

    if not IsValid(other) then print("INVALID OBSTACLE ON DOOR!") return end

    if not HasFlagSV(other, SVF_MONSTER) and other.client == nil then
        T_Damage(other, self, self, vec3_origin, other.origin, 
            vec3_origin, 100000, 1, 0, MOD_CRUSH)

        -- TODO: additional checking?
        return
    end

    T_Damage(other, self, self, vec3_origin, other.origin,
        vec3_origin, self.dmg, 1, 0, MOD_CRUSH)

    if bit.band(self.spawnflags, DOOR_CRUSHER) ~= 0 then print("SHOULD CRUSH") return end

    if self.moveinfo.wait >= 0 then

        if self.moveinfo.state == STATE_DOWN then

            local ent = self.teammaster or self
            while ent do
                door_go_up(ent, ent)
                ent = ent.teamchain
            end

        else

            local ent = self.teammaster or self
            while ent do
                door_go_down(ent)
                ent = ent.teamchain
            end

        end

    end

end

function door_use(self, other, activator)

    if not IsValid(self) or not IsValid(activator) then return end

    if HasFlag(self, FL_TEAMSLAVE) then return end

    if bit.band(self.spawnflags, DOOR_TOGGLE) ~= 0 then
        if self.moveinfo.state == STATE_UP or self.moveinfo.state == STATE_TOP then
            local ent = self
            while ent do
                ent.message = nil
                door_go_down(ent)
                ent = ent.teamchain
            end
            return
        end
    end

    local ent = self
    while ent do
        ent.message = nil
        door_go_up(ent, activator)
        ent = ent.teamchain
    end
end

function rotating_blocked(self, other)

    if not IsValid(other) then return end

    T_Damage(other, self, self, vec3_origin, other.origin,
        vec3_origin, self.dmg, 1, 0, MOD_CRUSH)

end
