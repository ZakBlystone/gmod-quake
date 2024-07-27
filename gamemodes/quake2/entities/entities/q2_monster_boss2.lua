module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Hornet"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/boss2/tris.md2"
ENT.StartHealth = 2000
ENT.GibHealth = -200
ENT.SpawnHeightOffset = 200

ENT.Sound_Death = Sound("quake2/bosshovr/bhvdeth1.wav")
ENT.Sound_Pain1 = Sound("quake2/bosshovr/bhvpain1.wav")
ENT.Sound_Pain2 = Sound("quake2/bosshovr/bhvpain2.wav")
ENT.Sound_Pain3 = Sound("quake2/bosshovr/bhvpain3.wav")
ENT.Sound_Search = Sound("quake2/bosshovr/bhvunqv1.wav")
ENT.Sound_Engine = Sound("quake2/bosshovr/bhvengn1.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-56, -56, 0), Vector(56, 56, 80), MOVETYPE_STEP )
        self.die = self.Boss2Die
        self.pain = self.Boss2Pain
        self.mass = 1000

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.attack = self.Attack
        self.info.search = self.Search
        self.info.check_attack = self.CheckAttack

        self.info.currentmove = self.Boss2_Move_Stand
        self:Start_Fly()

    end

end

function ENT:Stand()

    self.info.currentmove = self.Boss2_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Boss2_Move_Walk

end

function ENT:Run()

    if self:HasFlagAI(AI_STAND_GROUND) then
        self.info.currentmove = self.Boss2_Move_Stand
    else
        self.info.currentmove = self.Boss2_Move_Run
    end

end

function ENT:CheckAttack()

    if not IsValid(self.enemy) then return false end

    --print("BOSS 2 CHECK ATTACK")

    if self.enemy:Health() > 0 then

        local spot1 = self:GetPos() + Vector(0,0,self.viewheight)
        local spot2 = self.enemy:GetPos() + Vector(0,0,self.enemy.viewheight)

        local tr = gi.trace( spot1, nil, nil, spot2, self, bit.bor(
            CONTENTS_SOLID, 
            CONTENTS_MONSTER,
            CONTENTS_SLIME, 
            CONTENTS_LAVA))

        if tr.ent ~= self.enemy then return false end

    end

    local range = ai_range(self, self.enemy)
    local temp = self.enemy:GetPos() - self:GetPos()
    local enemy_yaw = util.v_to_yaw(temp)

    self.ideal_yaw = enemy_yaw

    if range == RANGE_MELEE then
        if self.info.melee then
            self.info.attack_state = AS_MELEE
        else
            self.info.attack_state = AS_MISSILE
        end

        return true
    end

    local chance = 0

    if not self.info.attack then return false end
    if level.time < self.info.attack_finished then return false end
    if range == RANGE_FAR then return false end
    if self:HasFlagAI(AI_STAND_GROUND) then
        chance = 0.4
    elseif range == RANGE_NEAR then
        chance = 0.8
    elseif range == RANGE_MID then
        chance = 0.8
    else
        return false
    end

    if math.random() < chance then
        self.info.attack_state = AS_MISSILE
        self.info.attack_finished = level.time + 2 * math.random()
        return true
    end

    if HasFlag(self, FL_FLY) then
        if math.random() < 0.3 then
            self.info.attack_state = AS_SLIDING
        else
            self.info.attack_state = AS_STRAIGHT
        end
    end

    return false

end

function ENT:Attack()

    if not IsValid(self.enemy) then return end
    local range = (self.enemy:GetPos() - self:GetPos()):Length()

    if range <= 125 then
        self.info.currentmove = self.Boss2_Move_Attack_Pre_Mg
    else
        if math.random() <= 0.6 then
            self.info.currentmove = self.Boss2_Move_Attack_Pre_Mg
        else
            self.info.currentmove = self.Boss2_Move_Attack_Rocket
        end
    end

end

function ENT:Search()

    if math.random() < 0.5 then

        self:DoSound(ENT.Sound_Search, CHAN_VOICE)

    end

end

function ENT:MachineGun()

    if not IsValid(self.enemy) then return end

    local start, forward = self:MuzzlePos(MZ2_BOSS2_MACHINEGUN_L1)
    local target = self.enemy.origin - self.enemy.velocity * 0.2
    target.z = target.z + self.enemy.viewheight
    forward:Set(target - start)
    forward:Normalize()

    self:FireBullet(start, forward, 6, 4, 
        DEFAULT_BULLET_HSPREAD, 
        DEFAULT_BULLET_VSPREAD,
        MZ2_BOSS2_MACHINEGUN_L1)

    local start, forward = self:MuzzlePos(MZ2_BOSS2_MACHINEGUN_R1)
    local target = self.enemy.origin - self.enemy.velocity * 0.2
    target.z = target.z + self.enemy.viewheight
    forward:Set(target - start)
    forward:Normalize()

    self:FireBullet(start, forward, 6, 4, 
        DEFAULT_BULLET_HSPREAD, 
        DEFAULT_BULLET_VSPREAD,
        MZ2_BOSS2_MACHINEGUN_R1)

end

function ENT:MachineGun_Attack()

    self.info.currentmove = self.Boss2_Move_Attack_Mg

end

function ENT:MachineGun_Reattack()

    if ai_infront(self, self.enemy) then
        if math.random() <= 0.7 then
            self.info.currentmove = self.Boss2_Move_Attack_Mg
        else
            self.info.currentmove = self.Boss2_Move_Attack_Post_Mg
        end
    else
        self.info.currentmove = self.Boss2_Move_Attack_Post_Mg
    end

end

function ENT:RocketSingle(flashtype)

    local start, forward = self:MuzzlePos(flashtype)
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight
    local dir = (endpos - start)
    dir:Normalize()
    self:FireRocket(start, dir, 50, 500, flashtype)

end

function ENT:Rocket()

    self:RocketSingle(MZ2_BOSS2_ROCKET_1)
    self:RocketSingle(MZ2_BOSS2_ROCKET_2)
    self:RocketSingle(MZ2_BOSS2_ROCKET_3)
    self:RocketSingle(MZ2_BOSS2_ROCKET_4)

end

function ENT:Explode()

end

function ENT:Boss2Die(other, dmg)

    self:DoSound(self.Sound_Death, CHAN_VOICE)

    self.deadflag = DEAD_DEAD
	self.takedamage = DAMAGE_NO
    self.count = 0
    self.info.currentmove = self.Boss2_Move_Death

end

function ENT:Boss2Pain(other, dmg)

    if level.time < self.pain_debounce_time then
        return
    end

    self.pain_debounce_time = level.time + 3

    local damage = dmg:GetDamage()
    if damage < 10 then
        self:DoSound(self.Sound_Pain3, CHAN_VOICE)
        self.info.currentmove = self.Boss2_Move_Pain_Light
    elseif damage < 30 then
        self:DoSound(self.Sound_Pain1, CHAN_VOICE)
        self.info.currentmove = self.Boss2_Move_Pain_Light
    else
        self:DoSound(self.Sound_Pain2, CHAN_VOICE)
        self.info.currentmove = self.Boss2_Move_Pain_Heavy
    end

end

function ENT:Dead()

    self:InitBox( Vector(-56,-56,0), Vector(56,56,80), MOVETYPE_TOSS )
    self:SetFlagSV(SVF_DEADMONSTER)
    self.nextthink = 0

end

function ENT:BossExplode()

    BaseClass.BossExplode(self)

end

ENT.Frames = {
    stand30 = 0,
    stand31 = 1,
    stand32 = 2,
    stand33 = 3,
    stand34 = 4,
    stand35 = 5,
    stand36 = 6,
    stand37 = 7,
    stand38 = 8,
    stand39 = 9,
    stand40 = 10,
    stand41 = 11,
    stand42 = 12,
    stand43 = 13,
    stand44 = 14,
    stand45 = 15,
    stand46 = 16,
    stand47 = 17,
    stand48 = 18,
    stand49 = 19,
    stand50 = 20,
    stand1 = 21,
    stand2 = 22,
    stand3 = 23,
    stand4 = 24,
    stand5 = 25,
    stand6 = 26,
    stand7 = 27,
    stand8 = 28,
    stand9 = 29,
    stand10 = 30,
    stand11 = 31,
    stand12 = 32,
    stand13 = 33,
    stand14 = 34,
    stand15 = 35,
    stand16 = 36,
    stand17 = 37,
    stand18 = 38,
    stand19 = 39,
    stand20 = 40,
    stand21 = 41,
    stand22 = 42,
    stand23 = 43,
    stand24 = 44,
    stand25 = 45,
    stand26 = 46,
    stand27 = 47,
    stand28 = 48,
    stand29 = 49,
    walk1 = 50,
    walk2 = 51,
    walk3 = 52,
    walk4 = 53,
    walk5 = 54,
    walk6 = 55,
    walk7 = 56,
    walk8 = 57,
    walk9 = 58,
    walk10 = 59,
    walk11 = 60,
    walk12 = 61,
    walk13 = 62,
    walk14 = 63,
    walk15 = 64,
    walk16 = 65,
    walk17 = 66,
    walk18 = 67,
    walk19 = 68,
    walk20 = 69,
    attack1 = 70,
    attack2 = 71,
    attack3 = 72,
    attack4 = 73,
    attack5 = 74,
    attack6 = 75,
    attack7 = 76,
    attack8 = 77,
    attack9 = 78,
    attack10 = 79,
    attack11 = 80,
    attack12 = 81,
    attack13 = 82,
    attack14 = 83,
    attack15 = 84,
    attack16 = 85,
    attack17 = 86,
    attack18 = 87,
    attack19 = 88,
    attack20 = 89,
    attack21 = 90,
    attack22 = 91,
    attack23 = 92,
    attack24 = 93,
    attack25 = 94,
    attack26 = 95,
    attack27 = 96,
    attack28 = 97,
    attack29 = 98,
    attack30 = 99,
    attack31 = 100,
    attack32 = 101,
    attack33 = 102,
    attack34 = 103,
    attack35 = 104,
    attack36 = 105,
    attack37 = 106,
    attack38 = 107,
    attack39 = 108,
    attack40 = 109,
    pain2 = 110,
    pain3 = 111,
    pain4 = 112,
    pain5 = 113,
    pain6 = 114,
    pain7 = 115,
    pain8 = 116,
    pain9 = 117,
    pain10 = 118,
    pain11 = 119,
    pain12 = 120,
    pain13 = 121,
    pain14 = 122,
    pain15 = 123,
    pain16 = 124,
    pain17 = 125,
    pain18 = 126,
    pain19 = 127,
    pain20 = 128,
    pain21 = 129,
    pain22 = 130,
    pain23 = 131,
    death2 = 132,
    death3 = 133,
    death4 = 134,
    death5 = 135,
    death6 = 136,
    death7 = 137,
    death8 = 138,
    death9 = 139,
    death10 = 140,
    death11 = 141,
    death12 = 142,
    death13 = 143,
    death14 = 144,
    death15 = 145,
    death16 = 146,
    death17 = 147,
    death18 = 148,
    death19 = 149,
    death20 = 150,
    death21 = 151,
    death22 = 152,
    death23 = 153,
    death24 = 154,
    death25 = 155,
    death26 = 156,
    death27 = 157,
    death28 = 158,
    death29 = 159,
    death30 = 160,
    death31 = 161,
    death32 = 162,
    death33 = 163,
    death34 = 164,
    death35 = 165,
    death36 = 166,
    death37 = 167,
    death38 = 168,
    death39 = 169,
    death40 = 170,
    death41 = 171,
    death42 = 172,
    death43 = 173,
    death44 = 174,
    death45 = 175,
    death46 = 176,
    death47 = 177,
    death48 = 178,
    death49 = 179,
    death50 = 180,
}

ENT.Boss2_Frames_Stand = mframes{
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
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}
};

