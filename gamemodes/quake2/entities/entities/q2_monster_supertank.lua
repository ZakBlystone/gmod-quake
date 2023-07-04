module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Supertank"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/boss1/tris.md2"
ENT.StartHealth = 1500
ENT.GibHealth = -500
ENT.SpawnHeightOffset = 0

ENT.Sound_Pain1 = Sound("quake2/bosstank/btkpain1.wav")
ENT.Sound_Pain2 = Sound("quake2/bosstank/btkpain2.wav")
ENT.Sound_Pain3 = Sound("quake2/bosstank/btkpain3.wav")
ENT.Sound_Death = Sound("quake2/bosstank/btkdeth1.wav")
ENT.Sound_Search1 = Sound("quake2/bosstank/btkunqv1.wav")
ENT.Sound_Search2 = Sound("quake2/bosstank/btkunqv2.wav")
ENT.Sound_Tread = Sound("quake2/bosstank/btkengn1.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        self:InitBox( Vector(-64,-64,0), Vector(64,64,112), MOVETYPE_STEP )
        self.die = self.SupertankDie
        self.pain = self.SupertankPain
        self.mass = 800

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.dodge = nil
        self.info.attack = self.Attack
        self.info.melee = nil
        self.info.sight = nil
        self.info.idle = nil
        self.info.search = self.Search

        self.info.currentmove = self.Supertank_Move_Stand
        self:Start_Walk()

    end

end

function ENT:Stand() 

    self.info.currentmove = self.Supertank_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Supertank_Move_Forward

end

function ENT:Run()

    if self:HasFlagAI( AI_STAND_GROUND ) then

        self.info.currentmove = self.Supertank_Move_Stand

    else

        self.info.currentmove = self.Supertank_Move_Run

    end

end

function ENT:Search()

    if math.random() < 0.5 then

        self:DoSound(self.Sound_Search1, CHAN_VOICE)

    else

        self:DoSound(self.Sound_Search2, CHAN_VOICE)

    end

end

function ENT:TreadSound()

    self:DoSound(self.Sound_Tread, CHAN_VOICE)

end

function ENT:SupertankRocket()

    if not IsValid(self.enemy) then return end

    local frame = self:GetFrame()
    local flash_number = 0

    if frame == self.Frames.attak2_8 then
        flash_number = MZ2_SUPERTANK_ROCKET_1
    elseif frame == self.Frames.attak2_11 then
        flash_number = MZ2_SUPERTANK_ROCKET_2
    else
        flash_number = MZ2_SUPERTANK_ROCKET_3
    end

    local start, forward = self:MuzzlePos( flash_number )
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight

    local dir = (endpos - start)
    dir:Normalize()

    self:FireRocket(start, dir, 50, 500, flash_number, EF_BLASTER)

end

function ENT:SupertankMachineGun()

    if not IsValid(self.enemy) then return end

    local frame = self:GetFrame()
    local flash_number = MZ2_SUPERTANK_MACHINEGUN_1 + (frame - self.Frames.attak1_1)

    local start, forward = self:MuzzlePos( flash_number )

    if IsValid(self.enemy) then
        local endpos = Vector(self.enemy:GetPos())
        endpos.z = endpos.z + self.enemy.viewheight
        local dir = (endpos - start)
        dir:Normalize()
        forward:Set(dir)
    end

    self:FireBullet(start, forward, 6, 4, DEFAULT_BULLET_HSPREAD, DEFAULT_BULLET_VSPREAD, flash_number)

end

function ENT:SupertankReattack1()

    if not IsValid(self.enemy) then return end

    if ai_visible(self, self.enemy) then
        if math.random() < 0.9 then
            self.info.currentmove = self.Supertank_Move_Attack1
        else
            self.info.currentmove = self.Supertank_Move_End_Attack1
        end
    else
        self.info.currentmove = self.Supertank_Move_End_Attack1
    end

end

function ENT:Attack()

    if not IsValid(self.enemy) then return end

    local vec = self.enemy:GetPos() - self.origin
    local range = vec:Length()

    if range <= 160 then
        self.info.currentmove = self.Supertank_Move_Attack1
    else
        if math.random() < 0.3 then
            self.info.currentmove = self.Supertank_Move_Attack1
        else
            self.info.currentmove = self.Supertank_Move_Attack2
        end
    end

end

local explode_offsets = {
    Vector(-24,-24,0),
    Vector(24,24,0),
    Vector(24,-24,0),
    Vector(-24,24,0),
    Vector(-48,-48,0),
    Vector(48,48,0),
    Vector(48,-48,0),
    Vector(-48,48,0),
}

function ENT:BossExplode()

    self.think = self.BossExplode
    local org = Vector(self.origin)
    org.z = org.z + 24 + math.random(0,15)

    self.count = self.count + 1
    if explode_offsets[self.count] then
        org:Add(explode_offsets[self.count])
    else

        for i=1,2 do
            ThrowGib(self, "models/objects/gibs/sm_meat/tris.md2", 500, GIB_ORGANIC)
        end
    
        for i=1,8 do
            ThrowGib(self, "models/objects/gibs/sm_metal/tris.md2", 500, GIB_METALLIC)
        end
    
        ThrowGib(self, "models/objects/gibs/chest/tris.md2", 500, GIB_ORGANIC)
        ThrowGib(self, "models/objects/gibs/gear/tris.md2", 500, GIB_ORGANIC)

        self.deadflag = DEAD_DEAD
        self:Remove()
        return
    end

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_EXPLOSION1)
    gi.WritePosition(org)
    gi.multicast(self.origin, MULTICAST_PVS)

    self.nextthink = level.time + 0.1

