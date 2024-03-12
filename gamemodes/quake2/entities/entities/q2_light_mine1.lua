module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Mine Light 1"
ENT.Model = "models/objects/minelite/light1/tris.md2"
ENT.StartHealth = 0
ENT.Interpolated = false
ENT.Animated = false

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:InitBox(Vector(-1,-1,-1), Vector(1,1,1), MOVETYPE_NONE)

end