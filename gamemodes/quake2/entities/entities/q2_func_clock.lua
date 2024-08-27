module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Clock"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        if not self.target then self:QRemove() return end
        if bit.band(self.spawnflags, 2) ~= 0 and self.count == 0 then
            self:QRemove()
            return 
        end

        if bit.band(self.spawnflags, 1) ~= 0 and self.count == 0 then
            self.count = 60 * 60
        end

        self:ClockReset()

        self.think = self.ClockThink
        
        if bit.band(self.spawnflags, 4) ~= 0 then
            self.use = self.ClockUse
        else
            self.nextthink = level.time + 1
        end

    end

end

function ENT:ClockFormat()

    if self.style == 0 then

        self.message = ("%2i"):format(self.health)

    elseif self.style == 1 then

        self.message = ("%2i:%02i"):format(self.health / 60, self.health % 60)

    elseif self.style == 2 then

        self.message = ("%2i:%02i:%02i"):format(
            self.health / 3600,
            (self.health - math.floor(self.health / 3600) * 3600) / 60,
            self.health % 60)

    end

end

function ENT:ClockThink()

    if not IsValid(self.enemy) then
        self.enemy = G_Find(nil, "targetname", self.target)
        if not IsValid(self.enemy) then return end
    end

    if bit.band(self.spawnflags, 1) ~= 0 then
        self:ClockFormat()
        self.health = self.health + 1
    elseif bit.band(self.spawnflags, 2) ~= 0 then
        self:ClockFormat()
        self.health = self.health - 1
    else
        -- TODO, Actual Clock???
        self.message = "00:00"
    end

    self.enemy.message = self.message
    self.enemy.use(self.enemy, self, self)

    if (bit.band(self.spawnflags, 1) ~= 0 and self.health > self.wait) 
    or (bit.band(self.spawnflags, 2) ~= 0 and self.health < self.wait) then
        if self.pathtarget then
            local savetarget = self.target
            local savemessage = self.message
            self.target = self.pathtarget
            self.message = nil
            G_UseTargets(self, self.activator)
            self.target = savetarget
            self.message = savemessage
        end

        if bit.band(self.spawnflags, 8) == 0 then
            self.think = self.QRemove
            self.nextthink = level.time + 1
            return
        end

        self:ClockReset()

        if bit.band(self.spawnflags, 4) ~= 0 then return end
    end

    self.nextthink = level.time + 1

end

function ENT:ClockUse(other, activator)

    if not IsValid(activator) then return end

    if bit.band(self.spawnflags, 8) == 0 then
        self.use = nil
    end

    if self.activator then return end

    self.activator = activator
    self.think(self)

end

function ENT:ClockReset()

    self.activator = nil

    if bit.band(self.spawnflags, 1) ~= 0 then
        self.health = 0
        self.wait = self.count
    elseif bit.band(self.spawnflags, 2) ~= 0 then
        self.health = self.count
        self.wait = 0
    end

end