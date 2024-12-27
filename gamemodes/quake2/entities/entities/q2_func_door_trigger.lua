module("quake2", package.seeall)

AddCSLuaFile()

cvar_show_door_triggers = CreateConVar("q2_debug_door_triggers", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)

DEFINE_BASECLASS( "q2_base_entity" )

ENT.Base = "q2_base_entity"
ENT.PrintName = "Quake 2 Door Trigger"
ENT.Author = "Zak"

function ENT:UpdateTransmitState()

    if cvar_show_door_triggers and cvar_show_door_triggers:GetInt() ~= 0 then
        return TRANSMIT_ALWAYS
    end
    return TRANSMIT_NEVER

end

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then 
        self:SetTrigger(true)
        self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
        self.touch = self.DoorTouch
    end

end

function ENT:FillDebugKeys(t)

    BaseClass.FillDebugKeys(self, t)

    t[#t+1] = "owner"

end

function ENT:QThink()

    BaseClass.QThink(self)

    self:UpdateDebugStr()

end

function ENT:StartTouch(ent)

end

function ENT:DoorTouch(ent)

    if IsValid(self.owner) then
        self.owner:TriggerTouched(ent)
    end

end

function ENT:EndTouch(ent)

end

function ENT:Draw() 

    if cvar_show_door_triggers:GetBool() then

        local mins, maxs = self:GetCollisionBounds()
        render.SetColorMaterial()
        render.DrawBox(self:GetPos(), self:GetAngles(), mins, maxs, Color(255,0,0,80))
        render.DrawBox(self:GetPos(), self:GetAngles(), Vector(-10,-10,-10), Vector(10,10,10), Color(255,0,255,80))

    end

    return 
end