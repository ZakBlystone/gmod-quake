module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "base_anim" )

ENT.IsQuake2 = true
ENT.PrintName = "Quake 2 Entity"
ENT.Author = "Zak"
ENT.Animated = false
ENT.Sound_Gib = Sound("quake2/misc/udeath.wav")
ENT.AutomaticFrameAdvance = true
ENT.Interpolated = true

-- dead flags
DEAD_NO = 0
DEAD_DYING = 1
DEAD_DEAD = 2
DEAD_RESPAWNABLE = 3

-- range
RANGE_MELEE = 0
RANGE_NEAR = 1
RANGE_MID = 2
RANGE_FAR = 3

-- gib types
GIB_ORGANIC = 0
GIB_METALLIC = 1

-- monster ai flags
AI_STAND_GROUND = 0x00000001
AI_TEMP_STAND_GROUND = 0x00000002
AI_SOUND_TARGET = 0x00000004
AI_LOST_SIGHT = 0x00000008
AI_PURSUIT_LAST_SEEN = 0x00000010
AI_PURSUE_NEXT = 0x00000020
AI_PURSUE_TEMP = 0x00000040
AI_HOLD_FRAME = 0x00000080
AI_GOOD_GUY = 0x00000100
AI_BRUTAL = 0x00000200
AI_NOSTEP = 0x00000400
AI_DUCKED = 0x00000800
AI_COMBAT_POINT = 0x00001000
AI_MEDIC = 0x00002000
AI_RESURRECTING = 0x00004000

-- monster attack state
AS_STRAIGHT = 1
AS_SLIDING = 2
AS_MELEE = 3
AS_MISSILE = 4

-- game skill
SKILL_EASY = 0
SKILL_MEDIUM = 1
SKILL_HARD = 2
SKILL_HARDPLUS = 3

MELEE_DISTANCE = 80

DAMAGE_NO = 0
DAMAGE_YES = 1
DAMAGE_AIM = 2

MOVETYPE_NONE = 0
MOVETYPE_NOCLIP = 1
MOVETYPE_PUSH = 2
MOVETYPE_STOP = 3
MOVETYPE_WALK = 4
MOVETYPE_STEP = 5
MOVETYPE_FLY = 6
MOVETYPE_TOSS = 7
MOVETYPE_FLYMISSILE = 8
MOVETYPE_BOUNCE = 9

EF_ROTATE = 0x00000001                /* rotate (bonus items) */
EF_GIB = 0x00000002                   /* leave a trail */
EF_BLASTER = 0x00000008               /* redlight + trail */
EF_ROCKET = 0x00000010                /* redlight + trail */
EF_GRENADE = 0x00000020
EF_HYPERBLASTER = 0x00000040
EF_BFG = 0x00000080
EF_COLOR_SHELL = 0x00000100
EF_POWERSCREEN = 0x00000200
EF_ANIM01 = 0x00000400                /* automatically cycle between frames 0 and 1 at 2 hz */
EF_ANIM23 = 0x00000800                /* automatically cycle between frames 2 and 3 at 2 hz */
EF_ANIM_ALL = 0x00001000              /* automatically cycle through all frames at 2hz */
EF_ANIM_ALLFAST = 0x00002000          /* automatically cycle through all frames at 10hz */
EF_FLIES = 0x00004000
EF_QUAD = 0x00008000
EF_PENT = 0x00010000
EF_TELEPORTER = 0x00020000            /* particle fountain */
EF_FLAG1 = 0x00040000
EF_FLAG2 = 0x00080000
EF_IONRIPPER = 0x00100000
EF_GREENGIB = 0x00200000
EF_BLUEHYPERBLASTER = 0x00400000
EF_SPINNINGLIGHTS = 0x00800000
EF_PLASMA = 0x01000000
EF_TRAP = 0x02000000
EF_TRACKER = 0x04000000
EF_DOUBLE = 0x08000000
EF_SPHERETRANS = 0x10000000
EF_TAGTRAIL = 0x20000000
EF_HALF_DAMAGE = 0x40000000
EF_TRACKERTRAIL = 0x80000000

