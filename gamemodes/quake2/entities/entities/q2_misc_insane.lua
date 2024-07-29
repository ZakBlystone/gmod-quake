module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.m_iClass = CLASS_CITIZEN_PASSIVE
ENT.Base = "q2_base_monster"
ENT.PrintName = "Insane"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/insane/tris.md2"
ENT.StartHealth = 100
ENT.GibHealth = -50
ENT.SpawnHeightOffset = 24

ENT.Sound_Fist = Sound("quake2/insane/insane11.wav")
ENT.Sound_Shake = Sound("quake2/insane/insane5.wav")
ENT.Sound_Moan = Sound("quake2/insane/insane7.wav")
ENT.Sound_Scream = {
    Sound("quake2/insane/insane1.wav"),
    Sound("quake2/insane/insane2.wav"),
    Sound("quake2/insane/insane3.wav"),
    Sound("quake2/insane/insane4.wav"),
    Sound("quake2/insane/insane6.wav"),
    Sound("quake2/insane/insane8.wav"),
    Sound("quake2/insane/insane9.wav"),
    Sound("quake2/insane/insane10.wav"),
}

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        if self.LoadingSave then return end

        self:InitBox( Vector(-16,-16,-24), Vector(16,16,32), MOVETYPE_STEP )
        self.die = self.InsaneDie
        self.pain = self.InsanePain
        self.mass = 200

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self:SetFlagAI(AI_GOOD_GUY)

        self.info.currentmove = self.Insane_Move_Stand_Normal

        if bit.band(self.spawnflags, 16) ~= 0 then
            self:SetFlagAI(AI_STAND_GROUND)
        end

        if bit.band(self.spawnflags, 8) ~= 0 then
            self:InitBox( Vector(-16,0,0), Vector(16,8,32), MOVETYPE_FLY )
            self:SetFlag(FL_NO_KNOCKBACK)
            self:Start_Fly()
        else
            self:Start_Walk()
            self:SetSkinNum(math.random(0,2))
        end

    end

end

function ENT:Stand()

    if bit.band(self.spawnflags, 8) ~= 0 then
        self.info.currentmove = self.Insane_Move_Cross
        self:SetFlagAI(AI_STAND_GROUND)
    elseif bit.band(self.spawnflags, 4) ~= 0 and 
           bit.band(self.spawnflags, 16) ~= 0 then
        self.info.currentmove = self.Insane_Move_Down
    else
        if math.random() < 0.5 then
            self.info.currentmove = self.Insane_Move_Stand_Normal
        else
            self.info.currentmove = self.Insane_Move_Stand_Insane
        end
    end

end

function ENT:Walk()

    if bit.band(self.spawnflags, 16) ~= 0 then
        if self:GetFrame() == self.Frames.cr_pain10 then
            self.info.currentmove = self.Insane_Move_Down
            return
        end
    end

    if bit.band(self.spawnflags, 4) ~= 0 then
        self.info.currentmove = self.Insane_Move_Crawl
    else
        if math.random() <= 0.5 then
            self.info.currentmove = self.Insane_Move_Walk_Normal
        else
            self.info.currentmove = self.Insane_Move_Walk_Insane
        end
    end

end

function ENT:Run()

    if bit.band(self.spawnflags, 16) ~= 0 then
        if self:GetFrame() == self.Frames.cr_pain10 then
            self.info.currentmove = self.Insane_Move_Down
            return
        end
    end

    if bit.band(self.spawnflags, 4) ~= 0 then
        self.info.currentmove = self.Insane_Move_Runcrawl
    else
        if math.random() <= 0.5 then
            self.info.currentmove = self.Insane_Move_Run_Normal
        else
            self.info.currentmove = self.Insane_Move_Run_Insane
        end
    end

end

function ENT:Fist()

    self:DoSound( self.Sound_Fist, CHAN_VOICE )

end

function ENT:Shake()

    self:DoSound( self.Sound_Shake, CHAN_VOICE )

end

function ENT:Moan()

    if self.fly_sound_debounce_time > level.time then return end

    self:DoSound( self.Sound_Moan, CHAN_VOICE )

