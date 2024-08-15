module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Gunner"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/gunner/tris.md2"
ENT.StartHealth = 175
ENT.GibHealth = -70
ENT.SpawnHeightOffset = 24

ENT.Sound_Idle = Sound("quake2/gunner/gunidle1.wav")
ENT.Sound_Death = Sound("quake2/gunner/death1.wav")
ENT.Sound_Pain = {
    Sound("quake2/gunner/gunpain2.wav"),
    Sound("quake2/gunner/gunpain1.wav"),
}
ENT.Sound_Cock = Sound("quake2/gunner/gunatck1.wav")
ENT.Sound_Attack = Sound("quake2/gunner/gunatck2.wav")
ENT.Sound_Attack2 = Sound("quake2/gunner/gunatck3.wav")
ENT.Sound_Sight = Sound("quake2/gunner/sight1.wav")
ENT.Sound_Search = Sound("quake2/gunner/gunsrch1.wav")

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
        self.info.search = self.Search
        self.info.scale = 1.15

		self.info.stand(self)
		walkmonster_start(self)

        self.pain = self.GunnerPain
        self.die = self.GunnerDie
        self.mass = 200
	end

end

function ENT:IdleSound()

    self:DoSound(self.Sound_Idle)

end

function ENT:Fidget()

    if IsValid(self.enemy) then return end
    if HasFlagAI( self, AI_STAND_GROUND ) then return end
    if math.random() <= 0.05 then
        self.info.currentmove = self.Gunner_Move_Fidget
    end

end

function ENT:Stand()

    self.info.currentmove = self.Gunner_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Gunner_Move_Walk

end

function ENT:Dodge()

    if not IsValid(attacker) then return end

	local r = math.random()
	if r > 0.25 then return end

	if not IsValid(self.enemy) then
		self.enemy = attacker
		ai_found_target(self)
	end

    self.info.currentmove = self.Gunner_Move_Duck

end

function ENT:Attack()

    -- For debug, always shoot grenade
    --[[if true then
        self.info.currentmove = self.Gunner_Move_Attack_Grenade
        return
    end]]

    if ai_range(self, self.enemy) == RANGE_MELEE then

        self.info.currentmove = self.Gunner_Move_Attack_Chain
    
    else

        if math.random() <= 0.5 then
            self.info.currentmove = self.Gunner_Move_Attack_Grenade
        else
            self.info.currentmove = self.Gunner_Move_Attack_Chain
        end

    end

end

function ENT:Sight()

    self:DoSound(self.Sound_Sight)

end

function ENT:Run()

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Gunner_Move_Stand

    else

        self.info.currentmove = self.Gunner_Move_Run

    end

end

function ENT:Search()

    self:DoSound(self.Sound_Search)

end

function ENT:Cock()

    self:DoSound(self.Sound_Cock)

end

function ENT:Shoot()

    local flash_number = MZ2_GUNNER_MACHINEGUN_1 + (self:GetFrame() - self.Frames.attak216)
    local start = M_MuzzlePos(self, flash_number)
    forward = self:GetAngles():Forward()

    if IsValid(self.enemy) then

        local target = Vector(self.enemy:GetPos())
        target = target + self.enemy.velocity * -0.2
        target.z = target.z + self.enemy.viewheight

        forward = (target - start):GetNormalized()

    end

    monster_fire_bullet(self, start, forward, 3, 4, 300, 500, flash_number)

end

function ENT:ShootGrenade()

    local frame = self:GetFrame()
    local flash_number = 0
    if frame == self.Frames.attak105 then
        flash_number = MZ2_GUNNER_GRENADE_1
    elseif frame == self.Frames.attak108 then
        flash_number = MZ2_GUNNER_GRENADE_2
    elseif frame == self.Frames.attak111 then
        flash_number = MZ2_GUNNER_GRENADE_3
    else
        flash_number = MZ2_GUNNER_GRENADE_4
    end

    local start, forward = M_MuzzlePos(self, flash_number)
    forward:Rotate( Angle(0,-5,0) )
    monster_fire_grenade( self, start, forward, 50, 600, flash_number )

