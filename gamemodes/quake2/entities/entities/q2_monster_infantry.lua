module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Infantry"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/infantry/tris.md2"
ENT.StartHealth = 100
ENT.GibHealth = -40
ENT.SpawnHeightOffset = 24

ENT.Sound_Idle = Sound("quake2/infantry/infidle1.wav")
ENT.Sound_Death1 = Sound("quake2/infantry/infdeth1.wav")
ENT.Sound_Death2 = Sound("quake2/infantry/infdeth2.wav")
ENT.Sound_Pain1 = Sound("quake2/infantry/infpain1.wav")
ENT.Sound_Pain2 = Sound("quake2/infantry/infpain2.wav")
ENT.Sound_Search = Sound("quake2/infantry/infsrch1.wav")
ENT.Sound_Sight = Sound("quake2/infantry/infsght1.wav")
ENT.Sound_Cock = Sound("quake2/infantry/infatck3.wav")

ENT.Sound_Melee_Swing = Sound("quake2/infantry/infatck2.wav")
ENT.Sound_Melee_Hit = Sound("quake2/infantry/melee2.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,32), MOVETYPE_STEP )

	if SERVER then
		self.info.stand = self.Stand
		self.info.walk = self.Walk
		self.info.dodge = self.Dodge
		self.info.attack = self.Attack
		self.info.sight = self.Sight
		self.info.run = self.Run
        self.info.idle = self.Fidget

		self.info.stand(self)
		walkmonster_start(self)

        self.pain = self.InfantryPain
        self.die = self.InfantryDie
        self.mass = 200
	end

end

function ENT:InfantryPain(other, dmg) 

    if level.time < self.pain_debounce_time then
        return
    end

    self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

    if math.random(2) == 1 then
        self:DoSound(self.Sound_Pain1)
        self.info.currentmove = self.Infantry_Move_Pain1
    else
        self:DoSound(self.Sound_Pain2)
        self.info.currentmove = self.Infantry_Move_Pain2
    end

end

function ENT:InfantryDie(other, dmg) 

	if self:Health() <= self.GibHealth and false then
		self:DoSound( self.Sound_Gib )

		-- throw gibs here
		return
	end

    if self.deadflag == DEAD_DEAD then return end

    self.deadflag = DEAD_DEAD
	self.takedamage = DAMAGE_YES

    local n = math.random(3)

    if n == 1 then
	    self:DoSound( self.Sound_Death2 )
        self.info.currentmove = self.Infantry_Move_Death1
    elseif n == 2 then
	    self:DoSound( self.Sound_Death1 )
        self.info.currentmove = self.Infantry_Move_Death2
    else
	    self:DoSound( self.Sound_Death2 )
        self.info.currentmove = self.Infantry_Move_Death3        
    end

end

function ENT:Stand()

    self.info.currentmove = self.Infantry_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Infantry_Move_Walk

end

function ENT:Run()

    if HasFlagAI(self, AI_STAND_GROUND) then
        self.info.currentmove = self.Infantry_Move_Stand
    else
        self.info.currentmove = self.Infantry_Move_Run
    end

end

function ENT:Dodge( attacker, eta )

	if not IsValid(attacker) then return end

	local r = math.random()
	if r > 0.25 then return end

	if not IsValid(self.enemy) then
		self.enemy = attacker
		ai_found_target(self)
	end

    self.info.currentmove = self.Soldier_Move_Duck

end

function ENT:Attack()

    if ai_range(self, self.enemy) == RANGE_MELEE then

        self.info.currentmove = self.Infantry_Move_Attack2
    
    else

        self.info.currentmove = self.Infantry_Move_Attack1

    end

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight, CHAN_BODY )

end

function ENT:Fidget()

    self.info.currentmove = self.Infantry_Move_Fidget
    self:DoSound( self.Sound_Idle )

end

function ENT:Cock()

	self:DoSound( self.Sound_Cock, CHAN_WEAPON )
    self.info.pause_time = level.time + (math.random(15) + 3 + 7) * level.frametime

end

function ENT:Shoot()

    self:InfantryMachineGun()
    if level.time >= self.info.pause_time then
        ClearFlagAI( self, AI_HOLD_FRAME )
    else
        SetFlagAI( self, AI_HOLD_FRAME )
    end

end

function ENT:Swing()

    self:DoSound( self.Sound_Melee_Swing, CHAN_WEAPON )

end

function ENT:Smack()

    local aim = Vector( MELEE_DISTANCE, 0, 0 )
    if monster_fire_hit(self, aim, 5 + (math.random(5) - 1), 50) then
        self:DoSound( self.Sound_Melee_Hit, CHAN_WEAPON )
    end

end

