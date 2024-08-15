module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Iron Maiden"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/bitch/tris.md2"
ENT.StartHealth = 175
ENT.GibHealth = -70
ENT.SpawnHeightOffset = 0

ENT.Sound_Idle = {
    Sound("quake2/chick/chkidle1.wav"),
    Sound("quake2/chick/chkidle2.wav"),
}
ENT.Sound_Death1 = Sound("quake2/chick/chkdeth1.wav")
ENT.Sound_Death2 = Sound("quake2/chick/chkdeth2.wav")
ENT.Sound_Pain = {
    Sound("quake2/chick/chkpain1.wav"),
    Sound("quake2/chick/chkpain2.wav"),
    Sound("quake2/chick/chkpain3.wav"),
}
ENT.Sound_FallDown = Sound("quake2/chick/chkfall1.wav")
ENT.Sound_Search = Sound("quake2/chick/chksrch1.wav")
ENT.Sound_Sight = Sound("quake2/chick/chksght1.wav")
ENT.Sound_Missile_Prelaunch = Sound("quake2/chick/chkatck1.wav")
ENT.Sound_Missile_Launch = Sound("quake2/chick/chkatck2.wav")
ENT.Sound_Missile_Reload = Sound("quake2/chick/chkatck5.wav")
ENT.Sound_Melee_Swing = Sound("quake2/chick/chkatck3.wav")
ENT.Sound_Melee_Hit = Sound("quake2/chick/chkatck4.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-16,-16,0), Vector(16,16,56), MOVETYPE_STEP )
        self.die = self.ChickDie
        self.pain = self.ChickPain
        self.mass = 200

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.dodge = self.Dodge
        self.info.attack = self.Attack
        self.info.melee = self.Melee
        self.info.sight = self.Sight
        --self.info.search = self.Search

        self.info.currentmove = self.Chick_Move_Stand
        walkmonster_start(self)

    end

end

function ENT:Stand()

    self.info.currentmove = self.Chick_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Chick_Move_Walk

end

function ENT:Run()

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Chick_Move_Stand

    else

        if self.info.currentmove == self.Chick_Move_Walk or
           self.info.currentmove == self.Chick_Move_Start_Run then
            self.info.currentmove = self.Chick_Move_Run
        else
            self.info.currentmove = self.Chick_Move_Start_Run
        end

    end

end

function ENT:DuckDown()

	if HasFlagAI(self, AI_DUCKED) then return end

	SetFlagAI(self, AI_DUCKED)
	-- TODO: modify hitbox max z - 32
	self.takedamage = DAMAGE_YES
	self.info.pause_time = level.time + 1

end

function ENT:DuckHold()

	if level.time >= self.info.pause_time then
        ClearFlagAI( self, AI_HOLD_FRAME )
	else
        SetFlagAI( self, AI_HOLD_FRAME )
	end

end

function ENT:DuckUp()

    ClearFlagAI( self, AI_DUCKED )
	-- TODO: modify hitbox max z + 32
	self.takedamage = DAMAGE_AIM

end

function ENT:Dodge( attacker, eta )

    if not IsValid(attacker) then return end

	local r = math.random()
	if r > 0.25 then return end

	if not IsValid(self.enemy) then
		self.enemy = attacker
		ai_found_target(self)
	end

    self.info.currentmove = self.Chick_Move_Duck

end

function ENT:Slash()

    self.info.currentmove = self.Chick_Move_Slash

end

function ENT:DoSlash()

    local mins, maxs = self:GetCollisionBounds()
    local aim = Vector(MELEE_DISTANCE, mins.x, 10)

    self:DoSound( self.Sound_Melee_Swing )

    monster_fire_hit(self, aim, 10 + math.random(0,5), 100)

end

function ENT:Reslash()

    if IsValid(self.enemy) and self.enemy:Health() > 0 then
        if ai_range(self, self.enemy) == RANGE_MELEE then
            if math.random() <= 0.9 then
                self.info.currentmove = self.Chick_Move_Slash
                return
            else
                self.info.currentmove = self.Chick_Move_End_Slash
                return
            end
        end
    end

    self.info.currentmove = self.Chick_Move_End_Slash

end

function ENT:Rocket()

    local start, forward = M_MuzzlePos(self, MZ2_CHICK_ROCKET_1 )
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight

    local dir = (endpos - start)
    dir:Normalize()

    monster_fire_rocket( self, start, dir, 50, 500, MZ2_CHICK_ROCKET_1 )

end

function ENT:Melee()

    self.info.currentmove = self.Chick_Move_Start_Slash

end

function ENT:PreAttack1()

    self:DoSound( self.Sound_Missile_Prelaunch, CHAN_VOICE )

end

function ENT:Reload()

    self:DoSound( self.Sound_Missile_Reload, CHAN_VOICE )

end

function ENT:Rerocket()

    if IsValid(self.enemy) and self.enemy:Health() > 0 then
        if ai_range(self, self.enemy) > RANGE_MELEE then
            if ai_visible(self, self.enemy) then
                if math.random() <= 0.6 then
                    self.info.currentmove = self.Chick_Move_Attack1
                    return
                end
            end
        end
    end

    self.info.currentmove = self.Chick_Move_End_Attack1

end

function ENT:Attack()

    self.info.currentmove = self.Chick_Move_Start_Attack1

end

function ENT:Attack1()

    self.info.currentmove = self.Chick_Move_Attack1

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight, CHAN_VOICE )

