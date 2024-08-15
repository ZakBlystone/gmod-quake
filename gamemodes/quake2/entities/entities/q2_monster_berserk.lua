module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Berserker"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/berserk/tris.md2"
ENT.StartHealth = 240
ENT.GibHealth = -60
ENT.SpawnHeightOffset = 24

ENT.Sound_Idle = Sound("quake2/berserk/beridle1.wav")
ENT.Sound_Death = Sound("quake2/berserk/berdeth2.wav")
ENT.Sound_Pain = Sound("quake2/berserk/berpain2.wav")
ENT.Sound_Attack = Sound("quake2/berserk/attack.wav")
ENT.Sound_Search = Sound("quake2/berserk/bersrch1.wav")
ENT.Sound_Sight = Sound("quake2/berserk/sight.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-16,-16,-24), Vector(16,16,32), MOVETYPE_STEP )
        self.die = self.BerserkDie
        self.pain = self.BerserkPain
        self.mass = 250

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.melee = self.Melee
        self.info.sight = self.Sight
        self.info.search = self.Search

        self.info.currentmove = self.Berserk_Move_Stand
        walkmonster_start(self)

    end

end

function ENT:Stand()

    self.info.currentmove = self.Berserk_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Berserk_Move_Walk

end

function ENT:Run()

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Berserk_Move_Stand

    else

        self.info.currentmove = self.Berserk_Move_Run1

    end

end

function ENT:Melee()

    if math.random(0,1) == 0 then
        self.info.currentmove = self.Berserk_Move_Attack_Spike
    else
        self.info.currentmove = self.Berserk_Move_Attack_Club
    end

    --self.info.currentmove = self.Berserk_Move_Attack_Strike

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight, CHAN_VOICE )

end

function ENT:Search()

    self:DoSound( self.Sound_Search, CHAN_VOICE )

end

function ENT:BerserkDie(other, dmg)

    --TODO: Gibs

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self:DoSound( self.Sound_Death )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    if dmg:GetDamage() >= 50 then
        self.info.currentmove = self.Berserk_Move_Death1
    else
        self.info.currentmove = self.Berserk_Move_Death2
    end

end

function ENT:BerserkPain(other, dmg)

	if level.time < self.pain_debounce_time then return end

	self.pain_debounce_time = level.time + 3

    self:DoSound( self.Sound_Pain, CHAN_VOICE )

    if self:Skill() == SKILL_HARDPLUS then return end

	if dmg:GetDamage() < 20 or math.random() < 0.5 then
		self.info.currentmove = self.Berserk_Move_Pain1
	else
        self.info.currentmove = self.Berserk_Move_Pain2
	end

end

function ENT:BerserkDead()

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
    self.nextthink = 0

end

function ENT:Fidget()

    if self.enemy then return end
    if HasFlagAI( self, AI_STAND_GROUND ) then return end

    if math.random() > 0.15 then return end

    self.info.currentmove = self.Berserk_Move_Stand_Fidget
    self:DoSound( self.Sound_Idle, CHAN_WEAPON )

end

function ENT:Swing()

    self:DoSound( self.Sound_Attack, CHAN_WEAPON )

end

function ENT:AttackSpike()

    local aim = Vector(MELEE_DISTANCE, 0, -24)

    monster_fire_hit(self, aim, 15 + math.random(0,5), 400)

end

function ENT:AttackClub()

    local mins, maxs = self:GetCollisionBounds()
    local aim = Vector(MELEE_DISTANCE, mins.x, -4)

    monster_fire_hit(self, aim, 5 + math.random(0,5), 400)

end

function ENT:AttackStrike()

end

