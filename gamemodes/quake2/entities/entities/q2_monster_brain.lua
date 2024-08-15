module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Brain"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/brain/tris.md2"
ENT.StartHealth = 300
ENT.GibHealth = -150
ENT.SpawnHeightOffset = 24

ENT.Sound_Idle1 = Sound("quake2/brain/brnidle1.wav")
ENT.Sound_Idle2 = Sound("quake2/brain/brnidle2.wav")
ENT.Sound_Idle3 = Sound("quake2/brain/brnlens1.wav")
ENT.Sound_Death = Sound("quake2/brain/brndeth1.wav")
ENT.Sound_Pain1 = Sound("quake2/brain/brnpain1.wav")
ENT.Sound_Pain1 = Sound("quake2/brain/brnpain2.wav")
ENT.Sound_Melee1 = Sound("quake2/brain/melee1.wav")
ENT.Sound_Melee2 = Sound("quake2/brain/melee2.wav")
ENT.Sound_Melee3 = Sound("quake2/brain/melee3.wav")
ENT.Sound_Search = Sound("quake2/brain/brnsrch1.wav")
ENT.Sound_Sight = Sound("quake2/brain/brnsght1.wav")
ENT.Sound_Chest_Open = Sound("quake2/brain/brnatck1.wav")
ENT.Sound_Extend = Sound("quake2/brain/brnatck2.wav")
ENT.Sound_Retract = Sound("quake2/brain/brnatck3.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-16,-16,-24), Vector(16,16,32), MOVETYPE_STEP )
        self.die = self.BrainDie
        self.pain = self.BrainPain
        self.mass = 400

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.dodge = self.Dodge
        self.info.melee = self.Melee
        self.info.sight = self.Sight
        self.info.search = self.Search
        self.info.idle = self.Idle

        self.info.power_armor_type = POWER_ARMOR_SCREEN
        self.info.power_armor_power = 100
        self.info.currentmove = self.Brain_Move_Stand
        walkmonster_start(self)

    end

end

function ENT:Stand()

    self.info.currentmove = self.Brain_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Brain_Move_Walk

end

function ENT:Run()

    self.info.power_armor_type = POWER_ARMOR_SCREEN

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Brain_Move_Stand

    else

        self.info.currentmove = self.Brain_Move_Run

    end

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight, CHAN_VOICE )

end

function ENT:Search()

    self:DoSound( self.Sound_Search, CHAN_VOICE )

end

function ENT:Idle()

    self:DoSound( self.Sound_Idle3, CHAN_VOICE )
    self.info.currentmove = self.Brain_Move_Idle

end

function ENT:Dodge(attacker, eta)

    if math.random() > 0.25 then return end

    if not IsValid(self.enemy) then
        self.enemy = attacker
        ai_found_target(self)
    end

    self.info.pausetime = level.time + eta + 0.5
    self.info.currentmove = self.Brain_Move_Duck

end

function ENT:DuckDown()

	if HasFlagAI(self, AI_DUCKED) then return end

	SetFlagAI(self, AI_DUCKED)

	-- TODO: modify hitbox max z - 32
	self.takedamage = DAMAGE_YES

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

function ENT:Melee()

    if math.random() <= 0.5 then
        self.info.currentmove = self.Brain_Move_Attack1
    else
        self.info.currentmove = self.Brain_Move_Attack2
    end

end

function ENT:BrainSwing(right)

    if right then
        self:DoSound( self.Sound_Melee1, CHAN_AUTO )
    else
        self:DoSound( self.Sound_Melee2, CHAN_AUTO )
    end

end

function ENT:BrainHit(right)

    local aim = Vector(MELEE_DISTANCE, 0, 8)
    if right then
        aim.y = self.maxs.x
    else
        aim.y = self.mins.x
    end

    if monster_fire_hit(self, aim, 15 + math.random(0,5), 40) then
        self:DoSound( self.Sound_Melee3, CHAN_AUTO )
    end

end

function ENT:BrainChest(open)

    if open then
        self.spawnflags = bit.band(self.spawnflags, bit.bnot(0x10000))
        self.info.power_armor_type = POWER_ARMOR_NONE
        self:DoSound( self.Sound_Chest_Open, CHAN_BODY )
    else
        self.info.power_armor_type = POWER_ARMOR_SCREEN
        if bit.band(self.spawnflags, 0x10000) ~= 0 then
            self.spawnflags = bit.band(self.spawnflags, bit.bnot(0x10000))
            self.info.currentmove = self.Brain_Move_Attack1
        end
    end

