module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Areaportal"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.use = self.AreaportalUse
        self.analog = ents.Create("func_areaportal")
        self.analog:SetKeyValue("portalnumber", tostring(self.style))
        self.analog:SetKeyValue("StartOpen", "0")
        self.analog:SetKeyValue("PortalVersion", "0")
        self.analog:Spawn()
        if self.count == 1 then self:Open() end
    end

end

function ENT:Open()

    self.count = 1
    self.analog:Fire("Open")

end

function ENT:Close()

    self.count = 0
    self.analog:Fire("Close")

end

function ENT:AreaportalUse(other, activator)

    self.count = (self.count == 0) and 1 or 0
    self.analog:Fire("Toggle")

end