end

function ENT:Scream()

    if self.fly_sound_debounce_time > level.time then return end

    self:DoSound( self.Sound_Scream, CHAN_VOICE )

end

function ENT:Cross()

    if math.random() < 0.8 then
        self.info.currentmove = self.Insane_Move_Cross
    else
        self.info.currentmove = self.Insane_Move_Struggle_Cross
    end

end

function ENT:Checkdown()

    if bit.band(self.spawnflags, 32) ~= 0 then return end

    if math.random() < 0.3 then
        if math.random() < 0.5 then
            self.info.currentmove = self.Insane_Move_Uptodown
        else
            self.info.currentmove = self.Insane_Move_Jumpdown
        end
    end

end

function ENT:Checkup()

    if bit.band(self.spawnflags, 4) ~= 0 or 
       bit.band(self.spawnflags, 16) ~= 0 then return end


    if math.random() < 0.5 then
        self.info.currentmove = self.Insane_Move_Downtoup
    end

end

function ENT:Onground()

    self.info.currentmove = self.Insane_Move_Down

end

function ENT:CurrentSkin() return self:GetSkinNum() end

function ENT:InsaneDie(other, dmg)

    --TODO: Gibs

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    local snd = Sound("quake2/player/male/death" .. math.random(1,4) .. ".wav")
    self:DoSound( snd, CHAN_VOICE )

    if bit.band(self.spawnflags, 8) ~= 0 then
        self:Dead()
    else
        local frame = self:GetFrame()
        if (frame >= self.Frames.crawl1 and frame <= self.Frames.crawl9) or
           (frame >= self.Frames.stand99 and frame <= self.Frames.stand160) then
    
            self.info.currentmove = self.Insane_Move_Crawl_Death
        else
            self.info.currentmove = self.Insane_Move_Stand_Death
        end
    end

end

function ENT:InsanePain(other, dmg)

    if level.time < self.pain_debounce_time then return end

    self.pain_debounce_time = level.time + 3

    local l = 1
    local health = self:Health()
    if health < 25 then
        l = 25
    elseif health < 50 then
        l = 50
    elseif health < 75 then
        l = 75
    else
        l = 100
    end

    local snd = ("quake2/player/male/pain%i_%i.wav"):format(
        l, math.random(1,2))

    self:DoSound( Sound(snd), CHAN_VOICE )

    self.fly_sound_debounce_time = level.time + 1

    if bit.band(self.spawnflags, 8) ~= 0 then
        self.info.currentmove = self.Insane_Move_Struggle_Cross
        return
    end

    local frame = self:GetFrame()
    if (frame >= self.Frames.crawl1 and frame <= self.Frames.crawl9) or
       (frame >= self.Frames.stand99 and frame <= self.Frames.stand160) then

        self.info.currentmove = self.Insane_Move_Crawl_Pain
    else
        self.info.currentmove = self.Insane_Move_Stand_Pain
    end

end

function ENT:Dead()

    if bit.band(self.spawnflags, 8) ~= 0 then
        self:SetFlag(FL_FLY)
    else
        self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    end

    self:SetFlagSV(SVF_DEADMONSTER)
    self.nextthink = 0

end