ENT.Boss2_Move_Stand = movedata{
	ENT.Frames.stand30,
   	ENT.Frames.stand50,
	ENT.Boss2_Frames_Stand,
	nil
};

ENT.Boss2_Frames_Fidget = mframes{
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

ENT.Boss2_Move_Fidget = movedata{
	ENT.Frames.stand1,
	ENT.Frames.stand30,
	ENT.Boss2_Frames_Fidget,
	nil
};

ENT.Boss2_Frames_Walk = mframes{
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil}
};

ENT.Boss2_Move_Walk = movedata{
	ENT.Frames.walk1,
	ENT.Frames.walk20,
	ENT.Boss2_Frames_Walk,
	nil
};

ENT.Boss2_Frames_Run = mframes{
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil}
};

ENT.Boss2_Move_Run = movedata{
	ENT.Frames.walk1,
	ENT.Frames.walk20,
	ENT.Boss2_Frames_Run,
	nil
};

ENT.Boss2_Frames_Attack_Pre_Mg = mframes{
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, ENT.MachineGun_Attack}
};

ENT.Boss2_Move_Attack_Pre_Mg = movedata{
	ENT.Frames.attack1,
	ENT.Frames.attack9,
	ENT.Boss2_Frames_Attack_Pre_Mg,
	nil
};

