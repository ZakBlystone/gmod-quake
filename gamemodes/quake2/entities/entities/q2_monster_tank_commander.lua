module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_monster_tank" )

ENT.Base = "q2_monster_tank"
ENT.PrintName = "Tank Commander"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.StartHealth = 1000
ENT.GibHealth = -225
ENT.SpawnHeightOffset = 16

ENT.Skin_Num = 2