end

function ENT:ShootChain()

    self.info.currentmove = self.Gunner_Move_Fire_Chain

end

function ENT:RefireChain()

    if IsValid(self.enemy) and self.enemy:Health() > 0 then

        if ai_visible(self, self.enemy) then

            if math.random() <= 0.5 then
                self.info.currentmove = self.Gunner_Move_Fire_Chain
                return
            end

        end

    end

    self.info.currentmove = self.Gunner_Move_EndFire_Chain

end

function ENT:GunnerPain(other, dmg) 

    if level.time < self.pain_debounce_time then
        return
    end

    self.pain_debounce_time = level.time + 3

    self:DoSound(self.Sound_Pain)

    if self:Skill() == SKILL_HARDPLUS then return end

    local damage = dmg:GetDamage()
    if damage <= 10 then
        self.info.currentmove = self.Gunner_Move_Pain3
    elseif damage <= 25 then
        self.info.currentmove = self.Gunner_Move_Pain2
    else
        self.info.currentmove = self.Gunner_Move_Pain1
    end

end

function ENT:GunnerDie(other, dmg) 

	if self:Health() <= self.GibHealth and false then
		self:DoSound( self.Sound_Gib )

		-- throw gibs here
		return
	end

    if self.deadflag == DEAD_DEAD then return end

    self.deadflag = DEAD_DEAD
	self.takedamage = DAMAGE_YES

    self:DoSound( self.Sound_Death )
    self.info.currentmove = self.Gunner_Move_Death

end

function ENT:Dead()

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    self:SetFlagSV(SVF_DEADMONSTER)
    M_FlyCheck(self)

end

function ENT:DuckDown()

	if HasFlagAI(self, AI_DUCKED) then return end

	SetFlagAI(self, AI_DUCKED)

    if self:Skill() >= SKILL_HARD then

        if math.random() > 0.5 then self:ShootGrenade() end

    end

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
    stand01 = 0,
    stand02 = 1,
    stand03 = 2,
    stand04 = 3,
    stand05 = 4,
    stand06 = 5,
    stand07 = 6,
    stand08 = 7,
    stand09 = 8,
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
    walk01 = 70,
    walk02 = 71,
    walk03 = 72,
    walk04 = 73,
    walk05 = 74,
    walk06 = 75,
    walk07 = 76,
    walk08 = 77,
    walk09 = 78,
    walk10 = 79,
    walk11 = 80,
    walk12 = 81,
    walk13 = 82,
    walk14 = 83,
    walk15 = 84,
    walk16 = 85,
    walk17 = 86,
    walk18 = 87,
    walk19 = 88,
    walk20 = 89,
    walk21 = 90,
    walk22 = 91,
    walk23 = 92,
    walk24 = 93,
    run01 = 94,
    run02 = 95,
    run03 = 96,
    run04 = 97,
    run05 = 98,
    run06 = 99,
    run07 = 100,
    run08 = 101,
    runs01 = 102,
    runs02 = 103,
    runs03 = 104,
    runs04 = 105,
    runs05 = 106,
    runs06 = 107,
    attak101 = 108,
    attak102 = 109,
    attak103 = 110,
    attak104 = 111,
    attak105 = 112,
    attak106 = 113,
    attak107 = 114,
    attak108 = 115,
    attak109 = 116,
    attak110 = 117,
    attak111 = 118,
    attak112 = 119,
    attak113 = 120,
    attak114 = 121,
    attak115 = 122,
    attak116 = 123,
    attak117 = 124,
    attak118 = 125,
    attak119 = 126,
    attak120 = 127,
    attak121 = 128,
    attak201 = 129,
    attak202 = 130,
    attak203 = 131,
    attak204 = 132,
    attak205 = 133,
    attak206 = 134,
    attak207 = 135,
    attak208 = 136,
    attak209 = 137,
    attak210 = 138,
    attak211 = 139,
    attak212 = 140,
    attak213 = 141,
    attak214 = 142,
    attak215 = 143,
    attak216 = 144,
    attak217 = 145,
    attak218 = 146,
    attak219 = 147,
    attak220 = 148,
    attak221 = 149,
    attak222 = 150,
    attak223 = 151,
    attak224 = 152,
    attak225 = 153,
    attak226 = 154,
    attak227 = 155,
    attak228 = 156,
    attak229 = 157,
    attak230 = 158,
    pain101 = 159,
    pain102 = 160,
    pain103 = 161,
    pain104 = 162,
    pain105 = 163,
    pain106 = 164,
    pain107 = 165,
    pain108 = 166,
    pain109 = 167,
    pain110 = 168,
    pain111 = 169,
    pain112 = 170,
    pain113 = 171,
    pain114 = 172,
    pain115 = 173,
    pain116 = 174,
    pain117 = 175,
    pain118 = 176,
    pain201 = 177,
    pain202 = 178,
    pain203 = 179,
    pain204 = 180,
    pain205 = 181,
    pain206 = 182,
    pain207 = 183,
    pain208 = 184,
    pain301 = 185,
    pain302 = 186,
    pain303 = 187,
    pain304 = 188,
    pain305 = 189,
    death01 = 190,
    death02 = 191,
    death03 = 192,
    death04 = 193,
    death05 = 194,
    death06 = 195,
    death07 = 196,
    death08 = 197,
    death09 = 198,
    death10 = 199,
    death11 = 200,
    duck01 = 201,
    duck02 = 202,
    duck03 = 203,
    duck04 = 204,
    duck05 = 205,
    duck06 = 206,
    duck07 = 207,
    duck08 = 208,
}

