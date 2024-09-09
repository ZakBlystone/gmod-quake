module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Trigger Counter"
ENT.DebugColor = Color(220,245,0)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self.wait = -1

    if self.count == 0 then self.count = 2 end

    self.use = self.TriggerCounterUse

end

function ENT:TriggerCounterUse(other, activator)

    if not IsValid(activator) then return end

    if self.count == 0 then return end

    self.count = self.count - 1

    if self.count ~= 0 then

        if bit.band(self.spawnflags, 1) == 0 then
            gi.centerprintf(activator, "%i more to go...", self.count)
            -- TODO Sound
        end

        return

    end

    if bit.band(self.spawnflags, 1) == 0 then
        gi.centerprintf(activator, "Sequence Completed!")
        -- TODO Sound
    end

    self.activator = activator
    self:MultiTrigger()

end

function ENT:MultiWait()

    self.nextthink = 0

end

function ENT:MultiTrigger()

    if self.nextthink ~= 0 then return end

    G_UseTargets(self, self.activator)

    if self.wait > 0 then
        self.think = self.MultiWait
        self.nextthink = level.time + self.wait
    else
        self.touch = nil
        self.think = self.Remove
        self.nextthink = level.time + level.frametime
    end

end