end

function ENT:BrainChestAttack()

    local aim = Vector(MELEE_DISTANCE, 0, 8)

    if monster_fire_hit(self, aim, 10 + math.random(0,5), -600) 
    and session_get().skill > SKILL_EASY then
        self.spawnflags = bit.bor(self.spawnflags, 0x10000)
    end
    self:DoSound( self.Sound_Retract, CHAN_WEAPON )

end

function ENT:BrainDie(other, dmg)

    self:SetFX(0)
    self.info.power_armor_type = POWER_ARMOR_NONE

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self:DoSound( self.Sound_Death, CHAN_VOICE )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    if math.random() <= 0.5 then
        self.info.currentmove = self.Brain_Move_Death1
    else
        self.info.currentmove = self.Brain_Move_Death2
    end

end

function ENT:BrainPain(other, dmg)

	if level.time < self.pain_debounce_time then return end

	self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

    local r = math.random()

    if r < 0.33 then
        self:DoSound( self.Sound_Pain1, CHAN_VOICE )
        self.info.currentmove = self.Brain_Move_Pain1
    elseif r < 0.66 then
        self:DoSound( self.Sound_Pain2, CHAN_VOICE )
        self.info.currentmove = self.Brain_Move_Pain2
    else
        self:DoSound( self.Sound_Pain1, CHAN_VOICE )
        self.info.currentmove = self.Brain_Move_Pain3
    end

end

function ENT:BrainDead()

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
    self.nextthink = 0

end

ENT.Frames = {
    walk101 = 0,
    walk102 = 1,
    walk103 = 2,
    walk104 = 3,
    walk105 = 4,
    walk106 = 5,
    walk107 = 6,
    walk108 = 7,
    walk109 = 8,
    walk110 = 9,
    walk111 = 10,
    walk112 = 11,
    walk113 = 12,
    walk201 = 13,
    walk202 = 14,
    walk203 = 15,
    walk204 = 16,
    walk205 = 17,
    walk206 = 18,
    walk207 = 19,
    walk208 = 20,
    walk209 = 21,
    walk210 = 22,
    walk211 = 23,
    walk212 = 24,
    walk213 = 25,
    walk214 = 26,
    walk215 = 27,
    walk216 = 28,
    walk217 = 29,
    walk218 = 30,
    walk219 = 31,
    walk220 = 32,
    walk221 = 33,
    walk222 = 34,
    walk223 = 35,
    walk224 = 36,
    walk225 = 37,
    walk226 = 38,
    walk227 = 39,
    walk228 = 40,
    walk229 = 41,
    walk230 = 42,
    walk231 = 43,
    walk232 = 44,
    walk233 = 45,
    walk234 = 46,
    walk235 = 47,
    walk236 = 48,
    walk237 = 49,
    walk238 = 50,
    walk239 = 51,
    walk240 = 52,
    attak101 = 53,
    attak102 = 54,
    attak103 = 55,
    attak104 = 56,
    attak105 = 57,
    attak106 = 58,
    attak107 = 59,
    attak108 = 60,
    attak109 = 61,
    attak110 = 62,
    attak111 = 63,
    attak112 = 64,
    attak113 = 65,
    attak114 = 66,
    attak115 = 67,
    attak116 = 68,
    attak117 = 69,
    attak118 = 70,
    attak201 = 71,
    attak202 = 72,
    attak203 = 73,
    attak204 = 74,
    attak205 = 75,
    attak206 = 76,
    attak207 = 77,
    attak208 = 78,
    attak209 = 79,
    attak210 = 80,
    attak211 = 81,
    attak212 = 82,
    attak213 = 83,
    attak214 = 84,
    attak215 = 85,
    attak216 = 86,
    attak217 = 87,
    pain101 = 88,
    pain102 = 89,
    pain103 = 90,
    pain104 = 91,
    pain105 = 92,
    pain106 = 93,
    pain107 = 94,
    pain108 = 95,
    pain109 = 96,
    pain110 = 97,
    pain111 = 98,
    pain112 = 99,
    pain113 = 100,
    pain114 = 101,
    pain115 = 102,
    pain116 = 103,
    pain117 = 104,
    pain118 = 105,
    pain119 = 106,
    pain120 = 107,
    pain121 = 108,
    pain201 = 109,
    pain202 = 110,
    pain203 = 111,
    pain204 = 112,
    pain205 = 113,
    pain206 = 114,
    pain207 = 115,
    pain208 = 116,
    pain301 = 117,
    pain302 = 118,
    pain303 = 119,
    pain304 = 120,
    pain305 = 121,
    pain306 = 122,
    death101 = 123,
    death102 = 124,
    death103 = 125,
    death104 = 126,
    death105 = 127,
    death106 = 128,
    death107 = 129,
    death108 = 130,
    death109 = 131,
    death110 = 132,
    death111 = 133,
    death112 = 134,
    death113 = 135,
    death114 = 136,
    death115 = 137,
    death116 = 138,
    death117 = 139,
    death118 = 140,
    death201 = 141,
    death202 = 142,
    death203 = 143,
    death204 = 144,
    death205 = 145,
    duck01 = 146,
    duck02 = 147,
    duck03 = 148,
    duck04 = 149,
    duck05 = 150,
    duck06 = 151,
    duck07 = 152,
    duck08 = 153,
    defens01 = 154,
    defens02 = 155,
    defens03 = 156,
    defens04 = 157,
    defens05 = 158,
    defens06 = 159,
    defens07 = 160,
    defens08 = 161,
    stand01 = 162,
    stand02 = 163,
    stand03 = 164,
    stand04 = 165,
    stand05 = 166,
    stand06 = 167,
    stand07 = 168,
    stand08 = 169,
    stand09 = 170,
    stand10 = 171,
    stand11 = 172,
    stand12 = 173,
    stand13 = 174,
    stand14 = 175,
    stand15 = 176,
    stand16 = 177,
    stand17 = 178,
    stand18 = 179,
    stand19 = 180,
    stand20 = 181,
    stand21 = 182,
    stand22 = 183,
    stand23 = 184,
    stand24 = 185,
    stand25 = 186,
    stand26 = 187,
    stand27 = 188,
    stand28 = 189,
    stand29 = 190,
    stand30 = 191,
    stand31 = 192,
    stand32 = 193,
    stand33 = 194,
    stand34 = 195,
    stand35 = 196,
    stand36 = 197,
    stand37 = 198,
    stand38 = 199,
    stand39 = 200,
    stand40 = 201,
    stand41 = 202,
    stand42 = 203,
    stand43 = 204,
    stand44 = 205,
    stand45 = 206,
    stand46 = 207,
    stand47 = 208,
    stand48 = 209,
    stand49 = 210,
    stand50 = 211,
    stand51 = 212,
    stand52 = 213,
    stand53 = 214,
    stand54 = 215,
    stand55 = 216,
    stand56 = 217,
    stand57 = 218,
    stand58 = 219,
    stand59 = 220,
    stand60 = 221,
}

