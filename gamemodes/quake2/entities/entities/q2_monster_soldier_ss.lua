module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_monster_soldier" )

ENT.Base = "q2_monster_soldier"
ENT.PrintName = "Soldier SS"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.StartHealth = 40
ENT.GibHealth = -30
ENT.SpawnHeightOffset = 24

ENT.Sound_Death = Sound("quake2/soldier/soldeth3.wav")
ENT.Sound_Pain = Sound("quake2/soldier/solpain3.wav")
ENT.Sound_Attack = Sound("quake2/soldier/solatck3.wav")
ENT.Skin_Num = 4

ENT.Flashes = {
	MZ2_SOLDIER_MACHINEGUN_1,
	MZ2_SOLDIER_MACHINEGUN_2,
	MZ2_SOLDIER_MACHINEGUN_3,
	MZ2_SOLDIER_MACHINEGUN_4,
	MZ2_SOLDIER_MACHINEGUN_5,
	MZ2_SOLDIER_MACHINEGUN_6,
	MZ2_SOLDIER_MACHINEGUN_7,
	MZ2_SOLDIER_MACHINEGUN_8
}

function ENT:FireWeapon( start, aim, flashindex )

    if bit.band(self.info.ai_flags, AI_HOLD_FRAME) == 0 then
        -- This fixes a weird hold-frame on machinegun soldier
        -- where they're stuck on the first frame of a run animation
        if self.info.currentmove ~= self.Soldier_Move_Attack6 then
            self.info.pause_time = CurTime() + (3 + math.random(8)) * level.frametime
        else
            self.info.pause_time = 0
        end
    end

    monster_fire_bullet(self, start, aim, 2, 4, 300, 500, flashindex)

    if CurTime() >= self.info.pause_time then
        self.info.ai_flags = bit.band(self.info.ai_flags, bit.bnot(AI_HOLD_FRAME))
    else
        self.info.ai_flags = bit.bor(self.info.ai_flags, AI_HOLD_FRAME)
    end

end

function ENT:DoOptShoot() return true end