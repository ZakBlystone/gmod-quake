module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Blaster"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.use = self.AreaportalUse
        self.analog = ents.Create("func_areaportal")
        self.analog:SetKeyValue("portalnumber", tostring(self.style))
        self.analog:SetKeyValue("StartOpen", "0")
        self.analog:SetKeyValue("PortalVersion", "0")
        self.analog:Spawn()
    end

end

function ENT:Open()

    self.analog:Fire("Open")

end

function ENT:Close()

    self.analog:Fire("Close")

end

function ENT:AreaportalUse(other, activator)

    self.analog:Fire("Toggle")

end