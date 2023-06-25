module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Crosslevel Target"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        if self.delay == 0 then self.delay = 1 end
        self.think = self.TargetThink
        self.nextthink = level.time + self.delay
    end

end

function ENT:TargetThink()

    print("crosslevel_target try : " .. session_get().serverflags .. " & " .. bit.band(self.spawnflags, SFL_CROSS_TRIGGER_MASK) .. "[" .. self.spawnflags .. "]")
    if self.spawnflags == bit.band(self.spawnflags, SFL_CROSS_TRIGGER_MASK, session_get().serverflags) then
        print("crosslevel_target ran")
        G_UseTargets(self, self)
        self.think = self.Remove
        self.nextthink = level.time + self.delay + level.frametime
    end

end