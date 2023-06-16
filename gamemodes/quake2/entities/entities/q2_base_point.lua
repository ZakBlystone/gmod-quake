module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_entity" )

ENT.Base = "q2_base_entity"
ENT.Type = "point"
ENT.PrintName = "Generic Point"
ENT.Author = "Zak"
ENT.AutomaticFrameAdvance = false
ENT.Interpolated = false

function ENT:UpdateTransmitState()
    return TRANSMIT_NEVER
end