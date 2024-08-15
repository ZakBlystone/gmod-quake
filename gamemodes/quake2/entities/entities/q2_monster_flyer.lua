module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Flyer"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/flyer/tris.md2"
ENT.StartHealth = 50
ENT.GibHealth = -50
ENT.ShouldGib = false
ENT.CanFly = true
ENT.SpawnHeightOffset = 30

ENT.Sound_Idle = Sound("quake2/flyer/flyidle1.wav")
ENT.Sound_Death = Sound("quake2/flyer/flydeth1.wav")
ENT.Sound_Pain1 = Sound("quake2/flyer/flypain1.wav")
ENT.Sound_Pain2 = Sound("quake2/flyer/flypain2.wav")
ENT.Sound_Attack = Sound("quake2/flyer/flyatck3.wav")
ENT.Sound_Sight = Sound("quake2/flyer/flysght1.wav")

ENT.Sound_Melee_Deploy = Sound("quake2/flyer/flyatck1.wav")
ENT.Sound_Melee_Swing = Sound("quake2/flyer/flyatck2.wav")

local ACTION_nothing = 0
local ACTION_attack1 = 1
local ACTION_attack2 = 2
local ACTION_run = 3
local ACTION_walk = 4

function ENT:Initialize()

    BaseClass.Initialize(self)

	if self.LoadingSave then return end

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,32), MOVETYPE_FLY )

    if SERVER then
		self.info.stand = self.Stand
		self.info.walk = self.Walk
        self.info.run = self.Run
		self.info.attack = self.Attack
        self.info.melee = self.Melee
		self.info.sight = self.Sight
        self.info.idle = self.Idle
        self.flyer_next_move = 0
        self.info.stand(self)
		flymonster_start(self)

		self.pain = self.FlyerPain
		self.die = self.FlyerDie
		self.mass = 50
	end

end

function ENT:Idle()

    self:DoSound( self.Sound_Idle )

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight )

end

function ENT:Stand()

    self.info.currentmove = self.Flyer_Move_Stand
    --print("STANDING NOW")

end

function ENT:Walk()

    self.info.currentmove = self.Flyer_Move_Walk

end

function ENT:Run()

    if HasFlagAI( self, AI_STAND_GROUND ) then
        self.info.currentmove = self.Flyer_Move_Stand
    else
        self.info.currentmove = self.Flyer_Move_Run
    end

end

function ENT:Attack()

    self.info.currentmove = self.Flyer_Move_Attack2

end

function ENT:Melee()

    self.info.currentmove = self.Flyer_Move_Start_Melee

end

function ENT:PopBlades()

    self:DoSound( self.Sound_Melee_Deploy )

end

function ENT:CheckMelee()

    if ai_range(self, self.enemy) == RANGE_MELEE then

        if math.random() <= 0.8 then
            self.info.currentmove = self.Flyer_Move_Loop_Melee
        else
            self.info.currentmove = self.Flyer_Move_End_Melee
        end

    else
        self.info.currentmove = self.Flyer_Move_End_Melee
    end

end

function ENT:CheckNextMove()

    -- not used, but maybe try it out later

    local nextmove = self.flyer_next_move
    if nextmove == ACTION_attack1 then
        self.info.currentmove = self.Flyer_Move_Start_Melee
    elseif nextmove == ACTION_attack2 then
        self.info.currentmove = self.Flyer_Move_Attack2
    elseif nextmove == ACTION_run then
        self.info.currentmove = self.Flyer_Move_Run
    end

end

function ENT:Shoot( barrel, r )

    if not IsValid(self.enemy) then return end

    local flash_number = MZ2_FLYER_BLASTER_1 + (barrel - 1)
    local effect = 0
    local frame = self:GetFrame()

    if frame == self.Frames.attak204 or 
    frame == self.Frames.attak207 or
    frame == self.Frames.attak210 then

        effect = EF_HYPERBLASTER

    end

    local start, forward = M_MuzzlePos(self, flash_number )
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight

    local dir = (endpos - start)
    dir:Normalize()

    local a = dir:Angle()
    a:RotateAroundAxis( self:GetAngles():Right(), -r*0.5 )
    dir = a:Forward()

    monster_fire_blaster(self, start, dir, 1, 1000, flash_number, effect)

end

function ENT:Slash( side )

    -- 1 = left
    -- 2 = right

    local mins, maxs = self:GetCollisionBounds()
    local aim
    if side == 1 then

        aim = Vector(MELEE_DISTANCE, mins.x, 0)

    elseif side == 2 then

        aim = Vector(MELEE_DISTANCE, maxs.x, 0)

    end

    monster_fire_hit(self, aim, 5, 10)
    self:DoSound(self.Sound_Melee_Swing, CHAN_WEAPON)

end

function ENT:LoopMelee()

    self.info.currentmove = self.Flyer_Move_Loop_Melee

end

