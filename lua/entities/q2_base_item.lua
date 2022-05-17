module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Item"
ENT.Model = "models/items/healing/stimpack/tris.md2"
ENT.StartHealth = 0
ENT.GibHealth = -80

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:InitBox(Vector(-15,-15,-15), Vector(15,15,15))
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)

    if SERVER then
        self:SetTrigger(true)
        self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
        self.touch = self.TouchItem
    end

end

--TODO: Temporary
function ENT:Touch( ent )

    if self.touch then self.touch(self, ent, {}) end

end


function ENT:TouchItem(other, tr)

    self:Remove()

end

function ENT:CurrentFrame() return self:GetFrame() end