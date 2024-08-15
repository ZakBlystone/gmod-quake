module("quake2", package.seeall)

-- M_CatagorizePosition in q2 codebase
local point = Vector()
function M_CategorizePosition(ent)

    point:Set(ent.mins)
    point:Add(ent.maxs)
    point:Mul(0.5)
    point:Add(ent.origin)
    point.z = ent.mins.z + ent.origin.z + 2

    local contents = util.PointContents(point)
    if bit.band(contents, MASK_WATER) == 0 then
        ent.watertype = 0
        ent.waterlevel = 0
        return
    end

    ent.watertype = contents
    ent.waterlevel = 1
    point.z = point.z + 26
    contents = util.PointContents(point)

    if bit.band(contents, MASK_WATER) == 0 then return end

    ent.waterlevel = 2
    point.z = point.z + 22
    contents = util.PointContents(point)

    if bit.band(contents, MASK_WATER) ~= 0 then ent.waterlevel = 3 end

end

function M_WorldEffects(ent)

    local t = ent:GetTable()
    local world = game.GetWorld()
    if ent:Health() > 0 then
        if not t.CanSwim then
            if t.waterlevel < 3 then
                t.air_finished = level.time + 12
            elseif t.air_finished < level.time then
                if t.pain_debounce_time < level.time then
                    local dmg = 2 * math.floor(level.time - t.air_finished)
                    dmg = math.min(2 + dmg, 15)

                    T_Damage(ent, world, world, vec3_origin, ent.origin,
                        vec3_origin, dmg, 0, DAMAGE_NO_ARMOR, MOD_WATER)

                    t.pain_debounce_time = level.time + 1
                end
            end
        else
            if t.waterlevel > 0 then
                t.air_finished = level.time + 9
            elseif t.air_finished < level.time then
                if t.pain_debounce_time < level.time then
                    local dmg = 2 * math.floor(level.time - t.air_finished)
                    dmg = math.min(2 + dmg, 15)

                    T_Damage(ent, world, world, vec3_origin, t.origin,
                        vec3_origin, dmg, 0, DAMAGE_NO_ARMOR, MOD_WATER)

                    t.pain_debounce_time = level.time + 1
                end
            end
        end
    end

    if t.waterlevel == 0 then
        if bit.band(t.flags, FL_INWATER) ~= 0 then
            ent:EmitSound("quake2/player/watr_out.wav", 75, 100, 1)
            t.flags = bit.band(t.flags, bit.bnot(FL_INWATER))
        end
        return
    end

    local watertype = t.watertype
    if bit.band(watertype, CONTENTS_SLIME) ~= 0 
    and bit.band(watertype, CONTENTS_TRANSLUCENT) == 0
    and bit.band(t.flags, FL_IMMUNE_LAVA) == 0 then
        if t.damage_debounce_time < level.time then
            t.damage_debounce_time = level.time + 0.2
            T_Damage(ent, world, world, vec3_origin, t.origin,
            vec3_origin, 10 * t.waterlevel, 0, 0, MOD_LAVA)
        end
    end

    if bit.band(watertype, CONTENTS_SLIME) ~= 0 
    and bit.band(watertype, CONTENTS_TRANSLUCENT) ~= 0
    and bit.band(t.flags, FL_IMMUNE_SLIME) == 0
    and bit.band(t.svflags, SVF_DEADMONSTER) == 0 then
        if t.damage_debounce_time < level.time then
            t.damage_debounce_time = level.time + 1
            T_Damage(ent, world, world, vec3_origin, t.origin,
            vec3_origin, 10 * t.waterlevel, 0, 0, MOD_SLIME)
        end
    end

    if bit.band(t.flags, FL_INWATER) == 0 then
        if bit.band(t.svflags, SVF_DEADMONSTER) == 0 then
            if bit.band(watertype, CONTENTS_SLIME) ~= 0 
            and bit.band(watertype, CONTENTS_TRANSLUCENT) == 0 then
                if math.random() <= 0.5 then
                    ent:EmitSound("quake2/player/lava1.wav", 75, 100, 1)
                else
                    ent:EmitSound("quake2/player/lava2.wav", 75, 100, 1)
                end
            elseif bit.band(watertype, CONTENTS_SLIME) ~= 0 
            and bit.band(watertype, CONTENTS_TRANSLUCENT) ~= 0 then
                ent:EmitSound("quake2/player/watr_in.wav", 75, 100, 1)
            elseif bit.band(watertype, CONTENTS_WATER) ~= 0 then
                ent:EmitSound("quake2/player/watr_in.wav", 75, 100, 1)
            end
        end

        t.flags = bit.bor(t.flags, FL_INWATER)
        t.damage_debounce_time = 0
    end

end