local mg_aim_angles = {
	Angle(0.0, 5.0, 0.0),
	Angle(10.0, 15.0, 0.0),
	Angle(20.0, 25.0, 0.0),
	Angle(25.0, 35.0, 0.0),
	Angle(30.0, 40.0, 0.0),
	Angle(30.0, 45.0, 0.0),
	Angle(25.0, 50.0, 0.0),
	Angle(20.0, 40.0, 0.0),
	Angle(15.0, 35.0, 0.0),
	Angle(40.0, 35.0, 0.0),
	Angle(70.0, 35.0, 0.0),
	Angle(90.0, 35.0, 0.0),
}

function ENT:InfantryMachineGun()

    local start, forward, flash_number
    local ang = self:GetAngles()
    if self:GetFrame() == self.Frames.attak111 then
        flash_number = MZ2_INFANTRY_MACHINEGUN_1
        start = M_MuzzlePos(self, flash_number)
        if IsValid(self.enemy) then
            local target = self.enemy:GetPos() + self.enemy.velocity * -0.2
            target.z = target.z + self.enemy.viewheight 
            forward = (target - start):GetNormalized()
        else
            forward = ang:Forward()
        end
    else
        flash_number = MZ2_INFANTRY_MACHINEGUN_2 + (self:GetFrame() - self.Frames.death211)
        start = M_MuzzlePos(self, flash_number)
        ang = ang - mg_aim_angles[(flash_number - MZ2_INFANTRY_MACHINEGUN_2) + 1]
        forward = ang:Forward()
    end

    monster_fire_bullet(self, start, forward, 3, 4, 300, 500, flash_number)

end

function ENT:Dead()

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    self:SetFlagSV(SVF_DEADMONSTER)
    M_FlyCheck(self)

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

ENT.Frames = {
    gun02 = 0,
    stand01 = 1,
    stand02 = 2,
    stand03 = 3,
    stand04 = 4,
    stand05 = 5,
    stand06 = 6,
    stand07 = 7,
    stand08 = 8,
    stand09 = 9,
    stand10 = 10,
    stand11 = 11,
    stand12 = 12,
    stand13 = 13,
    stand14 = 14,
    stand15 = 15,
    stand16 = 16,
    stand17 = 17,
    stand18 = 18,
    stand19 = 19,
    stand20 = 20,
    stand21 = 21,
    stand22 = 22,
    stand23 = 23,
    stand24 = 24,
    stand25 = 25,
    stand26 = 26,
    stand27 = 27,
    stand28 = 28,
    stand29 = 29,
    stand30 = 30,
    stand31 = 31,
    stand32 = 32,
    stand33 = 33,
    stand34 = 34,
    stand35 = 35,
    stand36 = 36,
    stand37 = 37,
    stand38 = 38,
    stand39 = 39,
    stand40 = 40,
    stand41 = 41,
    stand42 = 42,
    stand43 = 43,
    stand44 = 44,
    stand45 = 45,
    stand46 = 46,
    stand47 = 47,
    stand48 = 48,
    stand49 = 49,
    stand50 = 50,
    stand51 = 51,
    stand52 = 52,
    stand53 = 53,
    stand54 = 54,
    stand55 = 55,
    stand56 = 56,
    stand57 = 57,
    stand58 = 58,
    stand59 = 59,
    stand60 = 60,
    stand61 = 61,
    stand62 = 62,
    stand63 = 63,
    stand64 = 64,
    stand65 = 65,
    stand66 = 66,
    stand67 = 67,
    stand68 = 68,
    stand69 = 69,
    stand70 = 70,
    stand71 = 71,
    walk01 = 72,
    walk02 = 73,
    walk03 = 74,
    walk04 = 75,
    walk05 = 76,
    walk06 = 77,
    walk07 = 78,
    walk08 = 79,
    walk09 = 80,
    walk10 = 81,
    walk11 = 82,
    walk12 = 83,
    walk13 = 84,
    walk14 = 85,
    walk15 = 86,
    walk16 = 87,
    walk17 = 88,
    walk18 = 89,
    walk19 = 90,
    walk20 = 91,
    run01 = 92,
    run02 = 93,
    run03 = 94,
    run04 = 95,
    run05 = 96,
    run06 = 97,
    run07 = 98,
    run08 = 99,
    pain101 = 100,
    pain102 = 101,
    pain103 = 102,
    pain104 = 103,
    pain105 = 104,
    pain106 = 105,
    pain107 = 106,
    pain108 = 107,
    pain109 = 108,
    pain110 = 109,
    pain201 = 110,
    pain202 = 111,
    pain203 = 112,
    pain204 = 113,
    pain205 = 114,
    pain206 = 115,
    pain207 = 116,
    pain208 = 117,
    pain209 = 118,
    pain210 = 119,
    duck01 = 120,
    duck02 = 121,
    duck03 = 122,
    duck04 = 123,
    duck05 = 124,
    death101 = 125,
    death102 = 126,
    death103 = 127,
    death104 = 128,
    death105 = 129,
    death106 = 130,
    death107 = 131,
    death108 = 132,
    death109 = 133,
    death110 = 134,
    death111 = 135,
    death112 = 136,
    death113 = 137,
    death114 = 138,
    death115 = 139,
    death116 = 140,
    death117 = 141,
    death118 = 142,
    death119 = 143,
    death120 = 144,
    death201 = 145,
    death202 = 146,
    death203 = 147,
    death204 = 148,
    death205 = 149,
    death206 = 150,
    death207 = 151,
    death208 = 152,
    death209 = 153,
    death210 = 154,
    death211 = 155,
    death212 = 156,
    death213 = 157,
    death214 = 158,
    death215 = 159,
    death216 = 160,
    death217 = 161,
    death218 = 162,
    death219 = 163,
    death220 = 164,
    death221 = 165,
    death222 = 166,
    death223 = 167,
    death224 = 168,
    death225 = 169,
    death301 = 170,
    death302 = 171,
    death303 = 172,
    death304 = 173,
    death305 = 174,
    death306 = 175,
    death307 = 176,
    death308 = 177,
    death309 = 178,
    block01 = 179,
    block02 = 180,
    block03 = 181,
    block04 = 182,
    block05 = 183,
    attak101 = 184,
    attak102 = 185,
    attak103 = 186,
    attak104 = 187,
    attak105 = 188,
    attak106 = 189,
    attak107 = 190,
    attak108 = 191,
    attak109 = 192,
    attak110 = 193,
    attak111 = 194,
    attak112 = 195,
    attak113 = 196,
    attak114 = 197,
    attak115 = 198,
    attak201 = 199,
    attak202 = 200,
    attak203 = 201,
    attak204 = 202,
    attak205 = 203,
    attak206 = 204,
    attak207 = 205,
    attak208 = 206,
}