ENT.Boss2_Frames_Attack_Mg = mframes{
	{ai_charge, 1, ENT.MachineGun},
	{ai_charge, 1, ENT.MachineGun},
	{ai_charge, 1, ENT.MachineGun},
	{ai_charge, 1, ENT.MachineGun},
	{ai_charge, 1, ENT.MachineGun},
	{ai_charge, 1, ENT.MachineGun_Reattack}
};

ENT.Boss2_Move_Attack_Mg = movedata{
	ENT.Frames.attack10,
	ENT.Frames.attack15,
	ENT.Boss2_Frames_Attack_Mg,
	nil
};

ENT.Boss2_Frames_Attack_Post_Mg = mframes{
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil}
};

ENT.Boss2_Move_Attack_Post_Mg = movedata{
	ENT.Frames.attack16,
	ENT.Frames.attack19,
	ENT.Boss2_Frames_Attack_Post_Mg,
	ENT.Run
};

ENT.Boss2_Frames_Attack_Rocket = mframes{
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_move, -20, ENT.Rocket},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil}
};

ENT.Boss2_Move_Attack_Rocket = movedata{
	ENT.Frames.attack20,
   	ENT.Frames.attack40,
    ENT.Boss2_Frames_Attack_Rocket,
    ENT.Run
};

ENT.Boss2_Frames_Pain_Heavy = mframes{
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

ENT.Boss2_Move_Pain_Heavy = movedata{
	ENT.Frames.pain2,
	ENT.Frames.pain19,
	ENT.Boss2_Frames_Pain_Heavy,
	ENT.Run
};

ENT.Boss2_Frames_Pain_Light = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Boss2_Move_Pain_Light = movedata{
	ENT.Frames.pain20,
   	ENT.Frames.pain23,
   	ENT.Boss2_Frames_Pain_Light,
   	ENT.Run
};

ENT.Boss2_Frames_Death = mframes{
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
	{ai_move, 0, ENT.BossExplode}
};

ENT.Boss2_Move_Death = movedata{
	ENT.Frames.death2,
	ENT.Frames.death50,
	ENT.Boss2_Frames_Death,
	ENT.Dead
};