ENT.Gunner_Frames_Fidget = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.IdleSound},
	{ai_stand, 0, nil},

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},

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

ENT.Gunner_Move_Fidget = movedata{
	ENT.Frames.stand31,
    ENT.Frames.stand70,
	ENT.Gunner_Frames_Fidget,
   	ENT.Stand,
};

ENT.Gunner_Frames_Stand = mframes{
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

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Fidget}
};

ENT.Gunner_Move_Stand = movedata{
	ENT.Frames.stand01,
    ENT.Frames.stand30,
	ENT.Gunner_Frames_Stand,
   	nil,
};

ENT.Gunner_Frames_Walk = mframes{
	{ai_walk, 0, nil},
	{ai_walk, 3, nil},
	{ai_walk, 4, nil},
	{ai_walk, 5, nil},
	{ai_walk, 7, nil},
	{ai_walk, 2, nil},
	{ai_walk, 6, nil},
	{ai_walk, 4, nil},
	{ai_walk, 2, nil},
	{ai_walk, 7, nil},
	{ai_walk, 5, nil},
	{ai_walk, 7, nil},
	{ai_walk, 4, nil}
};

ENT.Gunner_Move_Walk = movedata{
	ENT.Frames.walk07,
    ENT.Frames.walk19,
	ENT.Gunner_Frames_Walk,
   	nil,
};

ENT.Gunner_Frames_Run = mframes{
	{ai_run, 26, nil},
	{ai_run, 9, nil},
	{ai_run, 9, nil},
	{ai_run, 9, nil},
	{ai_run, 15, nil},
	{ai_run, 10, nil},
	{ai_run, 13, nil},
	{ai_run, 6, nil}
};

ENT.Gunner_Move_Run = movedata{
	ENT.Frames.run01,
    ENT.Frames.run08,
	ENT.Gunner_Frames_Run,
   	nil,
};

ENT.Gunner_Frames_RunAndShoot = mframes{
	{ai_run, 32, nil},
	{ai_run, 15, nil},
	{ai_run, 10, nil},
	{ai_run, 18, nil},
	{ai_run, 8, nil},
	{ai_run, 20, nil}
};