ENT.Frames = {
    stand1 = 0,
    stand2 = 1,
    stand3 = 2,
    stand4 = 3,
    stand5 = 4,
    stand6 = 5,
    stand7 = 6,
    stand8 = 7,
    stand9 = 8,
    stand10 = 9,
    stand11 = 10,
    stand12 = 11,
    stand13 = 12,
    stand14 = 13,
    stand15 = 14,
    stand16 = 15,
    stand17 = 16,
    stand18 = 17,
    stand19 = 18,
    stand20 = 19,
    stand21 = 20,
    stand22 = 21,
    stand23 = 22,
    stand24 = 23,
    stand25 = 24,
    stand26 = 25,
    stand27 = 26,
    stand28 = 27,
    stand29 = 28,
    stand30 = 29,
    stand31 = 30,
    stand32 = 31,
    stand33 = 32,
    stand34 = 33,
    stand35 = 34,
    stand36 = 35,
    stand37 = 36,
    stand38 = 37,
    stand39 = 38,
    stand40 = 39,
    stand41 = 40,
    stand42 = 41,
    stand43 = 42,
    stand44 = 43,
    stand45 = 44,
    stand46 = 45,
    stand47 = 46,
    stand48 = 47,
    stand49 = 48,
    stand50 = 49,
    stand51 = 50,
    stand52 = 51,
    stand53 = 52,
    stand54 = 53,
    stand55 = 54,
    stand56 = 55,
    stand57 = 56,
    stand58 = 57,
    stand59 = 58,
    stand60 = 59,
    stand61 = 60,
    stand62 = 61,
    stand63 = 62,
    stand64 = 63,
    stand65 = 64,
    stand66 = 65,
    stand67 = 66,
    stand68 = 67,
    stand69 = 68,
    stand70 = 69,
    stand71 = 70,
    stand72 = 71,
    stand73 = 72,
    stand74 = 73,
    stand75 = 74,
    stand76 = 75,
    stand77 = 76,
    stand78 = 77,
    stand79 = 78,
    stand80 = 79,
    stand81 = 80,
    stand82 = 81,
    stand83 = 82,
    stand84 = 83,
    stand85 = 84,
    stand86 = 85,
    stand87 = 86,
    stand88 = 87,
    stand89 = 88,
    stand90 = 89,
    stand91 = 90,
    stand92 = 91,
    stand93 = 92,
    stand94 = 93,
    stand95 = 94,
    stand96 = 95,
    stand97 = 96,
    stand98 = 97,
    stand99 = 98,
    stand100 = 99,
    stand101 = 100,
    stand102 = 101,
    stand103 = 102,
    stand104 = 103,
    stand105 = 104,
    stand106 = 105,
    stand107 = 106,
    stand108 = 107,
    stand109 = 108,
    stand110 = 109,
    stand111 = 110,
    stand112 = 111,
    stand113 = 112,
    stand114 = 113,
    stand115 = 114,
    stand116 = 115,
    stand117 = 116,
    stand118 = 117,
    stand119 = 118,
    stand120 = 119,
    stand121 = 120,
    stand122 = 121,
    stand123 = 122,
    stand124 = 123,
    stand125 = 124,
    stand126 = 125,
    stand127 = 126,
    stand128 = 127,
    stand129 = 128,
    stand130 = 129,
    stand131 = 130,
    stand132 = 131,
    stand133 = 132,
    stand134 = 133,
    stand135 = 134,
    stand136 = 135,
    stand137 = 136,
    stand138 = 137,
    stand139 = 138,
    stand140 = 139,
    stand141 = 140,
    stand142 = 141,
    stand143 = 142,
    stand144 = 143,
    stand145 = 144,
    stand146 = 145,
    stand147 = 146,
    stand148 = 147,
    stand149 = 148,
    stand150 = 149,
    stand151 = 150,
    stand152 = 151,
    stand153 = 152,
    stand154 = 153,
    stand155 = 154,
    stand156 = 155,
    stand157 = 156,
    stand158 = 157,
    stand159 = 158,
    stand160 = 159,
    walk27 = 160,
    walk28 = 161,
    walk29 = 162,
    walk30 = 163,
    walk31 = 164,
    walk32 = 165,
    walk33 = 166,
    walk34 = 167,
    walk35 = 168,
    walk36 = 169,
    walk37 = 170,
    walk38 = 171,
    walk39 = 172,
    walk1 = 173,
    walk2 = 174,
    walk3 = 175,
    walk4 = 176,
    walk5 = 177,
    walk6 = 178,
    walk7 = 179,
    walk8 = 180,
    walk9 = 181,
    walk10 = 182,
    walk11 = 183,
    walk12 = 184,
    walk13 = 185,
    walk14 = 186,
    walk15 = 187,
    walk16 = 188,
    walk17 = 189,
    walk18 = 190,
    walk19 = 191,
    walk20 = 192,
    walk21 = 193,
    walk22 = 194,
    walk23 = 195,
    walk24 = 196,
    walk25 = 197,
    walk26 = 198,
    st_pain2 = 199,
    st_pain3 = 200,
    st_pain4 = 201,
    st_pain5 = 202,
    st_pain6 = 203,
    st_pain7 = 204,
    st_pain8 = 205,
    st_pain9 = 206,
    st_pain10 = 207,
    st_pain11 = 208,
    st_pain12 = 209,
    st_death2 = 210,
    st_death3 = 211,
    st_death4 = 212,
    st_death5 = 213,
    st_death6 = 214,
    st_death7 = 215,
    st_death8 = 216,
    st_death9 = 217,
    st_death10 = 218,
    st_death11 = 219,
    st_death12 = 220,
    st_death13 = 221,
    st_death14 = 222,
    st_death15 = 223,
    st_death16 = 224,
    st_death17 = 225,
    st_death18 = 226,
    crawl1 = 227,
    crawl2 = 228,
    crawl3 = 229,
    crawl4 = 230,
    crawl5 = 231,
    crawl6 = 232,
    crawl7 = 233,
    crawl8 = 234,
    crawl9 = 235,
    cr_pain2 = 236,
    cr_pain3 = 237,
    cr_pain4 = 238,
    cr_pain5 = 239,
    cr_pain6 = 240,
    cr_pain7 = 241,
    cr_pain8 = 242,
    cr_pain9 = 243,
    cr_pain10 = 244,
    cr_death10 = 245,
    cr_death11 = 246,
    cr_death12 = 247,
    cr_death13 = 248,
    cr_death14 = 249,
    cr_death15 = 250,
    cr_death16 = 251,
    cross1 = 252,
    cross2 = 253,
    cross3 = 254,
    cross4 = 255,
    cross5 = 256,
    cross6 = 257,
    cross7 = 258,
    cross8 = 259,
    cross9 = 260,
    cross10 = 261,
    cross11 = 262,
    cross12 = 263,
    cross13 = 264,
    cross14 = 265,
    cross15 = 266,
    cross16 = 267,
    cross17 = 268,
    cross18 = 269,
    cross19 = 270,
    cross20 = 271,
    cross21 = 272,
    cross22 = 273,
    cross23 = 274,
    cross24 = 275,
    cross25 = 276,
    cross26 = 277,
    cross27 = 278,
    cross28 = 279,
    cross29 = 280,
    cross30 = 281,
}