ENT.Brain_Frames_Stand = mframes{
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

ENT.Brain_Move_Stand = movedata{
	ENT.Frames.stand01,
	ENT.Frames.stand30,
	ENT.Brain_Frames_Stand,
	nil
};

ENT.Brain_Frames_Idle = mframes{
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

ENT.Brain_Move_Idle = movedata{
	ENT.Frames.stand31,
	ENT.Frames.stand60,
	ENT.Brain_Frames_Idle,
	ENT.Stand
};

ENT.Brain_Frames_Walk1 = mframes{
	{ai_walk, 7, nil},
	{ai_walk, 2, nil},
	{ai_walk, 3, nil},
	{ai_walk, 3, nil},
	{ai_walk, 1, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 9, nil},
	{ai_walk, -4, nil},
	{ai_walk, -1, nil},
	{ai_walk, 2, nil}
};

ENT.Brain_Move_Walk1 = movedata{
	ENT.Frames.walk101,
   	ENT.Frames.walk111,
	ENT.Brain_Frames_Walk1,
	nil
};

ENT.Brain_Frames_Defense = mframes{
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

ENT.Brain_Move_Defense = movedata{
	ENT.Frames.defens01,
	ENT.Frames.defens08,
	ENT.Brain_Frames_Defense,
	nil
};

ENT.Brain_Frames_Pain3 = mframes{
	{ai_move, -2, nil},
	{ai_move, 2, nil},
	{ai_move, 1, nil},
	{ai_move, 3, nil},
	{ai_move, 0, nil},
	{ai_move, -4, nil}
};

ENT.Brain_Move_Pain3 = movedata{
	ENT.Frames.pain301,
	ENT.Frames.pain306,
	ENT.Brain_Frames_Pain3,
	ENT.Run
};

ENT.Brain_Frames_Pain2 = mframes{
	{ai_move, -2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 3, nil},
	{ai_move, 1, nil},
	{ai_move, -2, nil}
};

ENT.Brain_Move_Pain2 = movedata{
	ENT.Frames.pain201,
   	ENT.Frames.pain208,
   	ENT.Brain_Frames_Pain2,
   	ENT.Run
};

ENT.Brain_Frames_Pain1 = mframes{
	{ai_move, -6, nil},
	{ai_move, -2, nil},
	{ai_move, -6, nil},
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
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 1, nil},
	{ai_move, 7, nil},
	{ai_move, 0, nil},
	{ai_move, 3, nil},
	{ai_move, -1, nil}
};

ENT.Brain_Move_Pain1 = movedata{
	ENT.Frames.pain101,
	ENT.Frames.pain121,
	ENT.Brain_Frames_Pain1,
	ENT.Run
};

ENT.Brain_Frames_Duck = mframes{
	{ai_move, 0, nil},
	{ai_move, -2, ENT.DuckDown},
	{ai_move, 17, ENT.DuckHold},
	{ai_move, -3, nil},
	{ai_move, -1, ENT.DuckUp},
	{ai_move, -5, nil},
	{ai_move, -6, nil},
	{ai_move, -6, nil}
};

ENT.Brain_Move_Duck = movedata{
	ENT.Frames.duck01,
   	ENT.Frames.duck08,
   	ENT.Brain_Frames_Duck,
   	ENT.Run
};

ENT.Brain_Frames_Death2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 9, nil},
	{ai_move, 0, nil}
};

