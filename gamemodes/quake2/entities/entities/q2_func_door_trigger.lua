module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Door Trigger"
ENT.Author = "Zak"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then 
        self:SetTrigger(true)
        self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
        self.touch = self.DoorTouch
    end

end

function ENT:StartTouch(ent)

end

function ENT:DoorTouch(ent)

    if IsValid(self.door) then
        self.door:TriggerTouched(ent)
    end

end

function ENT:EndTouch(ent)

end

function ENT:Draw() 

    --[[local mins, maxs = self:GetCollisionBounds()
    render.SetColorMaterial()
    render.DrawBox(self:GetPos(), self:GetAngles(), mins, maxs, Color(255,0,0,80))
    render.DrawBox(self:GetPos(), self:GetAngles(), Vector(-10,-10,-10), Vector(10,10,10), Color(255,0,255,80))]]

    return 
end