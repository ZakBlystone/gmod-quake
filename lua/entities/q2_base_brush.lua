module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_entity" )

ENT.Base = "q2_base_entity"
ENT.PrintName = "Generic Brush"
ENT.Author = "Zak"
ENT.IsBrush = true

function ENT:UpdateTransmitState()
    return TRANSMIT_ALWAYS
end

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        if self.model ~= nil then
            self:SetModel( self.model )
            self:SetAngles(Angle(0,0,0))
            self:SetSolid(SOLID_BSP)
            self:SetMoveType(MOVETYPE_NONE)
        end
    end

end

function ENT:Draw()

    self:DrawModel()

end

if CLIENT then

    hook.Add("PostDrawOpaqueRenderables", "q2_draw_brushes", function()
    
        for _,v in ipairs(ents.GetAll()) do
            if v.IsBrush then
                v:Draw()
            end
        end

    end)

end