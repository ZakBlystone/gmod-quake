module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Mutant"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/mutant/tris.md2"
ENT.StartHealth = 300
ENT.GibHealth = -120
ENT.SpawnHeightOffset = 24

ENT.Sound_Idle = Sound("quake2/mutant/mutidle1.wav")
ENT.Sound_Death = Sound("quake2/mutant/mutdeth1.wav")
ENT.Sound_Pain1 = Sound("quake2/mutant/mutpain1.wav")
ENT.Sound_Pain2 = Sound("quake2/mutant/mutpain1.wav")
ENT.Sound_Step = {
    Sound("quake2/mutant/step1.wav"),
    Sound("quake2/mutant/step2.wav"),
    Sound("quake2/mutant/step3.wav"),
}
ENT.Sound_Thud = Sound("quake2/mutant/thud1.wav")
ENT.Sound_Swing = Sound("quake2/mutant/mutatck1.wav")
ENT.Sound_Hit1 = Sound("quake2/mutant/mutatck2.wav")
ENT.Sound_Hit2 = Sound("quake2/mutant/mutatck3.wav")
ENT.Sound_Sight = Sound("quake2/mutant/mutsght1.wav")
ENT.Sound_Search = Sound("quake2/mutant/mutsrch1.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox( Vector(-32,-32,-24), Vector(32,32,48), MOVETYPE_STEP )

    if SERVER then
		self.info.stand = self.Stand
		self.info.walk = self.Walk
        self.info.run = self.Run
		self.info.dodge = nil
		self.info.attack = self.MutantJump
        self.info.melee = self.MutantMelee
		self.info.sight = self.Sight
        self.info.search = self.Search
        self.info.idle = self.Idle
        self.info.check_attack = self.MutantCheckAttack
        self.mass = 300

		self.info.stand(self)
		walkmonster_start(self)

        self.pain = self.MutantPain
        self.die = self.MutantDie

	end

end

function ENT:Stand() 

    self.info.currentmove = self.Mutant_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Mutant_Move_Start_Walk

end

function ENT:Run()

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Mutant_Move_Stand

    else

        self.info.currentmove = self.Mutant_Move_Run

    end

end

function ENT:Sight()

    self:DoSound(self.Sound_Sight, CHAN_AUTO)

end

function ENT:Search()

    self:DoSound(self.Sound_Search, CHAN_AUTO)

end

function ENT:Idle()

    self.info.currentmove = self.Mutant_Move_Idle
    self:DoSound(self.Sound_Idle, CHAN_AUTO)

end

function ENT:MutantIdleLoop()

    if math.random() < 0.75 then
        self.info.next_frame = self.Frames.stand155
    end

end

function ENT:MutantWalkLoop()

    self.info.currentmove = self.Mutant_Move_Walk

end

function ENT:MutantStep()

    self:DoSound(self.Sound_Step, CHAN_AUTO)

end

function ENT:MutantJump()

    self.info.currentmove = self.Mutant_Move_Jump

end

function ENT:MutantCheckJump()

    if self.mins.z + self.origin.z > self.enemy.absmin.z + 0.75 * self.enemy.size.z then
        return false
    end

    if self.maxs.z + self.origin.z < self.enemy.absmin.z + 0.25 * self.enemy.size.z then
        return false
    end

    local v = Vector(
        self.origin.x - self.enemy.origin.x,
        self.origin.y - self.enemy.origin.y,
        0
    )

    local distance = v:Length()
    if distance < 100 then return false end
    
    return math.random() >= 0.9

end

function ENT:MutantJumpTakeoff()

    self:DoSound(self.Sound_Sight, CHAN_AUTO)
    local forward = self:GetForward()

    --debugoverlay.Line( self.origin, self.origin + forward * 300, 5, Color(255,0,0))

    self.origin.z = self.origin.z + 1
    self.velocity:Set( forward * 600 )
    self.velocity.z = 250
    self.groundentity = nil
    SetFlagAI(self, AI_DUCKED)
    self.info.attack_finished = level.time + 3
    self.touch = self.MutantJumpTouch
    self.movetype = MOVETYPE_TOSS

end

function ENT:MutantJumpTouch(other, tr)

    if self:Health() <= 0 then return end

    if IsValid(other) and other.takedamage ~= DAMAGE_NO then

        if self.velocity:Length() > 400 then
            local normal = Vector(self.velocity)
            normal:Normalize()
            local point = self.origin + normal * self.maxs.x
            local damage = 40 + math.random(0,10)
            T_Damage(other, self, self, self.velocity, point, normal, damage, damage, 0, MOD_UNKNOWN)
        end

    end

    if not move_check_bottom(self) then
        if self.groundentity ~= nil then
            self.info.nextframe = self.Frames.attack02
        end
    end

end

function ENT:MutantCheckLanding()

    if self.groundentity ~= nil then
        self.movetype = MOVETYPE_STEP
        self:DoSound(self.Sound_Thud, CHAN_AUTO)
        self.info.attack_finished = 0
        ClearFlagAI(self, AI_DUCKED)
        return
    end

    if level.time > self.info.attack_finished then
        self.info.next_frame = self.Frames.attack02
    else
        self.info.next_frame = self.Frames.attack05
    end

end

function ENT:MutantCheckAttack()

    if not IsValid(self.enemy) then return false end
    if self.enemy:Health() <= 0 then return false end

    if ai_range(self, self.enemy) == RANGE_MELEE then
        self.info.attack_state = AS_MELEE
        return true
    end

    if self:MutantCheckJump() then
        self.info.attack_state = AS_MISSILE
        return true
    end

    return false

end

function ENT:MutantMelee()

    self.info.currentmove = self.Mutant_Move_Attack

end

function ENT:MutantHit( right )

    local aim = Vector(MELEE_DISTANCE, self.mins.x, 8)

    if monster_fire_hit(self, aim, (10 + math.random(0,5)), 100) then
        self:DoSound(right and self.Sound_Hit2 or self.Sound_Hit1, CHAN_AUTO)
    else
        self:DoSound(self.Sound_Swing, CHAN_AUTO)
    end

end

function ENT:MutantCheckRefire()

    if not IsValid(self.enemy) then return end
    if self.enemy:Health() <= 0 then return end

    if session_get().skill == SKILL_HARDPLUS 
    and math.random() < 0.5
    and ai_range(self, self.enemy) == RANGE_MELEE then

        self.info.next_frame = self.Frames.attack09

    end

end

function ENT:MutantDie(other, dmg)

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self:DoSound( self.Sound_Death )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    if math.random() < 0.5 then
        self.info.currentmove = self.Mutant_Move_Death1
    else
        self.info.currentmove = self.Mutant_Move_Death2
    end

end

function ENT:MutantPain(other, dmg)

	if level.time < self.pain_debounce_time then
        return
    end

	self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

    local r = math.random(1,3)
    if r == 1 then
        self:DoSound( self.Sound_Pain1, CHAN_VOICE )
        self.info.currentmove = self.Mutant_Move_Pain1
    elseif r == 2 then
        self:DoSound( self.Sound_Pain2, CHAN_VOICE )
        self.info.currentmove = self.Mutant_Move_Pain2
    else
        self:DoSound( self.Sound_Pain1, CHAN_VOICE )
        self.info.currentmove = self.Mutant_Move_Pain3
    end

end

function ENT:MutantDead()

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
    self.nextthink = 0

    -- TODO: M_FlyCheck?

end

ENT.Frames = {
    attack01 = 0,
    attack02 = 1,
    attack03 = 2,
    attack04 = 3,
    attack05 = 4,
    attack06 = 5,
    attack07 = 6,
    attack08 = 7,
    attack09 = 8,
    attack10 = 9,
    attack11 = 10,
    attack12 = 11,
    attack13 = 12,
    attack14 = 13,
    attack15 = 14,
    death101 = 15,
    death102 = 16,
    death103 = 17,
    death104 = 18,
    death105 = 19,
    death106 = 20,
    death107 = 21,
    death108 = 22,
    death109 = 23,
    death201 = 24,
    death202 = 25,
    death203 = 26,
    death204 = 27,
    death205 = 28,
    death206 = 29,
    death207 = 30,
    death208 = 31,
    death209 = 32,
    death210 = 33,
    pain101 = 34,
    pain102 = 35,
    pain103 = 36,
    pain104 = 37,
    pain105 = 38,
    pain201 = 39,
    pain202 = 40,
    pain203 = 41,
    pain204 = 42,
    pain205 = 43,
    pain206 = 44,
    pain301 = 45,
    pain302 = 46,
    pain303 = 47,
    pain304 = 48,
    pain305 = 49,
    pain306 = 50,
    pain307 = 51,
    pain308 = 52,
    pain309 = 53,
    pain310 = 54,
    pain311 = 55,
    run03 = 56,
    run04 = 57,
    run05 = 58,
    run06 = 59,
    run07 = 60,
    run08 = 61,
    stand101 = 62,
    stand102 = 63,
    stand103 = 64,
    stand104 = 65,
    stand105 = 66,
    stand106 = 67,
    stand107 = 68,
    stand108 = 69,
    stand109 = 70,
    stand110 = 71,
    stand111 = 72,
    stand112 = 73,
    stand113 = 74,
    stand114 = 75,
    stand115 = 76,
    stand116 = 77,
    stand117 = 78,
    stand118 = 79,
    stand119 = 80,
    stand120 = 81,
    stand121 = 82,
    stand122 = 83,
    stand123 = 84,
    stand124 = 85,
    stand125 = 86,
    stand126 = 87,
    stand127 = 88,
    stand128 = 89,
    stand129 = 90,
    stand130 = 91,
    stand131 = 92,
    stand132 = 93,
    stand133 = 94,
    stand134 = 95,
    stand135 = 96,
    stand136 = 97,
    stand137 = 98,
    stand138 = 99,
    stand139 = 100,
    stand140 = 101,
    stand141 = 102,
    stand142 = 103,
    stand143 = 104,
    stand144 = 105,
    stand145 = 106,
    stand146 = 107,
    stand147 = 108,
    stand148 = 109,
    stand149 = 110,
    stand150 = 111,
    stand151 = 112,
    stand152 = 113,
    stand153 = 114,
    stand154 = 115,
    stand155 = 116,
    stand156 = 117,
    stand157 = 118,
    stand158 = 119,
    stand159 = 120,
    stand160 = 121,
    stand161 = 122,
    stand162 = 123,
    stand163 = 124,
    stand164 = 125,
    walk01 = 126,
    walk02 = 127,
    walk03 = 128,
    walk04 = 129,
    walk05 = 130,
    walk06 = 131,
    walk07 = 132,
    walk08 = 133,
    walk09 = 134,
    walk10 = 135,
    walk11 = 136,
    walk12 = 137,
    walk13 = 138,
    walk14 = 139,
    walk15 = 140,
    walk16 = 141,
    walk17 = 142,
    walk18 = 143,
    walk19 = 144,
    walk20 = 145,
    walk21 = 146,
    walk22 = 147,
    walk23 = 148,
}

ENT.Mutant_Frames_Stand = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 10 */

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 20 */

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 30 */

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 40 */

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 50 */

	{ai_stand, 0, nil}
};

