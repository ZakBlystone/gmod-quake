module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Viper Ship"
ENT.Model = "models/ships/viper/tris.md2"
ENT.StartHealth = 0
ENT.Interpolated = true
ENT.Animated = false

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox(Vector(-16,-16,0), Vector(16,16,32), MOVETYPE_NONE)

    if SERVER then
        if self.speed == 0 then self.speed = 300 end

        self.movetype = MOVETYPE_PUSH
        self.use = self.ShipUse
        self.think = func_train_find
        self.nextthink = level.time + level.frametime
        self:SetSolid(SOLID_NONE)
        self:SetFlagSV(SVF_NOCLIENT)
        self.moveinfo.accel = self.speed
        self.moveinfo.decel = self.speed
        self.moveinfo.speed = self.speed

    end

end

function ENT:ShipUse( other, activator )

    self.use = func_train_use
    self:ClearFlagSV(SVF_NOCLIENT)
    func_train_use(self, other, activator)

end