end

function ENT:SupertankDie(other, dmg)

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self:DoSound( self.Sound_Death )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES
    self.count = 0
    self.info.currentmove = self.Supertank_Move_Death

end

function ENT:SupertankPain(other, dmg)

    if level.time < self.pain_debounce_time then
        return
    end

    if self:Skill() == SKILL_HARDPLUS then return end

    local damage = dmg:GetDamage()
    local skill = session_get().skill
    local frame = self:GetFrame()

    if damage <= 25 then
        if math.random() < 0.2 then return end
    end

    if skill >= SKILL_HARD then
        if frame >= self.Frames.attak2_1
        and frame <= self.Frames.attak2_14 then
            return
        end
    end

    self.pain_debounce_time = level.time + 3

    if skill == SKILL_HARDPLUS then return end

    if damage <= 10 then
        self:DoSound(self.Sound_Pain1, CHAN_VOICE)
        self.info.currentmove = self.Supertank_Move_Pain1
    elseif damage <= 25 then
        self:DoSound(self.Sound_Pain2, CHAN_VOICE)
        self.info.currentmove = self.Supertank_Move_Pain2
    else
        self:DoSound(self.Sound_Pain3, CHAN_VOICE)
        self.info.currentmove = self.Supertank_Move_Pain3
    end

end

