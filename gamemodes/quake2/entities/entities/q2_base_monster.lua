module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.m_iClass = CLASS_COMBINE
ENT.Type = "ai"
ENT.Base = "q2_base_model"
ENT.Skin_Num = 0
ENT.Animated = true
ENT.ShouldGib = true
ENT.IsMonster = true
ENT.UseGeneratedHitboxModel = true

-- FRAME_ regex: #define FRAME_(\w+) (\d+)
-- mframe_t (\w+).*
-- ENT.$1 = mframes{

cvar_ai_noshoot = CreateConVar("q2_ai_noshoot", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)

function ENT:InitFields()

    if not BaseClass.InitFields(self) then return false end

    self.info = {
        currentmove = nil,
        ai_flags = 0,
        next_frame = 0,
        scale = 1.0,

        stand = nil,
        idle = nil,
        search = nil,
        walk = nil,
        run = nil,
        dodge = nil,
        attack = nil,
        melee = nil,
        sight = nil,
        check_attack = monster_check_attack,

        pause_time = 0,
        attack_finished = 0,

        saved_goal = Vector(0,0,0),
        search_time = 0,
        trail_time = 0,
        last_sighting = Vector(0,0,0),
        attack_state = 0,
        lefty = 0,
        idle_time = 0,
        link_count = 0,

        power_armor_type = 0,
        power_armor_power = 0,
    }

end

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:AddFlags(FL_OBJECT)
    self:AddFlags(FL_AIMTARGET)

    if SERVER and not self.LoadingSave then

        self:SetFlagSV(SVF_MONSTER)
        
        self.pain_debounce_time = 0
        self.item_name = spawn_temp.item
        self.item = item_find_by_class(self.item_name)

    end

    self:SetCollisionGroup(COLLISION_GROUP_NPC)

end

function ENT:HasFlagAI( flag )
    return bit.band(self.info.ai_flags, flag) ~= 0
end

function ENT:ClearFlagAI( flag )
    self.info.ai_flags = bit.band( self.info.ai_flags, bit.bnot(flag) )
end

function ENT:SetFlagAI( flag )
    self.info.ai_flags = bit.bor( self.info.ai_flags, flag )
end

function ENT:MuzzlePos( flashtype )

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

--[[function ENT:SimpleFlash( flashtype )

    local flash, forward = self:MuzzlePos(flashtype)

    flash = flash --+ Vector(0,0,6)

    --debugoverlay.Line(flash, flash+forward*100, 0.5, Color(166,255,50))

    local effectdata = EffectData()
    --effectdata:SetEntity(self)
    effectdata:SetStart( flash )
    effectdata:SetFlags(5)
    effectdata:SetOrigin( flash )
    effectdata:SetNormal( forward )
    effectdata:SetAngles( self:GetAngles() )
    effectdata:SetScale(2)
    effectdata:SetMagnitude(2)
    util.Effect( "q2_muzzleflash", effectdata )

end]]

function ENT:FireBullet( start, dir, damage, kick, hspread, vspread, flashtype )

    --print("DAMAGE: " .. tostring(damage))

    --debugoverlay.Line(start, start+dir*1000, 0.5, Color(50,120,255))

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_bullet(self, start, dir, damage, kick, hspread, vspread, MOD_MACHINEGUN)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function ENT:FireShotgun( start, dir, damage, kick, hspread, vspread, count, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_shotgun(self, start, dir, damage, kick, hspread, vspread, count, MOD_SHOTGUN)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function ENT:FireBlaster( start, dir, damage, speed, flashtype, effect )

    --self:SimpleFlash( flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_blaster(self, start, dir, damage, speed, effect, false)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function ENT:FireGrenade( start, dir, damage, speed, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_grenade(self, start, dir, damage, speed, 2.5, damage + 40)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function ENT:FireRocket( start, dir, damage, speed, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_rocket(self, start, dir, damage, speed, damage + 20, damage)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function ENT:FireRailgun( start, dir, damage, kick, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_rail(self, start, dir, damage, kick)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function ENT:FireBFG( start, dir, damage, speed, kick, damage_radius, flashtype )

    if cvar_ai_noshoot:GetBool() then return end

    weapon_fire_bfg(self, start, dir, damage, speed, damage_radius)

    gi.WriteByte(svc_muzzleflash2)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(flashtype)
    gi.multicast(start, MULTICAST_PVS)

end

function ENT:FireHit( aim, damage, kick )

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

function ENT:MoveFrame()

    --self.info.check_attack = monster_check_attack

    --print(self.info.idle_time)

    local move = self.info.currentmove
    if move == nil then return end

    self.nextthink = level.time + level.frametime

    local info = self.info
    if info.next_frame ~= 0 and 
    info.next_frame >= move.first_frame and
    info.next_frame <= move.last_frame then

        if self:GetFrame() ~= info.next_frame then
            self:SetFrame( info.next_frame )
            info.ai_flags = bit.band(info.ai_flags, bit.bnot( AI_HOLD_FRAME ))
        end

        info.next_frame = 0

    else

        info.next_frame = 0

        if self:GetFrame() == move.last_frame then
            if move.end_func then
                move.end_func(self)
                move = info.currentmove
                if self:HasFlagSV(SVF_DEADMONSTER) then return end
            end
        end

        if self:GetFrame() < move.first_frame or
        self:GetFrame() > move.last_frame then
            info.ai_flags = bit.band(info.ai_flags, bit.bnot( AI_HOLD_FRAME ))
            self:SetFrame( move.first_frame )
        else
            if bit.band(info.ai_flags, AI_HOLD_FRAME) == 0 then
                self:SetFrame( self:GetFrame() + 1 )

                if self:GetFrame() > move.last_frame then
                    self:SetFrame( move.first_frame )
                end
            end
        end

    end

    local index = 1 + (self:GetFrame() - move.first_frame)
    if move.frame[index].ai ~= nil then
        if bit.band(info.ai_flags, AI_HOLD_FRAME) == 0 then
            move.frame[index].ai(self, move.frame[index].dist * info.scale * QUAKE2_SCALE)
        else
            --print("HOLDING FRAME")
            move.frame[index].ai(self, 0)
        end
    end

    if move.frame[index].think ~= nil then
        move.frame[index].think(self, unpack(move.frame[index].args))
    end

end

function ENT:TriggerSpawn()

    self:SetSolid(SOLID_BBOX)
    self:ClearFlagSV(SVF_NOCLIENT)
    self.air_finished = level.time + 12
    self.takedamage = DAMAGE_AIM

    if self.CanSwim then
        self.movetype = MOVETYPE_STEP
    elseif self.CanFly then
        self.movetype = MOVETYPE_FLY
    else
        self.movetype = MOVETYPE_STEP
    end

    self:Start_Go()

    if IsValid(self.enemy) and bit.band(self.spawnflags,1) == 0 then
        if bit.band(self.enemy:GetFlags(), FL_NOTARGET) == 0 then
            ai_found_target(self)
            return
        end
    end

    self.enemy = nil

end

function ENT:TriggerUsed(other, activator)

    --print("OK MONSTER WANTS TO SPAWN NOW: " .. tostring(self))

    self.think = self.TriggerSpawn
    self.nextthink = level.time + level.frametime

    if IsValid(activator) and activator.client then
        self.enemy = activator
    end

    self.use = self.MonsterUse


end

function ENT:Start_Triggered()
    -- Hide until activated

    --print("START MONSTER: " .. tostring(self) .. " defer trigger")

    self:SetFlagSV(SVF_NOCLIENT)
    self:SetSolid(SOLID_NONE)
    self.movetype = MOVETYPE_NONE
    self.nextthink = 0
    self.use = self.TriggerUsed
    self.takedamage = DAMAGE_NO
end

function ENT:Start_Go()

    self.think = self.MonsterThink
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

function ENT:MonsterUse(other, activator)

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

function ENT:Start()

    if session_get().deathmatch ~= 0 then
        self:Remove()
        return false
    end

    if bit.band(self.spawnflags, 4) ~= 0 and not self:HasFlagAI(AI_GOOD_GUY) then
        self.spawnflags = bit.band(self.spawnflags, bit.bnot(4))
        self.spawnflags = bit.bor(self.spawnflags, 1)
    end

    if bit.band(self.spawnflags, 2) ~= 0 and self.targetname == nil then
        print("triggered " .. self:GetClass() .. " at " .. tostring(self:GetPos()) .. " has no targetname")
    end

    if not self:HasFlagAI(AI_GOOD_GUY) then
        level.total_monsters = level.total_monsters + 1
    end

    -- look at g_monster.c : 758

    self.nextthink = level.time + level.frametime
    self.takedamage = DAMAGE_AIM
    self.air_finished = level.time + 12
    --TODO: renderfx |= RF_FRAMELERP -- (don't interpolate origin, animations)
    self.use = self.MonsterUse

    if self.max_health ~= 0 then
        self.max_health = self:Health()
    end

    self.clipmask = MASK_NPCSOLID
    self.deadflag = DEAD_NO
    self:ClearFlagSV( SVF_DEADMONSTER )

    --TODO: self.item

    if self.info.currentmove ~= nil then
        --TODO: double-check this
        local first = self.info.currentmove.first_frame
        local last = self.info.currentmove.last_frame
        self:SetFrame( math.random(first, last) )
    end

    return true

end

function ENT:Start_Walk_Go()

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
        self:Start_Triggered()
    else
        self:Start_Go()
    end

end

function ENT:Start_Walk()

    self.think = self.Start_Walk_Go
    self:Start()

end

function ENT:Start_Fly_Go()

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
        self:Start_Triggered()
    else
        self:Start_Go()
    end

end

function ENT:Start_Fly()

    self:SetFlag( FL_FLY )
    self.think = self.Start_Fly_Go
    self:Start()

end

function ENT:Start_Swim_Go()

    if self.yaw_speed == 0 then
        self.yaw_speed = 10
    end

    if self.viewheight == 0 then
        self.viewheight = 10
    end

    if bit.band(self.spawnflags, 2) ~= 0 then -- do this later
        self:Start_Triggered()
    else
        self:Start_Go()
    end

end

function ENT:Start_Swim()

    self.think = self.Start_Swim_Go
    self:Start()

end

function ENT:MonsterSetFX()

    self:SetFX( bit.band(self:GetFX(), bit.bnot( EF_COLOR_SHELL + EF_POWERSCREEN )) )
    self:SetRFX( bit.band(self:GetRFX(), bit.bnot( RF_SHELL_RED + RF_SHELL_GREEN + RF_SHELL_BLUE )) )

    if self:HasFlagAI(AI_RESURRECTING) then
        self:SetFlagFX(EF_COLOR_SHELL)
        self:SetFlagRFX(RF_SHELL_RED)
    end

    if self:Health() <= 0 then return end

    if self.powerarmor_time > level.time then
        if self.info.power_armor_type == POWER_ARMOR_SCREEN then
            self:SetFlagFX(EF_POWERSCREEN)
            return
        elseif self.info.power_armor_type == POWER_ARMOR_SHIELD then
            self:SetFlagFX(EF_COLOR_SHELL)
            self:SetFlagRFX(RF_SHELL_GREEN)
            return
        end
    end

end

function ENT:MonsterThink()

    self:MoveFrame()
    M_CategorizePosition(self)
    M_WorldEffects(self)
    self:MonsterSetFX()

    G_TouchTriggers(self)

end

function ENT:CurrentSkin() 
    local current_skin = self.Skin_Num
    if self:Health() < self.StartHealth / 2 then
        current_skin = current_skin + 1
    end
    return current_skin
end

function ENT:FlyCheck()

    if self:WaterLevel() ~= 0 then return end
    if math.random() > 0.5 then return end
    
    self.think = self.FliesOn
    self.nextthink = level.time + 5 + 10 * math.random()

end

function ENT:FliesOn()

    self:SetFlagFX( EF_FLIES )
    self.think = self.FliesOff
    self.nextthink = level.time + 60

end

function ENT:FliesOff()

    self:ClearFlagFX( EF_FLIES )

end

function ENT:Die( other, dmg )

    BaseClass.Die(self, other, dmg)

    -- Death use

    self.m_iClass = CLASS_NONE

    self.CanFly = false
    self.CanSwim = false
    self.info.ai_flags = bit.band(self.info.ai_flags, AI_GOOD_GUY)

    if self.item then
        --TODO: drop an item
        print("DROP ITEM: " .. tostring(self.item))
        item_drop(self, self.item)
        self.item = nil
    end

    if self.deathtarget ~= nil then self.target = self.deathtarget end

    if self.target == nil then return end

    G_UseTargets(self, self.enemy)

end

function ENT:Pain( other, dmg )

    BaseClass.Pain(self, other, dmg)

    if IsValid(other) and other:IsNPC() and other ~= self then
        self.enemy = other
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

function ENT:BossExplode()

    self.think = self.BossExplode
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

--print("RELOAD MONSTER")