end

-- Shoutout to 90's game developers for always being horny on main :/
function ENT:Moan()

    self:DoSound( self.Sound_Idle, CHAN_VOICE )

end

function ENT:ChickDie(other, dmg)

    --TODO: Gibs

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    if math.random() > 0.5 then
        self:DoSound( self.Sound_Death1, CHAN_VOICE )
        self.info.currentmove = self.Chick_Move_Death1
    else
        self:DoSound( self.Sound_Death2, CHAN_VOICE )
        self.info.currentmove = self.Chick_Move_Death2
    end

end

function ENT:ChickPain(other, dmg)

    if level.time < self.pain_debounce_time then return end

    self.pain_debounce_time = level.time + 3

    self:DoSound( self.Sound_Pain, CHAN_VOICE )

    if self:Skill() == SKILL_HARDPLUS then return end

    if dmg:GetDamage() <= 10 then
        self.info.currentmove = self.Chick_Move_Pain1
    elseif dmg:GetDamage() <= 25 then
        self.info.currentmove = self.Chick_Move_Pain2
    else
        self.info.currentmove = self.Chick_Move_Pain3
    end

end

function ENT:Dead()

    self:InitBox( Vector(-16,-16,0), Vector(16,16,16), MOVETYPE_TOSS )
    self:SetFlagSV(SVF_DEADMONSTER)
    self.nextthink = 0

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
    attak119 = 18,
    attak120 = 19,
    attak121 = 20,
    attak122 = 21,
    attak123 = 22,
    attak124 = 23,
    attak125 = 24,
    attak126 = 25,
    attak127 = 26,
    attak128 = 27,
    attak129 = 28,
    attak130 = 29,
    attak131 = 30,
    attak132 = 31,
    attak201 = 32,
    attak202 = 33,
    attak203 = 34,
    attak204 = 35,
    attak205 = 36,
    attak206 = 37,
    attak207 = 38,
    attak208 = 39,
    attak209 = 40,
    attak210 = 41,
    attak211 = 42,
    attak212 = 43,
    attak213 = 44,
    attak214 = 45,
    attak215 = 46,
    attak216 = 47,
    death101 = 48,
    death102 = 49,
    death103 = 50,
    death104 = 51,
    death105 = 52,
    death106 = 53,
    death107 = 54,
    death108 = 55,
    death109 = 56,
    death110 = 57,
    death111 = 58,
    death112 = 59,
    death201 = 60,
    death202 = 61,
    death203 = 62,
    death204 = 63,
    death205 = 64,
    death206 = 65,
    death207 = 66,
    death208 = 67,
    death209 = 68,
    death210 = 69,
    death211 = 70,
    death212 = 71,
    death213 = 72,
    death214 = 73,
    death215 = 74,
    death216 = 75,
    death217 = 76,
    death218 = 77,
    death219 = 78,
    death220 = 79,
    death221 = 80,
    death222 = 81,
    death223 = 82,
    duck01 = 83,
    duck02 = 84,
    duck03 = 85,
    duck04 = 86,
    duck05 = 87,
    duck06 = 88,
    duck07 = 89,
    pain101 = 90,
    pain102 = 91,
    pain103 = 92,
    pain104 = 93,
    pain105 = 94,
    pain201 = 95,
    pain202 = 96,
    pain203 = 97,
    pain204 = 98,
    pain205 = 99,
    pain301 = 100,
    pain302 = 101,
    pain303 = 102,
    pain304 = 103,
    pain305 = 104,
    pain306 = 105,
    pain307 = 106,
    pain308 = 107,
    pain309 = 108,
    pain310 = 109,
    pain311 = 110,
    pain312 = 111,
    pain313 = 112,
    pain314 = 113,
    pain315 = 114,
    pain316 = 115,
    pain317 = 116,
    pain318 = 117,
    pain319 = 118,
    pain320 = 119,
    pain321 = 120,
    stand101 = 121,
    stand102 = 122,
    stand103 = 123,
    stand104 = 124,
    stand105 = 125,
    stand106 = 126,
    stand107 = 127,
    stand108 = 128,
    stand109 = 129,
    stand110 = 130,
    stand111 = 131,
    stand112 = 132,
    stand113 = 133,
    stand114 = 134,
    stand115 = 135,
    stand116 = 136,
    stand117 = 137,
    stand118 = 138,
    stand119 = 139,
    stand120 = 140,
    stand121 = 141,
    stand122 = 142,
    stand123 = 143,
    stand124 = 144,
    stand125 = 145,
    stand126 = 146,
    stand127 = 147,
    stand128 = 148,
    stand129 = 149,
    stand130 = 150,
    stand201 = 151,
    stand202 = 152,
    stand203 = 153,
    stand204 = 154,
    stand205 = 155,
    stand206 = 156,
    stand207 = 157,
    stand208 = 158,
    stand209 = 159,
    stand210 = 160,
    stand211 = 161,
    stand212 = 162,
    stand213 = 163,
    stand214 = 164,
    stand215 = 165,
    stand216 = 166,
    stand217 = 167,
    stand218 = 168,
    stand219 = 169,
    stand220 = 170,
    stand221 = 171,
    stand222 = 172,
    stand223 = 173,
    stand224 = 174,
    stand225 = 175,
    stand226 = 176,
    stand227 = 177,
    stand228 = 178,
    stand229 = 179,
    stand230 = 180,
    walk01 = 181,
    walk02 = 182,
    walk03 = 183,
    walk04 = 184,
    walk05 = 185,
    walk06 = 186,
    walk07 = 187,
    walk08 = 188,
    walk09 = 189,
    walk10 = 190,
    walk11 = 191,
    walk12 = 192,
    walk13 = 193,
    walk14 = 194,
    walk15 = 195,
    walk16 = 196,
    walk17 = 197,
    walk18 = 198,
    walk19 = 199,
    walk20 = 200,
    walk21 = 201,
    walk22 = 202,
    walk23 = 203,
    walk24 = 204,
    walk25 = 205,
    walk26 = 206,
    walk27 = 207,
    recln201 = 208,
    recln202 = 209,
    recln203 = 210,
    recln204 = 211,
    recln205 = 212,
    recln206 = 213,
    recln207 = 214,
    recln208 = 215,
    recln209 = 216,
    recln210 = 217,
    recln211 = 218,
    recln212 = 219,
    recln213 = 220,
    recln214 = 221,
    recln215 = 222,
    recln216 = 223,
    recln217 = 224,
    recln218 = 225,
    recln219 = 226,
    recln220 = 227,
    recln221 = 228,
    recln222 = 229,
    recln223 = 230,
    recln224 = 231,
    recln225 = 232,
    recln226 = 233,
    recln227 = 234,
    recln228 = 235,
    recln229 = 236,
    recln230 = 237,
    recln231 = 238,
    recln232 = 239,
    recln233 = 240,
    recln234 = 241,
    recln235 = 242,
    recln236 = 243,
    recln237 = 244,
    recln238 = 245,
    recln239 = 246,
    recln240 = 247,
    recln101 = 248,
    recln102 = 249,
    recln103 = 250,
    recln104 = 251,
    recln105 = 252,
    recln106 = 253,
    recln107 = 254,
    recln108 = 255,
    recln109 = 256,
    recln110 = 257,
    recln111 = 258,
    recln112 = 259,
    recln113 = 260,
    recln114 = 261,
    recln115 = 262,
    recln116 = 263,
    recln117 = 264,
    recln118 = 265,
    recln119 = 266,
    recln120 = 267,
    recln121 = 268,
    recln122 = 269,
    recln123 = 270,
    recln124 = 271,
    recln125 = 272,
    recln126 = 273,
    recln127 = 274,
    recln128 = 275,
    recln129 = 276,
    recln130 = 277,
    recln131 = 278,
    recln132 = 279,
    recln133 = 280,
    recln134 = 281,
    recln135 = 282,
    recln136 = 283,
    recln137 = 284,
    recln138 = 285,
    recln139 = 286,
    recln140 = 287,
}