function ENT:SupertankDead()

    self:InitBox( Vector(-60,-60,0), Vector(60,60,72), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
    self.nextthink = 0

end

ENT.Frames = {
    attak1_1 = 0,
    attak1_2 = 1,
    attak1_3 = 2,
    attak1_4 = 3,
    attak1_5 = 4,
    attak1_6 = 5,
    attak1_7 = 6,
    attak1_8 = 7,
    attak1_9 = 8,
    attak1_10 = 9,
    attak1_11 = 10,
    attak1_12 = 11,
    attak1_13 = 12,
    attak1_14 = 13,
    attak1_15 = 14,
    attak1_16 = 15,
    attak1_17 = 16,
    attak1_18 = 17,
    attak1_19 = 18,
    attak1_20 = 19,
    attak2_1 = 20,
    attak2_2 = 21,
    attak2_3 = 22,
    attak2_4 = 23,
    attak2_5 = 24,
    attak2_6 = 25,
    attak2_7 = 26,
    attak2_8 = 27,
    attak2_9 = 28,
    attak2_10 = 29,
    attak2_11 = 30,
    attak2_12 = 31,
    attak2_13 = 32,
    attak2_14 = 33,
    attak2_15 = 34,
    attak2_16 = 35,
    attak2_17 = 36,
    attak2_18 = 37,
    attak2_19 = 38,
    attak2_20 = 39,
    attak2_21 = 40,
    attak2_22 = 41,
    attak2_23 = 42,
    attak2_24 = 43,
    attak2_25 = 44,
    attak2_26 = 45,
    attak2_27 = 46,
    attak3_1 = 47,
    attak3_2 = 48,
    attak3_3 = 49,
    attak3_4 = 50,
    attak3_5 = 51,
    attak3_6 = 52,
    attak3_7 = 53,
    attak3_8 = 54,
    attak3_9 = 55,
    attak3_10 = 56,
    attak3_11 = 57,
    attak3_12 = 58,
    attak3_13 = 59,
    attak3_14 = 60,
    attak3_15 = 61,
    attak3_16 = 62,
    attak3_17 = 63,
    attak3_18 = 64,
    attak3_19 = 65,
    attak3_20 = 66,
    attak3_21 = 67,
    attak3_22 = 68,
    attak3_23 = 69,
    attak3_24 = 70,
    attak3_25 = 71,
    attak3_26 = 72,
    attak3_27 = 73,
    attak4_1 = 74,
    attak4_2 = 75,
    attak4_3 = 76,
    attak4_4 = 77,
    attak4_5 = 78,
    attak4_6 = 79,
    backwd_1 = 80,
    backwd_2 = 81,
    backwd_3 = 82,
    backwd_4 = 83,
    backwd_5 = 84,
    backwd_6 = 85,
    backwd_7 = 86,
    backwd_8 = 87,
    backwd_9 = 88,
    backwd_10 = 89,
    backwd_11 = 90,
    backwd_12 = 91,
    backwd_13 = 92,
    backwd_14 = 93,
    backwd_15 = 94,
    backwd_16 = 95,
    backwd_17 = 96,
    backwd_18 = 97,
    death_1 = 98,
    death_2 = 99,
    death_3 = 100,
    death_4 = 101,
    death_5 = 102,
    death_6 = 103,
    death_7 = 104,
    death_8 = 105,
    death_9 = 106,
    death_10 = 107,
    death_11 = 108,
    death_12 = 109,
    death_13 = 110,
    death_14 = 111,
    death_15 = 112,
    death_16 = 113,
    death_17 = 114,
    death_18 = 115,
    death_19 = 116,
    death_20 = 117,
    death_21 = 118,
    death_22 = 119,
    death_23 = 120,
    death_24 = 121,
    death_31 = 122,
    death_32 = 123,
    death_33 = 124,
    death_45 = 125,
    death_46 = 126,
    death_47 = 127,
    forwrd_1 = 128,
    forwrd_2 = 129,
    forwrd_3 = 130,
    forwrd_4 = 131,
    forwrd_5 = 132,
    forwrd_6 = 133,
    forwrd_7 = 134,
    forwrd_8 = 135,
    forwrd_9 = 136,
    forwrd_10 = 137,
    forwrd_11 = 138,
    forwrd_12 = 139,
    forwrd_13 = 140,
    forwrd_14 = 141,
    forwrd_15 = 142,
    forwrd_16 = 143,
    forwrd_17 = 144,
    forwrd_18 = 145,
    left_1 = 146,
    left_2 = 147,
    left_3 = 148,
    left_4 = 149,
    left_5 = 150,
    left_6 = 151,
    left_7 = 152,
    left_8 = 153,
    left_9 = 154,
    left_10 = 155,
    left_11 = 156,
    left_12 = 157,
    left_13 = 158,
    left_14 = 159,
    left_15 = 160,
    left_16 = 161,
    left_17 = 162,
    left_18 = 163,
    pain1_1 = 164,
    pain1_2 = 165,
    pain1_3 = 166,
    pain1_4 = 167,
    pain2_5 = 168,
    pain2_6 = 169,
    pain2_7 = 170,
    pain2_8 = 171,
    pain3_9 = 172,
    pain3_10 = 173,
    pain3_11 = 174,
    pain3_12 = 175,
    right_1 = 176,
    right_2 = 177,
    right_3 = 178,
    right_4 = 179,
    right_5 = 180,
    right_6 = 181,
    right_7 = 182,
    right_8 = 183,
    right_9 = 184,
    right_10 = 185,
    right_11 = 186,
    right_12 = 187,
    right_13 = 188,
    right_14 = 189,
    right_15 = 190,
    right_16 = 191,
    right_17 = 192,
    right_18 = 193,
    stand_1 = 194,
    stand_2 = 195,
    stand_3 = 196,
    stand_4 = 197,
    stand_5 = 198,
    stand_6 = 199,
    stand_7 = 200,
    stand_8 = 201,
    stand_9 = 202,
    stand_10 = 203,
    stand_11 = 204,
    stand_12 = 205,
    stand_13 = 206,
    stand_14 = 207,
    stand_15 = 208,
    stand_16 = 209,
    stand_17 = 210,
    stand_18 = 211,
    stand_19 = 212,
    stand_20 = 213,
    stand_21 = 214,
    stand_22 = 215,
    stand_23 = 216,
    stand_24 = 217,
    stand_25 = 218,
    stand_26 = 219,
    stand_27 = 220,
    stand_28 = 221,
    stand_29 = 222,
    stand_30 = 223,
    stand_31 = 224,
    stand_32 = 225,
    stand_33 = 226,
    stand_34 = 227,
    stand_35 = 228,
    stand_36 = 229,
    stand_37 = 230,
    stand_38 = 231,
    stand_39 = 232,
    stand_40 = 233,
    stand_41 = 234,
    stand_42 = 235,
    stand_43 = 236,
    stand_44 = 237,
    stand_45 = 238,
    stand_46 = 239,
    stand_47 = 240,
    stand_48 = 241,
    stand_49 = 242,
    stand_50 = 243,
    stand_51 = 244,
    stand_52 = 245,
    stand_53 = 246,
    stand_54 = 247,
    stand_55 = 248,
    stand_56 = 249,
    stand_57 = 250,
    stand_58 = 251,
    stand_59 = 252,
    stand_60 = 253,
}

ENT.Supertank_Frames_Stand = mframes{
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
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}
};

