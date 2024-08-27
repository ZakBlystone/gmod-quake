module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Character"
ENT.Author = "Zak"

ENT.DebugColor = Color(80,100,255)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        if self.LoadingSave then return end
        
        self.movetype = MOVETYPE_PUSH
        self:SetFrame(12)
        self:SetSolid(SOLID_VPHYSICS)

    end

end