ENT.Chick_Frames_Fidget = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Moan},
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

ENT.Chick_Move_Fidget = movedata{
	ENT.Frames.stand201,
   	ENT.Frames.stand230,
   	ENT.Chick_Frames_Fidget,
   	ENT.Stand,
};

ENT.Chick_Frames_Stand = mframes{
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
	{ai_stand, 0, ENT.Fidget},
};

ENT.Chick_Move_Stand = movedata{
	ENT.Frames.stand101,
   	ENT.Frames.stand130,
   	ENT.Chick_Frames_Stand,
   	nil
};

ENT.Chick_Frames_Start_Run = mframes{
	{ai_run, 1, nil},
	{ai_run, 0, nil},
	{ai_run, 0, nil},
	{ai_run, -1, nil},
	{ai_run, -1, nil},
	{ai_run, 0, nil},
	{ai_run, 1, nil},
	{ai_run, 3, nil},
	{ai_run, 6, nil},
	{ai_run, 3, nil}
};

ENT.Chick_Move_Start_Run = movedata{
	ENT.Frames.walk01,
   	ENT.Frames.walk10,
   	ENT.Chick_Frames_Start_Run,
   	ENT.Run
};

ENT.Chick_Frames_Run = mframes{
	{ai_run, 6, nil},
	{ai_run, 8, nil},
	{ai_run, 13, nil},
	{ai_run, 5, nil},
	{ai_run, 7, nil},
	{ai_run, 4, nil},
	{ai_run, 11, nil},
	{ai_run, 5, nil},
	{ai_run, 9, nil},
	{ai_run, 7, nil}
};

