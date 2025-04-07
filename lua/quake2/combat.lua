module("quake2", package.seeall)

meansOfDeath = MOD_UNKNOWN

cvar_dmg_emulate_bullets = CreateConVar("q2_dmg_emulate_bullets", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_dmg_allow_dead = CreateConVar("q2_dmg_allow_dead", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_dmg_player_mult = CreateClientConVar("q2_dmg_player_mult", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_dmg_player_god = CreateClientConVar("q2_dmg_player_god", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)

local dest_samples = {
    Vector(0,0,0),
    Vector(15,15,0),
    Vector(15,-15,0),
    Vector(-15,15,0),
    Vector(-15,-15,0),
}

local v_dest = Vector()
local v_dest_offset = Vector()
function CanDamage(target, inflictor)

    if not IsValid(target) or not IsValid(inflictor) then return false end

    if target.movetype == MOVETYPE_PUSH and target.IsBrush then
        local dest = target:GetBrushPos()
        local trace = gi.trace(inflictor:GetPos(), nil, nil, dest, inflictor, MASK_SOLID)
        if trace.fraction == 1 then return true end
        if trace.ent == target then return true end
        return false
    end

    v_dest:Set(inflictor:GetPos())
    local dest = v_dest

    for i=1, #dest_samples do

        v_dest_offset:Set(dest)
        v_dest_offset:Add(dest_samples[i])

        local trace = gi.trace(v_dest_offset, nil, nil, 
        target:GetPos(), inflictor, MASK_SOLID)

        if trace.fraction == 1 
        or (trace.ent == target and not trace.startsolid) then return true end

    end

    return false

end

function SpawnDamage(type, origin, normal)

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(type)
    gi.WritePosition(origin)
    gi.WriteDir(normal)
    gi.multicast(origin, MULTICAST_PVS)

end

function CheckPowerArmor(ent, point, normal, damage, dflags)

    if not IsValid(ent) then return 0 end
    if damage == 0 then return 0 end

    local save = 0
    local power_armor_type = 0
    local power = 0
    local index = 0
    local client = ent.client
    local damagePerCell = 0
    local pa_te_type = 0

    if bit.band(dflags, DAMAGE_NO_ARMOR) ~= 0 then return 0 end

    if client then
        power_armor_type = PowerArmorType(ent)
        if power_armor_type ~= POWER_ARMOR_NONE then
            index = item_find("Cells").index
            power = client.pers.inventory[index]
        end
    elseif HasFlagSV(ent, SVF_MONSTER) then
        power_armor_type = ent.info.power_armor_type
        power = ent.info.power_armor_power
        index = 0
    else
        return 0
    end

    if power_armor_type == POWER_ARMOR_NONE then return 0 end
    if power == 0 then return 0 end

    if power_armor_type == POWER_ARMOR_SCREEN then
        local forward = ent:GetAngles():Forward()
        local vec = point - ent:GetPos()
        vec:Normalize()

        local dot = vec:Dot(forward)
        if dot <= 0.3 then return 0 end

        damagePerCell = 1
        pa_te_type = TE_SCREEN_SPARKS
        damage = math.floor(damage / 3)
    else
        damagePerCell = 2
        pa_te_type = TE_SHIELD_SPARKS
        damage = math.floor((2 * damage) / 2)
    end

    save = power * damagePerCell

    if save == 0 then return 0 end
    if save > damage then save = damage end

    SpawnDamage(pa_te_type, point, normal)
    ent.powerarmor_time = level.time + 0.2

    local power_used = math.floor(save / damagePerCell)
    if client then
        client.pers.inventory[index] = client.pers.inventory[index] - power_used
    else
        ent.info.power_armor_power = ent.info.power_armor_power - power_used
    end

    return save

end

function CheckArmor(ent, point, normal, damage, te_sparks, dflags)

    if not IsValid(ent) then return 0 end
    if damage == 0 then return 0 end

    local client = ent.client
    local save = 0

    if not client then return 0 end
    if bit.band(dflags, DAMAGE_NO_ARMOR) ~= 0 then return 0 end

    local index = ArmorIndex(ent)

    if index == 0 then return 0 end

    local armor = item_get_by_index(index)

    if bit.band(dflags, DAMAGE_ENERGY) ~= 0 then
        save = math.ceil( armor.info.energy_protection * damage )
    else
        save = math.ceil( armor.info.normal_protection * damage )
    end

    save = math.min(save, client.pers.inventory[index])

    if save == 0 then return 0 end

    client.pers.inventory[index] = client.pers.inventory[index] - save
    SpawnDamage(te_sparks, point, normal)

    return save

end

local mod_conversion = {
    [MOD_SLIME] = bit.bor(DMG_DIRECT),
    [MOD_LAVA] = bit.bor(DMG_DIRECT, DMG_BURN),
    --[MOD_HIT] = bit.bor(DMG_SLASH, DMG_CLUB),
}

local cvar_dmg_skill_levels = {
    GetConVar("sk_dmg_take_scale1"),
    GetConVar("sk_dmg_take_scale2"),
    GetConVar("sk_dmg_take_scale3"),
}
local function GetSkillLevelMultiplier()

    local skill = game.GetSkillLevel()
    local idx = math.Clamp(skill, 1, #cvar_dmg_skill_levels)
    return cvar_dmg_skill_levels[ idx ]:GetFloat()

end

-- TODO: Hack for now
local function OnSameTeam(ent1, ent2)

    return (ent1.client and ent2.client) and (ent1 ~= ent2)

end

function T_Damage(target, inflictor, attacker, dir, point, normal, damage, knockback, dflags, mod)

    if level.intermissiontime ~= 0 then return end
    if target.client and (target:Alive() == false and cvar_dmg_allow_dead:GetBool() == false) then
        return
    end

    if target.client and cvar_dmg_player_god:GetBool() then return end

    --if damage > 50 then damage = 50 end

    local take, save, client
    local session = session_get()
    local te_sparks = nil
    local kvel = Vector(0,0,0)

    if target == game.GetWorld() then return end
    if not IsValid(target) or not util.IsValidOrWorld(inflictor) or not util.IsValidOrWorld(attacker) then
        print("T_Damage: invalid inputs")
        print(" T: " .. tostring(target))
        print(" I: " .. tostring(inflictor))
        print(" A: " .. tostring(attacker))
        return
    end

    local session = session_get()
    if OnSameTeam(target, attacker) then
        if session.coop ~= 0 then
            damage = 0
        end
    end

    --print("DAMAGE TARGET: " .. tostring(target))
    --print(debug.traceback())

    --if not target.takedamage then return end

    --TODO: Friendly fire

    meansOfDeath = mod

    if session.skill == SKILL_EASY and session.deathmatch == 0 and target.client then
        damage = math.floor(damage * 0.5)
        if damage == 0 then damage = 1 end
    end

    client = target.client

    if bit.band(dflags, DAMAGE_BULLET) ~= 0 then
        te_sparks = TE_BULLET_SPARKS
    else
        te_sparks = TE_SPARKS
    end

    dir:Normalize()

    if bit.band(dflags or 0, DAMAGE_RADIUS) == 0 
    and HasFlagSV(target, SVF_MONSTER)
    and attacker.client
    and target.enemy == nil
    and target:Health() > 0 then
        damage = damage * 2
    end

    if HasFlag(target, FL_NO_KNOCKBACK) then knockback = 0 end

    local damage_force_mul = 1

    if bit.band(dflags, DAMAGE_NO_KNOCKBACK) == 0 then

        if knockback ~= 0 and target.movetype ~= MOVETYPE_NONE then
            if target.movetype ~= MOVETYPE_BOUNCE 
            and target.movetype ~= MOVETYPE_PUSH
            and target.movetype ~= MOVETYPE_STOP then

                local phys = target:GetPhysicsObject()
                local mass = math.max(target.mass or 0, 50)

                if target.client and attacker == target then
                    kvel:Set( dir )
                    kvel:Mul( 1600 * (knockback / mass) )
                    --print("KNOCKBACK BASED ON MASS : " .. tostring(kvel))
                else
                    kvel:Set( dir )
                    kvel:Mul( 500 * (knockback / mass) )
                    --print("KNOCKBACK BASED ON MASS : " .. tostring(kvel))
                end

                if target.client then damage_force_mul = 800 end

                if target.velocity == nil and IsValid(phys) then
                    kvel:Set( dir )
                    kvel:Mul( phys:GetMass() * knockback * 10 )
                    --print("KNOCKBACK BASED ON PHYS : " .. tostring(kvel))
                end

                if target.velocity ~= nil then
                    target.velocity:Add( kvel )
                elseif IsValid(phys) then
                    debugoverlay.Cross(point, 10, 5, Color(255,255,100))
                    debugoverlay.Line(point, point + kvel, 5, Color(255,255,100))
                    phys:ApplyForceOffset( kvel, point )
                    damage_force_mul = 0
                end

            end
        end

    end

    take = damage
    save = 0

    if HasFlag(target, FL_GODMODE) and bit.band(dflags, DAMAGE_NO_PROTECTION) == 0 then
        take = 0
        save = damage
        SpawnDamage(te_sparks, point, normal)
    end

    if client and (client.invincible_framenum > level.framenum )
    and bit.band(dflags, DAMAGE_NO_PROTECTION) == 0 then

        if target.pain_debounce_time < level.time then
            target:EmitSound("quake2/items/protect3.wav", 75, 100, 1, CHAN_AUTO)
            target.pain_debounce_time = level.time + 2
        end

        take = 0
        save = damage

    end

    local psave = CheckPowerArmor(target, point, normal, take, dflags)
    take = take - psave

    local asave = CheckArmor(target, point, normal, take, te_sparks, dflags)
    take = take - asave

    asave = asave + save

    if take ~= 0 then

        if HasFlagSV(target, SVF_MONSTER) or client then

            SpawnDamage(TE_BLOOD, point, normal)

        else

            SpawnDamage(te_sparks, point, normal)

        end

        local prev_health = target:Health()
        local killing = true --(prev_health - take) <= 0
        local dtype = DMG_GENERIC
        local skillmult = GetSkillLevelMultiplier()

        if target.client then take = take / skillmult end

        if killing then dtype = DMG_BULLET end
        dtype = DMG_DIRECT
        if cvar_dmg_emulate_bullets:GetBool() then
            dtype = DMG_BULLET
        end
        dtype = mod_conversion[mod] or dtype
        local d = DamageInfo()
        --print("KILL: " .. tostring(killing))
        d:SetDamage( take )
        d:SetDamageType( dtype )
        d:SetAttacker( attacker )
        d:SetInflictor( inflictor )
        d:SetDamageForce( kvel * damage_force_mul )
        d:SetReportedPosition( point )
        d:SetDamageBonus( 0 )
        d:SetMaxDamage( take )
        --target:TakeDamageInfo(d)

        --local tr = gi.trace(point, nil, nil, point + dir * 100, attacker, MASK_SHOT)
        if bit.band(dtype, DMG_BULLET) ~= 0 then

            if target.client then
                attacker:FireBullets({
                    Dir = dir,
                    Src = point,
                    HullSize = 4,
                    Spread = Vector(0,0,0),
                    Attacker = attacker,
                    Damage = take,
                    Force = take,
                    Distance = 80,
                    Num = 1,
                    Tracer = 0,
                })
            else
                local tr = util.TraceLine({
                    start = point,
                    endpos = point + dir * 30,
                    filter = {attacker, inflictor},
                    mask = MASK_SHOT,
                })
                target:DispatchTraceAttack(d, tr)
            end
        else
            target:TakeDamageInfo(d)
        end

        --[[if (prev_health - take) <= 0 and target:IsPlayer() and prev_health > 0 then
            timer.Simple(0, function()
                local rag = target:GetRagdollEntity()
                if IsValid(rag) then rag:Ignite(100, 1) end
            end)
        end]]

        if client then

            if cvar_dmg_emulate_bullets:GetBool() then
            --[[util.Decal("Impact.Flesh", point - dir * 30, point + dir * 30, {attacker, inflictor})

            if math.random(1,2) == 1 then
                util.Decal("Blood", point - dir * 100, (point + dir * 1000) - Vector(0,0,300), {attacker, inflictor, target})
            end]]
            end

            if target:Health() <= 0 and prev_health > 0 then 
                target:SetGroundEntity(nil)
                target:SetPos(target:GetPos() + Vector(0,0,16))
            end

            --[[if math.random(1,10) == 1 then
                util.Decal("Blood", point - dir * 30, point + dir * 30, {attacker, inflictor})
            end]]

        end

        --TODO: Handle killed

    end

    --TODO: M_ReactToDamage

    if client then
        client.damage_parmor = client.damage_parmor + psave
        client.damage_armor = client.damage_armor + asave
        client.damage_blood = client.damage_blood + take
        client.damage_knockback = client.damage_knockback + knockback
        client.damage_from = point
    end

end

function T_RadiusDamage(inflictor, attacker, damage, ignore, radius, mod)

    if not IsValid(inflictor) or not IsValid(attacker) then return end

    local origin = inflictor:GetPos()
    local found = ents.FindInSphere(origin, radius)
    local v = Vector()
    for _,ent in ipairs(found) do

        if ent == ignore then continue end
        if ent.takedamage == DAMAGE_NO then continue end

        local mins, maxs = ent:GetCollisionBounds()
        v:Set(mins)
        v:Add(maxs)
        v:Mul(0.5)
        v:Add( ent:GetPos() )
        v:Sub( origin )
        local points = damage - 0.5 * v:Length()

        if ent == attacker then
            points = points * 0.5
        end

        if points > 0 then

            points = math.floor(points)

            if CanDamage(ent, inflictor) then

                local dir = ent:GetPos() - origin
                T_Damage(ent, inflictor, attacker, dir, origin, Vector(0,0,0), points, points, DAMAGE_RADIUS, mod)

            end

        end

    end

end