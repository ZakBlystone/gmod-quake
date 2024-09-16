module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_entity" )

ENT.Base = "q2_base_entity"
ENT.Type = "point"
ENT.PrintName = "Generic Point"
ENT.Author = "Zak"
ENT.AutomaticFrameAdvance = false
ENT.Interpolated = false
ENT.IsPoint = true
ENT.NeverTransmitEventInDebug = false

function ENT:UpdateTransmitState()
    if cvar_ent_show_names and cvar_ent_show_names:GetInt() ~= 0 and not self.NeverTransmitEventInDebug then
        return cvar_ent_show_names:GetInt() > 1 and TRANSMIT_ALWAYS or TRANSMIT_PVS
    end
    return TRANSMIT_NEVER
end