ENT.Infantry_Frames_Stand = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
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

ENT.Infantry_Move_Stand = movedata{
	ENT.Frames.stand50,
   	ENT.Frames.stand71,
   	ENT.Infantry_Frames_Stand,
    nil
};

ENT.Infantry_Frames_Fidget = mframes{
	{ai_stand, 1, nil},
	{ai_stand, 0, nil},
	{ai_stand, 1, nil},
	{ai_stand, 3, nil},
	{ai_stand, 6, nil},
	{ai_stand, 3, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 1, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 1, nil},
	{ai_stand, 0, nil},
	{ai_stand, -1, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 1, nil},
	{ai_stand, 0, nil},
	{ai_stand, -2, nil},
	{ai_stand, 1, nil},
	{ai_stand, 1, nil},
	{ai_stand, 1, nil},
	{ai_stand, -1, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, -1, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, -1, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 1, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, -1, nil},
	{ai_stand, -1, nil},
	{ai_stand, 0, nil},
	{ai_stand, -3, nil},
	{ai_stand, -2, nil},
	{ai_stand, -3, nil},
	{ai_stand, -3, nil},
	{ai_stand, -2, nil}
};

ENT.Infantry_Move_Fidget = movedata{
	ENT.Frames.stand01,
	ENT.Frames.stand49,
	ENT.Infantry_Frames_Fidget,
	ENT.Stand,
};

ENT.Infantry_Frames_Walk = mframes{
	{ai_walk, 5, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 5, nil},
	{ai_walk, 4, nil},
	{ai_walk, 5, nil},
	{ai_walk, 6, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 5, nil}
};

ENT.Infantry_Move_Walk = movedata{
	ENT.Frames.walk03,
	ENT.Frames.walk14,
	ENT.Infantry_Frames_Walk,
   	nil,
};

ENT.Infantry_Frames_Run = mframes{
	{ai_run, 10, nil},
	{ai_run, 20, nil},
	{ai_run, 5, nil},
	{ai_run, 7, nil},
	{ai_run, 30, nil},
	{ai_run, 35, nil},
	{ai_run, 2, nil},
	{ai_run, 6, nil}
};

ENT.Infantry_Move_Run = movedata{
	ENT.Frames.run01,
	ENT.Frames.run08,
	ENT.Infantry_Frames_Run,
   	nil
};

ENT.Infantry_Frames_Pain1 = mframes{
	{ai_move, -3, nil},
	{ai_move, -2, nil},
	{ai_move, -1, nil},
	{ai_move, -2, nil},
	{ai_move, -1, nil},
	{ai_move, 1, nil},
	{ai_move, -1, nil},
	{ai_move, 1, nil},
	{ai_move, 6, nil},
	{ai_move, 2, nil}
};

ENT.Infantry_Move_Pain1 = movedata{
	ENT.Frames.pain101,
    ENT.Frames.pain110,
    ENT.Infantry_Frames_Pain1,
   	ENT.Run,
};

