module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_info_player_start" )

ENT.Base = "q2_info_player_start"
ENT.PrintName = "Player Deathmatch"