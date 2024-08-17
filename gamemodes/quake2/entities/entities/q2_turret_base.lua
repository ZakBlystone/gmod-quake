module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Turret Base"

ENT.DebugColor = Color(80,100,255)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        
        self.movetype = MOVETYPE_PUSH
        self:SetSolid(SOLID_VPHYSICS)

    end

end