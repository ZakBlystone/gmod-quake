module("quake2", package.seeall)

AddCSLuaFile()

cvar_ent_show_class = CreateConVar("q2_debug_show_class", "", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_ent_show_names = CreateConVar("q2_debug_entity_names", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_ent_show_boxes = CreateConVar("q2_debug_entity_boxes", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_ent_names_scale = CreateConVar("q2_debug_entity_name_scale", "1", FCVAR_REPLICATED)
cvar_ent_isolate = CreateConVar("q2_debug_entity_isolate", "0", FCVAR_REPLICATED)

DEFINE_BASECLASS( "base_anim" )

ENT.IsQuake2 = true
ENT.Category = "Quake 2"
ENT.PrintName = "Quake 2 Entity"
ENT.Author = "Zak"
ENT.Animated = false
ENT.Sound_Gib = Sound("quake2/misc/udeath.wav")
ENT.AutomaticFrameAdvance = true
ENT.Interpolated = true
ENT.ShouldGib = false
ENT.StartHealth = 10
ENT.GibHealth = -10
ENT.OnlyPVS = true
ENT.IsWeaponEntity = false
ENT.PhysVirtual = false
ENT.PhysVirtualSync = true
ENT.SpawnHeightOffset = 0
ENT.UseGeneratedHitboxModel = false

local _bor = bit.bor
local _band = bit.band
local _bnot = bit.bnot

local entity_meta = FindMetaTable("Entity")

if not G_ENTITY_META_DETOUR_Q2 then
    G_ENTITY_META_DETOUR_Q2 = true
    local RawSetPos = entity_meta.SetPos
    local RawGetPos = entity_meta.GetPos
    local RawGetAngles = entity_meta.GetAngles
    local RawSetAngles = entity_meta.SetAngles
    local RawSetHealth = entity_meta.SetHealth

    entity_meta.GetPos = function(ent, raw)
        if (not ent.IsQuake2 or not ent.origin) or raw then
            return RawGetPos(ent)
        end
        return ent.origin
    end

    entity_meta.SetPos = function(ent, v, raw)
        if (not ent.IsQuake2 or not ent.origin) or raw then
            RawSetPos(ent, v)
            return
        end
        --MsgC(Color(255,80,100), "SetPos: " .. tostring(v) .. "\n")
        ent.origin:Set(v)
    end

    local a_angle = Angle()
    entity_meta.GetAngles = function(ent, raw)
        if (not ent.IsQuake2 or not ent.angles) or raw then
            return RawGetAngles(ent)
        end
        a_angle:SetUnpacked(ent.angles:Unpack())
        return a_angle
    end

    entity_meta.SetAngles = function(ent, v, raw)
        if (not ent.IsQuake2 or not ent.angles) or raw then
            return RawSetAngles(ent, v)
        end

        ent.angles:SetUnpacked(v:Unpack())
    end

end

if SERVER then

    function ENT:QSetPos(v)
        self:SetPos(v, true)
    end

    function ENT:QGetPos()
        return self:GetPos(true)
    end

    function ENT:QSetAngles(v)
        self:SetAngles(v, true)
    end

    function ENT:QGetAngles()
        return self:GetAngles(true)
    end

end

function ENT:UpdateTransmitState()

    --print("update tstate")
    if self:HasFlagSV( SVF_NOCLIENT ) and not cvar_ent_show_names:GetBool() then return TRANSMIT_NEVER end

    if self.OnlyPVS then
        return TRANSMIT_PVS
    end
    return TRANSMIT_ALWAYS

end

function ENT:Skill()

    return session_get().skill

end

function ENT:SpawnFunction( ply, tr, ClassName )

	if ( !tr.Hit ) then return end

	local SpawnPos = tr.HitPos + tr.HitNormal * 10
	local SpawnAng = ply:EyeAngles()
	SpawnAng.p = 0
	SpawnAng.y = SpawnAng.y + 180

    SpawnPos.z = SpawnPos.z + (self.SpawnHeightOffset or 0)

	local ent = ents.Create( ClassName )
	ent:SetCreator( ply )
	ent:SetPos( SpawnPos )
	ent:SetAngles( SpawnAng )
	ent:Spawn()
	ent:Activate()

	ent:DropToFloor()

	return ent

end

function ENT:InitBox(mins, maxs, movetype)

    if movetype then self.movetype = movetype end

    if SERVER then

        self:SetSolid(SOLID_BBOX)
        self:SetMoveType(_G.MOVETYPE_NONE)
        self.rawmins = mins
        self.rawmaxs = maxs

        self.mins = mins * QUAKE2_SCALE
        self.maxs = maxs * QUAKE2_SCALE
        self.size = self.maxs - self.mins
        self:SetCollisionBounds(self.mins, self.maxs)

        --self:SetSurroundingBoundsType(BOUNDS_COLLISION)
        --self:SetSurroundingBounds(self.mins, self.maxs)

        if self.UseGeneratedHitboxModel then
            -- TODO: may be expensive... lookup table?
            local found = false
            for _,v in ipairs(G_AABBMODEL_TABLE) do
                if v.min == mins and v.max == maxs then
                    self:SetModel("models/quake2/q2_hitbox_" .. v.id .. ".mdl")
                    found = true
                    break
                end
            end

            if not found then
                ErrorNoHalt("Failed to find hitbox for entity: " .. tostring(self))
            end
        end

    end

end

function ENT:SetupDataTables()

	self:NetworkVar( "Int", 0, "Frame" )
    self:NetworkVar( "Int", 1, "Event" )
    self:NetworkVar( "Int", 2, "FX" )
    self:NetworkVar( "Int", 3, "RFX" )
    self:NetworkVar( "Int", 4, "SkinNum" )
    self:NetworkVar( "Vector", 0, "Position" )
    self:NetworkVar( "Vector", 1, "OldPosition" )

    if cvar_ent_show_names:GetInt() ~= 0 then
        self:NetworkVar( "String", 2, "NameDebug")
        self:NetworkVarNotify( "NameDebug", self.RecvNameDebug )
    end

end

function ENT:PostEvent( ev )
    self.posted_event = ev
    self:SetEvent(ev)
    AddOriginToPVS(self:GetPos()) -- HACK: event must transmit for trains
end

function HasFlag(ent, flag) return _band(ent.flags or 0, flag) ~= 0 end
function HasFlagSV(ent, flag) return _band(ent.svflags or 0, flag) ~= 0 end

local nil_info = {}
function HasFlagAI(ent, flag) return _band((ent.info or nil_info).ai_flags or 0, flag) ~= 0 end
function SetFlagAI(ent, flag) if ent.info then ent.info.ai_flags = _bor(ent.info.ai_flags, flag) end end
function ClearFlagAI(ent, flag)
    if not ent.info then return end
    ent.info.ai_flags = _band( ent.info.ai_flags, bit.bnot(flag) )
end

function ENT:HasFlag( flag )
    return HasFlag(self, flag)
end

function ENT:ClearFlag( flag )
   self.flags = _band( self.flags, _bnot(flag) )
end

function ENT:SetFlag( flag )
    self.flags = _bor( self.flags, flag )
end

function ENT:HasFlagSV( flag )
    return HasFlagSV(self, flag)
end

function ENT:ClearFlagSV( flag )
    local p = self.svflags
    self.svflags = _band( self.svflags, _bnot(flag) )
    if self.svflags ~= p then
        --print("NEED TO UPDATE TRANSMIT STATE")
        self:AddEFlags( EFL_FORCE_CHECK_TRANSMIT )
    end
end

function ENT:SetFlagSV( flag )
    local p = self.svflags
    self.svflags = _bor( self.svflags, flag )
    if self.svflags ~= p then
        --print("NEED TO UPDATE TRANSMIT STATE")
        self:AddEFlags( EFL_FORCE_CHECK_TRANSMIT )
    end
end

function ENT:HasFlagFX( flag )
    return _band(self:GetFX(), flag) ~= 0
end

function ENT:ClearFlagFX( flag )
    self:SetFX( _band( self:GetFX(), _bnot(flag) ) )
end

function ENT:SetFlagFX( flag )
    self:SetFX( _bor( self:GetFX(), flag ) )
end

function ENT:HasFlagRFX( flag )
    return _band(self:GetRFX(), flag) ~= 0
end

function ENT:ClearFlagRFX( flag )
    self:SetRFX( _band( self:GetRFX(), _bnot(flag) ) )
end

function ENT:SetFlagRFX( flag )
    self:SetRFX( _bor( self:GetRFX(), flag ) )
end

function ENT:Pain( other, dmg )

    --TODO: Calculate "Kick"
    if self.pain then self.pain( self, other, dmg ) end

    if bit.band(self.svflags, SVF_MONSTER) ~= 0
    and IsValid(other) 
    and other:IsNPC() and other ~= self then
        self.enemy = other
    end

end

function ENT:Die( other, dmg )

    self.enemy = other

    if bit.band(self.svflags, SVF_MONSTER) ~= 0 and self.deadflag ~= DEAD_DEAD then
        if not HasFlagAI(self, AI_GOOD_GUY) then
            level.killed_monsters = level.killed_monsters + 1
            if session_get().coop ~= 0 and IsValid(other) and other.client then
                other.client.resp.score = other.client.resp.score + 1
            end
            if other:GetClass() == "q2_monster_medic" then
                self.owner = other
            end
        end
        self.touch = nil
        monster_death_use(self)
    end

    if self.die then self.die( self, other, dmg ) end

end

local interp_vector = Vector()
local interp_vector2 = Vector()
function ENT:Think()

    if CLIENT and self.Interpolated then
        if self.old_pos:Length() == 0 then
            return
        end

        local dt = self:FrameInterp()
        interp_vector:Set( self.old_pos )
        interp_vector:Mul( 1-dt )
        interp_vector2:Set( self.new_pos )
        interp_vector2:Mul( dt )
        interp_vector:Add( interp_vector2 )
        self:SetPos( interp_vector )
        self:SetAngles( LerpAngle(dt, self.old_angles, self.new_angles) )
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

    -- allow player to walk through dead things
    if self.deadflag == DEAD_DEAD then
        self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    end

    self:QSetAngles(self:GetAngles())

end

function ENT:QPostThink()

end

function ENT:QPostFrame()

    local ed = level.edict_data[self.index]

    if SERVER and self.Interpolated and self.movetype ~= MOVETYPE_NONE then
        self:SetOldPosition( ed.prev_origin or self.origin )
        self:SetPosition( self.origin )
        --self:SetAbsVelocity( self.velocity / level.frametime )
    end

end

function ENT:FrameInterp()

    local dt = CurTime() - level.sync_time
    dt = dt / level.client_frametime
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

        self.old_angles:Set( self.new_angles )
        self.new_angles:Set( self:GetAngles() )
    end

    self.old_pos = self:GetOldPosition() --self.new_pos
    self.new_pos = self:GetPosition()

    local ev = self:GetEvent()

    -- teleported
    if ev == EV_OTHER_TELEPORT then
        self.old_pos:Set( self.new_pos )
        self.old_angles:Set( self:GetAngles() )
    end

end

function ENT:FrameTime()
    return level.frametime
end

function ENT:InitFields()

    if SERVER then quake2.spawn_temp = quake2.ent_spawn_temp[self] end

    if self.__fields_initialized ~= nil then return false end
    self.__fields_initialized = true

    if SERVER then self.origin = self:QGetPos() end
    if SERVER then
        local ang = self:GetAngles() 
        self.angles = Vector(ang.x, ang.y, ang.z)
    end
    if CLIENT then 
        self.namedebugdata = ""
        self.targetname = ""
        self.target = ""
    end

    self.classname = self:GetClass()
    self.frame_interp_time = 0
    self.pos_interp_time = 0
    self.old_pos = self:GetOldPosition()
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
    self.move_angles = self.move_angles or Vector(0,0,0)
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
    self.max_health = 0
    self.moveinfo = {
        state = 0,
        start_origin = Vector(0,0,0),
        end_origin = Vector(0,0,0),
        start_angles = Vector(0,0,0),
        end_angles = Vector(0,0,0),
        accel = 0,
        speed = 0,
        decel = 0,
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

    -- monsterinfo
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

    self.old_angles = self:GetAngles()
    self.new_angles = self:GetAngles()
    self.mins = Vector()
    self.maxs = Vector()
    self.absmin = Vector()
    self.absmax = Vector()
    self.size = Vector()

    self:SetEvent(EV_NONE)

    return true

end

function ENT:OnEntityCopyTableFinish(data)
end

function ENT:QRemove()

    self.marked_for_remove = true
    self:Remove()

end

function ENT:Initialize()

    self:InitFields()

    if SERVER then
        local session = session_get()
        if session.deathmatch ~= 0 then
            if _band(self.spawnflags, SPAWNFLAG_NOT_DEATHMATCH) ~= 0 then
                self:QRemove()
            end
        else
            if _band(self.spawnflags, SPAWNFLAG_NOT_EASY) ~= 0 then
                if session.skill == SKILL_EASY then self:QRemove() end
            end
            if _band(self.spawnflags, SPAWNFLAG_NOT_MEDIUM) ~= 0 then
                if session.skill == SKILL_MEDIUM then self:QRemove() end
            end
            if _band(self.spawnflags, SPAWNFLAG_NOT_HARD) ~= 0 then
                if session.skill >= SKILL_HARD then self:QRemove() end
            end
        end

        local clear = _bor(SPAWNFLAG_NOT_EASY,
            SPAWNFLAG_NOT_MEDIUM,
            SPAWNFLAG_NOT_HARD,
            SPAWNFLAG_NOT_DEATHMATCH,
            SPAWNFLAG_NOT_COOP)

        self.spawnflags = bit.band(self.spawnflags, bit.bnot(clear))

        level_entity_added(self)

        self:UpdateDebugStr()

    end

    if CLIENT and cvar_ent_show_names:GetInt() ~= 0 then

        self:RecvNameDebug("NameDebug", "", self:GetNameDebug())

    end

end

function ENT:UpdateDebugStr()

    if SERVER and cvar_ent_show_names:GetInt() ~= 0 and self.SetNameDebug then
        local t = {}
        self:FillDebugKeys(t)

        local str = ""
        for k,v in ipairs(t) do
            str = str .. tostring(self[v])
            if k ~= #t then str = str .. "|" end
        end
        self:SetNameDebug(str)
    end

end

function ENT:OnRemove()

    if SERVER then
        level_entity_removed(self)
    end

end

function ENT:KeyValue( key, value )

    local qkey = string.match(key, "^q2_(.*)")
    if qkey then
        field_parse(qkey, value, self)
        --print( self:GetClass() .. ": " .. key .. " : " .. value)
    end

end

function ENT:QDropToFloor()

    local floortrace = util.TraceLine({
        start = self:GetPos(),
        endpos = self:GetPos() - Vector(0,0,256),
        filter = self,
        mask = MASK_SOLID,
    })

    if floortrace.Hit then

        local mins, maxs = self:GetCollisionBounds()
        local pos = self:GetPos()

        -- sometimes the monster is in the floor, bump up a bit if so
        local offset = -math.min((pos.z - floortrace.HitPos.z) + mins.z, 0)
        local tr = util.TraceHull({
            start = pos + Vector(0,0,offset+0.0001),
            endpos = pos - Vector(0,0,256),
            filter = self,
            mins = mins,
            maxs = maxs,
            mask = MASK_SOLID,
        })

        if tr.StartSolid then
            --print("DROP TO FLOOR STARTED IN A SOLID: " .. tostring(self))
            return
        end

        if tr.Hit then
            self:SetPos( tr.HitPos )
        end

    end

end

function ENT:Draw()

    if cvar_ent_show_boxes:GetBool() then
        local mins, maxs = self:GetCollisionBounds()
        render.DrawWireframeBox(self:GetPos(), Angle(0,0,0), mins, maxs, Color(255,100,100))
    end

end

function ENT:DamageEffects(dmg)

    --[[local loc = dmg:GetDamagePosition()
    local effectdata = EffectData()
    effectdata:SetColor(BLOOD_COLOR_RED)
    effectdata:SetFlags(0)
    effectdata:SetOrigin( loc )
    effectdata:SetScale(6)
    util.Effect( "BloodImpact", effectdata )]]

    if IsValid(dmg:GetAttacker()) and dmg:GetAttacker().client ~= nil then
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

    local attacker = dmg:GetAttacker()
    if IsValid(attacker) and attacker.client then
        dmg:SetDamage(dmg:GetDamage() * cvar_dmg_player_mult:GetFloat())
    end

    if self.takedamage == DAMAGE_NO then print("DAMAGE BLOCKED: " .. tostring(self:GetClass())) return end

    self:DamageEffects( dmg )

    local prev_health = self:Health()

    self:SetHealth( prev_health - dmg:GetDamage() )

    if self:Health() > 0 then
        --print("->TAKE DAMAGE PAIN: " .. tostring(self) .. " " .. dmg:GetDamage())
        self:Pain( dmg:GetAttacker(), dmg )
    end

    if self:Health() <= 0 and prev_health > 0 then
        --print("->TAKE DAMAGE DEATH: " .. tostring(self) .. " " .. dmg:GetDamage())
        self:Die( dmg:GetAttacker(), dmg )
    elseif self:Health() <= 0 then
        --print("->ALREADY DEAD: " .. tostring(self) .. " : " .. prev_health .. " -> " .. tostring(self:Health()) )
    end

    if self.ShouldGib and self:Health() <= self.GibHealth then
        self:Gib(dmg:GetDamage())
        self:Remove()
    end

end

function ENT:DrawDebugMarker( text, col, pos, size )

    local scale = cvar_ent_names_scale:GetFloat()
    local eye = EyeAngles()
    local ang = Angle(0,eye.yaw-90,0)
    ang:RotateAroundAxis(ang:Forward(), -eye.pitch + 90)
    cam.Start3D2D(pos or self:GetPos(), ang, 0.25 * (size or 1) * scale)

    col = col or Color(255,255,255)

    local y = 0
    for x in string.gmatch(tostring(text), "[^\n]+") do
        draw.SimpleText( x, "DermaDefault", 0, y, col, TEXT_ALIGN_LEFT)
        y = y + 10
    end

    cam.End3D2D()

end

function ENT:FillDebugKeys(t)
    t[#t+1] = "target"
    t[#t+1] = "targetname"
end

function ENT:RecvNameDebug(var, old, new)

    if SERVER then return end

    local dbg_keys = {}
    self:FillDebugKeys(dbg_keys)

    local str = ""
    local k = 1
    for s in string.gmatch(tostring(new), "[^|]+") do
        --print(s)
        str = str .. tostring(dbg_keys[k]) .. "=" .. s .. "\n"
        self["_" .. dbg_keys[k]] = s
        k = k + 1
    end
    --print("RECV NAME DEBUG : " .. tostring(str))
    self.namedebugdata = str

end

function ENT:Gib(damage)

    self:DoSound(self.Sound_Gib, CHAN_BODY)

    for i=1,2 do
        ThrowGib(self, "models/objects/gibs/bone/tris.md2", damage, GIB_ORGANIC)
    end

    for i=1,2 do
        ThrowGib(self, "models/objects/gibs/sm_meat/tris.md2", damage, GIB_ORGANIC)
    end

    ThrowGib(self, "models/objects/gibs/head2/tris.md2", damage, GIB_ORGANIC)

end

local v_center = Vector()
local v_dir = Vector()
local v_tangent = Vector()
local v_tangent_back = Vector()
local arr_back_pull = 6
local arr_out = 6
local function DrawArrowLine(p0, p1, col0, col1)

    v_dir:Set(p1)
    v_dir:Sub(p0)
    v_dir:Normalize()

    v_center:Set(p0)
    v_center:Add(p1)
    v_center:Div(2)

    local x,y,z = v_dir:Unpack()
    v_tangent:SetUnpacked(arr_out*y - x * arr_back_pull,-x*arr_out - y * arr_back_pull,-z * arr_back_pull)
    v_tangent_back:SetUnpacked(-arr_out*y - x * arr_back_pull,x*arr_out - y * arr_back_pull,-z * arr_back_pull)

    v_tangent:Add(v_center)
    v_tangent_back:Add(v_center)

    render.DrawLine(p0, p1, col0)
    render.DrawLine(v_center, v_tangent, col0)
    render.DrawLine(v_center, v_tangent_back, col0)


end

local __empty_table = {}
local function LinesToTargets(ent)

    if ent._target == nil or ent._target == "nil" then return end
    local tab = level.targetlayout[ent._target]
    local pos = nil
    if ent.IsBrush then 
        pos = ent:GetBrushPos() + ent:GetPos()
    else
        pos = ent:GetPos()
    end

    for _,v in ipairs(tab or __empty_table) do

        if not IsValid(v) then continue end
        local tpos = nil
        if v.IsBrush then 
            tpos = v:GetBrushPos() + v:GetPos()
        else
            tpos = v:GetPos()
        end

        DrawArrowLine(pos, tpos, ent.DebugColor, v.DebugColor)

    end

end

hook.Add("HUDPaint", "q2_draw_entitynames", function()
    
    local names = cvar_ent_show_names:GetInt() ~= 0

    if names then

        local isolate = cvar_ent_isolate:GetInt()
        local only_class = cvar_ent_show_class:GetString()

        cam.Start3D()

        for _,v in ipairs(ents.GetAll()) do
            if only_class ~= "" and v:GetClass() ~= only_class then continue end
            if isolate ~= 0 and v:EntIndex() ~= isolate then continue end
            if v.IsBrush and v.transmit_state then
                local str = tostring(v:GetClass()) .. "[" .. v:EntIndex() .. "] :\n" .. tostring(v.namedebugdata)
                v:DrawDebugMarker( str, v.DebugColor, v:GetBrushPos() + v:GetPos(), 2 )
                LinesToTargets(v)
            elseif v.IsQuake2 and not v.IsWeaponEntity and v.transmit_state then
                local str = tostring(v:GetClass()) .. "[" .. v:EntIndex() .. "] :\n" .. tostring(v.namedebugdata)
                v:DrawDebugMarker( str, v.DebugColor, v:GetPos(), 2 )
                LinesToTargets(v)
            end
            --print(v:GetClass() .. " : " .. tostring(v.IsQuake2) .. " : " .. tostring(v.transmit_state) .. " : " .. tostring(v.IsWeaponEntity))
        end

        cam.End3D()

    end

end)