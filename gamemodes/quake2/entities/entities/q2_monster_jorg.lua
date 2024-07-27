module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Jorg"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/boss3/jorg/tris.md2"
ENT.Model2 = "models/monsters/boss3/rider/tris.md2"
ENT.StartHealth = 3000
ENT.GibHealth = -math.huge
ENT.SpawnHeightOffset = 0

ENT.Sound_Idle = Sound("quake2/boss3/bs3idle1.wav")
ENT.Sound_DeathHit = Sound("quake2/boss3/d_hit.wav")
ENT.Sound_Death = Sound("quake2/boss3/bs3deth1.wav")
ENT.Sound_Pain1 = Sound("quake2/boss3/bs3pain1.wav")
ENT.Sound_Pain2 = Sound("quake2/boss3/bs3pain2.wav")
ENT.Sound_Pain3 = Sound("quake2/boss3/bs3pain3.wav")
ENT.Sound_Attack1 = Sound("quake2/boss3/bs3atck1.wav")
ENT.Sound_Attack2 = Sound("quake2/boss3/bs3atck2.wav")
ENT.Sound_Firegun = Sound("quake2/boss3/xfire.wav")

ENT.Sound_Search = {
    Sound("quake2/boss3/bs3srch1.wav"),
    Sound("quake2/boss3/bs3srch2.wav"),
    Sound("quake2/boss3/bs3srch3.wav"),
}

