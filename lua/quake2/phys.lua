module("quake2", package.seeall)

MAX_VELOCITY = 2000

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

function phys_impact( e1, trace )

    if not IsValid(e1) or trace == nil then return end

    local e2 = trace.ent

    if e1.touch ~= nil and e1:GetSolid() ~= SOLID_NONE then
        --print("E1 TOUCH: " .. tostring(e1))
        e1.touch(e1, e2, trace)
    end

    if e2.touch ~= nil and e2:GetSolid() ~= SOLID_NONE then
        --print("E2 TOUCH")
        e2.touch(e2, e1, nil)
    end

end

function phys_push_entity( ent, push )

    local start = ent:GetPos()
    local endpos = start + push

::retry::

    loop_safe()
    local mask = MASK_SOLID
    if ent.clipmask ~= 0 then
        mask = ent.clipmask
    end

    local mins, maxs = ent:GetCollisionBounds()
    local trace = g_trace(start, mins, maxs, endpos, {ent, ent:GetOwner()}, mask)
    --print(mins, maxs)

    if trace.startsolid or trace.allsolid then
        mask = bit.bxor(mask, CONTENTS_DEADMONSTER)
        trace = g_trace(start, mins, maxs, endpos, ent, mask)
        --print("Trace stuck on " .. tostring(trace.ent) .. " : " .. tostring(ent:GetOwner()))
    end

    ent:SetPos(trace.endpos)
    --print("Push entity: " .. tostring(start) .. " -> " .. tostring(trace.endpos))

    if trace.fraction ~= 1 then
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

function phys_toss( ent )

    --print("BEGIN WITH GROUND ENTITY: " .. tostring(ent.groundentity))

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

    local p,y,r = (ent.avelocity * level.frametime):Unpack()
    local av = Angle( p,y,r )
    ent:SetAngles( ent:GetAngles() + av )

    local move = ent.velocity * level.frametime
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
                ent.groundentity = trace.ent
                ent.velocity:SetUnpacked(0,0,0)
                ent.avelocity:SetUnpacked(0,0,0)
            end
        end
    end

end

function phys_push( ent, move, amove )


    ent:SetPos( ent:GetPos() + move )

    for _, v in ipairs(player.GetAll()) do
        if v.groundentity == ent then
            v:SetPos( v:GetPos() + move )
            --v:SetVelocity( move )
        end
    end

end

function phys_pusher( ent )

    if not IsValid(ent) then return end
    if ent:HasFlag( FL_TEAMSLAVE ) then return end

    -- TODO: team chain
    phys_push(ent, ent.velocity * level.frametime, ent.avelocity * level.frametime )


end