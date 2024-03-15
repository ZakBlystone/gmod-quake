module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Easter Tank"
ENT.Model = "models/monsters/tank/tris.md2"
ENT.StartHealth = 0
ENT.Interpolated = true
ENT.Animated = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:InitBox(Vector(-32,-32,-16), Vector(32,32,32), MOVETYPE_NONE)

    if SERVER then

        self.think = self.AnimThink
        self.nextthink = level.time + 2 * level.frametime
        self:SetSolid(SOLID_BBOX)
        self:SetFrame(254)

    end

end

function ENT:AnimThink()

    local frame = self:GetFrame() + 1
    if frame >= 293 then frame = 254 end

    self:SetFrame(frame)
    self.nextthink = level.time + level.frametime

end