module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_grenade" )

ENT.Base = "q2_grenade"
ENT.PrintName = "HandGrenade"
ENT.Model = "models/objects/grenade2/tris.md2"
ENT.SoundBounce = {
    Sound("quake2/weapons/hgrenb1a.wav"),
    Sound("quake2/weapons/hgrenb2a.wav"),
}
ENT.SoundBounce2 = Sound("quake2/weapons/hgrenb1b.wav")