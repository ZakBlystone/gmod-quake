module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Train"
ENT.Author = "Zak"

TRAIN_START_ON = 1
TRAIN_TOGGLE = 2
TRAIN_BLOCK_STOPS = 4

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        
        self.nextthink = level.time + 1
        self.movetype = MOVETYPE_PUSH
        self.blocked = self.TrainBlocked

        if bit.band(self.spawnflags, TRAIN_BLOCK_STOPS) ~= 0 then
            self.dmg = 0
        else
            if self.dmg ~= 0 then
                self.dmg = 100
            end
        end

        if spawn_temp.noise ~= nil then
            self.moveinfo.sound_middle = Sound("quake2/" .. spawn_temp.noise)
        end

        if self.speed == 0 then self.speed = 100 end

        self.moveinfo.speed = self.speed
        self.moveinfo.decel = self.speed
        self.moveinfo.accel = self.moveinfo.decel

        self.use = self.TrainUse

        if self.target ~= nil then
            self.nextthink = level.time + level.frametime
            self.think = self.TrainFind
        end

    end

end

function ENT:TrainUse( other, activator )

    if not IsValid(activator) then return end

    self.activator = activator

    if bit.band(self.spawnflags, TRAIN_START_ON) ~= 0 then
        if bit.band(self.spawnflags, TRAIN_TOGGLE) == 0 then
            return
        end

        self.spawnflags = bit.band(self.spawnflags, bit.bnot(TRAIN_START_ON))
        self.velocity = Vector(0,0,0)
        self.nextthink = 0
    else
        if IsValid(self.target_ent) then
            self:TrainResume()
        else
            self:TrainNext()
        end
    end

end

function ENT:TrainBlocked( other )

end

function ENT:TrainWait()

    if IsValid(self.target_ent) and self.target_ent.pathtarget ~= nil then
        local ent = self.target_ent
        local savetarget = ent.target
        ent.target = ent.pathtarget
        G_UseTargets(ent, self.activator)
        ent.target = savetarget
    end

    if self.moveinfo.wait ~= 0 then

        if self.moveinfo.wait > 0 then
            self.nextthink = level.time + self.moveinfo.wait
            self.think = self.TrainNext
        elseif bit.band(self.spawnflags, TRAIN_TOGGLE) ~= 0 then
            self:TrainNext()
            self.spawnflags = bit.band(self.spawnflags, bit.bnot(TRAIN_START_ON))
            self.velocity = Vector(0,0,0)
            self.nextthink = 0
        end

        if not self:HasFlag(FL_TEAMSLAVE) then

            if self.moveinfo.sound_end ~= nil then

                self:EmitSound( self.moveinfo.sound_end )

            end
            --TODO: stop looping sound

        end

    else

        self:TrainNext()

    end

end

function ENT:TrainFind()

    if self.target == nil then return end

    local ent = G_PickTarget(self.target)
    if not IsValid(ent) then return end

    self.target = ent.target

    local mins, maxs = self:GetCollisionBounds()
    self:SetPos( ent:GetPos() - mins )

    if self.targetname == nil then
        self.spawnflags = bit.bor(self.spawnflags, TRAIN_START_ON)
    end

    if bit.band(self.spawnflags, TRAIN_START_ON) ~= 0 then
        self.nextthink = level.time + level.frametime
        self.think = self.TrainNext
        self.activator = self
    end

end

function ENT:TrainNext()

    local first = true

::again::
    if self.target == nil then return end
    local ent = G_PickTarget(self.target)
    if not IsValid(ent) then return end

    self.target = ent.target

    local mins, maxs = self:GetCollisionBounds()
    if bit.band(ent.spawnflags, 1) ~= 0 then
        if not first then
            return
        end

        first = false
        self:SetPos( ent:GetPos() - mins )
        -- TODO: self.s.old_origin = self.origin
        --       self.s.event = EV_OTHER_TELEPORT
        goto again
    end

    self.moveinfo.wait = ent.wait
    self.target_ent = ent

    if not self:HasFlag(FL_TEAMSLAVE) then

        if self.moveinfo.sound_start ~= nil then

            self:EmitSound( self.moveinfo.sound_start )

        end
        --TODO: start looping sound

    end

    local dest = ent:GetPos() - mins
    self.moveinfo.state = STATE_TOP
    self.moveinfo.start_origin = self:GetPos()
    self.moveinfo.end_origin = dest
    phys_move_calc(self, dest, self.TrainWait)
    self.spawnflags = bit.bor(self.spawnflags, TRAIN_START_ON)

end

function ENT:TrainResume()

    local ent = self.target_ent
    if not IsValid(ent) then return end

    local mins, maxs = self:GetCollisionBounds()
    local dest = ent:GetPos() - mins
    self.moveinfo.state = STATE_TOP
    self.moveinfo.start_origin = self:GetPos()
    self.moveinfo.end_origin = dest
    phys_move_calc(self, dest, self.TrainWait)
    self.spawnflags = bit.bor(self.spawnflags, TRAIN_START_ON)

end