RF_MINLIGHT = 1               /* allways have some light (viewmodel) */
RF_VIEWERMODEL = 2            /* don't draw through eyes, only mirrors */
RF_WEAPONMODEL = 4            /* only draw through eyes */
RF_FULLBRIGHT = 8             /* allways draw full intensity */
RF_DEPTHHACK = 16             /* for view weapon Z crunching */
RF_TRANSLUCENT = 32
RF_FRAMELERP = 64
RF_BEAM = 128
RF_CUSTOMSKIN = 256           /* skin is an index in image_precache */
RF_GLOW = 512                 /* pulse lighting for bonus items */
RF_SHELL_RED = 1024
RF_SHELL_GREEN = 2048
RF_SHELL_BLUE = 4096
RF_NOSHADOW = 8192        /* don't draw a shadow */
RF_IR_VISIBLE = 0x00008000            /* 32768 */
RF_SHELL_DOUBLE = 0x00010000          /* 65536 */
RF_SHELL_HALF_DAM = 0x00020000
RF_USE_DISGUISE = 0x00040000

MZ_BLASTER = 0
MZ_MACHINEGUN = 1
MZ_SHOTGUN = 2
MZ_CHAINGUN1 = 3
MZ_CHAINGUN2 = 4
MZ_CHAINGUN3 = 5
MZ_RAILGUN = 6
MZ_ROCKET = 7
MZ_GRENADE = 8
MZ_LOGIN = 9
MZ_LOGOUT = 10
MZ_RESPAWN = 11
MZ_BFG = 12
MZ_SSHOTGUN = 13
MZ_HYPERBLASTER = 14
MZ_ITEMRESPAWN = 15
MZ_IONRIPPER = 16
MZ_BLUEHYPERBLASTER = 17
MZ_PHALANX = 18
MZ_SILENCED = 128             /* bit flag ORed with one of the above numbers */
MZ_ETF_RIFLE = 30
MZ_UNUSED = 31
MZ_SHOTGUN2 = 32
MZ_HEATBEAM = 33
MZ_BLASTER2 = 34
MZ_TRACKER = 35
MZ_NUKE1 = 36
MZ_NUKE2 = 37
MZ_NUKE4 = 38
MZ_NUKE8 = 39

TE_GUNSHOT = 0
TE_BLOOD = 1
TE_BLASTER = 2
TE_RAILTRAIL = 3
TE_SHOTGUN = 4
TE_EXPLOSION1 = 5
TE_EXPLOSION2 = 6
TE_ROCKET_EXPLOSION = 7
TE_GRENADE_EXPLOSION = 8
TE_SPARKS = 9
TE_SPLASH = 10
TE_BUBBLETRAIL = 11
TE_SCREEN_SPARKS = 12
TE_SHIELD_SPARKS = 13
TE_BULLET_SPARKS = 14
TE_LASER_SPARKS = 15
TE_PARASITE_ATTACK = 16 
TE_ROCKET_EXPLOSION_WATER = 17
TE_GRENADE_EXPLOSION_WATER = 18
TE_MEDIC_CABLE_ATTACK = 19
TE_BFG_EXPLOSION = 20
TE_BFG_BIGEXPLOSION = 21
TE_BOSSTPORT = 22
TE_BFG_LASER = 23
TE_GRAPPLE_CABLE = 24
TE_WELDING_SPARKS = 25
TE_GREENBLOOD = 26
TE_BLUEHYPERBLASTER = 27
TE_PLASMA_EXPLOSION = 28
TE_TUNNEL_SPARKS = 29
TE_BLASTER2 = 30
TE_RAILTRAIL2 = 31
TE_FLAME = 32
TE_LIGHTNING = 33
TE_DEBUGTRAIL = 34
TE_PLAIN_EXPLOSION = 35
TE_FLASHLIGHT = 36
TE_FORCEWALL = 37
TE_HEATBEAM = 38
TE_MONSTER_HEATBEAM = 39
TE_STEAM = 40
TE_BUBBLETRAIL2 = 41
TE_MOREBLOOD = 42
TE_HEATBEAM_SPARKS = 43
TE_HEATBEAM_STEAM = 44
TE_CHAINFIST_SMOKE = 45
TE_ELECTRIC_SPARKS = 46
TE_TRACKER_EXPLOSION = 47
TE_TELEPORT_EFFECT = 48
TE_DBALL_GOAL = 49
TE_WIDOWBEAMOUT = 50
TE_NUKEBLAST = 51
TE_WIDOWSPLASH = 52
TE_EXPLOSION1_BIG = 53
TE_EXPLOSION1_NP = 54
TE_FLECHETTE = 55

