module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Gladiator"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/gladiatr/tris.md2"
ENT.StartHealth = 400
ENT.GibHealth = -175
ENT.SpawnHeightOffset = 24

ENT.Sound_Idle = Sound("quake2/gladiator/gldidle1.wav")
ENT.Sound_Pain1 = Sound("quake2/gladiator/pain.wav")
ENT.Sound_Pain2 = Sound("quake2/gladiator/gldpain2.wav")
ENT.Sound_Death = Sound("quake2/gladiator/glddeth2.wav")
ENT.Sound_Search = Sound("quake2/gladiator/gldsrch1.wav")
ENT.Sound_Sight = Sound("quake2/gladiator/sight.wav")
ENT.Sound_Cleaver_Swing = Sound("quake2/gladiator/melee1.wav")
ENT.Sound_Cleaver_Hit = Sound("quake2/gladiator/melee2.wav")
ENT.Sound_Cleaver_Miss = Sound("quake2/gladiator/melee3.wav")
ENT.Sound_Gun = Sound("quake2/gladiator/railgun.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-32,-32,-24), Vector(32,32,64), MOVETYPE_STEP )
        self.die = self.GladiatorDie
        self.pain = self.GladiatorPain
        self.mass = 400

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.dodge = nil
        self.info.attack = self.Attack
        self.info.melee = self.Melee
        self.info.sight = self.Sight
        self.info.idle = self.Idle
        self.info.search = self.Search

        self.info.currentmove = self.Gladiator_Move_Stand
        walkmonster_start(self)

    end

end

function ENT:Stand() 

    self.info.currentmove = self.Gladiator_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Gladiator_Move_Walk

end

function ENT:Run()

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Gladiator_Move_Stand

    else

        self.info.currentmove = self.Gladiator_Move_Run

    end

end

function ENT:Attack()

    if not IsValid(self.enemy) then return end

    local v = self:GetPos() - self.enemy:GetPos()
    local range = v:Length()

    if range <= MELEE_DISTANCE + 32 then return end

    self.info.currentmove = self.Gladiator_Move_Attack_Gun
    self.pos1 = Vector(self.enemy:GetPos())
    self.pos1.z = self.pos1.z + self.enemy.viewheight
    self:DoSound( self.Sound_Gun )

end

function ENT:Melee()

    self.info.currentmove = self.Gladiator_Move_Attack_Melee

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight )

end

function ENT:Idle()

    self:DoSound( self.Sound_Idle )

end

function ENT:Search()

    self:DoSound( self.Sound_Search )

end

function ENT:GladiatorDie(other, dmg)

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self:DoSound( self.Sound_Death )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    self.info.currentmove = self.Gladiator_Move_Death

end

function ENT:GladiatorPain(other, dmg)

	if level.time < self.pain_debounce_time then

        if self.velocity.z > 100 and self.info.currentmove == self.Gladiator_Move_Pain then
            self.info.currentmove = self.Gladiator_Move_Pain_Air
        end

        return
    end

	self.pain_debounce_time = level.time + 3

    self:DoSound( math.random() < 0.5 and self.Sound_Pain1 or self.Sound_Pain2, CHAN_VOICE )

    if self:Skill() == SKILL_HARDPLUS then return end

	if self.velocity.z > 100 then
		self.info.currentmove = self.Gladiator_Move_Pain_Air
	else
        self.info.currentmove = self.Gladiator_Move_Pain
	end

end

function ENT:GladiatorDead()

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
    self.nextthink = 0

end

function ENT:CleaverSwing()

    self:DoSound( self.Sound_Cleaver_Swing )

end

function ENT:CleaverHit()

    local mins, maxs = self:GetCollisionBounds()
    local aim = Vector(MELEE_DISTANCE, mins.x, -4)

    if monster_fire_hit(self, aim, 20 + math.random(0,5), 300) then
        self:DoSound( self.Sound_Cleaver_Hit )
    else
        self:DoSound( self.Sound_Cleaver_Miss )
    end

end

function ENT:FireWeapon()

    --print("SHOOTED")
    local ang = self:GetAngles()
    local forward = ang:Forward()
    local start = M_MuzzlePos(self, MZ2_GLADIATOR_RAILGUN_1 )
    local dir = self.pos1 - start
    dir:Normalize()

    monster_fire_railgun(self, start, dir, 50, 100, MZ2_GLADIATOR_RAILGUN_1)

end

