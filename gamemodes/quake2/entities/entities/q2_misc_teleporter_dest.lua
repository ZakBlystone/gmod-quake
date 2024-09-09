module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Teleporter Dest"
ENT.Model = "models/objects/dmspot/tris.md2"
ENT.StartHealth = 0
ENT.Interpolated = true
ENT.Animated = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox(Vector(-32,-32,-24), Vector(32,32,-16))
    self:SetSkinNum(0)

    if SERVER then
        self.movetype = MOVETYPE_NONE
    end

end