FL_FLY = 0x00000001
FL_SWIM = 0x00000002 -- implied immunity to drowining
FL_IMMUNE_LASER = 0x00000004
FL_INWATER = 0x00000008
FL_GODMODE = 0x00000010
FL_NOTARGET = 0x00000020
FL_IMMUNE_SLIME = 0x00000040
FL_IMMUNE_LAVA = 0x00000080
FL_PARTIALGROUND = 0x00000100 -- not all corners are valid
FL_WATERJUMP = 0x00000200 -- player jumping out of water
FL_TEAMSLAVE = 0x00000400 -- not the first on the team
FL_NO_KNOCKBACK = 0x00000800
FL_POWER_ARMOR = 0x00001000 -- power armor (if any) is active
FL_COOP_TAKEN = 0x00002000 -- Another client has already taken it
FL_RESPAWN = 0x80000000 -- used for item respawning

SVF_NOCLIENT = 0x00000001
SVF_DEADMONSTER = 0x00000002
SVF_MONSTER = 0x00000004

SPLASH_UNKNOWN = 0
SPLASH_SPARKS = 1
SPLASH_BLUE_WATER = 2
SPLASH_BROWN_WATER = 3
SPLASH_SLIME = 4
SPLASH_LAVA = 5
SPLASH_BLOOD = 6

PNOISE_SELF = 0
PNOISE_WEAPON = 1
PNOISE_IMPACT = 2

STATE_TOP = 0
STATE_BOTTOM = 1
STATE_UP = 2
STATE_DOWN = 3

PLAT_LOW_TRIGGER = 1

DOOR_START_OPEN = 1
DOOR_REVERSE = 2
DOOR_CRUSHER = 4
DOOR_NOMONSTER = 8
DOOR_TOGGLE = 32
DOOR_X_AXIS = 64
DOOR_Y_AXIS = 128

SPAWNFLAG_NOT_EASY = 0x00000100
SPAWNFLAG_NOT_MEDIUM = 0x00000200
SPAWNFLAG_NOT_HARD = 0x00000400
SPAWNFLAG_NOT_DEATHMATCH = 0x00000800
SPAWNFLAG_NOT_COOP = 0x00001000

EV_NONE = 0
EV_ITEM_RESPAWN = 1
EV_FOOTSTEP = 2
EV_FALLSHORT = 3
EV_FALL = 4
EV_FALLFAR = 5
EV_PLAYER_TELEPORT = 6
EV_OTHER_TELEPORT = 7

function ENT:UpdateTransmitState()

    --print("update tstate")
    if self:HasFlagSV( SVF_NOCLIENT ) then return TRANSMIT_NEVER end

    return TRANSMIT_PVS

end

function ENT:Skill()

    return SKILL_HARDPLUS

end

function ENT:InitBox(mins, maxs, movetype)

    self.movetype = movetype

    if SERVER then

        self:SetSolid(SOLID_BBOX)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionBounds(mins * QUAKE2_SCALE, maxs * QUAKE2_SCALE)

    end

end

function ENT:SetupDataTables()

	self:NetworkVar( "Int", 0, "Frame" )
    self:NetworkVar( "Int", 1, "Event" )
    self:NetworkVar( "Int", 2, "FX" )
    self:NetworkVar( "Vector", 0, "Position" )
    self:NetworkVar( "Vector", 1, "OldPosition" )

end

function ENT:PostEvent( ev )
    self:SetEvent(ev)
    AddOriginToPVS(self:GetPos()) -- HACK: event must transmit for trains
end

function ENT:HasFlag( flag )
    return bit.band(self.flags, flag) ~= 0
end

function ENT:ClearFlag( flag )
   self.flags = bit.band( self.flags, bit.bnot(flag) )
end

function ENT:SetFlag( flag )
    self.flags = bit.bor( self.flags, flag )
end

function ENT:HasFlagSV( flag )
    return bit.band(self.svflags or 0, flag) ~= 0
end

function ENT:ClearFlagSV( flag )
    local p = self.svflags
    self.svflags = bit.band( self.svflags, bit.bnot(flag) )
    if self.svflags ~= p then
        print("NEED TO UPDATE TRANSMIT STATE")
        self:AddEFlags( EFL_FORCE_CHECK_TRANSMIT )
    end
end

function ENT:SetFlagSV( flag )
    local p = self.svflags
    self.svflags = bit.bor( self.svflags, flag )
    if self.svflags ~= p then
        print("NEED TO UPDATE TRANSMIT STATE")
        self:AddEFlags( EFL_FORCE_CHECK_TRANSMIT )
    end
end

function ENT:HasFlagFX( flag )
    return bit.band(self:GetFX(), flag) ~= 0
end

