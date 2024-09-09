module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "TempEntity"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then
        self.use = self.TempEntityUse
    end

end

function ENT:TempEntityUse(other, activator)

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(self.style)
    gi.WritePosition(self.origin)
    gi.multicast(self.origin, MULTICAST_PVS)

end