ENT.Insane_Frames_Stand_Normal = mframes{
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, 0, nil},
    {ai_stand, 0, ENT.Checkdown}
};

ENT.Insane_Move_Stand_Normal = movedata{
    ENT.Frames.stand60,
    ENT.Frames.stand65,
    ENT.Insane_Frames_Stand_Normal,
    ENT.Stand
};

ENT.Insane_Frames_Stand_Insane = mframes{
    {ai_stand, 0, ENT.Shake},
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
    {ai_stand, 0, ENT.Checkdown}
};

ENT.Insane_Move_Stand_Insane = movedata{
    ENT.Frames.stand65,
    ENT.Frames.stand94,
    ENT.Insane_Frames_Stand_Insane,
    ENT.Stand
};

ENT.Insane_Frames_Uptodown = mframes{
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, ENT.Moan},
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

    {ai_move, 2.7, nil},
    {ai_move, 4.1, nil},
    {ai_move, 6, nil},
    {ai_move, 7.6, nil},
    {ai_move, 3.6, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, ENT.Fist},
    {ai_move, 0, nil},
    {ai_move, 0, nil},

    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, ENT.Fist},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}
};

ENT.Insane_Move_Uptodown = movedata{
    ENT.Frames.stand1,
    ENT.Frames.stand40,
    ENT.Insane_Frames_Uptodown,
    ENT.Onground
};