function ENT:FlyerPain(other, dmg) 

    if level.time < self.pain_debounce_time then
        return
    end

    self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

    local n = math.random(3)
    if n == 1 then 
        self:DoSound(self.Sound_Pain1, CHAN_VOICE)
        self.info.currentmove = self.Flyer_Move_Pain1
    elseif n == 2 then
        self:DoSound(self.Sound_Pain2, CHAN_VOICE)
        self.info.currentmove = self.Flyer_Move_Pain2
    else
        self:DoSound(self.Sound_Pain1, CHAN_VOICE)
        self.info.currentmove = self.Flyer_Move_Pain3
    end

end

function ENT:FlyerDie(other, dmg) 

    self:DoSound( self.Sound_Death, CHAN_VOICE, 100 )
    self.nextthink = level.time + 0.25
    self.think = self.Explode

end

function ENT:Explode()

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_EXPLOSION1)
    gi.WritePosition(self:GetPos())
    gi.multicast(self:GetPos(), MULTICAST_PVS)

    self:Remove()

end

ENT.Frames = {
    start01 = 0,
    start02 = 1,
    start03 = 2,
    start04 = 3,
    start05 = 4,
    start06 = 5,
    stop01 = 6,
    stop02 = 7,
    stop03 = 8,
    stop04 = 9,
    stop05 = 10,
    stop06 = 11,
    stop07 = 12,
    stand01 = 13,
    stand02 = 14,
    stand03 = 15,
    stand04 = 16,
    stand05 = 17,
    stand06 = 18,
    stand07 = 19,
    stand08 = 20,
    stand09 = 21,
    stand10 = 22,
    stand11 = 23,
    stand12 = 24,
    stand13 = 25,
    stand14 = 26,
    stand15 = 27,
    stand16 = 28,
    stand17 = 29,
    stand18 = 30,
    stand19 = 31,
    stand20 = 32,
    stand21 = 33,
    stand22 = 34,
    stand23 = 35,
    stand24 = 36,
    stand25 = 37,
    stand26 = 38,
    stand27 = 39,
    stand28 = 40,
    stand29 = 41,
    stand30 = 42,
    stand31 = 43,
    stand32 = 44,
    stand33 = 45,
    stand34 = 46,
    stand35 = 47,
    stand36 = 48,
    stand37 = 49,
    stand38 = 50,
    stand39 = 51,
    stand40 = 52,
    stand41 = 53,
    stand42 = 54,
    stand43 = 55,
    stand44 = 56,
    stand45 = 57,
    attak101 = 58,
    attak102 = 59,
    attak103 = 60,
    attak104 = 61,
    attak105 = 62,
    attak106 = 63,
    attak107 = 64,
    attak108 = 65,
    attak109 = 66,
    attak110 = 67,
    attak111 = 68,
    attak112 = 69,
    attak113 = 70,
    attak114 = 71,
    attak115 = 72,
    attak116 = 73,
    attak117 = 74,
    attak118 = 75,
    attak119 = 76,
    attak120 = 77,
    attak121 = 78,
    attak201 = 79,
    attak202 = 80,
    attak203 = 81,
    attak204 = 82,
    attak205 = 83,
    attak206 = 84,
    attak207 = 85,
    attak208 = 86,
    attak209 = 87,
    attak210 = 88,
    attak211 = 89,
    attak212 = 90,
    attak213 = 91,
    attak214 = 92,
    attak215 = 93,
    attak216 = 94,
    attak217 = 95,
    bankl01 = 96,
    bankl02 = 97,
    bankl03 = 98,
    bankl04 = 99,
    bankl05 = 100,
    bankl06 = 101,
    bankl07 = 102,
    bankr01 = 103,
    bankr02 = 104,
    bankr03 = 105,
    bankr04 = 106,
    bankr05 = 107,
    bankr06 = 108,
    bankr07 = 109,
    rollf01 = 110,
    rollf02 = 111,
    rollf03 = 112,
    rollf04 = 113,
    rollf05 = 114,
    rollf06 = 115,
    rollf07 = 116,
    rollf08 = 117,
    rollf09 = 118,
    rollr01 = 119,
    rollr02 = 120,
    rollr03 = 121,
    rollr04 = 122,
    rollr05 = 123,
    rollr06 = 124,
    rollr07 = 125,
    rollr08 = 126,
    rollr09 = 127,
    defens01 = 128,
    defens02 = 129,
    defens03 = 130,
    defens04 = 131,
    defens05 = 132,
    defens06 = 133,
    pain101 = 134,
    pain102 = 135,
    pain103 = 136,
    pain104 = 137,
    pain105 = 138,
    pain106 = 139,
    pain107 = 140,
    pain108 = 141,
    pain109 = 142,
    pain201 = 143,
    pain202 = 144,
    pain203 = 145,
    pain204 = 146,
    pain301 = 147,
    pain302 = 148,
    pain303 = 149,
    pain304 = 150,
}

ENT.Flyer_Frames_Stand = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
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

ENT.Flyer_Move_Stand = movedata{
	ENT.Frames.stand01,
   	ENT.Frames.stand45,
   	ENT.Flyer_Frames_Stand,
   	nil
};

