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

local normals = 
{
    Vector(-1,0,0),
    Vector(1,0,0),
    Vector(0,-1,0),
    Vector(0,1,0),
    Vector(0,0,-1),
    Vector(0,0,1),
    Vector(0,0,0),
}

local fmax = math.max
local fmin = math.min
function IntersectRayBox(ox, oy, oz, dx, dy, dz, x0, y0, z0, x1, y1, z1)

	local t0 = (x0 - ox) * dx
	local t1 = (x1 - ox) * dx
	local t2 = (y0 - oy) * dy
	local t3 = (y1 - oy) * dy
	local t4 = (z0 - oz) * dz
	local t5 = (z1 - oz) * dz

	local tmax = 
	fmin(
		fmin(
			fmax(t0,t1),
			fmax(t2,t3)
		),
		fmax(t4,t5)
	)

	if tmax < 0 then return false end

	local tmin = 
	fmax(
		fmax(
			fmin(t0,t1),
			fmin(t2,t3)
		),
		fmin(t4,t5)
	)

    local nrm = normals[7]
    if tmin == t0 then nrm = normals[1] end
    if tmin == t1 then nrm = normals[2] end
    if tmin == t2 then nrm = normals[3] end
    if tmin == t3 then nrm = normals[4] end
    if tmin == t4 then nrm = normals[5] end
    if tmin == t5 then nrm = normals[6] end

	if tmin > tmax then return false end
	return true, tmin, nrm

end

