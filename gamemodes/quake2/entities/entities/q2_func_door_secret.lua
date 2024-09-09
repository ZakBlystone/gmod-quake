module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Door Secret"
ENT.Author = "Zak"

ENT.DebugColor = Color(255,0,128)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        if self.LoadingSave then return end
        
        -- TODO: Implement

        self.movetype = MOVETYPE_NONE

    end

end