ENT.Chick_Move_Run = movedata{
	ENT.Frames.walk11,
   	ENT.Frames.walk20,
   	ENT.Chick_Frames_Run,
   	nil
};

ENT.Chick_Frames_Walk = mframes{
	{ai_walk, 6, nil},
	{ai_walk, 8, nil},
	{ai_walk, 13, nil},
	{ai_walk, 5, nil},
	{ai_walk, 7, nil},
	{ai_walk, 4, nil},
	{ai_walk, 11, nil},
	{ai_walk, 5, nil},
	{ai_walk, 9, nil},
	{ai_walk, 7, nil}
};

ENT.Chick_Move_Walk = movedata{
	ENT.Frames.walk11,
   	ENT.Frames.walk20,
   	ENT.Chick_Frames_Walk,
   	nil
};

ENT.Chick_Frames_Pain1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Chick_Move_Pain1 = movedata{
	ENT.Frames.pain101,
   	ENT.Frames.pain105,
   	ENT.Chick_Frames_Pain1,
   	ENT.Run
};

ENT.Chick_Frames_Pain2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Chick_Move_Pain2 = movedata{
	ENT.Frames.pain201,
   	ENT.Frames.pain205,
    ENT.Chick_Frames_Pain2,
    ENT.Run
};

ENT.Chick_Frames_Pain3 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -6, nil},
	{ai_move, 3, nil},
	{ai_move, 11, nil},
	{ai_move, 3, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 4, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, -3, nil},
	{ai_move, -4, nil},
	{ai_move, 5, nil},
	{ai_move, 7, nil},
	{ai_move, -2, nil},
	{ai_move, 3, nil},
	{ai_move, -5, nil},
	{ai_move, -2, nil},
	{ai_move, -8, nil},
	{ai_move, 2, nil}
};

ENT.Chick_Move_Pain3 = movedata{
	ENT.Frames.pain301,
   	ENT.Frames.pain321,
    ENT.Chick_Frames_Pain3,
   	ENT.Run
};

ENT.Chick_Frames_Death2 = mframes{
	{ai_move, -6, nil},
	{ai_move, 0, nil},
	{ai_move, -1, nil},
	{ai_move, -5, nil},
	{ai_move, 0, nil},
	{ai_move, -1, nil},
	{ai_move, -2, nil},
	{ai_move, 1, nil},
	{ai_move, 10, nil},
	{ai_move, 2, nil},
	{ai_move, 3, nil},
	{ai_move, 1, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, 3, nil},
	{ai_move, 3, nil},
	{ai_move, 1, nil},
	{ai_move, -3, nil},
	{ai_move, -5, nil},
	{ai_move, 4, nil},
	{ai_move, 15, nil},
	{ai_move, 14, nil},
	{ai_move, 1, nil}
};

