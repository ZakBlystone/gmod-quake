module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Black Hole"
ENT.Model = "models/objects/black/tris.md2"
ENT.StartHealth = 0
ENT.Interpolated = true
ENT.Animated = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox(Vector(-64,-64,0), Vector(64,64,8))
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)

    if SERVER then
        self.movetype = MOVETYPE_NONE
        self.use = self.BlackHoleUse
        self.think = self.BlackHoleThink
        self.nextthink = level.time + 2 * level.frametime
    end

end

function ENT:BlackHoleUse()

    self:QRemove()

end

function ENT:BlackHoleThink()

    self:SetFrame(self:GetFrame()+1)

    if self:GetFrame() >= 19 then self:SetFrame(0) end
    self.nextthink = level.time + level.frametime

end