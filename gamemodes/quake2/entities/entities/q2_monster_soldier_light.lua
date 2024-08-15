module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_monster_soldier" )

ENT.Base = "q2_monster_soldier"
ENT.PrintName = "Soldier Light"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.StartHealth = 20
ENT.GibHealth = -30
ENT.SpawnHeightOffset = 24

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

    monster_fire_blaster(self, start, aim, 5, 600, flashindex)

end

function ENT:CalcSpread(start, target)

	local aim = (target - start)
	local ang = aim:Angle()
	local r = ang:Right() * (util.crandom() * 200)
	local u = ang:Up() * (util.crandom() * 100)
	local ep = start + ang:Forward() * 8192
	ep:Add(r)
	ep:Add(u)
	aim = ep - start
	aim:Normalize()
	return aim

end

function ENT:Refire(k)

	BaseClass.Refire(self, k)

	if k == 1 then

		if IsValid(self.enemy) and self.enemy:Health() <= 0 then return end

		if (self:Skill() == SKILL_HARDPLUS and math.random() < 0.5) or ai_range(self, self.enemy) == RANGE_MELEE then
			self.info.next_frame = self.Frames.attak102
		else
			self.info.next_frame = self.Frames.attak110
		end

	end

end