ENT.Chick_Move_Death2 = movedata{
	ENT.Frames.death201,
   	ENT.Frames.death223,
   	ENT.Chick_Frames_Death2,
   	ENT.Dead
};

ENT.Chick_Frames_Death1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -7, nil},
	{ai_move, 4, nil},
	{ai_move, 11, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Chick_Move_Death1 = movedata{
	ENT.Frames.death101,
	ENT.Frames.death112,
	ENT.Chick_Frames_Death1,
	ENT.Dead
};

ENT.Chick_Frames_Duck = mframes{
	{ai_move, 0, ENT.DuckDown},
	{ai_move, 1, nil},
	{ai_move, 4, ENT.DuckHold},
	{ai_move, -4, nil},
	{ai_move, -5, ENT.DuckUp},
	{ai_move, 3, nil},
	{ai_move, 1, nil}
};

ENT.Chick_Move_Duck = movedata{
	ENT.Frames.duck01,
	ENT.Frames.duck07,
	ENT.Chick_Frames_Duck,
	ENT.Run
};

ENT.Chick_Frames_Start_Attack1 = mframes{
	{ai_charge, 0, ENT.PreAttack1},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 4, nil},
	{ai_charge, 0, nil},
	{ai_charge, -3, nil},
	{ai_charge, 3, nil},
	{ai_charge, 5, nil},
	{ai_charge, 7, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Attack1}
};

ENT.Chick_Move_Start_Attack1 = movedata{
	ENT.Frames.attak101,
   	ENT.Frames.attak113,
    ENT.Chick_Frames_Start_Attack1,
   	nil
};

ENT.Chick_Frames_Attack1 = mframes{
	{ai_charge, 19, ENT.Rocket},
	{ai_charge, -6, nil},
	{ai_charge, -5, nil},
	{ai_charge, -2, nil},
	{ai_charge, -7, nil},
	{ai_charge, 0, nil},
	{ai_charge, 1, nil},
	{ai_charge, 10, ENT.Reload},
	{ai_charge, 4, nil},
	{ai_charge, 5, nil},
	{ai_charge, 6, nil},
	{ai_charge, 6, nil},
	{ai_charge, 4, nil},
	{ai_charge, 3, ENT.Rerocket}
};

ENT.Chick_Move_Attack1 = movedata{
	ENT.Frames.attak114,
	ENT.Frames.attak127,
	ENT.Chick_Frames_Attack1,
	nil
};

ENT.Chick_Frames_End_Attack1 = mframes{
	{ai_charge, -3, nil},
	{ai_charge, 0, nil},
	{ai_charge, -6, nil},
	{ai_charge, -4, nil},
	{ai_charge, -2, nil}
};

ENT.Chick_Move_End_Attack1 = movedata{
	ENT.Frames.attak128,
   	ENT.Frames.attak132,
   	ENT.Chick_Frames_End_Attack1,
    ENT.Run
};

ENT.Chick_Frames_Slash = mframes{
	{ai_charge, 1, nil},
	{ai_charge, 7, ENT.DoSlash},
	{ai_charge, -7, nil},
	{ai_charge, 1, nil},
	{ai_charge, -1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 0, nil},
	{ai_charge, 1, nil},
	{ai_charge, -2, ENT.Reslash}
};

ENT.Chick_Move_Slash = movedata{
	ENT.Frames.attak204,
	ENT.Frames.attak212,
	ENT.Chick_Frames_Slash,
	nil
};

ENT.Chick_Frames_End_Slash = mframes{
	{ai_charge, -6, nil},
	{ai_charge, -1, nil},
	{ai_charge, -6, nil},
	{ai_charge, 0, nil}
};

ENT.Chick_Move_End_Slash = movedata{
	ENT.Frames.attak213,
   	ENT.Frames.attak216,
    ENT.Chick_Frames_End_Slash,
   	ENT.Run
};

ENT.Chick_Frames_Start_Slash = mframes{
	{ai_charge, 1, nil},
	{ai_charge, 8, nil},
	{ai_charge, 3, nil}
};

ENT.Chick_Move_Start_Slash = movedata{
	ENT.Frames.attak201,
   	ENT.Frames.attak203,
   	ENT.Chick_Frames_Start_Slash,
    ENT.Slash
};

