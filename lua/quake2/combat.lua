module("quake2", package.seeall)

meansOfDeath = MOD_UNKNOWN

local function CanDamage(target, inflictor)

    --TODO: Line-of-sight check for damage
    return true

end

function SpawnDamage(type, origin, normal)
    local effectdata = EffectData()
    effectdata:SetOrigin( origin )
    effectdata:SetFlags( 60 )
    effectdata:SetColor( 6 )
    effectdata:SetNormal( normal )
    util.Effect( "q2_splash", effectdata )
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

function T_Damage(target, inflictor, attacker, dir, point, normal, damage, knockback, dflags, mod)

    local take, save, client
    local session = session_get()
    local te_sparks = nil
    local kvel = Vector(0,0,0)

    if not IsValid(target) or not IsValid(inflictor) or not IsValid(attacker) then
        print("T_Damage: invalid inputs")
        print(" T: " .. tostring(target))
        print(" I: " .. tostring(inflictor))
        print(" A: " .. tostring(attacker))
        return
    end

    print("DAMAGE TARGET: " .. tostring(target))

    --if not target.takedamage then return end

    --TODO: Friendly fire

    meansOfDeath = mod

    if session.skill == SKILL_EASY and session.deathmatch == 0 and target.client then
        damage = math.floor(damage * 0.5)
        if damage == 0 then damage = 1 end
    end

    client = target.client

    if bit.band(dflags, DAMAGE_BULLET) then
        te_sparks = TE_BULLET_SPARKS
    else
        te_sparks = TE_SPARKS
    end

    dir:Normalize()

    --TODO: extra damage for monsters

    if HasFlag(target, FL_NO_KNOCKBACK) then knockback = 0 end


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
                else
                    kvel:Set( dir )
                    kvel:Mul( 500 * (knockback / mass) )
                end

                if target.velocity == nil and IsValid(phys) then
                    kvel:Set( dir )
                    kvel:Mul( phys:GetMass() * knockback * 10 )
                end

                if target.velocity ~= nil then
                    target.velocity:Add( kvel )
                elseif IsValid(phys) then
                    phys:ApplyForceOffset( kvel, point )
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

        --TODO: Protect sound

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

        local d = DamageInfo()
        d:SetDamage( take )
        d:SetDamageType( DMG_GENERIC )
        d:SetAttacker( attacker )
        d:SetInflictor( inflictor )
        d:SetDamageForce( kvel )
        d:SetReportedPosition( point )
        target:TakeDamageInfo(d)

        if client then

            util.Decal("Impact.Flesh", point - dir * 30, point + dir * 30, {attacker, inflictor})

            if math.random(1,2) == 1 then
                util.Decal("Blood", point - dir * 100, (point + dir * 1000) - Vector(0,0,150), {attacker, inflictor, target})
            end

            if math.random(1,10) == 1 then
                util.Decal("Blood", point - dir * 30, point + dir * 30, {attacker, inflictor})
            end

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
        if not ent.takedamage then continue end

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


    --TODO: handle lava
    if bit.band(contents, CONTENTS_SLIME) ~= 0 then
        AddBlend(1.0, 0.3, 0.0, 0.6, client.ps.blend) --this is lava
    elseif bit.band(contents, CONTENTS_SLIME) ~= 0 then
        AddBlend(0.0, 0.1, 0.05, 0.6, client.ps.blend)
    elseif bit.band(contents, CONTENTS_WATER) ~= 0 then
        AddBlend(0.5, 0.3, 0.2, 0.4, client.ps.blend)
    end

    --TODO: powerups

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