ENT.Supertank_Move_Stand = movedata{
	ENT.Frames.stand_1,
	ENT.Frames.stand_60,
	ENT.Supertank_Frames_Stand,
	nil
};

ENT.Supertank_Frames_Run = mframes{
	{ai_run, 12, ENT.TreadSound},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil},
	{ai_run, 12, nil}
};

ENT.Supertank_Move_Run = movedata{
	ENT.Frames.forwrd_1,
   	ENT.Frames.forwrd_18,
	ENT.Supertank_Frames_Run,
   	nil
};

ENT.Supertank_Frames_Forward = mframes{
	{ai_walk, 4, ENT.TreadSound},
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

ENT.Supertank_Move_Forward = movedata{
	ENT.Frames.forwrd_1,
	ENT.Frames.forwrd_18,
	ENT.Supertank_Frames_Forward,
	nil
};

ENT.Supertank_Frames_Turn_Right = mframes{
	{ai_move, 0, ENT.TreadSound},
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

ENT.Supertank_Move_Turn_Right = movedata{
	ENT.Frames.right_1,
   	ENT.Frames.right_18,
	ENT.Supertank_Frames_Turn_Right,
	ENT.Run
};

ENT.Supertank_Frames_Turn_Left = mframes{
	{ai_move, 0, ENT.TreadSound},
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

ENT.Supertank_Move_Rurn_Left = movedata{
	ENT.Frames.left_1,
	ENT.Frames.left_18,
	ENT.Supertank_Frames_Turn_Left,
   	ENT.Run
};

ENT.Supertank_Frames_Pain3 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Supertank_Move_Pain3 = movedata{
	ENT.Frames.pain3_9,
   	ENT.Frames.pain3_12,
   	ENT.Supertank_Frames_Pain3,
   	ENT.Run
};

ENT.Supertank_Frames_Pain2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Supertank_Move_Pain2 = movedata{
	ENT.Frames.pain2_5,
   	ENT.Frames.pain2_8,
   	ENT.Supertank_Frames_Pain2,
   	ENT.Run
};

ENT.Supertank_Frames_Pain1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Supertank_Move_Pain1 = movedata{
	ENT.Frames.pain1_1,
   	ENT.Frames.pain1_4,
   	ENT.Supertank_Frames_Pain1,
   	ENT.Run
};

ENT.Supertank_Frames_Death1 = mframes{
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

ENT.Supertank_Move_Death = movedata{
	ENT.Frames.death_1,
	ENT.Frames.death_24,
   	ENT.Supertank_Frames_Death1,
   	ENT.SupertankDead
};

ENT.Supertank_Frames_Backward = mframes{
	{ai_walk, 0, ENT.TreadSound},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil}
};

ENT.Supertank_Move_Backward = movedata{
	ENT.Frames.backwd_1,
   	ENT.Frames.backwd_18,
   	ENT.Supertank_Frames_Backward,
   	nil
};

ENT.Supertank_Frames_Attack4 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Supertank_Move_Attack4 = movedata{
	ENT.Frames.attak4_1,
   	ENT.Frames.attak4_6,
   	ENT.Supertank_Frames_Attack4,
   	ENT.Run
};

ENT.Supertank_Frames_Attack3 = mframes{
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

ENT.Supertank_Move_Attack3 = movedata{
	ENT.Frames.attak3_1,
   	ENT.Frames.attak3_27,
   	ENT.Supertank_Frames_Attack3,
   	ENT.Run,
};

ENT.Supertank_Frames_Attack2 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.SupertankRocket},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.SupertankRocket},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.SupertankRocket},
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

ENT.Supertank_Move_Attack2 = movedata{
	ENT.Frames.attak2_1,
   	ENT.Frames.attak2_27,
   	ENT.Supertank_Frames_Attack2,
   	ENT.Run,
};

ENT.Supertank_Frames_Attack1 = mframes{
	{ai_charge, 0, ENT.SupertankMachineGun},
	{ai_charge, 0, ENT.SupertankMachineGun},
	{ai_charge, 0, ENT.SupertankMachineGun},
	{ai_charge, 0, ENT.SupertankMachineGun},
	{ai_charge, 0, ENT.SupertankMachineGun},
	{ai_charge, 0, ENT.SupertankMachineGun},
};

ENT.Supertank_Move_Attack1 = movedata{
	ENT.Frames.attak1_1,
	ENT.Frames.attak1_6,
	ENT.Supertank_Frames_Attack1,
   	ENT.SupertankReattack1
};

ENT.Supertank_Frames_End_Attack1 = mframes{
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

ENT.Supertank_Move_End_Attack1 = movedata{
	ENT.Frames.attak1_7,
	ENT.Frames.attak1_20,
   	ENT.Supertank_Frames_End_Attack1,
   	ENT.Run
};