ENT.Sound_StepLeft = Sound("quake2/boss3/step1.wav")
ENT.Sound_StepRight = Sound("quake2/boss3/step2.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-80,-80,0), Vector(80,80,140), MOVETYPE_STEP )
        self.die = self.JorgDie
        self.pain = self.JorgPain
        self.mass = 1000

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.attack = self.Attack
        self.info.search = self.Search
        self.info.check_attack = self.CheckAttack

        self.info.currentmove = self.Jorg_Move_Stand
        self:Start_Walk()

    end

end

function ENT:Idle()

    self:DoSound(self.Sound_Idle, CHAN_AUTO)

end

function ENT:Stand()

    self.info.currentmove = self.Jorg_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Jorg_Move_Walk

end

function ENT:Run()

    if self:HasFlagAI(AI_STAND_GROUND) then
        self.info.currentmove = self.Jorg_Move_Stand
    else
        self.info.currentmove = self.Jorg_Move_Run
    end

end

function ENT:Attack()

    --print("JORG WANTS ATTACK")

    if math.random() <= 0.75 then
        --print("ATTACK 1")
        self.info.currentmove = self.Jorg_Move_Start_Attack1
        self:DoSound(self.Sound_Attack1, CHAN_AUTO)
        -- TODO: loop 'boss3/w_loop.wav'
    else
        --print("ATTACK 2")
        self.info.currentmove = self.Jorg_Move_Attack2
        self:DoSound(self.Sound_Attack2, CHAN_AUTO)
    end

end

function ENT:Search()

    self:DoSound(self.Sound_Search, CHAN_AUTO)

end

function ENT:JorgDeathHit()

    self:DoSound(self.Sound_DeathHit, CHAN_AUTO)

end

function ENT:JorgStep(foot)

    local snd = foot == 0 and self.Sound_StepLeft or self.Sound_StepRight
    self:DoSound(snd, CHAN_AUTO)

end

function ENT:JorgBFG()

    if not IsValid(self.enemy) then return end

    local start = self:MuzzlePos( MZ2_JORG_BFG_1 )
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight
    local dir = (endpos - start)
    dir:Normalize()

    self:FireBFG(start, dir, 50, 300, 100, 300, MZ2_JORG_BFG_1)

    self:DoSound(self.Sound_Attack2, CHAN_WEAPON)

end

function ENT:JorgFirebullet()

    if not IsValid(self.enemy) then return end

    local start, forward = self:MuzzlePos(MZ2_JORG_MACHINEGUN_L1)
    local target = self.enemy.origin - self.enemy.velocity * 0.2
    target.z = target.z + self.enemy.viewheight
    forward:Set(target - start)
    forward:Normalize()

    self:FireBullet(start, forward, 6, 4, 
        DEFAULT_BULLET_HSPREAD, 
        DEFAULT_BULLET_VSPREAD,
        MZ2_JORG_MACHINEGUN_L1)

    local start, forward = self:MuzzlePos(MZ2_JORG_MACHINEGUN_R1)
    local target = self.enemy.origin - self.enemy.velocity * 0.2
    target.z = target.z + self.enemy.viewheight
    forward:Set(target - start)
    forward:Normalize()

    self:FireBullet(start, forward, 6, 4, 
        DEFAULT_BULLET_HSPREAD, 
        DEFAULT_BULLET_VSPREAD,
        MZ2_JORG_MACHINEGUN_R1)

end

function ENT:JorgAttack1()

    self.info.currentmove = self.Jorg_Move_Attack1

end

function ENT:JorgReattack1()

    if ai_visible(self, self.enemy) then

        if math.random() < 0.9 then
            self.info.currentmove = self.Jorg_Move_Attack1
        else
            self.info.currentmove = self.Jorg_Move_End_Attack1
            -- TODO: Stop looped sound
        end

    else

        self.info.currentmove = self.Jorg_Move_End_Attack1
        -- TODO: Stop looped sound

    end

end

function ENT:CheckAttack()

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
        chance = 0.4
    elseif range == RANGE_MID then
        chance = 0.2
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

function ENT:JorgPain(other, dmg)

    if level.time < self.pain_debounce_time then return end

    if dmg:GetDamage() <= 25 and math.random() < 0.2 then return end

    local frame = self:GetFrame()
    if frame >= self.Frames.attak101 and frame <= self.Frames.attak108 then
        if math.random() <= 0.005 then return end
    end

    if frame >= self.Frames.attak109 and frame <= self.Frames.attak114 then
        if math.random() <= 0.005 then return end
    end

    if frame >= self.Frames.attak201 and frame <= self.Frames.attak208 then
        if math.random() <= 0.005 then return end
    end

    self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

    local damage = dmg:GetDamage()
    if damage <= 50 then
        self:DoSound( self.Sound_Pain1, CHAN_VOICE )
        self.info.currentmove = self.Jorg_Move_Pain1
    elseif damage <= 100 then
        self:DoSound( self.Sound_Pain2, CHAN_VOICE )
        self.info.currentmove = self.Jorg_Move_Pain2
    else
        if math.random() <= 0.3 then
            self:DoSound( self.Sound_Pain3, CHAN_VOICE )
            self.info.currentmove = self.Jorg_Move_Pain3
        end
    end

end

function ENT:JorgDie(other, dmg)

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    self:DoSound( self.Sound_Death, CHAN_VOICE )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_NO
    self.count = 0
    self.info.currentmove = self.Jorg_Move_Death

end

function ENT:Dead()

end

function ENT:MakronToss()

    -- Toss makron!
    local makron_origin = Vector(self:GetPos())
    local target = self.target
    timer.Simple(0.8, function()
        local ent = ents.Create("q2_monster_makron")
        ent:SetPos(makron_origin + Vector(0,0,2))
        ent:Spawn()
        ent.target = target

        local ply = level.sight_client
        if IsValid(ply) then
            local vec = (ply:GetPos() - makron_origin)
            vec:Normalize()
            ent:SetAngles(Angle(0, util.v_to_yaw(vec), 0))
            ent.velocity = Vector(0,0,200) + vec * 400
            ent.groundentity = nil
        end
    end)

end

function ENT:BossExplode()

    BaseClass.BossExplode(self)

end

ENT.Frames = {
    attak101 = 0,
    attak102 = 1,
    attak103 = 2,
    attak104 = 3,
    attak105 = 4,
    attak106 = 5,
    attak107 = 6,
    attak108 = 7,
    attak109 = 8,
    attak110 = 9,
    attak111 = 10,
    attak112 = 11,
    attak113 = 12,
    attak114 = 13,
    attak115 = 14,
    attak116 = 15,
    attak117 = 16,
    attak118 = 17,
    attak201 = 18,
    attak202 = 19,
    attak203 = 20,
    attak204 = 21,
    attak205 = 22,
    attak206 = 23,
    attak207 = 24,
    attak208 = 25,
    attak209 = 26,
    attak210 = 27,
    attak211 = 28,
    attak212 = 29,
    attak213 = 30,
    death01 = 31,
    death02 = 32,
    death03 = 33,
    death04 = 34,
    death05 = 35,
    death06 = 36,
    death07 = 37,
    death08 = 38,
    death09 = 39,
    death10 = 40,
    death11 = 41,
    death12 = 42,
    death13 = 43,
    death14 = 44,
    death15 = 45,
    death16 = 46,
    death17 = 47,
    death18 = 48,
    death19 = 49,
    death20 = 50,
    death21 = 51,
    death22 = 52,
    death23 = 53,
    death24 = 54,
    death25 = 55,
    death26 = 56,
    death27 = 57,
    death28 = 58,
    death29 = 59,
    death30 = 60,
    death31 = 61,
    death32 = 62,
    death33 = 63,
    death34 = 64,
    death35 = 65,
    death36 = 66,
    death37 = 67,
    death38 = 68,
    death39 = 69,
    death40 = 70,
    death41 = 71,
    death42 = 72,
    death43 = 73,
    death44 = 74,
    death45 = 75,
    death46 = 76,
    death47 = 77,
    death48 = 78,
    death49 = 79,
    death50 = 80,
    pain101 = 81,
    pain102 = 82,
    pain103 = 83,
    pain201 = 84,
    pain202 = 85,
    pain203 = 86,
    pain301 = 87,
    pain302 = 88,
    pain303 = 89,
    pain304 = 90,
    pain305 = 91,
    pain306 = 92,
    pain307 = 93,
    pain308 = 94,
    pain309 = 95,
    pain310 = 96,
    pain311 = 97,
    pain312 = 98,
    pain313 = 99,
    pain314 = 100,
    pain315 = 101,
    pain316 = 102,
    pain317 = 103,
    pain318 = 104,
    pain319 = 105,
    pain320 = 106,
    pain321 = 107,
    pain322 = 108,
    pain323 = 109,
    pain324 = 110,
    pain325 = 111,
    stand01 = 112,
    stand02 = 113,
    stand03 = 114,
    stand04 = 115,
    stand05 = 116,
    stand06 = 117,
    stand07 = 118,
    stand08 = 119,
    stand09 = 120,
    stand10 = 121,
    stand11 = 122,
    stand12 = 123,
    stand13 = 124,
    stand14 = 125,
    stand15 = 126,
    stand16 = 127,
    stand17 = 128,
    stand18 = 129,
    stand19 = 130,
    stand20 = 131,
    stand21 = 132,
    stand22 = 133,
    stand23 = 134,
    stand24 = 135,
    stand25 = 136,
    stand26 = 137,
    stand27 = 138,
    stand28 = 139,
    stand29 = 140,
    stand30 = 141,
    stand31 = 142,
    stand32 = 143,
    stand33 = 144,
    stand34 = 145,
    stand35 = 146,
    stand36 = 147,
    stand37 = 148,
    stand38 = 149,
    stand39 = 150,
    stand40 = 151,
    stand41 = 152,
    stand42 = 153,
    stand43 = 154,
    stand44 = 155,
    stand45 = 156,
    stand46 = 157,
    stand47 = 158,
    stand48 = 159,
    stand49 = 160,
    stand50 = 161,
    stand51 = 162,
    walk01 = 163,
    walk02 = 164,
    walk03 = 165,
    walk04 = 166,
    walk05 = 167,
    walk06 = 168,
    walk07 = 169,
    walk08 = 170,
    walk09 = 171,
    walk10 = 172,
    walk11 = 173,
    walk12 = 174,
    walk13 = 175,
    walk14 = 176,
    walk15 = 177,
    walk16 = 178,
    walk17 = 179,
    walk18 = 180,
    walk19 = 181,
    walk20 = 182,
    walk21 = 183,
    walk22 = 184,
    walk23 = 185,
    walk24 = 186,
    walk25 = 187,
}

ENT.Jorg_Frames_Stand = mframes{
    {ai_stand, 0, ENT.Idle},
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
    {ai_stand, 19, nil},
    {ai_stand, 11, ENT.JorgStep, 0},
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, 6, nil},
    {ai_stand, 9, ENT.JorgStep, 1},
    {ai_stand, 0, nil}, /* 40 */
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, -2, nil},
    {ai_stand, -17, ENT.JorgStep, 0},
    {ai_stand, 0, nil},
    {ai_stand, -12, nil}, /* 50 */
    {ai_stand, -14, ENT.JorgStep, 1}
};

