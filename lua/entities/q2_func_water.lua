module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Water"
ENT.Author = "Zak"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        --[[if self.brush_model then
            self:SetModel( self.brush_model )
            self:SetAngles(Angle(0,0,0))
            self:SetSolid(SOLID_BSP)
            self:SetMoveType(MOVETYPE_NONE)
        end]]

        --self:Remove()
    end

end