ENT.Infantry_Frames_Pain2 = mframes{
	{ai_move, -3, nil},
	{ai_move, -3, nil},
	{ai_move, 0, nil},
	{ai_move, -1, nil},
	{ai_move, -2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 5, nil},
	{ai_move, 2, nil}
};

ENT.Infantry_Move_Pain2 = movedata{
	ENT.Frames.pain201,
	ENT.Frames.pain210,
	ENT.Infantry_Frames_Pain2,
	ENT.Run,
};

ENT.Infantry_Frames_Death1 = mframes{
	{ai_move, -4, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -1, nil},
	{ai_move, -4, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -1, nil},
	{ai_move, 3, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, -2, nil},
	{ai_move, 2, nil},
	{ai_move, 2, nil},
	{ai_move, 9, nil},
	{ai_move, 9, nil},
	{ai_move, 5, nil},
	{ai_move, -3, nil},
	{ai_move, -3, nil}
};

ENT.Infantry_Move_Death1 = movedata{
	ENT.Frames.death101,
	ENT.Frames.death120,
	ENT.Infantry_Frames_Death1,
	ENT.Dead,
};

/* Off with his head */
ENT.Infantry_Frames_Death2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 1, nil},
	{ai_move, 5, nil},
	{ai_move, -1, nil},
	{ai_move, 0, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, 4, nil},
	{ai_move, 3, nil},
	{ai_move, 0, nil},
	{ai_move, -2, ENT.InfantryMachineGun},
	{ai_move, -2, ENT.InfantryMachineGun},
	{ai_move, -3, ENT.InfantryMachineGun},
	{ai_move, -1, ENT.InfantryMachineGun},
	{ai_move, -2, ENT.InfantryMachineGun},
	{ai_move, 0, ENT.InfantryMachineGun},
	{ai_move, 2, ENT.InfantryMachineGun},
	{ai_move, 2, ENT.InfantryMachineGun},
	{ai_move, 3, ENT.InfantryMachineGun},
	{ai_move, -10, ENT.InfantryMachineGun},
	{ai_move, -7, ENT.InfantryMachineGun},
	{ai_move, -8, ENT.InfantryMachineGun},
	{ai_move, -6, nil},
	{ai_move, 4, nil},
	{ai_move, 0, nil}
};

ENT.Infantry_Move_Death2 = movedata{
	ENT.Frames.death201,
	ENT.Frames.death225,
   	ENT.Infantry_Frames_Death2,
   	ENT.Dead,
};

ENT.Infantry_Frames_Death3 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -6, nil},
	{ai_move, -11, nil},
	{ai_move, -3, nil},
	{ai_move, -11, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Infantry_Move_Death3 = movedata{
	ENT.Frames.death301,
    ENT.Frames.death309,
   	ENT.Infantry_Frames_Death3,
   	ENT.Dead,
};

ENT.Infantry_Frames_Duck = mframes{
	{ai_move, -2, ENT.DuckDown},
	{ai_move, -5, ENT.DuckHold},
	{ai_move, 3, nil},
	{ai_move, 4, ENT.DuckUp},
	{ai_move, 0, nil}
};

ENT.Infantry_Move_Duck = movedata{
	ENT.Frames.duck01,
	ENT.Frames.duck05,
	ENT.Infantry_Frames_Duck,
	ENT.Run,
};

ENT.Infantry_Frames_Attack1 = mframes{
	{ai_charge, 4, nil},
	{ai_charge, -1, nil},
	{ai_charge, -1, nil},
	{ai_charge, 0, ENT.Cock},
	{ai_charge, -1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 2, nil},
	{ai_charge, -2, nil},
	{ai_charge, -3, nil},
	{ai_charge, 1, ENT.Shoot},
	{ai_charge, 5, nil},
	{ai_charge, -1, nil},
	{ai_charge, -2, nil},
	{ai_charge, -3, nil}
};

ENT.Infantry_Move_Attack1 = movedata{
	ENT.Frames.attak101,
    ENT.Frames.attak115,
	ENT.Infantry_Frames_Attack1,
   	ENT.Run,
};

ENT.Infantry_Frames_Attack2 = mframes{
	{ai_charge, 3, nil},
	{ai_charge, 6, nil},
	{ai_charge, 0, ENT.Swing},
	{ai_charge, 8, nil},
	{ai_charge, 5, nil},
	{ai_charge, 8, ENT.Smack},
	{ai_charge, 6, nil},
	{ai_charge, 3, nil},
};

ENT.Infantry_Move_Attack2 = movedata{
	ENT.Frames.attak201,
    ENT.Frames.attak208,
	ENT.Infantry_Frames_Attack2,
	ENT.Run,
};