if SERVER then

    local find_functor
    function G_Find(ent, key, value)

        local idx = 1
        if type(ent) == "string" then return find_functor, {ent, key} end
        if ent ~= nil then idx = level.entity_index[ent] + 1 end
        for i = idx, #level.entities do
            local test = level.entities[i]
            if IsValid(test) and test[key] == value then return test end
        end

    end
    find_functor = function(a,b,c) return G_Find(b,a[1],a[2]) end

    for ent in G_Find("targetname", "t19") do
        print(ent)
    end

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

    local m = { GetTable = function(s) return s end }
    m.__index = m

    local delay_pool = nil
    for i=1, 4096 do

        delay_pool = {
            pooled = true,
            next = delay_pool,
        }

    end

    local function dp_alloc(etb)

        local t = delay_pool
        assert(t)
        t.message = etb.message
        t.target = etb.target
        t.killtarget = etb.killtarget
        delay_pool = t.next
        return t

    end

    local function dp_free(t)

        t.next = delay_pool
        delay_pool = t

    end

    local empty_list = {}
    local function FireKillTargets( etb )

        local killtarget = etb.killtarget
        if killtarget ~= nil then

            for _, v in ipairs(level.targetname_buckets[killtarget] or empty_list) do

                if v.classname == "q2_target_secret" then

                    level.total_secrets = level.total_secrets - 1

                elseif v.classname == "q2_target_goal" then

                    level.total_goals = level.total_goals - 1

                end

                v:Remove()

            end

        end

    end

    local TDEPTH = 0

    local function FireTargets( etb, activator )

        local target = etb.target
        if target ~= nil then

            --print("USE TARGET: " .. tostring(ent.target))

            local found = false
            for _, v in ipairs(level.targetname_buckets[target] or empty_list) do
                if v == ent then
                    print("!!!WARNING: Entity used itself")
                    continue
                end

                if v.QUse then
                    if v.IsPlaceholder or true then
                    --print( tostring(ent) .. " -> " .. tostring(v) .. " [" .. tostring(activator) .. "] - " .. TDEPTH )
                    end
                    TDEPTH = TDEPTH + 1
                    v:QUse(ent, activator)
                    TDEPTH = TDEPTH - 1
                    found = true
                else
                    print( "No use func for: " .. tostring(ent) .. " -> " .. tostring(v) .. " [" .. tostring(activator) .. "]" )
                end

            end

            if not found then
                print( "No use target for: " .. tostring(ent) .. " -> " .. tostring(target) )
            end

        else

            --print( "No target for: " .. tostring(ent))

        end

    end

    function G_UseTargets( ent, activator, nodelay )

        local gt = ent.GetTable
        local etb = gt and gt(ent) or ent
        if etb.pooled then dp_free(ent) end
        if not IsValid(activator) then print("IGNORE USE ON: " .. tostring(ent) .. ", NO ACTIVATOR!") return end

        if etb.delay ~= nil and etb.delay ~= 0 and not nodelay then

            level_timer(level.time + etb.delay, dp_alloc(etb), activator)
            return

        end

        if etb.message ~= nil and activator.client then

            gi.centerprintf(activator, "%s", etb.message)
            --TODO: play appropriate sounds
            activator:EmitSound("quake2/misc/talk1.wav")

        end

        FireKillTargets( etb )
        FireTargets( etb, activator )

    end

    function G_PickTarget(targetname)

        if targetname == nil then
            print("G_PickTarget called with NULL targetname")
            return
        end

        local choices = level.targetname_buckets[targetname] or empty_list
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

    function G_FindTeams()

        local c, c2 = 0,0
        local edicts = level.entities
        for i=1, #edicts do

            local e = edicts[i]
            if e.marked_for_remove then continue end
            if e.team == nil or e.team == "" then continue end
            if HasFlag(e, FL_TEAMSLAVE) then continue end

            local chain = e
            e.teammaster = e
            c = c + 1
            c2 = c2 + 1

            for j=i+1, #edicts do

                local e2 = edicts[j]
                if e2.marked_for_remove then continue end
                if e2.team == nil or e2.team == "" then continue end
                if HasFlag(e2, FL_TEAMSLAVE) then continue end

                if e.team == e2.team then
                    c2 = c2 + 1
                    chain.teamchain = e2
                    e2.teammaster = e
                    chain = e2
                    e2:SetFlag(FL_TEAMSLAVE)
                end

            end

        end

        print(("%i teams with %i entities"):format(c, c2))

    end

    function AddPointToBounds(v, mins, maxs)

        for i=1, 3 do
            mins[i] = math.min(mins[i], v[i])
            maxs[i] = math.max(maxs[i], v[i])
        end

    end

    local m_pi = math.pi
    local m_cos = math.cos
    local m_sin = math.sin
    local m_rad = math.rad
    local __vmeta = FindMetaTable("Vector")
    local __vunpack = __vmeta.Unpack
    local __vsetunpacked = __vmeta.SetUnpacked
    function AngleVectors(angles, forward, right, up)

        local p,y,r = __vunpack(angles)
        local angle = m_rad(y)
        local sy = m_sin(angle)
        local cy = m_cos(angle)
        local angle = m_rad(p)
        local sp = m_sin(angle)
        local cp = m_cos(angle)
        local angle = m_rad(r)
        local sr = m_sin(angle)
        local cr = m_cos(angle)

        __vsetunpacked(
            forward,
            cp * cy,
            cp * sy,
            -sp
        )

        __vsetunpacked(
            right,
            -1 * sr * sp * cy - cr * -sy,
            -1 * sr * sp * sy - cr * cy,
            -1 * sr * cp
        )

        __vsetunpacked(
            up,
            cr * sp * cy - sr * -sy,
            cr * sp * sy - sr * cy,
            cr * cp
        )

    end

    function vectoangles(vec, angles)

        local x,y,z = __vunpack(vec)
        local yaw = 0
        local pitch = 0
        if y == 0 and x == 0 then
            if z > 0 then
                pitch = 90
            else
                pitch = 270
            end
        else
            if x ~= 0 then
                yaw = math.atan2(y,x) * (180 / math.pi)
            elseif y > 0 then
                yaw = 90
            else
                yaw = -90
            end

            if yaw < 0 then yaw = yaw + 360 end

            local forward = math.sqrt(x*x + y*y)
            pitch = math.atan2(z, forward) * (180 / math.pi)

            if pitch < 0 then pitch = pitch + 360 end
        end

        __vsetunpacked(angles, -pitch, yaw, 0)

    end

    function AnglesNormalize(vec)

        local x,y,z = __vunpack(vec)
        while x > 360 do x = x - 360 end
        while x < 0 do x = x + 360 end
        while y > 360 do y = y - 360 end
        while y < 0 do y = y + 360 end
        __vsetunpacked(vec, x,y,z)

    end

    function KillBox(ent)

        if not IsValid(ent) then return end

        local found = ents.FindInBox(ent.mins + ent.origin, ent.maxs + ent.origin)

        for i=1, #found do
            if found[i].client or found[i].IsQuake2 then
                T_Damage(found[i], ent, ent, vec3_origin, 
                ent.origin, vec3_origin, 
                100000, 0, DAMAGE_NO_PROTECTION, MOD_TELEFRAG)
            end
        end

    end

end