ENT.Jorg_Move_Stand = movedata{
    ENT.Frames.stand01,
    ENT.Frames.stand51,
    ENT.Jorg_Frames_Stand,
    nil
};

ENT.Jorg_Frames_Run = mframes{
    {ai_run, 17, ENT.JorgStep, 0},
    {ai_run, 0, nil},
    {ai_run, 0, nil},
    {ai_run, 0, nil},
    {ai_run, 12, nil},
    {ai_run, 8, nil},
    {ai_run, 10, nil},
    {ai_run, 33, ENT.JorgStep, 1},
    {ai_run, 0, nil},
    {ai_run, 0, nil},
    {ai_run, 0, nil},
    {ai_run, 9, nil},
    {ai_run, 9, nil},
    {ai_run, 9, nil}
};

ENT.Jorg_Move_Run = movedata{
    ENT.Frames.walk06,
    ENT.Frames.walk19,
    ENT.Jorg_Frames_Run,
       nil
};

ENT.Jorg_Frames_Start_Walk = mframes{
    {ai_walk, 5, nil},
    {ai_walk, 6, nil},
    {ai_walk, 7, nil},
    {ai_walk, 9, nil},
    {ai_walk, 15, nil}
};

ENT.Jorg_Move_Start_Walk = movedata{
    ENT.Frames.walk01,
    ENT.Frames.walk05,
    ENT.Jorg_Frames_Start_Walk,
    nil
};