ENT.Mutant_Move_Stand = movedata{
	ENT.Frames.stand101,
	ENT.Frames.stand151,
    ENT.Mutant_Frames_Stand, 
    nil
};

ENT.Mutant_Frames_Idle = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* scratch loop start */
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.MutantIdleLoop}, /* scratch loop end */
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}
};

ENT.Mutant_Move_Idle = movedata{
	ENT.Frames.stand152,
   	ENT.Frames.stand164,
    ENT.Mutant_Frames_Idle,
    ENT.Stand,
};

ENT.Mutant_Frames_Walk = mframes{
	{ai_walk, 3, nil},
	{ai_walk, 1, nil},
	{ai_walk, 5, nil},
	{ai_walk, 10, nil},
	{ai_walk, 13, nil},
	{ai_walk, 10, nil},
	{ai_walk, 0, nil},
	{ai_walk, 5, nil},
	{ai_walk, 6, nil},
	{ai_walk, 16, nil},
	{ai_walk, 15, nil},
	{ai_walk, 6, nil}
};

ENT.Mutant_Move_Walk = movedata{
	ENT.Frames.walk05,
	ENT.Frames.walk16,
    ENT.Mutant_Frames_Walk,
   	nil
};

ENT.Mutant_Frames_Start_Walk = mframes{
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, -2, nil},
	{ai_walk, 1, nil}
};