ENT.Brain_Move_Death2 = movedata{
	ENT.Frames.death201,
   	ENT.Frames.death205,
   	ENT.Brain_Frames_Death2,
	ENT.BrainDead
};

ENT.Brain_Frames_Death1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -2, nil},
	{ai_move, 9, nil},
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

ENT.Brain_Move_Death1 = movedata{
	ENT.Frames.death101,
   	ENT.Frames.death118,
   	ENT.Brain_Frames_Death1,
   	ENT.BrainDead
};

ENT.Brain_Frames_Attack1 = mframes{
	{ai_charge, 8, nil},
	{ai_charge, 3, nil},
	{ai_charge, 5, nil},
	{ai_charge, 0, nil},
	{ai_charge, -3, ENT.BrainSwing, true},
	{ai_charge, 0, nil},
	{ai_charge, -5, nil},
	{ai_charge, -7, ENT.BrainHit, true},
	{ai_charge, 0, nil},
	{ai_charge, 6, ENT.BrainSwing, false},
	{ai_charge, 1, nil},
	{ai_charge, 2, ENT.BrainHit, false},
	{ai_charge, -3, nil},
	{ai_charge, 6, nil},
	{ai_charge, -1, nil},
	{ai_charge, -3, nil},
	{ai_charge, 2, nil},
	{ai_charge, -11, nil}
};

ENT.Brain_Move_Attack1 = movedata{
	ENT.Frames.attak101,
	ENT.Frames.attak118,
	ENT.Brain_Frames_Attack1,
	ENT.Run
};

ENT.Brain_Frames_Attack2 = mframes{
	{ai_charge, 5, nil},
	{ai_charge, -4, nil},
	{ai_charge, -4, nil},
	{ai_charge, -3, nil},
	{ai_charge, 0, ENT.BrainChest, true},
	{ai_charge, 0, nil},
	{ai_charge, 13, ENT.BrainChestAttack},
	{ai_charge, 0, nil},
	{ai_charge, 2, nil},
	{ai_charge, 0, nil},
	{ai_charge, -9, ENT.BrainChest, false},
	{ai_charge, 0, nil},
	{ai_charge, 4, nil},
	{ai_charge, 3, nil},
	{ai_charge, 2, nil},
	{ai_charge, -3, nil},
	{ai_charge, -6, nil}
};

ENT.Brain_Move_Attack2 = movedata{
	ENT.Frames.attak201,
	ENT.Frames.attak217,
	ENT.Brain_Frames_Attack2,
	ENT.Run
};

ENT.Brain_Frames_Run = mframes{
	{ai_run, 9, nil},
	{ai_run, 2, nil},
	{ai_run, 3, nil},
	{ai_run, 3, nil},
	{ai_run, 1, nil},
	{ai_run, 0, nil},
	{ai_run, 0, nil},
	{ai_run, 10, nil},
	{ai_run, -4, nil},
	{ai_run, -1, nil},
	{ai_run, 2, nil}
};

ENT.Brain_Move_Run = movedata{
	ENT.Frames.walk101,
	ENT.Frames.walk111,
   	ENT.Brain_Frames_Run,
   	nil
};

