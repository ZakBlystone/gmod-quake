module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_monster_soldier" )

ENT.Base = "q2_monster_soldier"
ENT.PrintName = "Soldier Light"
ENT.StartHealth = 20
ENT.GibHealth = -30

ENT.Sound_Death = Sound("quake2/soldier/soldeth2.wav")
ENT.Sound_Pain = Sound("quake2/soldier/solpain2.wav")
ENT.Sound_Attack = Sound("quake2/soldier/solatck2.wav")
ENT.Skin_Num = 0

ENT.Flashes = {
	MZ2_SOLDIER_BLASTER_1,
   	MZ2_SOLDIER_BLASTER_2,
   	MZ2_SOLDIER_BLASTER_3,
	MZ2_SOLDIER_BLASTER_4,
	MZ2_SOLDIER_BLASTER_5,
	MZ2_SOLDIER_BLASTER_6,
	MZ2_SOLDIER_BLASTER_7,
   	MZ2_SOLDIER_BLASTER_8
}

function ENT:FireWeapon( start, aim, flashindex )

    self:FireBlaster(start, aim, 5, 600, flashindex)

end