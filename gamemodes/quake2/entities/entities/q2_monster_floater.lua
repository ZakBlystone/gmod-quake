module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Floater"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/float/tris.md2"
ENT.StartHealth = 200
ENT.GibHealth = -80
ENT.CanFly = true
ENT.SpawnHeightOffset = 30

ENT.Sound_Idle = Sound("quake2/floater/fltidle1.wav")
ENT.Sound_Pain1 = Sound("quake2/floater/fltpain1.wav")
ENT.Sound_Pain2 = Sound("quake2/floater/fltpain2.wav")
ENT.Sound_Death = Sound("quake2/floater/fltdeth1.wav")
ENT.Sound_Sight = Sound("quake2/floater/fltsght1.wav")
ENT.Sound_Attack2 = Sound("quake2/floater/fltatck2.wav")
ENT.Sound_Attack3 = Sound("quake2/floater/fltatck3.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

	if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-24,-24,-24), Vector(24,24,32), MOVETYPE_FLY )
        self.die = self.FloaterDie
        self.pain = self.FloaterPain
        self.mass = 300

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.attack = self.Attack
        self.info.melee = self.Melee
        self.info.sight = self.Sight
        self.info.idle = self.Idle

        if math.random() <= 0.5 then
            self.info.currentmove = self.Floater_Move_Stand1
        else
            self.info.currentmove = self.Floater_Move_Stand2
        end
        flymonster_start(self)

    end

end

function ENT:Stand() 

    if math.random() <= 0.5 then
        self.info.currentmove = self.Floater_Move_Stand1
    else
        self.info.currentmove = self.Floater_Move_Stand2
    end

end

function ENT:Walk()

    self.info.currentmove = self.Floater_Move_Walk

end

function ENT:Run()

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Floater_Move_Stand

    else

        self.info.currentmove = self.Floater_Move_Run

    end

end

function ENT:Sight()

	self:DoSound(self.Sound_Sight, CHAN_VOICE)

end

function ENT:Attack()

    self.info.currentmove = self.Floater_Move_Attack1

end

function ENT:Melee()

    if math.random() < 0.5 then
        self.info.currentmove = self.Floater_Move_Attack3
    else
        self.info.currentmove = self.Floater_Move_Attack2
    end

end

function ENT:FloaterFireBlaster()

    if not IsValid(self.enemy) then return end

    local effect = 0
    local frame = self:GetFrame()

    if frame == self.Frames.attak104 or frame == self.Frames.attak107 then

        effect = EF_HYPERBLASTER

    end

    local start, forward = M_MuzzlePos(self, MZ2_FLOAT_BLASTER_1 )
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight

    local dir = (endpos - start)
    dir:Normalize()

    monster_fire_blaster(self, start, dir, 1, 1000, MZ2_FLOAT_BLASTER_1, effect)

end

local v_melee = Vector(MELEE_DISTANCE, 0, 0)
function ENT:FloaterWham()

    monster_fire_hit(self, v_melee, 5 + math.random(0,6), -50)
    self:DoSound( self.Sound_Attack3 )

end

function ENT:FloaterZap()

    if not IsValid(self.enemy) then return end

    local forward = self:GetForward()
    local right = self:GetRight()
    local start = Vector()
    local offset = Vector(18.5, -0.9, 10)
    util.v_project_source( 
        self:GetPos(), 
        offset,
        forward,
        right,
        start
    )

    local dir = self.enemy:GetPos() - self:GetPos()
    dir:Normalize()

    self:DoSound( self.Sound_Attack2 )

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_SPLASH)
    gi.WriteByte(32)
    gi.WritePosition(start)
    gi.WriteDir(dir)
    gi.WriteByte(1)
    gi.multicast(self:GetPos(), MULTICAST_PVS)

    if ai_range(self, self.enemy) == RANGE_MELEE 
        and ai_infront(self, self.enemy) 
        and ai_visible(self, self.enemy) then
            
        T_Damage(self.enemy, self, self, dir, self.enemy:GetPos(), 
        vec3_origin, 5 + math.random(0,6), -10, DAMAGE_ENERGY, MOD_UNKNOWN)
    end

end

function ENT:FloaterPain(other, dmg)

    if level.time < self.pain_debounce_time then
        return
    end

    self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

    if math.random(2) == 1 then
        self:DoSound(self.Sound_Pain1)
        self.info.currentmove = self.Floater_Move_Pain1
    else
        self:DoSound(self.Sound_Pain2)
        self.info.currentmove = self.Floater_Move_Pain2
    end

end

function ENT:FloaterDie(other, dmg)

    self:DoSound( self.Sound_Death, CHAN_VOICE, 100 )
    self:Explode()

end

function ENT:FloaterDead()

end

function ENT:Explode()

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_EXPLOSION1)
    gi.WritePosition(self:GetPos())
    gi.multicast(self:GetPos(), MULTICAST_PVS)

    self:Remove()

