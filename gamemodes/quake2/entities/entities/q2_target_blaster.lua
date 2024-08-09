module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Blaster"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.sound_to_play = Sound("quake2/weapons/laser2.wav")
        if self.LoadingSave then return end

        self.use = self.BlasterUse
        G_SetMoveDir( self:GetAngles(), self.movedir )

        if self.dmg == nil or self.dmg == 0 then self.dmg = 15 end
        if self.speed == nil or self.speed == 0 then self.speed = 1000 end
    end

end

function ENT:BlasterUse(other, activator)

    local ent = ents.Create("q2_bolt")
    ent:SetOwner(self)
    ent.effect = EF_BLASTER
    ent.dmg = self.dmg
    ent.speed = self.speed
    ent.aimdir = self.movedir
    ent:SetPos(self:GetPos())
    ent:Spawn()

    self:EmitSound(self.sound_to_play)

end