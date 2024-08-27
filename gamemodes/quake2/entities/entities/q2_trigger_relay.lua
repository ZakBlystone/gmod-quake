module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Trigger Relay"
ENT.DebugColor = Color(200,180,255)

function ENT:Initialize()

    self.wasused = false

    BaseClass.Initialize(self)

    self.use = self.RelayUse

end

function ENT:FillDebugKeys(t)

    BaseClass.FillDebugKeys(self, t)

    t[#t+1] = "wasused"
    t[#t+1] = "delay"
end

function ENT:RelayUse(other, activator)

    G_UseTargets( self, activator )
    self.wasused = true
    self:UpdateDebugStr()

end