ENT.Frames = {
    stand1 = 0,
    stand2 = 1,
    stand3 = 2,
    stand4 = 3,
    stand5 = 4,
    standb1 = 5,
    standb2 = 6,
    standb3 = 7,
    standb4 = 8,
    standb5 = 9,
    standb6 = 10,
    standb7 = 11,
    standb8 = 12,
    standb9 = 13,
    standb10 = 14,
    standb11 = 15,
    standb12 = 16,
    standb13 = 17,
    standb14 = 18,
    standb15 = 19,
    standb16 = 20,
    standb17 = 21,
    standb18 = 22,
    standb19 = 23,
    standb20 = 24,
    walkc1 = 25,
    walkc2 = 26,
    walkc3 = 27,
    walkc4 = 28,
    walkc5 = 29,
    walkc6 = 30,
    walkc7 = 31,
    walkc8 = 32,
    walkc9 = 33,
    walkc10 = 34,
    walkc11 = 35,
    run1 = 36,
    run2 = 37,
    run3 = 38,
    run4 = 39,
    run5 = 40,
    run6 = 41,
    att_a1 = 42,
    att_a2 = 43,
    att_a3 = 44,
    att_a4 = 45,
    att_a5 = 46,
    att_a6 = 47,
    att_a7 = 48,
    att_a8 = 49,
    att_a9 = 50,
    att_a10 = 51,
    att_a11 = 52,
    att_a12 = 53,
    att_a13 = 54,
    att_b1 = 55,
    att_b2 = 56,
    att_b3 = 57,
    att_b4 = 58,
    att_b5 = 59,
    att_b6 = 60,
    att_b7 = 61,
    att_b8 = 62,
    att_b9 = 63,
    att_b10 = 64,
    att_b11 = 65,
    att_b12 = 66,
    att_b13 = 67,
    att_b14 = 68,
    att_b15 = 69,
    att_b16 = 70,
    att_b17 = 71,
    att_b18 = 72,
    att_b19 = 73,
    att_b20 = 74,
    att_b21 = 75,
    att_c1 = 76,
    att_c2 = 77,
    att_c3 = 78,
    att_c4 = 79,
    att_c5 = 80,
    att_c6 = 81,
    att_c7 = 82,
    att_c8 = 83,
    att_c9 = 84,
    att_c10 = 85,
    att_c11 = 86,
    att_c12 = 87,
    att_c13 = 88,
    att_c14 = 89,
    att_c15 = 90,
    att_c16 = 91,
    att_c17 = 92,
    att_c18 = 93,
    att_c19 = 94,
    att_c20 = 95,
    att_c21 = 96,
    att_c22 = 97,
    att_c23 = 98,
    att_c24 = 99,
    att_c25 = 100,
    att_c26 = 101,
    att_c27 = 102,
    att_c28 = 103,
    att_c29 = 104,
    att_c30 = 105,
    att_c31 = 106,
    att_c32 = 107,
    att_c33 = 108,
    att_c34 = 109,
    r_att1 = 110,
    r_att2 = 111,
    r_att3 = 112,
    r_att4 = 113,
    r_att5 = 114,
    r_att6 = 115,
    r_att7 = 116,
    r_att8 = 117,
    r_att9 = 118,
    r_att10 = 119,
    r_att11 = 120,
    r_att12 = 121,
    r_att13 = 122,
    r_att14 = 123,
    r_att15 = 124,
    r_att16 = 125,
    r_att17 = 126,
    r_att18 = 127,
    r_attb1 = 128,
    r_attb2 = 129,
    r_attb3 = 130,
    r_attb4 = 131,
    r_attb5 = 132,
    r_attb6 = 133,
    r_attb7 = 134,
    r_attb8 = 135,
    r_attb9 = 136,
    r_attb10 = 137,
    r_attb11 = 138,
    r_attb12 = 139,
    r_attb13 = 140,
    r_attb14 = 141,
    r_attb15 = 142,
    r_attb16 = 143,
    r_attb17 = 144,
    r_attb18 = 145,
    slam1 = 146,
    slam2 = 147,
    slam3 = 148,
    slam4 = 149,
    slam5 = 150,
    slam6 = 151,
    slam7 = 152,
    slam8 = 153,
    slam9 = 154,
    slam10 = 155,
    slam11 = 156,
    slam12 = 157,
    slam13 = 158,
    slam14 = 159,
    slam15 = 160,
    slam16 = 161,
    slam17 = 162,
    slam18 = 163,
    slam19 = 164,
    slam20 = 165,
    slam21 = 166,
    slam22 = 167,
    slam23 = 168,
    duck1 = 169,
    duck2 = 170,
    duck3 = 171,
    duck4 = 172,
    duck5 = 173,
    duck6 = 174,
    duck7 = 175,
    duck8 = 176,
    duck9 = 177,
    duck10 = 178,
    fall1 = 179,
    fall2 = 180,
    fall3 = 181,
    fall4 = 182,
    fall5 = 183,
    fall6 = 184,
    fall7 = 185,
    fall8 = 186,
    fall9 = 187,
    fall10 = 188,
    fall11 = 189,
    fall12 = 190,
    fall13 = 191,
    fall14 = 192,
    fall15 = 193,
    fall16 = 194,
    fall17 = 195,
    fall18 = 196,
    fall19 = 197,
    fall20 = 198,
    painc1 = 199,
    painc2 = 200,
    painc3 = 201,
    painc4 = 202,
    painb1 = 203,
    painb2 = 204,
    painb3 = 205,
    painb4 = 206,
    painb5 = 207,
    painb6 = 208,
    painb7 = 209,
    painb8 = 210,
    painb9 = 211,
    painb10 = 212,
    painb11 = 213,
    painb12 = 214,
    painb13 = 215,
    painb14 = 216,
    painb15 = 217,
    painb16 = 218,
    painb17 = 219,
    painb18 = 220,
    painb19 = 221,
    painb20 = 222,
    death1 = 223,
    death2 = 224,
    death3 = 225,
    death4 = 226,
    death5 = 227,
    death6 = 228,
    death7 = 229,
    death8 = 230,
    death9 = 231,
    death10 = 232,
    death11 = 233,
    death12 = 234,
    death13 = 235,
    deathc1 = 236,
    deathc2 = 237,
    deathc3 = 238,
    deathc4 = 239,
    deathc5 = 240,
    deathc6 = 241,
    deathc7 = 242,
    deathc8 = 243,
}