ENT.Insane_Frames_Downtoup = mframes{
    {ai_move, -0.7, nil}, /* 41 */
    {ai_move, -1.2, nil}, /* 42 */
    {ai_move, -1.5, nil}, /* 43 */
    {ai_move, -4.5, nil}, /* 44 */
    {ai_move, -3.5, nil}, /* 45 */
    {ai_move, -0.2, nil}, /* 46 */
    {ai_move, 0, nil}, /* 47 */
    {ai_move, -1.3, nil}, /* 48 */
    {ai_move, -3, nil}, /* 49 */
    {ai_move, -2, nil}, /* 50 */
    {ai_move, 0, nil}, /* 51 */
    {ai_move, 0, nil}, /* 52 */
    {ai_move, 0, nil}, /* 53 */
    {ai_move, -3.3, nil}, /* 54 */
    {ai_move, -1.6, nil}, /* 55 */
    {ai_move, -0.3, nil}, /* 56 */
    {ai_move, 0, nil}, /* 57 */
    {ai_move, 0, nil}, /* 58 */
    {ai_move, 0, nil}  /* 59 */
};

ENT.Insane_Move_Downtoup = movedata{
    ENT.Frames.stand41,
    ENT.Frames.stand59,
    ENT.Insane_Frames_Downtoup,
    ENT.Stand
};

ENT.Insane_Frames_Jumpdown = mframes{
    {ai_move, 0.2, nil},
    {ai_move, 11.5, nil},
    {ai_move, 5.1, nil},
    {ai_move, 7.1, nil},
    {ai_move, 0, nil}
};

ENT.Insane_Move_Jumpdown = movedata{
    ENT.Frames.stand96,
    ENT.Frames.stand100,
    ENT.Insane_Frames_Jumpdown,
    ENT.Onground
};

ENT.Insane_Frames_Down = mframes{
    {ai_move, 0, nil}, /* 100 */
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}, /* 110 */
    {ai_move, -1.7, nil},
    {ai_move, -1.6, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, ENT.Fist},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}, /* 120 */
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}, /* 130 */
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, ENT.Moan},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}, /* 140 */
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}, /* 150 */
    {ai_move, 0.5, nil},
    {ai_move, 0, nil},
    {ai_move, -0.2, ENT.Scream},
    {ai_move, 0, nil},
    {ai_move, 0.2, nil},
    {ai_move, 0.4, nil},
    {ai_move, 0.6, nil},
    {ai_move, 0.8, nil},
    {ai_move, 0.7, nil},
    {ai_move, 0, ENT.Checkup} /* 160 */
};

ENT.Insane_Move_Down = movedata{
    ENT.Frames.stand100,
    ENT.Frames.stand160,
    ENT.Insane_Frames_Down,
    ENT.Onground
};

ENT.Insane_Frames_Walk_Normal = mframes{
    {ai_walk, 0, ENT.Scream},
    {ai_walk, 2.5, nil},
    {ai_walk, 3.5, nil},
    {ai_walk, 1.7, nil},
    {ai_walk, 2.3, nil},
    {ai_walk, 2.4, nil},
    {ai_walk, 2.2, nil},
    {ai_walk, 4.2, nil},
    {ai_walk, 5.6, nil},
    {ai_walk, 3.3, nil},
    {ai_walk, 2.4, nil},
    {ai_walk, 0.9, nil},
    {ai_walk, 0, nil}
};

ENT.Insane_Move_Walk_Normal = movedata{
    ENT.Frames.walk27,
    ENT.Frames.walk39,
    ENT.Insane_Frames_Walk_Normal,
    ENT.Walk
};

ENT.Insane_Move_Run_Normal = movedata{
    ENT.Frames.walk27,
    ENT.Frames.walk39,
    ENT.Insane_Frames_Walk_Normal,
    ENT.Run
};