end

ENT.Frames = {
    actvat01 = 0,
    actvat02 = 1,
    actvat03 = 2,
    actvat04 = 3,
    actvat05 = 4,
    actvat06 = 5,
    actvat07 = 6,
    actvat08 = 7,
    actvat09 = 8,
    actvat10 = 9,
    actvat11 = 10,
    actvat12 = 11,
    actvat13 = 12,
    actvat14 = 13,
    actvat15 = 14,
    actvat16 = 15,
    actvat17 = 16,
    actvat18 = 17,
    actvat19 = 18,
    actvat20 = 19,
    actvat21 = 20,
    actvat22 = 21,
    actvat23 = 22,
    actvat24 = 23,
    actvat25 = 24,
    actvat26 = 25,
    actvat27 = 26,
    actvat28 = 27,
    actvat29 = 28,
    actvat30 = 29,
    actvat31 = 30,
    attak101 = 31,
    attak102 = 32,
    attak103 = 33,
    attak104 = 34,
    attak105 = 35,
    attak106 = 36,
    attak107 = 37,
    attak108 = 38,
    attak109 = 39,
    attak110 = 40,
    attak111 = 41,
    attak112 = 42,
    attak113 = 43,
    attak114 = 44,
    attak201 = 45,
    attak202 = 46,
    attak203 = 47,
    attak204 = 48,
    attak205 = 49,
    attak206 = 50,
    attak207 = 51,
    attak208 = 52,
    attak209 = 53,
    attak210 = 54,
    attak211 = 55,
    attak212 = 56,
    attak213 = 57,
    attak214 = 58,
    attak215 = 59,
    attak216 = 60,
    attak217 = 61,
    attak218 = 62,
    attak219 = 63,
    attak220 = 64,
    attak221 = 65,
    attak222 = 66,
    attak223 = 67,
    attak224 = 68,
    attak225 = 69,
    attak301 = 70,
    attak302 = 71,
    attak303 = 72,
    attak304 = 73,
    attak305 = 74,
    attak306 = 75,
    attak307 = 76,
    attak308 = 77,
    attak309 = 78,
    attak310 = 79,
    attak311 = 80,
    attak312 = 81,
    attak313 = 82,
    attak314 = 83,
    attak315 = 84,
    attak316 = 85,
    attak317 = 86,
    attak318 = 87,
    attak319 = 88,
    attak320 = 89,
    attak321 = 90,
    attak322 = 91,
    attak323 = 92,
    attak324 = 93,
    attak325 = 94,
    attak326 = 95,
    attak327 = 96,
    attak328 = 97,
    attak329 = 98,
    attak330 = 99,
    attak331 = 100,
    attak332 = 101,
    attak333 = 102,
    attak334 = 103,
    death01 = 104,
    death02 = 105,
    death03 = 106,
    death04 = 107,
    death05 = 108,
    death06 = 109,
    death07 = 110,
    death08 = 111,
    death09 = 112,
    death10 = 113,
    death11 = 114,
    death12 = 115,
    death13 = 116,
    pain101 = 117,
    pain102 = 118,
    pain103 = 119,
    pain104 = 120,
    pain105 = 121,
    pain106 = 122,
    pain107 = 123,
    pain201 = 124,
    pain202 = 125,
    pain203 = 126,
    pain204 = 127,
    pain205 = 128,
    pain206 = 129,
    pain207 = 130,
    pain208 = 131,
    pain301 = 132,
    pain302 = 133,
    pain303 = 134,
    pain304 = 135,
    pain305 = 136,
    pain306 = 137,
    pain307 = 138,
    pain308 = 139,
    pain309 = 140,
    pain310 = 141,
    pain311 = 142,
    pain312 = 143,
    stand101 = 144,
    stand102 = 145,
    stand103 = 146,
    stand104 = 147,
    stand105 = 148,
    stand106 = 149,
    stand107 = 150,
    stand108 = 151,
    stand109 = 152,
    stand110 = 153,
    stand111 = 154,
    stand112 = 155,
    stand113 = 156,
    stand114 = 157,
    stand115 = 158,
    stand116 = 159,
    stand117 = 160,
    stand118 = 161,
    stand119 = 162,
    stand120 = 163,
    stand121 = 164,
    stand122 = 165,
    stand123 = 166,
    stand124 = 167,
    stand125 = 168,
    stand126 = 169,
    stand127 = 170,
    stand128 = 171,
    stand129 = 172,
    stand130 = 173,
    stand131 = 174,
    stand132 = 175,
    stand133 = 176,
    stand134 = 177,
    stand135 = 178,
    stand136 = 179,
    stand137 = 180,
    stand138 = 181,
    stand139 = 182,
    stand140 = 183,
    stand141 = 184,
    stand142 = 185,
    stand143 = 186,
    stand144 = 187,
    stand145 = 188,
    stand146 = 189,
    stand147 = 190,
    stand148 = 191,
    stand149 = 192,
    stand150 = 193,
    stand151 = 194,
    stand152 = 195,
    stand201 = 196,
    stand202 = 197,
    stand203 = 198,
    stand204 = 199,
    stand205 = 200,
    stand206 = 201,
    stand207 = 202,
    stand208 = 203,
    stand209 = 204,
    stand210 = 205,
    stand211 = 206,
    stand212 = 207,
    stand213 = 208,
    stand214 = 209,
    stand215 = 210,
    stand216 = 211,
    stand217 = 212,
    stand218 = 213,
    stand219 = 214,
    stand220 = 215,
    stand221 = 216,
    stand222 = 217,
    stand223 = 218,
    stand224 = 219,
    stand225 = 220,
    stand226 = 221,
    stand227 = 222,
    stand228 = 223,
    stand229 = 224,
    stand230 = 225,
    stand231 = 226,
    stand232 = 227,
    stand233 = 228,
    stand234 = 229,
    stand235 = 230,
    stand236 = 231,
    stand237 = 232,
    stand238 = 233,
    stand239 = 234,
    stand240 = 235,
    stand241 = 236,
    stand242 = 237,
    stand243 = 238,
    stand244 = 239,
    stand245 = 240,
    stand246 = 241,
    stand247 = 242,
    stand248 = 243,
    stand249 = 244,
    stand250 = 245,
    stand251 = 246,
    stand252 = 247,
}

