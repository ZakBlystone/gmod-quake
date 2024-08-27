module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.Type = "anim"
ENT.PrintName = "Turret Driver"
ENT.Spawnable = false
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/infantry/tris.md2"
ENT.StartHealth = 100
ENT.GibHealth = 0
ENT.SpawnHeightOffset = 24

ENT.Sound_Idle = Sound("quake2/gunner/gunidle1.wav")
ENT.Sound_Death = Sound("quake2/gunner/death1.wav")
ENT.Sound_Pain = {
    Sound("quake2/gunner/gunpain2.wav"),
    Sound("quake2/gunner/gunpain1.wav"),
}
ENT.Sound_Cock = Sound("quake2/gunner/gunatck1.wav")
ENT.Sound_Attack = Sound("quake2/gunner/gunatck2.wav")
ENT.Sound_Attack2 = Sound("quake2/gunner/gunatck3.wav")
ENT.Sound_Sight = Sound("quake2/gunner/sight1.wav")
ENT.Sound_Search = Sound("quake2/gunner/gunsrch1.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,32), MOVETYPE_STEP )

    if SERVER then

        self.info.stand = self.Stand
        self.pain = self.DriverPain
        self.die = turret_driver_die
        self.mass = 200
        self.viewheight = 24
        self.takedamage = DAMAGE_AIM
        self.think = turret_driver_link
        self.nextthink = level.time + level.frametime
        self.movetype = MOVETYPE_PUSH
        SetFlagAI(self, bit.bor(AI_STAND_GROUND, AI_DUCKED))

	end

end

function ENT:Stand()

end

function ENT:DriverPain()

end