ENT.Frames = {
    stand1 = 0,
    stand2 = 1,
    stand3 = 2,
    stand4 = 3,
    stand5 = 4,
    stand6 = 5,
    stand7 = 6,
    walk1 = 7,
    walk2 = 8,
    walk3 = 9,
    walk4 = 10,
    walk5 = 11,
    walk6 = 12,
    walk7 = 13,
    walk8 = 14,
    walk9 = 15,
    walk10 = 16,
    walk11 = 17,
    walk12 = 18,
    walk13 = 19,
    walk14 = 20,
    walk15 = 21,
    walk16 = 22,
    run1 = 23,
    run2 = 24,
    run3 = 25,
    run4 = 26,
    run5 = 27,
    run6 = 28,
    melee1 = 29,
    melee2 = 30,
    melee3 = 31,
    melee4 = 32,
    melee5 = 33,
    melee6 = 34,
    melee7 = 35,
    melee8 = 36,
    melee9 = 37,
    melee10 = 38,
    melee11 = 39,
    melee12 = 40,
    melee13 = 41,
    melee14 = 42,
    melee15 = 43,
    melee16 = 44,
    melee17 = 45,
    attack1 = 46,
    attack2 = 47,
    attack3 = 48,
    attack4 = 49,
    attack5 = 50,
    attack6 = 51,
    attack7 = 52,
    attack8 = 53,
    attack9 = 54,
    pain1 = 55,
    pain2 = 56,
    pain3 = 57,
    pain4 = 58,
    pain5 = 59,
    pain6 = 60,
    death1 = 61,
    death2 = 62,
    death3 = 63,
    death4 = 64,
    death5 = 65,
    death6 = 66,
    death7 = 67,
    death8 = 68,
    death9 = 69,
    death10 = 70,
    death11 = 71,
    death12 = 72,
    death13 = 73,
    death14 = 74,
    death15 = 75,
    death16 = 76,
    death17 = 77,
    death18 = 78,
    death19 = 79,
    death20 = 80,
    death21 = 81,
    death22 = 82,
    painup1 = 83,
    painup2 = 84,
    painup3 = 85,
    painup4 = 86,
    painup5 = 87,
    painup6 = 88,
    painup7 = 89,
}

ENT.Gladiator_Frames_Stand = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}
};

ENT.Gladiator_Move_Stand = movedata{
	ENT.Frames.stand1,
   	ENT.Frames.stand7,
   	ENT.Gladiator_Frames_Stand,
    nil,
};

ENT.Gladiator_Frames_Walk = mframes{
	{ai_walk, 15, nil},
	{ai_walk, 7, nil},
	{ai_walk, 6, nil},
	{ai_walk, 5, nil},
	{ai_walk, 2, nil},
	{ai_walk, 0, nil},
	{ai_walk, 2, nil},
	{ai_walk, 8, nil},
	{ai_walk, 12, nil},
	{ai_walk, 8, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 2, nil},
	{ai_walk, 2, nil},
	{ai_walk, 1, nil},
	{ai_walk, 8, nil}
};

ENT.Gladiator_Move_Walk = movedata{
	ENT.Frames.walk1,
   	ENT.Frames.walk16,
   	ENT.Gladiator_Frames_Walk,
    nil,
};

ENT.Gladiator_Frames_Run = mframes{
	{ai_run, 23, nil},
	{ai_run, 14, nil},
	{ai_run, 14, nil},
	{ai_run, 21, nil},
	{ai_run, 12, nil},
	{ai_run, 13, nil}
};

ENT.Gladiator_Move_Run = movedata{
	ENT.Frames.run1,
   	ENT.Frames.run6,
   	ENT.Gladiator_Frames_Run,
    nil,
};

ENT.Gladiator_Frames_Attack_Melee = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.CleaverSwing},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.CleaverHit},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.CleaverSwing},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.CleaverHit},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Gladiator_Move_Attack_Melee = movedata{
	ENT.Frames.melee1,
   	ENT.Frames.melee17,
   	ENT.Gladiator_Frames_Attack_Melee,
    ENT.Run,
};

ENT.Gladiator_Frames_Attack_Gun = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.FireWeapon},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Gladiator_Move_Attack_Gun = movedata{
	ENT.Frames.attack1,
   	ENT.Frames.attack9,
   	ENT.Gladiator_Frames_Attack_Gun,
    ENT.Run,
};

ENT.Gladiator_Frames_Pain = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Gladiator_Move_Pain = movedata{
	ENT.Frames.pain1,
   	ENT.Frames.pain6,
   	ENT.Gladiator_Frames_Pain,
    ENT.Run,
};

ENT.Gladiator_Frames_Pain_Air = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Gladiator_Move_Pain_Air = movedata{
	ENT.Frames.painup1,
   	ENT.Frames.painup7,
   	ENT.Gladiator_Frames_Pain_Air,
    ENT.Run,
};

ENT.Gladiator_Frames_Death = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Gladiator_Move_Death = movedata{
	ENT.Frames.death1,
   	ENT.Frames.death22,
   	ENT.Gladiator_Frames_Death,
    ENT.GladiatorDead,
};