ENT.Jorg_Frames_Walk = mframes{
    {ai_walk, 17, nil},
    {ai_walk, 0, nil},
    {ai_walk, 0, nil},
    {ai_walk, 0, nil},
    {ai_walk, 12, nil},
    {ai_walk, 8, nil},
    {ai_walk, 10, nil},
    {ai_walk, 33, nil},
    {ai_walk, 0, nil},
    {ai_walk, 0, nil},
    {ai_walk, 0, nil},
    {ai_walk, 9, nil},
    {ai_walk, 9, nil},
    {ai_walk, 9, nil}
};

ENT.Jorg_Move_Walk = movedata{
    ENT.Frames.walk06,
    ENT.Frames.walk19,
    ENT.Jorg_Frames_Walk,
    nil
};

ENT.Jorg_Frames_End_Walk = mframes{
    {ai_walk, 11, nil},
    {ai_walk, 0, nil},
    {ai_walk, 0, nil},
    {ai_walk, 0, nil},
    {ai_walk, 8, nil},
    {ai_walk, -8, nil}
};

ENT.Jorg_Move_End_Walk = movedata{
    ENT.Frames.walk20,
    ENT.Frames.walk25,
    ENT.Jorg_Frames_End_Walk,
    nil
};

ENT.Jorg_Frames_Pain3 = mframes{
    {ai_move, -28, nil},
    {ai_move, -6, nil},
    {ai_move, -3, ENT.JorgStep, 0},
    {ai_move, -9, nil},
    {ai_move, 0, ENT.JorgStep, 1},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, -7, nil},
    {ai_move, 1, nil},
    {ai_move, -11, nil},
    {ai_move, -4, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 10, nil},
    {ai_move, 11, nil},
    {ai_move, 0, nil},
    {ai_move, 10, nil},
    {ai_move, 3, nil},
    {ai_move, 10, nil},
    {ai_move, 7, ENT.JorgStep, 0},
    {ai_move, 17, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, ENT.JorgStep, 1}
};

ENT.Jorg_Move_Pain3 = movedata{
    ENT.Frames.pain301,
    ENT.Frames.pain325,
    ENT.Jorg_Frames_Pain3,
    ENT.Run
};

ENT.Jorg_Frames_Pain2 = mframes{
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}
};

ENT.Jorg_Move_Pain2 = movedata{
    ENT.Frames.pain201,
    ENT.Frames.pain203,
    ENT.Jorg_Frames_Pain2,
    ENT.Run
};

ENT.Jorg_Frames_Pain1 = mframes{
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}
};

ENT.Jorg_Move_Pain1 = movedata{
    ENT.Frames.pain101,
    ENT.Frames.pain103,
    ENT.Jorg_Frames_Pain1,
    ENT.Run
};

ENT.Jorg_Frames_Death1 = mframes{
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}, /* 10 */
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}, /* 20 */
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}, /* 30 */
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}, /* 40 */
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, ENT.MakronToss},
    {ai_move, 0, ENT.BossExplode} /* 50 */
};

ENT.Jorg_Move_Death = movedata{
    ENT.Frames.death01,
    ENT.Frames.death50,
    ENT.Jorg_Frames_Death1,
    ENT.Dead
};

ENT.Jorg_Frames_Attack2 = mframes{
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, ENT.JorgBFG},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}
};

ENT.Jorg_Move_Attack2 = movedata{
    ENT.Frames.attak201,
    ENT.Frames.attak213,
    ENT.Jorg_Frames_Attack2,
    ENT.Run
};

ENT.Jorg_Frames_Start_Attack1 = mframes{
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil},
    {ai_charge, 0, nil}
};

ENT.Jorg_Move_Start_Attack1 = movedata{
    ENT.Frames.attak101,
    ENT.Frames.attak108,
    ENT.Jorg_Frames_Start_Attack1,
    ENT.JorgAttack1
};

ENT.Jorg_Frames_Attack1 = mframes{
    {ai_charge, 0, ENT.JorgFirebullet},
    {ai_charge, 0, ENT.JorgFirebullet},
    {ai_charge, 0, ENT.JorgFirebullet},
    {ai_charge, 0, ENT.JorgFirebullet},
    {ai_charge, 0, ENT.JorgFirebullet},
    {ai_charge, 0, ENT.JorgFirebullet}
};

ENT.Jorg_Move_Attack1 = movedata{
    ENT.Frames.attak109,
    ENT.Frames.attak114,
    ENT.Jorg_Frames_Attack1,
    ENT.JorgReattack1
};

ENT.Jorg_Frames_End_Attack1 = mframes{
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}
};

ENT.Jorg_Move_End_Attack1 = movedata{
    ENT.Frames.attak115,
    ENT.Frames.attak118,
    ENT.Jorg_Frames_End_Attack1,
    ENT.Run
};