function ENT:ClearFlagFX( flag )
    self:SetFX( bit.band( self:GetFX(), bit.bnot(flag) ) )
end

function ENT:SetFlagFX( flag )
    self:SetFX( bit.bor( self:GetFX(), flag ) )
end

function ENT:Pain( other, dmg )

    --TODO: Calculate "Kick"
    if self.pain then self.pain( self, other, dmg ) end

end

function ENT:Die( other, dmg )

    if self.die then self.die( self, other, dmg ) end

end

function ENT:Think()

    if CLIENT then
        self.old_pos = self:GetOldPosition() --self.new_pos
        self.new_pos = self:GetPosition()

        local ev = self:GetEvent()

        -- teleported
        if ev == EV_OTHER_TELEPORT then
            self.new_pos = self:GetPosition()
            self.old_pos = self.new_pos
        end
    end

    if CLIENT and self.Interpolated then
        if self.old_pos:Length() == 0 then
            return
        end

        local dt = self:FrameInterp()
        self:SetPos( self.old_pos * (1-dt) + self.new_pos * dt )
    end

end

function ENT:DoSound( snd, chan, atten )

    if snd == nil then return end
    if type(snd) == "table" then
        snd = snd[math.random(1, #snd)]
    end

    self:EmitSound(snd, atten or 75, 100, 1, chan or CHAN_VOICE)

end

function ENT:QUse(other, activator)

    if self.use then self.use( self, other, activator ) end

end

function ENT:QThink()

    if self.think then self.think( self ) end

    if self.deadflag == DEAD_DEAD then
        self:SetSolid(SOLID_NONE)
    end

end

function ENT:QPostThink()

end

function ENT:QPostFrame()

    if SERVER then
        self:SetOldPosition( self:GetPosition() )
        self:SetPosition( self:GetPos() )
        --self:SetAbsVelocity( self.velocity / level.frametime )
    end

end

function ENT:FrameInterp()

    local dt = RealTime() - level.sync_time
    dt = dt / self:FrameTime()
    dt = math.min(dt, 1)
    return dt

end

-- A new network frame as come in
function ENT:BeginFrame()

    --print(self:GetClass() .. " SYNC: " .. (self:GetPos() - LocalPlayer():GetPos()):Length()  )
    --PrintTable( self:GetNetworkVars() )

    if self.Interpolated then
        self.old_frame = self.new_frame
        self.new_frame = self:GetFrame()
    end

end

function ENT:FrameTime()
    return 0.1
end

function ENT:InitFields()

    if SERVER then quake2.spawn_temp = quake2.ent_spawn_temp[self] end

    if self.__fields_initialized ~= nil then return end
    self.__fields_initialized = true

    self.frame_interp_time = 0
    self.pos_interp_time = 0
    self.old_pos = self:GetPosition()
    self.new_pos = self:GetPosition()
    self.old_frame = 0
    self.new_frame = 0
    self.yaw_speed = self.yaw_speed or 0
    self.ideal_yaw = self.ideal_yaw or 0
    self.goalentity = nil
    self.movetarget = nil
    self.viewheight = self.viewheight or 0
    self.deadflag = self.deadflag or 0
    self.velocity = self.velocity or Vector(0,0,0)
    self.avelocity = self.avelocity or Vector(0,0,0)
    self.takedamage = self.takedamage or DAMAGE_NO
    self.movetype = self.movetype or MOVETYPE_NONE
    self.nextthink = self.nextthink or 0
    self.gravity = self.gravity or 1
    self.clipmask = self.clipmask or 0
    self.groundentity = nil
    self.show_hostile = self.show_hostile or 0
    self.powerarmor_time = self.powerarmor_time or 0
    self.dmg = self.dmg or 0
    self.radius_dmg = self.radius_dmg or 0
    self.dmg_radius = self.dmg_radius or 0
    self.sounds = self.sounds or 0
    self.count = self.count or 0
    self.noise_index = self.noise_index or 0
    self.noise_index2 = self.noise_index2 or 0
    self.volume = self.volume or 0
    self.attenuation = self.attenuation or 0
    self.wait = self.wait or 0
    self.delay = self.delay or 0
    self.random = self.random or 0
    self.last_sound_time = self.last_sound_time or 0
    self.watertype = self.watertype or 0
    self.waterlevel = self.waterlevel or 0
    self.move_origin = self.move_origin or Vector(0,0,0)
    self.move_angles = self.move_angles or Angle(0,0,0)
    self.light_level = self.light_level or 0
    self.style = self.style or 0
    self.speed = self.speed or 0
    self.accel = self.accel or 0
    self.decel = self.decel or 0
    self.movedir = self.movedir or Vector(0,0,0)
    self.pos1 = self.pos1 or Vector(0,0,0)
    self.pos2 = self.pos2 or Vector(0,0,0)
    self.mass = self.mass or 0
    self.air_finished = self.air_finished or 0
    self.touch_debounce_time = self.touch_debounce_time or 0
    self.pain_debounce_time = self.pain_debounce_time or 0
    self.damage_debounce_time = self.damage_debounce_time or 0
    self.fly_sound_debounce_time = self.fly_sound_debounce_time or 0
    self.last_move_time = self.last_move_time or 0
    self.spawnflags = self.spawnflags or 0
    self.svflags = self.svflags or 0
    self.flags = self.flags or 0
    self.timestamp = self.timestamp or 0
    self.angle = self.angle or 0
    self.teammaster = nil
    self.teamchain = nil
    self.health = 0
    self.moveinfo = {
        state = 0,
        start_origin = Vector(0,0,0),
        end_origin = Vector(0,0,0),
        start_angles = Angle(0,0,0),
        end_angles = Angle(0,0,0),
        dir = Vector(0,0,0),
        distance = 0,
        wait = self.wait,
        current_speed = 0,
        move_speed = 0,
        next_speed = 0,
        remaining_distance = 0,
        decel_distance = 0,
        endfunc = nil,
    }

    self:SetEvent(EV_NONE)

end

function ENT:Initialize()

    self:InitFields()

    if SERVER then
        if bit.band(self.spawnflags, SPAWNFLAG_NOT_EASY) ~= 0 then
            if self:Skill() == SKILL_EASY then self:Remove() end
        end
        if bit.band(self.spawnflags, SPAWNFLAG_NOT_MEDIUM) ~= 0 then
            if self:Skill() == SKILL_MEDIUM then self:Remove() end
        end
        if bit.band(self.spawnflags, SPAWNFLAG_NOT_HARD) ~= 0 then
            if self:Skill() >= SKILL_HARD then self:Remove() end
        end
    end

end

function ENT:KeyValue( key, value )

    --print( self:GetClass() .. ": " .. key .. " : " .. value)
    local qkey = string.match(key, "^q2_(.*)")
    if qkey then
        field_parse(qkey, value, self)
    end

end

function ENT:Draw()

end

function ENT:DamageEffects(dmg)

    local loc = dmg:GetDamagePosition()
    local effectdata = EffectData()
    effectdata:SetOrigin( loc )
    effectdata:SetScale(6)
    util.Effect( "BloodImpact", effectdata )

    if IsValid(dmg:GetAttacker()) and dmg:GetAttacker():IsPlayer() then
        if not IsValid(self.enemy) then
            self.enemy = dmg:GetAttacker()

            if self.deadflag == DEAD_NO then
                if self.info ~= nil and self.info.run ~= nil then
                    self.info.run(self)
                end
            end
        end
    end

end

function ENT:OnTakeDamage(dmg)

    BaseClass.OnTakeDamage(self, dmg)

    if self.takedamage == DAMAGE_NO then print("DAMAGE BLOCKED") return end

    self:DamageEffects( dmg )

    local prev_health = self:Health()

    self:SetHealth( prev_health - dmg:GetDamage() )

    if self:Health() > 0 then
        print("->TAKE DAMAGE PAIN: " .. tostring(self) .. " " .. dmg:GetDamage())
        self:Pain( dmg:GetAttacker(), dmg )
    end

    if self:Health() <= 0 and prev_health > 0 then
        print("->TAKE DAMAGE DEATH: " .. tostring(self) .. " " .. dmg:GetDamage())
        self:Die( dmg:GetAttacker(), dmg )
    elseif self:Health() <= 0 then
        print("->ALREADY DEAD: " .. tostring(self) .. " : " .. prev_health .. " -> " .. tostring(self:Health()) )
    end

end

function ENT:DrawDebugMarker( text, col )

    local eye = EyeAngles()
    local ang = Angle(0,eye.yaw-90,0)
    ang:RotateAroundAxis(ang:Forward(), -eye.pitch + 90)
    cam.Start3D2D(self:GetPos(), ang, 0.25)

    col = col or Color(255,255,255)

    draw.SimpleText(
        tostring(text), "DermaDefault", 0, 0, col, TEXT_ALIGN_CENTER)

    cam.End3D2D()

end