ENT.Gunner_Move_RunAndShoot = movedata{
	ENT.Frames.runs01,
    ENT.Frames.runs06,
	ENT.Gunner_Frames_RunAndShoot,
   	nil,
};

ENT.Gunner_Frames_Pain3 = mframes{
	{ai_move, -3, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, 1, nil}
};

ENT.Gunner_Move_Pain3 = movedata{
	ENT.Frames.pain301,
    ENT.Frames.pain305,
	ENT.Gunner_Frames_Pain3,
   	ENT.Run,
};

ENT.Gunner_Frames_Pain2 = mframes{
	{ai_move, -2, nil},
	{ai_move, 11, nil},
	{ai_move, 6, nil},
	{ai_move, 2, nil},
	{ai_move, -1, nil},
	{ai_move, -7, nil},
	{ai_move, -2, nil},
	{ai_move, -7, nil}
};

ENT.Gunner_Move_Pain2 = movedata{
	ENT.Frames.pain201,
    ENT.Frames.pain208,
	ENT.Gunner_Frames_Pain2,
   	ENT.Run,
};

ENT.Gunner_Frames_Pain1 = mframes{
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, -5, nil},
	{ai_move, 3, nil},
	{ai_move, -1, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, 2, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, -2, nil},
	{ai_move, -2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Gunner_Move_Pain1 = movedata{
	ENT.Frames.pain101,
    ENT.Frames.pain118,
	ENT.Gunner_Frames_Pain1,
   	ENT.Run,
};

ENT.Gunner_Frames_Death = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -7, nil},
	{ai_move, -3, nil},
	{ai_move, -5, nil},
	{ai_move, 8, nil},
	{ai_move, 6, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Gunner_Move_Death = movedata{
	ENT.Frames.death01,
    ENT.Frames.death11,
	ENT.Gunner_Frames_Death,
   	ENT.Dead,
};

ENT.Gunner_Frames_Duck = mframes{
	{ai_move, 1, ENT.DuckDown},
	{ai_move, 1, nil},
	{ai_move, 1, ENT.DuckHold},
	{ai_move, 0, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, 0, ENT.DuckUp},
	{ai_move, -1, nil}
};

ENT.Gunner_Move_Duck = movedata{
	ENT.Frames.duck01,
    ENT.Frames.duck08,
	ENT.Gunner_Frames_Duck,
   	ENT.Run,
};

ENT.Gunner_Frames_Attack_Chain = mframes{
	{ai_charge, 0, ENT.Cock},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Gunner_Move_Attack_Chain = movedata{
	ENT.Frames.attak209,
    ENT.Frames.attak215,
	ENT.Gunner_Frames_Attack_Chain,
   	ENT.ShootChain,
};

ENT.Gunner_Frames_Fire_Chain = mframes{
	{ai_charge, 0, ENT.Shoot},
	{ai_charge, 0, ENT.Shoot},
	{ai_charge, 0, ENT.Shoot},
	{ai_charge, 0, ENT.Shoot},
	{ai_charge, 0, ENT.Shoot},
	{ai_charge, 0, ENT.Shoot},
	{ai_charge, 0, ENT.Shoot},
	{ai_charge, 0, ENT.Shoot}
};

ENT.Gunner_Move_Fire_Chain = movedata{
	ENT.Frames.attak216,
    ENT.Frames.attak223,
	ENT.Gunner_Frames_Fire_Chain,
   	ENT.RefireChain,
};

ENT.Gunner_Frames_EndFire_Chain = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Gunner_Move_EndFire_Chain = movedata{
	ENT.Frames.attak224,
    ENT.Frames.attak230,
	ENT.Gunner_Frames_EndFire_Chain,
   	ENT.Run,
};

ENT.Gunner_Frames_Attack_Grenade = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.ShootGrenade},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.ShootGrenade},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.ShootGrenade},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.ShootGrenade},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Gunner_Move_Attack_Grenade = movedata{
	ENT.Frames.attak101,
    ENT.Frames.attak121,
	ENT.Gunner_Frames_Attack_Grenade,
   	ENT.Run,
};