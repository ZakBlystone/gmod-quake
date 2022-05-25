module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Banner"
ENT.Model = "models/objects/banner/tris.md2"
ENT.StartHealth = 0
ENT.Interpolated = true
ENT.Animated = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:SetSolid(SOLID_NONE)
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)

    if SERVER then
        self:SetFrame( math.random(15) )
        self.think = self.BannerThink
        self.nextthink = level.time + level.frametime
    end

end

function ENT:BannerThink()

    self:SetFrame((self:GetFrame()+1) % 16)
    self.nextthink = level.time + level.frametime

end