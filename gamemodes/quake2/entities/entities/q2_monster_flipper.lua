module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

local FLIPPER_RUN_SPEED = 24

ENT.Base = "q2_base_monster"
ENT.PrintName = "Flipper"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/flipper/tris.md2"
ENT.StartHealth = 50
ENT.GibHealth = -30
ENT.CanSwim = true

ENT.Sound_Idle = Sound("quake2/flipper/flpidle1.wav")
ENT.Sound_Death = Sound("quake2/flipper/flpdeth1.wav")
ENT.Sound_Pain = {
    Sound("quake2/flipper/flppain1.wav"),
    Sound("quake2/flipper/flppain2.wav"),
}
ENT.Sound_Chomp = Sound("quake2/flipper/flpatck1.wav")
ENT.Sound_Attack = Sound("quake2/flipper/flpatck2.wav")
ENT.Sound_Sight = Sound("quake2/flipper/flpsght1.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-16,-16,0), Vector(16,16,32), MOVETYPE_STEP )

        self.mass = 100
        self.die = self.FlipperDie
        self.pain = self.FlipperPain

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.StartRun
        self.info.melee = self.Melee
        self.info.sight = self.Sight

        self.info.currentmove = self.Flipper_Move_Stand
        swimmonster_start(self)

    end

end

function ENT:Stand()

    self.info.currentmove = self.Flipper_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Flipper_Move_Walk

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight, CHAN_VOICE )

end

function ENT:StartRun()

    self.info.currentmove = self.Flipper_Move_Start_Run

end

function ENT:RunLoop()

    self.info.currentmove = self.Flipper_Move_Run_Loop

end

function ENT:FlipperRun()

    self.info.currentmove = self.Flipper_Move_Run_Start

end

function ENT:PreAttack()

    self:DoSound( self.Sound_Chomp, CHAN_VOICE )

end

function ENT:Bite()

    local aim = Vector(MELEE_DISTANCE, 0, 0)
    monster_fire_hit(self, aim, 10, 0) -- more damage here

end

function ENT:Melee()

    self.info.currentmove = self.Flipper_Move_Attack

end

function ENT:FlipperPain(other, dmg)

    if level.time < self.pain_debounce_time then return end

	self.pain_debounce_time = level.time + 3

    self:DoSound( self.Sound_Pain, CHAN_VOICE )

    if self:Skill() == SKILL_HARDPLUS then return end

	if math.random() < 0.5 then
		self.info.currentmove = self.Flipper_Move_Pain1
	else
        self.info.currentmove = self.Flipper_Move_Pain2
	end

end

function ENT:FlipperDie(other, dmg)

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self:DoSound( self.Sound_Death )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    self.info.currentmove = self.Flipper_Move_Death

end

function ENT:FlipperDead()

    self:InitBox( Vector(-16,-16,0), Vector(16,16,8), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
    self.nextthink = 0

end

ENT.Frames = {
    flpbit01 = 0,
    flpbit02 = 1,
    flpbit03 = 2,
    flpbit04 = 3,
    flpbit05 = 4,
    flpbit06 = 5,
    flpbit07 = 6,
    flpbit08 = 7,
    flpbit09 = 8,
    flpbit10 = 9,
    flpbit11 = 10,
    flpbit12 = 11,
    flpbit13 = 12,
    flpbit14 = 13,
    flpbit15 = 14,
    flpbit16 = 15,
    flpbit17 = 16,
    flpbit18 = 17,
    flpbit19 = 18,
    flpbit20 = 19,
    flptal01 = 20,
    flptal02 = 21,
    flptal03 = 22,
    flptal04 = 23,
    flptal05 = 24,
    flptal06 = 25,
    flptal07 = 26,
    flptal08 = 27,
    flptal09 = 28,
    flptal10 = 29,
    flptal11 = 30,
    flptal12 = 31,
    flptal13 = 32,
    flptal14 = 33,
    flptal15 = 34,
    flptal16 = 35,
    flptal17 = 36,
    flptal18 = 37,
    flptal19 = 38,
    flptal20 = 39,
    flptal21 = 40,
    flphor01 = 41,
    flphor02 = 42,
    flphor03 = 43,
    flphor04 = 44,
    flphor05 = 45,
    flphor06 = 46,
    flphor07 = 47,
    flphor08 = 48,
    flphor09 = 49,
    flphor10 = 50,
    flphor11 = 51,
    flphor12 = 52,
    flphor13 = 53,
    flphor14 = 54,
    flphor15 = 55,
    flphor16 = 56,
    flphor17 = 57,
    flphor18 = 58,
    flphor19 = 59,
    flphor20 = 60,
    flphor21 = 61,
    flphor22 = 62,
    flphor23 = 63,
    flphor24 = 64,
    flpver01 = 65,
    flpver02 = 66,
    flpver03 = 67,
    flpver04 = 68,
    flpver05 = 69,
    flpver06 = 70,
    flpver07 = 71,
    flpver08 = 72,
    flpver09 = 73,
    flpver10 = 74,
    flpver11 = 75,
    flpver12 = 76,
    flpver13 = 77,
    flpver14 = 78,
    flpver15 = 79,
    flpver16 = 80,
    flpver17 = 81,
    flpver18 = 82,
    flpver19 = 83,
    flpver20 = 84,
    flpver21 = 85,
    flpver22 = 86,
    flpver23 = 87,
    flpver24 = 88,
    flpver25 = 89,
    flpver26 = 90,
    flpver27 = 91,
    flpver28 = 92,
    flpver29 = 93,
    flppn101 = 94,
    flppn102 = 95,
    flppn103 = 96,
    flppn104 = 97,
    flppn105 = 98,
    flppn201 = 99,
    flppn202 = 100,
    flppn203 = 101,
    flppn204 = 102,
    flppn205 = 103,
    flpdth01 = 104,
    flpdth02 = 105,
    flpdth03 = 106,
    flpdth04 = 107,
    flpdth05 = 108,
    flpdth06 = 109,
    flpdth07 = 110,
    flpdth08 = 111,
    flpdth09 = 112,
    flpdth10 = 113,
    flpdth11 = 114,
    flpdth12 = 115,
    flpdth13 = 116,
    flpdth14 = 117,
    flpdth15 = 118,
    flpdth16 = 119,
    flpdth17 = 120,
    flpdth18 = 121,
    flpdth19 = 122,
    flpdth20 = 123,
    flpdth21 = 124,
    flpdth22 = 125,
    flpdth23 = 126,
    flpdth24 = 127,
    flpdth25 = 128,
    flpdth26 = 129,
    flpdth27 = 130,
    flpdth28 = 131,
    flpdth29 = 132,
    flpdth30 = 133,
    flpdth31 = 134,
    flpdth32 = 135,
    flpdth33 = 136,
    flpdth34 = 137,
    flpdth35 = 138,
    flpdth36 = 139,
    flpdth37 = 140,
    flpdth38 = 141,
    flpdth39 = 142,
    flpdth40 = 143,
    flpdth41 = 144,
    flpdth42 = 145,
    flpdth43 = 146,
    flpdth44 = 147,
    flpdth45 = 148,
    flpdth46 = 149,
    flpdth47 = 150,
    flpdth48 = 151,
    flpdth49 = 152,
    flpdth50 = 153,
    flpdth51 = 154,
    flpdth52 = 155,
    flpdth53 = 156,
    flpdth54 = 157,
    flpdth55 = 158,
    flpdth56 = 159,
}

ENT.Flipper_Frames_Stand = mframes{
    {ai_stand, 0, nil},
}

ENT.Flipper_Move_Stand = movedata{
	ENT.Frames.flphor01,
   	ENT.Frames.flphor01,
   	ENT.Flipper_Frames_Stand,
    nil,
};

ENT.Flipper_Frames_Run = mframes{
	{ai_run, FLIPPER_RUN_SPEED, nil},  /* 6 */
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},  /* 10 */

	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},  /* 20 */

	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil},
	{ai_run, FLIPPER_RUN_SPEED, nil} /* 29 */
};

