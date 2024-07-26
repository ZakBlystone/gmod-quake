module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Func Timer"

function ENT:Initialize()

    BaseClass.Initialize(self)
    
    if self.LoadingSave then return end

    if self.wait == 0.0 then
        self.wait = 1.0
    end

    if self.random >= self.wait then
        self.random = self.wait - level.frametime
    end

    if bit.band(self.spawnflags, 1) ~= 0 then
        self.nextthink = level.time + 1.0 + spawn_temp.pausetime + self.delay + self.wait + util.crandom() * self.random
        self.activator = self
    end

    self.use = self.TimerUse
    self.think = self.TimerThink

end

function ENT:TimerThink()

    G_UseTargets( self, self.activator )
    self.nextthink = level.time + self.wait + util.crandom() * self.random

end

function ENT:TimerUse(other, activator)

    self.activator = activator

    if self.nextthink ~= 0 then
        self.nextthink = 0
        return
    end

    if self.delay ~= 0 then
        self.nextthink = level.time + self.delay
    else
        self:TimerThink()
    end

end