ENT.Berserk_Frames_Stand = mframes{
	{ai_stand, 0, ENT.Fidget},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}
};

ENT.Berserk_Move_Stand = movedata{
	ENT.Frames.stand1,
   	ENT.Frames.stand5,
   	ENT.Berserk_Frames_Stand,
    nil,
};

ENT.Berserk_Frames_Stand_Fidget = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}
};

ENT.Berserk_Move_Stand_Fidget = movedata{
	ENT.Frames.standb1,
   	ENT.Frames.standb20,
   	ENT.Berserk_Frames_Stand_Fidget,
    ENT.Stand,
};

ENT.Berserk_Frames_Walk = mframes{
	{ai_walk, 9.1, nil},
	{ai_walk, 6.3, nil},
	{ai_walk, 4.9, nil},
	{ai_walk, 6.7, nil},
	{ai_walk, 6.0, nil},
	{ai_walk, 8.2, nil},
	{ai_walk, 7.2, nil},
	{ai_walk, 6.1, nil},
	{ai_walk, 4.9, nil},
	{ai_walk, 4.7, nil},
	{ai_walk, 4.7, nil},
	{ai_walk, 4.8, nil}
};

ENT.Berserk_Move_Walk = movedata{
	ENT.Frames.walkc1,
   	ENT.Frames.walkc11,
   	ENT.Berserk_Frames_Walk,
    nil,
};

ENT.Berserk_Frames_Run1 = mframes{
	{ai_run, 21, nil},
	{ai_run, 11, nil},
	{ai_run, 21, nil},
	{ai_run, 25, nil},
	{ai_run, 18, nil},
	{ai_run, 19, nil}
};

ENT.Berserk_Move_Run1 = movedata{
	ENT.Frames.run1,
   	ENT.Frames.run6,
   	ENT.Berserk_Frames_Run1,
    nil,
};

ENT.Berserk_Frames_Attack_Spike = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Swing},
	{ai_charge, 0, ENT.AttackSpike},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Berserk_Move_Attack_Spike = movedata{
	ENT.Frames.att_c1,
   	ENT.Frames.att_c8,
   	ENT.Berserk_Frames_Attack_Spike,
    ENT.Run,
};

ENT.Berserk_Frames_Attack_Club = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Swing},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.AttackClub},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Berserk_Move_Attack_Club = movedata{
	ENT.Frames.att_c9,
   	ENT.Frames.att_c20,
   	ENT.Berserk_Frames_Attack_Club,
    ENT.Run,
};

ENT.Berserk_Frames_Attack_Strike = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.Swing},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.AttackStrike},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 9.7, nil},
	{ai_move, 13.6, nil}
};

ENT.Berserk_Move_Attack_Strike = movedata{
	ENT.Frames.att_c21,
   	ENT.Frames.att_c34,
   	ENT.Berserk_Frames_Attack_Strike,
    ENT.Run,
};

ENT.Berserk_Frames_Pain1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Berserk_Move_Pain1 = movedata{
	ENT.Frames.painc1,
   	ENT.Frames.painc4,
   	ENT.Berserk_Frames_Pain1,
    ENT.Run,
};

ENT.Berserk_Frames_Pain2 = mframes{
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

ENT.Berserk_Move_Pain2 = movedata{
	ENT.Frames.painb1,
   	ENT.Frames.painb20,
   	ENT.Berserk_Frames_Pain2,
    ENT.Run,
};

ENT.Berserk_Frames_Death1 = mframes{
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

ENT.Berserk_Move_Death1 = movedata{
	ENT.Frames.death1,
   	ENT.Frames.death13,
   	ENT.Berserk_Frames_Death1,
    ENT.BerserkDead,
};

ENT.Berserk_Frames_Death2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Berserk_Move_Death2 = movedata{
	ENT.Frames.deathc1,
   	ENT.Frames.deathc8,
   	ENT.Berserk_Frames_Death2,
    ENT.BerserkDead,
};