ENT.Mutant_Move_Start_Walk = movedata{
	ENT.Frames.walk01,
	ENT.Frames.walk04,
    ENT.Mutant_Frames_Start_Walk,
    ENT.MutantWalkLoop
};

ENT.Mutant_Frames_Run = mframes{
	{ai_run, 40, nil},
	{ai_run, 40, ENT.MutantStep},
	{ai_run, 24, nil},
	{ai_run, 5, ENT.MutantStep},
	{ai_run, 17, nil},
	{ai_run, 10, nil}
};

ENT.Mutant_Move_Run = movedata{
	ENT.Frames.run03,
   	ENT.Frames.run08,
    ENT.Mutant_Frames_Run,
   	nil
};

ENT.Mutant_Frames_Attack = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.MutantHit, false},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.MutantHit, true},
	{ai_charge, 0, ENT.MutantCheckRefire}
};

ENT.Mutant_Move_Attack = movedata{
	ENT.Frames.attack09,
   	ENT.Frames.attack15,
    ENT.Mutant_Frames_Attack,
    ENT.Run
};

ENT.Mutant_Frames_Jump = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 17, nil},
	{ai_charge, 15, ENT.MutantJumpTakeoff},
	{ai_charge, 15, nil},
	{ai_charge, 15, ENT.MutantCheckLanding},
	{ai_charge, 0, nil},
	{ai_charge, 3, nil},
	{ai_charge, 0, nil}
};

