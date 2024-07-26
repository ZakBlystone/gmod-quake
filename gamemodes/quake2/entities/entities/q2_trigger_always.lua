module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Trigger Always"

function ENT:Initialize()

    BaseClass.Initialize(self)

    -- TODO: Should this activate for saves?

    if self.delay < 0.2 then
        self.delay = 0.2
    end

    if SERVER then G_UseTargets( self, self ) end

end