ENT.Flipper_Move_Run_Loop = movedata{
	ENT.Frames.flpver06,
   	ENT.Frames.flpver29,
   	ENT.Flipper_Frames_Run,
    nil,
};

ENT.Flipper_Frames_Run_Start = mframes{
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil}
};

ENT.Flipper_Move_Run_Start = movedata{
	ENT.Frames.flpver01,
   	ENT.Frames.flpver06,
   	ENT.Flipper_Frames_Run_Start,
    ENT.RunLoop,
};

ENT.Flipper_Frames_Walk = mframes{
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil}
};

ENT.Flipper_Move_Walk = movedata{
	ENT.Frames.flphor01,
   	ENT.Frames.flphor24,
   	ENT.Flipper_Frames_Walk,
    nil,
};

ENT.Flipper_Frames_Start_Run = mframes{
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, ENT.FlipperRun}
};

ENT.Flipper_Move_Start_Run = movedata{
	ENT.Frames.flphor01,
   	ENT.Frames.flphor05,
   	ENT.Flipper_Frames_Start_Run,
    nil,
};

ENT.Flipper_Frames_Pain2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Flipper_Move_Pain2 = movedata{
	ENT.Frames.flppn101,
   	ENT.Frames.flppn105,
   	ENT.Flipper_Frames_Pain2,
    ENT.FlipperRun,
};

ENT.Flipper_Frames_Pain1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Flipper_Move_Pain1 = movedata{
	ENT.Frames.flppn201,
   	ENT.Frames.flppn205,
   	ENT.Flipper_Frames_Pain1,
    ENT.FlipperRun,
};

-- Added movement to bite frames, more lethal
ENT.Flipper_Frames_Attack = mframes{
	{ai_charge, 8, ENT.PreAttack},
	{ai_charge, 8, nil},
	{ai_charge, 8, nil},
	{ai_charge, 8, nil},
	{ai_charge, 8, nil},
	{ai_charge, 8, nil},
	{ai_charge, 8, nil},
	{ai_charge, 10, nil},
	{ai_charge, 10, nil},
	{ai_charge, 10, nil},
	{ai_charge, 32, nil},
	{ai_charge, 32, nil},
	{ai_charge, 32, nil},
	{ai_charge, 32, ENT.Bite},
	{ai_charge, 32, nil},
	{ai_charge, 32, nil},
	{ai_charge, 32, nil},
	{ai_charge, 32, nil},
	{ai_charge, 32, ENT.Bite},
	{ai_charge, 32, nil}
};

ENT.Flipper_Move_Attack = movedata{
	ENT.Frames.flpbit01,
   	ENT.Frames.flpbit20,
   	ENT.Flipper_Frames_Attack,
    ENT.FlipperRun,
};

ENT.Flipper_Frames_Death = mframes{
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

ENT.Flipper_Move_Death = movedata{
	ENT.Frames.flpdth01,
   	ENT.Frames.flpdth56,
   	ENT.Flipper_Frames_Death,
    ENT.FlipperDead,
};