ENT.Mutant_Move_Jump = movedata{
	ENT.Frames.attack01,
	ENT.Frames.attack08,
    ENT.Mutant_Frames_Jump,
    ENT.Run
};

ENT.Mutant_Frames_Pain1 = mframes{
	{ai_move, 4, nil},
	{ai_move, -3, nil},
	{ai_move, -8, nil},
	{ai_move, 2, nil},
	{ai_move, 5, nil}
};

ENT.Mutant_Move_Pain1 = movedata{
	ENT.Frames.pain101,
	ENT.Frames.pain105,
    ENT.Mutant_Frames_Pain1,
    ENT.Run
};

ENT.Mutant_Frames_Pain2 = mframes{
	{ai_move, -24, nil},
	{ai_move, 11, nil},
	{ai_move, 5, nil},
	{ai_move, -2, nil},
	{ai_move, 6, nil},
	{ai_move, 4, nil}
};

ENT.Mutant_Move_Pain2 = movedata{
	ENT.Frames.pain201,
   	ENT.Frames.pain206,
    ENT.Mutant_Frames_Pain2,
    ENT.Run
};

ENT.Mutant_Frames_Pain3 = mframes{
	{ai_move, -22, nil},
	{ai_move, 3, nil},
	{ai_move, 3, nil},
	{ai_move, 2, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, 6, nil},
	{ai_move, 3, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, 1, nil}
};

ENT.Mutant_Move_Pain3 = movedata{
	ENT.Frames.pain301,
	ENT.Frames.pain311,
    ENT.Mutant_Frames_Pain3,
    ENT.Run
};

ENT.Mutant_Frames_Death1 = mframes{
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

ENT.Mutant_Move_Death1 = movedata{
	ENT.Frames.death101,
   	ENT.Frames.death109,
    ENT.Mutant_Frames_Death1,
    ENT.MutantDead
};

ENT.Mutant_Frames_Death2 = mframes{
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

ENT.Mutant_Move_Death2 = movedata{
    ENT.Frames.death201,
    ENT.Frames.death210,
    ENT.Mutant_Frames_Death2,
    ENT.MutantDead
};

