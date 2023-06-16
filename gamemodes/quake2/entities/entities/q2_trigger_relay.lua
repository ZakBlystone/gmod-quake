module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Trigger Relay"

function ENT:Initialize()

    BaseClass.Initialize(self)

    self.use = self.RelayUse

end

function ENT:RelayUse(other, activator)

    G_UseTargets( self, activator )

end