ENT.Flyer_Frames_Walk = mframes{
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

ENT.Flyer_Move_Walk = movedata{
	ENT.Frames.stand01,
   	ENT.Frames.stand45,
   	ENT.Flyer_Frames_Walk,
   	nil
};

ENT.Flyer_Frames_Run = mframes{
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil},
	{ai_run, 10, nil}
};

ENT.Flyer_Move_Run = movedata{
	ENT.Frames.stand01,
   	ENT.Frames.stand45,
   	ENT.Flyer_Frames_Run,
   	nil
};

ENT.Flyer_Frames_Start = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.CheckNextMove}
};

ENT.Flyer_Move_Start = movedata{
	ENT.Frames.start01,
   	ENT.Frames.start06,
   	ENT.Flyer_Frames_Start,
   	nil
};

ENT.Flyer_Frames_Stop = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.CheckNextMove}
};

ENT.Flyer_Move_Stop = movedata{
	ENT.Frames.stop01,
   	ENT.Frames.stop07,
   	ENT.Flyer_Frames_Stop,
   	nil
};

ENT.Flyer_Frames_RollRight = mframes{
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

ENT.Flyer_Move_RollRight = movedata{
	ENT.Frames.rollr01,
   	ENT.Frames.rollr09,
   	ENT.Flyer_Frames_RollRight,
   	nil
};

ENT.Flyer_Frames_RollLeft = mframes{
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

ENT.Flyer_Move_RollLeft = movedata{
	ENT.Frames.rollf01,
   	ENT.Frames.rollf09,
   	ENT.Flyer_Frames_RollLeft,
   	nil
};

ENT.Flyer_Frames_Pain3 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Flyer_Move_Pain3 = movedata{
	ENT.Frames.pain301,
   	ENT.Frames.pain304,
   	ENT.Flyer_Frames_Pain3,
   	ENT.Run,
};

ENT.Flyer_Frames_Pain2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Flyer_Move_Pain2 = movedata{
	ENT.Frames.pain201,
   	ENT.Frames.pain204,
   	ENT.Flyer_Frames_Pain2,
   	ENT.Run,
};

ENT.Flyer_Frames_Pain1 = mframes{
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

ENT.Flyer_Move_Pain1 = movedata{
	ENT.Frames.pain101,
   	ENT.Frames.pain109,
   	ENT.Flyer_Frames_Pain1,
   	ENT.Run,
};

ENT.Flyer_Frames_Defense = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}, -- Hold this frame
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Flyer_Move_Defense = movedata{
	ENT.Frames.defens01,
   	ENT.Frames.defens06,
   	ENT.Flyer_Frames_Defense,
   	nil,
};

ENT.Flyer_Frames_BankRight = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Flyer_Move_BankRight = movedata{
	ENT.Frames.bankr01,
   	ENT.Frames.bankr07,
   	ENT.Flyer_Frames_BankRight,
   	nil,
};

ENT.Flyer_Frames_BankLeft = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Flyer_Move_BankLeft = movedata{
	ENT.Frames.bankl01,
   	ENT.Frames.bankl07,
   	ENT.Flyer_Frames_BankLeft,
   	nil,
};

ENT.Flyer_Frames_Attack2 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, -10, ENT.Shoot, 1, 7}, -- left gun
	{ai_charge, -10, ENT.Shoot, 2, 6}, -- right gun
	{ai_charge, -10, ENT.Shoot, 1, 5}, -- left gun
	{ai_charge, -10, ENT.Shoot, 2, 4}, -- right gun
	{ai_charge, -10, ENT.Shoot, 1, 3}, -- left gun
	{ai_charge, -10, ENT.Shoot, 2, 2}, -- right gun
	{ai_charge, -10, ENT.Shoot, 1, 1}, -- left gun
	{ai_charge, -10, ENT.Shoot, 2, 0}, -- right gun
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Flyer_Move_Attack2 = movedata{
	ENT.Frames.attak201,
   	ENT.Frames.attak217,
   	ENT.Flyer_Frames_Attack2,
   	ENT.Run,
};

ENT.Flyer_Frames_Start_Melee = mframes{
	{ai_charge, 0, ENT.PopBlades},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Flyer_Move_Start_Melee = movedata{
	ENT.Frames.attak101,
   	ENT.Frames.attak106,
   	ENT.Flyer_Frames_Start_Melee,
   	ENT.LoopMelee,
};

ENT.Flyer_Frames_End_Melee = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Flyer_Move_End_Melee = movedata{
	ENT.Frames.attak119,
   	ENT.Frames.attak121,
   	ENT.Flyer_Frames_End_Melee,
   	ENT.Run,
};

ENT.Flyer_Frames_Loop_Melee = mframes{
	{ai_charge, 0, nil}, -- Loop Start
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Slash, 1}, -- Left Wing Strike
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Slash, 2}, /* Right Wing Strike */
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil} -- Loop Ends
};

ENT.Flyer_Move_Loop_Melee = movedata{
	ENT.Frames.attak107,
   	ENT.Frames.attak118,
   	ENT.Flyer_Frames_Loop_Melee,
   	ENT.CheckMelee,
};