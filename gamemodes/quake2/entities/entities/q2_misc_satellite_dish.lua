module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Satellite Dish"
ENT.Model = "models/objects/satellite/tris.md2"
ENT.StartHealth = 0
ENT.Interpolated = true
ENT.Animated = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox(Vector(-64,-64,0), Vector(64,64,128))
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)

    if SERVER then
        self.movetype = MOVETYPE_NONE
        self.use = self.DishUse
    end

end

function ENT:DishUse()

    self.think = self.DishThink
    self.nextthink = level.time + level.frametime
    self.frame = 0

end

function ENT:DishThink()

    self.frame = self.frame + 1

    if self.frame < 38 then
        self.nextthink = level.time + level.frametime
    end

end