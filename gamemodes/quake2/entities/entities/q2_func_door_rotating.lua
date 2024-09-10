module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Door Rotating"
ENT.Author = "Zak"
ENT.AutomaticFrameAdvance = true
ENT.Interpolated = false
ENT.PhysVirtual = true
ENT.UseSourceAnalog = true
ENT.ShouldCreateClientPhysics = true
ENT.IsRotating = true

ENT.DoorStartSound = Sound("quake2/doors/dr1_strt.wav")
ENT.DoorEndSound = Sound("quake2/doors/dr1_end.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        -- Don't change anything if loading from savegame
        if self.LoadingSave then return end

        if not self.team or self.team == "" then
            self.teammaster = self
        end

        self.angles:SetUnpacked(0,0,0)
        self.movedir:Mul(0)
        self.blocked = door_blocked

        if bit.band(self.spawnflags, DOOR_X_AXIS) ~= 0 then
            self.movedir.z = 1.0
        elseif bit.band(self.spawnflags, DOOR_Y_AXIS) ~= 0 then
            self.movedir.x = 1.0
        else
            self.movedir.y = 1.0
        end

        if bit.band(self.spawnflags, DOOR_REVERSE) ~= 0 then
            self.movedir:Mul(-1)
        end

        if spawn_temp.distance == 0 then
            print("DOOR ROTATING SPAWNED WITHOUT DISTANCE")
            spawn_temp.distance = 90
        end

        self.pos1 = Vector(0,0,0)
        self.pos2 = self.angles + self.movedir * spawn_temp.distance
        self.moveinfo.distance = spawn_temp.distance

        self.movetype = MOVETYPE_PUSH
        self:SetSolid(SOLID_VPHYSICS)
        self.use = door_use

        if self.speed == 0 then self.speed = 100 end
        if self.accel == 0 then self.accel = self.speed end
        if self.decel == 0 then self.decel = self.speed end
        if self.wait == 0 then self.wait = 3 end
        if self.dmg == 0 then self.dmg = 2 end


        -- TODO setup sounds

        if bit.band(self.spawnflags, DOOR_START_OPEN) ~= 0 then
            self.pos2, self.pos1 = self.pos1, self.pos2
            self.angles:Set(self.pos1)
            self.movedir:Mul(-1)
            self.started_open = true
        else
            self.started_open = false
        end

        if self.health ~= 0 then
            self.takedamage = DAMAGE_YES
            self.dir = self.DoorKilled
            self.max_health = self.health
        end

        if self.targetname ~= nil and self.message ~= nil then
            self.touch = self.TriggerTouched
        end

        self.moveinfo.state = STATE_BOTTOM
        self.moveinfo.speed = self.speed
        self.moveinfo.accel = self.accel
        self.moveinfo.decel = self.decel
        self.moveinfo.wait = self.wait
        self.moveinfo.start_origin:Set( self.origin )
        self.moveinfo.start_angles:Set( self.pos1 )
        self.moveinfo.end_origin:Set( self.origin )
        self.moveinfo.end_angles:Set( self.pos2 )

        if bit.band(self.spawnflags, 16) ~= 0 then
            self:SetFlagFX(EF_ANIM_ALL)
        end

        -- TODO Teams

        self.nextthink = level.time + level.frametime


        if self.health ~= 0 or self.targetname ~= nil then
            self.think = door_calc_move_speed
        else
            self.think = door_spawn_trigger
        end

        self:UpdateDebugStr()

    end

end

function ENT:FillDebugKeys(t)

    BaseClass.FillDebugKeys(self, t)

    t[#t+1] = "started_open"

end

function ENT:DoorKilled(other, dmg)

    local ent = self.teammaster
    while ent do
        ent.health = ent.max_health
        ent.takedamage = DAMAGE_NO
        ent = ent.teamchain
    end

    local attacker = dmg:GetAttacker()
    door_use(self.teammaster, attacker, attacker)

end

function ENT:TriggerTouched(other)

    if not IsValid(other) then return end
    if (other.health or 0) <= 0 then return end
    if (other.IsQuake2 and not other:HasFlagSV(SVF_MONSTER)) or not other.client then return end
    if bit.band(self.spawnflags, DOOR_NOMONSTER) ~= 0 and (other.IsQuake2 and other:HasFlagSV(SVF_MONSTER)) then return end

    if level.time < self.touch_debounce_time then return end
    self.touch_debounce_time = level.time + 1

    door_use(self, other, other)

end