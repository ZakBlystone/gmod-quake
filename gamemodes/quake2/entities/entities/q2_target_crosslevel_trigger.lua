module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Crosslevel Trigger"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.use = self.TriggerUse
    end

end

function ENT:TriggerUse(other, activator)

    if not IsValid(activator) then return end

    --TODO: add spawnflags to persistent session

    G_UseTargets(self, activator)
    self:Remove()

end