ENT.Insane_Frames_Walk_Insane = mframes{
    {ai_walk, 0, ENT.Scream}, /* walk 1 */
    {ai_walk, 3.4, nil}, /* walk 2 */
    {ai_walk, 3.6, nil}, /* 3 */
    {ai_walk, 2.9, nil}, /* 4 */
    {ai_walk, 2.2, nil}, /* 5 */
    {ai_walk, 2.6, nil}, /* 6 */
    {ai_walk, 0, nil}, /* 7 */
    {ai_walk, 0.7, nil}, /* 8 */
    {ai_walk, 4.8, nil}, /* 9 */
    {ai_walk, 5.3, nil}, /* 10 */
    {ai_walk, 1.1, nil}, /* 11 */
    {ai_walk, 2, nil}, /* 12 */
    {ai_walk, 0.5, nil}, /* 13 */
    {ai_walk, 0, nil}, /* 14 */
    {ai_walk, 0, nil}, /* 15 */
    {ai_walk, 4.9, nil}, /* 16 */
    {ai_walk, 6.7, nil}, /* 17 */
    {ai_walk, 3.8, nil}, /* 18 */
    {ai_walk, 2, nil}, /* 19 */
    {ai_walk, 0.2, nil}, /* 20 */
    {ai_walk, 0, nil}, /* 21 */
    {ai_walk, 3.4, nil}, /* 22 */
    {ai_walk, 6.4, nil}, /* 23 */
    {ai_walk, 5, nil}, /* 24 */
    {ai_walk, 1.8, nil}, /* 25 */
    {ai_walk, 0, nil} /* 26 */
};

ENT.Insane_Move_Walk_Insane = movedata{
    ENT.Frames.walk1,
    ENT.Frames.walk26,
    ENT.Insane_Frames_Walk_Insane,
    ENT.Walk
};

ENT.Insane_Move_Run_Insane = movedata{
    ENT.Frames.walk1,
    ENT.Frames.walk26,
    ENT.Insane_Frames_Walk_Insane,
    ENT.Run
};

ENT.Insane_Frames_Stand_Pain = mframes{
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

ENT.Insane_Move_Stand_Pain = movedata{
    ENT.Frames.st_pain2,
    ENT.Frames.st_pain12,
    ENT.Insane_Frames_Stand_Pain,
    ENT.Run
};

ENT.Insane_Frames_Stand_Death = mframes{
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

ENT.Insane_Move_Stand_Death = movedata{
    ENT.Frames.st_death2,
    ENT.Frames.st_death18,
    ENT.Insane_Frames_Stand_Death,
    ENT.Dead
};

ENT.Insane_Frames_Crawl = mframes{
    {ai_walk, 0, ENT.Scream},
    {ai_walk, 1.5, nil},
    {ai_walk, 2.1, nil},
    {ai_walk, 3.6, nil},
    {ai_walk, 2, nil},
    {ai_walk, 0.9, nil},
    {ai_walk, 3, nil},
    {ai_walk, 3.4, nil},
    {ai_walk, 2.4, nil}
};

ENT.Insane_Move_Crawl = movedata{
    ENT.Frames.crawl1,
    ENT.Frames.crawl9,
    ENT.Insane_Frames_Crawl,
    nil
};

ENT.Insane_Move_Runcrawl = movedata{
    ENT.Frames.crawl1,
    ENT.Frames.crawl9,
    ENT.Insane_Frames_Crawl,
    nil
};

ENT.Insane_Frames_Crawl_Pain = mframes{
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

ENT.Insane_Move_Crawl_Pain = movedata{
    ENT.Frames.cr_pain2,
    ENT.Frames.cr_pain10,
    ENT.Insane_Frames_Crawl_Pain,
    ENT.Run
};

ENT.Insane_Frames_Crawl_Death = mframes{
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil},
    {ai_move, 0, nil}
};

ENT.Insane_Move_Crawl_Death = movedata{
    ENT.Frames.cr_death10,
    ENT.Frames.cr_death16,
    ENT.Insane_Frames_Crawl_Death,
    ENT.Dead
};

ENT.Insane_Frames_Cross = mframes{
    {ai_move, 0, ENT.Moan},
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

ENT.Insane_Move_Cross = movedata{
    ENT.Frames.cross1,
    ENT.Frames.cross15,
    ENT.Insane_Frames_Cross,
    ENT.Cross
};

ENT.Insane_Frames_Struggle_Cross = mframes{
    {ai_move, 0, ENT.Scream},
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

ENT.Insane_Move_Struggle_Cross = movedata{
    ENT.Frames.cross16,
    ENT.Frames.cross30,
    ENT.Insane_Frames_Struggle_Cross,
    ENT.Cross
};