ENT.Floater_Frames_Stand1 = mframes{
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

ENT.Floater_Move_Stand1 = movedata{
	ENT.Frames.stand101,
   	ENT.Frames.stand152,
   	ENT.Floater_Frames_Stand1,
   	nil
};

ENT.Floater_Frames_Stand2 = mframes{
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

ENT.Floater_Move_Stand2 = movedata{
	ENT.Frames.stand201,
	ENT.Frames.stand252,
	ENT.Floater_Frames_Stand2,
	nil
};

ENT.Floater_Frames_Activate = mframes{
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

ENT.Floater_Move_Activate = movedata{
	ENT.Frames.actvat01,
	ENT.Frames.actvat31,
	ENT.Floater_Frames_Activate,
	nil
};

ENT.Floater_Frames_Attack1 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.FloaterFireBlaster},
	{ai_charge, 0, ENT.FloaterFireBlaster},
	{ai_charge, 0, ENT.FloaterFireBlaster},
	{ai_charge, 0, ENT.FloaterFireBlaster},
	{ai_charge, 0, ENT.FloaterFireBlaster},
	{ai_charge, 0, ENT.FloaterFireBlaster},
	{ai_charge, 0, ENT.FloaterFireBlaster},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Floater_Move_Attack1 = movedata{
	ENT.Frames.attak101,
	ENT.Frames.attak114,
    ENT.Floater_Frames_Attack1,
	ENT.Run
};

ENT.Floater_Frames_Attack2 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.FloaterWham},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Floater_Move_Attack2 = movedata
{
	ENT.Frames.attak201,
	ENT.Frames.attak225,
	ENT.Floater_Frames_Attack2,
	ENT.Run
};

ENT.Floater_Frames_Attack3 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.FloaterZap},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Floater_Move_Attack3 = movedata
{
	ENT.Frames.attak301,
   	ENT.Frames.attak334,
   	ENT.Floater_Frames_Attack3,
   	ENT.Run
};

ENT.Floater_Frames_Death = mframes{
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

ENT.Floater_Move_Death = movedata{
	ENT.Frames.death01,
	ENT.Frames.death13,
	ENT.Floater_Frames_Death,
	ENT.FloaterDead
};

ENT.Floater_Frames_Pain1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Floater_Move_Pain1 = movedata{
	ENT.Frames.pain101,
	ENT.Frames.pain107,
	ENT.Floater_Frames_Pain1,
	ENT.Run
};

ENT.Floater_Frames_Pain2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Floater_Move_Pain2 = movedata{
	ENT.Frames.pain201,
	ENT.Frames.pain208,
	ENT.Floater_Frames_Pain2,
	ENT.Run
};

ENT.Floater_Frames_Pain3 = mframes{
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

ENT.Floater_Move_Pain3 = movedata{
	ENT.Frames.pain301,
	ENT.Frames.pain312,
	ENT.Floater_Frames_Pain3,
	ENT.Run
};

ENT.Floater_Frames_Walk = mframes{
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil}
};

ENT.Floater_Move_Walk = movedata{
	ENT.Frames.stand101,
	ENT.Frames.stand152,
	ENT.Floater_Frames_Walk,
	nil
};

ENT.Floater_Frames_Run = mframes{
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil},
	{ai_run, 13, nil}
};

ENT.Floater_Move_Run = movedata{
	ENT.Frames.stand101,
	ENT.Frames.stand152,
	ENT.Floater_Frames_Run,
	nil
};