module("quake2", package.seeall)

cvar_ai_noshoot = CreateConVar("q2_ai_noshoot", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)

function monster_fire_bullet( self, start, dir, damage, kick, hspread, vspread, flashtype )

    --print("DAMAGE: " .. tostring(damage))

    --debugoverlay.Line(start, start+dir*1000, 0.5, Color(50,120,255))

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_bullet(self, start, dir, damage, kick, hspread, vspread, MOD_MACHINEGUN)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function monster_fire_shotgun( self, start, dir, damage, kick, hspread, vspread, count, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_shotgun(self, start, dir, damage, kick, hspread, vspread, count, MOD_SHOTGUN)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function monster_fire_blaster( self, start, dir, damage, speed, flashtype, effect )

    --self:SimpleFlash( flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_blaster(self, start, dir, damage, speed, effect, false)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function monster_fire_grenade( self, start, dir, damage, speed, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_grenade(self, start, dir, damage, speed, 2.5, damage + 40)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function monster_fire_rocket( self, start, dir, damage, speed, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_rocket(self, start, dir, damage, speed, damage + 20, damage)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function monster_fire_railgun( self, start, dir, damage, kick, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_rail(self, start, dir, damage, kick)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function monster_fire_bfg( self, start, dir, damage, speed, kick, damage_radius, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_bfg(self, start, dir, damage, speed, damage_radius)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function monster_fire_hit( self, aim, damage, kick )

    if cvar_ai_noshoot:GetBool() then return end

    if not IsValid(self.enemy) then return end
    local dir = self.enemy:GetPos() - self:GetPos()
    local range = dir:Length()

    if range > aim.x then return false end

    local mins, maxs = self:GetCollisionBounds()
    local emins, emaxs = self.enemy:GetCollisionBounds()
    if aim.x > mins.x and aim.y < maxs.y then
        range = range - emaxs.x
    else
        if aim.x < 0 then
            aim.x = emins.x
        else
            aim.x = emaxs.x
        end
    end

    local point = self:GetPos() + dir * range
    local tr = gi.trace(self:GetPos(), nil, nil, point, self, MASK_SHOT)

    if tr.fraction < 1 then

        if not IsValid(tr.ent) then return false end

        if not tr.ent.takedamage then return false end
        if HasFlagSV(tr.ent, SVF_MONSTER) or tr.ent.client then
            tr.ent = self.enemy
        end

    end

    local ang = self:GetAngles()
    local forward = ang:Forward()
    local right = ang:Right()
    local up = ang:Up()
    
    local point = self:GetPos() + forward * range
    point = point + aim.y * right
    point = point + aim.z * up

    local dir = point - self:GetPos()
    local kvec = (self.enemy:GetPos() + emins) + (emaxs - emins) * .5
    kvec:Sub(point)
    kvec:Normalize()

    self.enemy.velocity = self.enemy.velocity + kvec * kick

    if self.enemy.velocity.z > 0 then
        self.enemy.groundentity = nil
    end

    T_Damage( tr.ent, self, self, dir, point, vec3_origin, damage, kick / 2, DAMAGE_NO_KNOCKBACK, MOD_HIT )

    --[[local d = DamageInfo()
    d:SetDamage( damage )
    d:SetDamageType( DMG_SLASH )
    d:SetAttacker( self )
    d:SetDamageForce( kvec * kick * 100 )
    d:SetReportedPosition( point )

    --self.enemy:TakeDamageInfo(d)
    self.enemy:DispatchTraceAttack(d, tr.original)

    util.Decal("Blood", point, point + kvec * 20, self)]]

    --debugoverlay.Line(point, point + kvec * 300, 10, Color(180,255,0))
    --debugoverlay.Box(point, Vector(-2,-2,-2), Vector(2,2,2), 10, Color(100,0,0))

    return true

end

function monster_death_use(self)

    self.m_iClass = CLASS_NONE
    self.flags = bit.band(self.flags, bit.bnot(bit.bor(FL_FLY, FL_SWIM)))
    self.info.ai_flags = bit.band(self.info.ai_flags, AI_GOOD_GUY)

    if self.item then
        item_drop(self, self.item)
        self.item = nil
    end

    if self.deathtarget ~= nil then self.target = self.deathtarget end
    if self.target == nil then return end

    G_UseTargets(self, self.enemy)

end

function monster_triggered_start(self)

    self:SetFlagSV(SVF_NOCLIENT)
    self:SetSolid(SOLID_NONE)
    self.movetype = MOVETYPE_NONE
    self.nextthink = 0
    self.use = monster_triggered_spawn_use
    self.takedamage = DAMAGE_NO

end

function monster_triggered_spawn(self)

    self:SetSolid(SOLID_BBOX)
    self:ClearFlagSV(SVF_NOCLIENT)
    self.air_finished = level.time + 12
    self.takedamage = DAMAGE_AIM
    self.movetype = MOVETYPE_STEP

    monster_start_go(self)

    if IsValid(self.enemy) and bit.band(self.spawnflags,1) == 0 then
        if bit.band(self.enemy:GetFlags(), FL_NOTARGET) == 0 then
            ai_found_target(self)
            return
        end
    end

    self.enemy = nil

end

function monster_triggered_spawn_use(self, other, activator)

    --print("OK MONSTER WANTS TO SPAWN NOW: " .. tostring(self))

    self.think = monster_triggered_spawn
    self.nextthink = level.time + level.frametime

    if IsValid(activator) and activator.client then
        self.enemy = activator
    end

    self.use = self.MonsterUse

end

function monster_start_go(self)

    self.think = monster_think
    self.nextthink = level.time + level.frametime

    if self.target ~= nil then

        local notcombat, fixup, target = false, false, nil
        --print("LOOK FOR: " .. tostring(self.target))
        for v in G_Find("targetname", self.target) do
            if v:GetClass() == "q2_point_combat" then
                self.combattarget = self.target
                fixup = true
            else
                notcombat = true
            end
        end

        if notcombat and self.combattarget ~= nil then
            print(self:GetClass() .. " has target with mixed types")
        end

        if fixup then self.target = nil end

    end


    if self.target then

        self.goalentity = G_PickTarget(self.target)
        self.movetarget = self.goalentity

        if not IsValid(self.movetarget) then
            self.target = nil
            self.info.pause_time = 100000000
            self.info.stand(self)
        elseif self.movetarget:GetClass() == "q2_path_corner" then
            local v = self.goalentity:GetPos() - self:GetPos()
            self.ideal_yaw = util.v_to_yaw(v)
            local a = self:GetAngles()
            a.yaw = self.ideal_yaw
            self:SetAngles( a )
            self.info.walk(self)
            self.target = nil
        else
            self.goalentity = nil
            self.movetarget = nil
            self.info.pause_time = 100000000
            self.info.stand(self)
        end

    else

        self.info.pause_time = 100000000
        self.info.stand(self)

    end

end

function walkmonster_start_go(self)

    local flags = self.spawnflags
    if bit.band(flags, 2) == 0 and level.time < 2 then

        self:QDropToFloor()

        if IsValid(self.groundentity) then
            if not move_walk(self, 0, 0) then
                print(self:GetClass() .. " stuck in solid")
            end
        end
    end

    if self.yaw_speed == 0 then self.yaw_speed = 20 end
    if self.viewheight == 0 then self.viewheight = 25 end

    if bit.band(flags, 2) ~= 0 then -- do this later
        monster_triggered_start(self)
    else
        monster_start_go(self)
    end

end

function walkmonster_start(self)

    self.think = walkmonster_start_go
    monster_start(self)

end

function flymonster_start_go(self)

    if not move_walk(self, 0, 0) then
        print(self:GetClass() .. " stuck in solid at " .. tostring(self:GetPos()))
    end

    if self.yaw_speed == 0 then
        self.yaw_speed = 10
    end

    if self.viewheight == 0 then
        self.viewheight = 25
    end

    if bit.band(self.spawnflags, 2) ~= 0 then -- do this later
        monster_triggered_start(self)
    else
        monster_start_go(self)
    end

end

function flymonster_start(self)

    self:SetFlag( FL_FLY )
    self.think = flymonster_start_go
    self.flags = bit.bor(self.flags, FL_FLY)
    monster_start(self)

end

function swimmonster_start_go(self)

    if self.yaw_speed == 0 then
        self.yaw_speed = 10
    end

    if self.viewheight == 0 then
        self.viewheight = 10
    end

    if bit.band(self.spawnflags, 2) ~= 0 then -- do this later
        monster_triggered_start(self)
    else
        monster_start_go(self)
    end

end

function swimmonster_start(self)

    self.think = swimmonster_start_go
    self.flags = bit.bor(self.flags, FL_SWIM)
    monster_start(self)

end

function monster_start(self)

    if session_get().deathmatch ~= 0 then
        self:Remove()
        return false
    end

    if bit.band(self.spawnflags, 4) ~= 0 
    and not HasFlagAI(self, AI_GOOD_GUY) then
        self.spawnflags = bit.band(self.spawnflags, bit.bnot(4))
        self.spawnflags = bit.bor(self.spawnflags, 1)
    end

    if bit.band(self.spawnflags, 2) ~= 0 and self.targetname == nil then
        print("triggered " .. self:GetClass() .. " at " 
        .. tostring(self:GetPos()) .. " has no targetname")
    end

    if not HasFlagAI(self, AI_GOOD_GUY) then
        level.total_monsters = level.total_monsters + 1
    end

    -- look at g_monster.c : 758

    self.nextthink = level.time + level.frametime
    self.takedamage = DAMAGE_AIM
    self.air_finished = level.time + 12
    --TODO: renderfx |= RF_FRAMELERP -- (don't interpolate origin, animations)
    self.use = monster_use

    if self.max_health ~= 0 then
        self.max_health = self:Health()
    end

    self.clipmask = MASK_NPCSOLID
    self.deadflag = DEAD_NO
    self:ClearFlagSV( SVF_DEADMONSTER )
    self:SetFlagSV( SVF_MONSTER )

    if self.info.currentmove ~= nil then
        --TODO: double-check this
        local first = self.info.currentmove.first_frame
        local last = self.info.currentmove.last_frame
        self:SetFrame( math.random(first, last) )
    end

    self:AddFlags(FL_OBJECT)
    self:AddFlags(FL_AIMTARGET)

    if SERVER and not self.LoadingSave then

        self.pain_debounce_time = 0
        self.item_name = spawn_temp.item
        self.item = item_find_by_class(self.item_name)

    end

    self:SetCollisionGroup(COLLISION_GROUP_NPC)

    return true

end

cvar_debug_monsterthink = CreateConVar("q2_debug_monsterthink", "1", FCVAR_ARCHIVE)

function monster_think(self)

    if not cvar_debug_monsterthink:GetBool() then 
        self.nextthink = level.frametime 
        return 
    end

    M_MoveFrame(self)
    --move_check_ground(self)
    M_CategorizePosition(self)
    M_WorldEffects(self)
    M_SetEffects(self)

    G_TouchTriggers(self)

end

function monster_use(self, other, activator)

    if not IsValid(activator) then return end
    if IsValid(self.enemy) then return end
    if self:Health() <= 0 then return end
    if bit.band(activator:GetFlags(), FL_NOTARGET) ~= 0 then return end
    if not activator.client then
        if not HasFlagAI(activator, AI_GOOD_GUY) then return end
    end

    self.enemy = activator
    ai_found_target(self)

end

function M_SetEffects(ent)

    local current_skin = ent.Skin_Num
    if ent:Health() < ent.StartHealth / 2 then
        current_skin = current_skin + 1
    end
    ent:SetSkinNum(current_skin)

    ent:SetFX( bit.band(ent:GetFX(), bit.bnot( EF_COLOR_SHELL + EF_POWERSCREEN )) )
    ent:SetRFX( bit.band(ent:GetRFX(), bit.bnot( RF_SHELL_RED + RF_SHELL_GREEN + RF_SHELL_BLUE )) )

    if HasFlagAI(ent, AI_RESURRECTING) then
        ent:SetFlagFX(EF_COLOR_SHELL)
        ent:SetFlagRFX(RF_SHELL_RED)
    end

    if ent:Health() <= 0 then return end

    if ent.powerarmor_time > level.time then
        if ent.info.power_armor_type == POWER_ARMOR_SCREEN then
            ent:SetFlagFX(EF_POWERSCREEN)
            return
        elseif ent.info.power_armor_type == POWER_ARMOR_SHIELD then
            ent:SetFlagFX(EF_COLOR_SHELL)
            ent:SetFlagRFX(RF_SHELL_GREEN)
            return
        end
    end

end

function M_FlyCheck(self)

    if self:WaterLevel() ~= 0 then return end
    if math.random() > 0.5 then return end
    
    self.think = M_FliesOn
    self.nextthink = level.time + 5 + 10 * math.random()

end

function M_FliesOn(self)

    self:SetFlagFX( EF_FLIES )
    self.think = M_FliesOff
    self.nextthink = level.time + 60

end

function M_FliesOff(self)

    self:ClearFlagFX( EF_FLIES )

end

function M_MoveFrame(ent)

    --self.info.check_attack = monster_check_attack

    --print(self.info.idle_time)

    local t = ent:GetTable()
    local move = t.info.currentmove
    if move == nil then return end

    t.nextthink = level.time + level.frametime

    local info = t.info
    if info.next_frame ~= 0 and 
    info.next_frame >= move.first_frame and
    info.next_frame <= move.last_frame then

        if ent:GetFrame() ~= info.next_frame then
            ent:SetFrame( info.next_frame )
            info.ai_flags = bit.band(info.ai_flags, bit.bnot( AI_HOLD_FRAME ))
        end

        info.next_frame = 0

    else

        info.next_frame = 0

        if ent:GetFrame() == move.last_frame then
            if move.end_func then
                move.end_func(ent)
                move = info.currentmove
                if ent:HasFlagSV(SVF_DEADMONSTER) then return end
            end
        end

        if ent:GetFrame() < move.first_frame or
        ent:GetFrame() > move.last_frame then
            info.ai_flags = bit.band(info.ai_flags, bit.bnot( AI_HOLD_FRAME ))
            ent:SetFrame( move.first_frame )
        else
            if bit.band(info.ai_flags, AI_HOLD_FRAME) == 0 then
                ent:SetFrame( ent:GetFrame() + 1 )

                if ent:GetFrame() > move.last_frame then
                    ent:SetFrame( move.first_frame )
                end
            end
        end

    end

    local index = 1 + (ent:GetFrame() - move.first_frame)
    if move.frame[index].ai ~= nil then
        if bit.band(info.ai_flags, AI_HOLD_FRAME) == 0 then
            move.frame[index].ai(ent, move.frame[index].dist * info.scale * QUAKE2_SCALE)
        else
            --print("HOLDING FRAME")
            move.frame[index].ai(ent, 0)
        end
    end

    if move.frame[index].think ~= nil then
        move.frame[index].think(ent, unpack(move.frame[index].args))
    end

end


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
        if bit.band(t.flags, FL_SWIM) == 0 then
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

local explode_offsets = {
    Vector(-24,-24,0),
    Vector(24,24,0),
    Vector(24,-24,0),
    Vector(-24,24,0),
    Vector(-48,-48,0),
    Vector(48,48,0),
    Vector(48,-48,0),
    Vector(-48,48,0),
}

function M_BossExplode(self)

    self.think = M_BossExplode
    local org = Vector(self.origin)
    org.z = org.z + 24 + math.random(0,15)

    self.count = self.count + 1
    if explode_offsets[self.count] then
        org:Add(explode_offsets[self.count])
    else

        for i=1,2 do
            ThrowGib(self, "models/objects/gibs/sm_meat/tris.md2", 500, GIB_ORGANIC)
        end
    
        for i=1,8 do
            ThrowGib(self, "models/objects/gibs/sm_metal/tris.md2", 500, GIB_METALLIC)
        end
    
        ThrowGib(self, "models/objects/gibs/chest/tris.md2", 500, GIB_ORGANIC)
        ThrowGib(self, "models/objects/gibs/gear/tris.md2", 500, GIB_ORGANIC)

        self.deadflag = DEAD_DEAD
        self:Remove()
        return
    end

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_EXPLOSION1)
    gi.WritePosition(org)
    gi.multicast(self.origin, MULTICAST_PVS)

    self.nextthink = level.time + 0.1

end

function M_MuzzlePos(self, flashtype)

    local ang = self:GetAngles()
	local forward = ang:Forward()
	local right = ang:Right()
	local start = Vector()

	util.v_project_source( 
	self:GetPos(), 
	monster_flash_offset[flashtype] * (QUAKE2_SCALE),
	forward,
	right,
	start
	)

    return start, forward

end