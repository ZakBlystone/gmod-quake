module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Tank"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/tank/tris.md2"
ENT.StartHealth = 750
ENT.GibHealth = -200
ENT.SpawnHeightOffset = 16

ENT.Sound_Idle = Sound("quake2/tank/tnkidle1.wav")
ENT.Sound_Pain = Sound("quake2/tank/tnkpain2.wav")
ENT.Sound_Death = Sound("quake2/tank/death.wav")
ENT.Sound_Step = Sound("quake2/tank/step.wav")
ENT.Sound_Windup = Sound("quake2/tank/tnkatck4.wav")
ENT.Sound_Strike = Sound("quake2/tank/tnkatck5.wav")
ENT.Sound_Sight = Sound("quake2/tank/sight1.wav")
ENT.Sound_Thud = Sound("quake2/tank/tnkdeth2.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-32,-32,-16), Vector(32,32,72), MOVETYPE_STEP )
        self.die = self.TankDie
        self.pain = self.TankPain
        self.mass = 400

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.dodge = nil
        self.info.attack = self.Attack
        self.info.melee = nil
        self.info.sight = self.Sight
        self.info.idle = self.Idle

        self.info.currentmove = self.Tank_Move_Stand
        walkmonster_start(self)

    end

end

function ENT:Stand() 

    self.info.currentmove = self.Tank_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Tank_Move_Walk

end

function ENT:Run()

    if IsValid(self.enemy) and self.enemy.client then
        SetFlagAI(self, AI_BRUTAL)
    else
        ClearFlagAI(self, AI_BRUTAL)
    end

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Tank_Move_Stand

    else

        self.info.currentmove = self.Tank_Move_Run

    end

end

function ENT:Attack()

    if self.enemy:Health() < 0 then
        self.info.currentmove = self.Tank_Move_Attack_Strike
        ClearFlagAI(self, AI_BRUTAL)
        return
    end

    local vec = self.enemy:GetPos() - self:GetPos()
    local range = vec:Length()
    local r = math.random()

    if range <= 125 then
        if r < 0.4 then
            self.info.currentmove = self.Tank_Move_Attack_Chain
        else
            self.info.currentmove = self.Tank_Move_Attack_Blast
        end
    elseif range <= 250 then
        if r < 0.5 then
            self.info.currentmove = self.Tank_Move_Attack_Chain
        else
            self.info.currentmove = self.Tank_Move_Attack_Blast
        end
    else
        if r < 0.33 then
            self.info.currentmove = self.Tank_Move_Attack_Chain
        elseif r < 0.66 then
            self.info.currentmove = self.Tank_Move_Attack_Pre_Rocket
            self.pain_debounce_time = level.time + 5
        else
            self.info.currentmove = self.Tank_Move_Attack_Blast
        end
    end

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight, CHAN_AUTO )

end

function ENT:Idle()

    self:DoSound( self.Sound_Idle, CHAN_AUTO )

end

function ENT:TankDie(other, dmg)

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self:DoSound( self.Sound_Death )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    self.info.currentmove = self.Tank_Move_Death

end

function ENT:TankPain(other, dmg)

    local damage = dmg:GetDamage()
    if damage <= 10 then return end
    if level.time < self.pain_debounce_time then
        return
    end

    if damage <= 30 and math.random() > 0.2 then return end

    local frame = self:GetFrame()
    local skill = session_get().skill
    if skill >= SKILL_HARD then

        if frame >= self.Frames.attak301 and frame <= self.Frames.attak330 then
            return
        end
        if frame >= self.Frames.attak101 and frame <= self.Frames.attak116 then
            return
        end

    end

	self.pain_debounce_time = level.time + 3

    self:DoSound( self.Sound_Pain, CHAN_VOICE )

    if self:Skill() == SKILL_HARDPLUS then return end

    if damage <= 30 then
        self.info.currentmove = self.Tank_Move_Pain1
    elseif damage <= 60 then
        self.info.currentmove = self.Tank_Move_Pain2
    else
        self.info.currentmove = self.Tank_Move_Pain3
    end

end

function ENT:TankDead()

    self:InitBox( Vector(-16,-16,-16), Vector(16,16,0), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
    self.nextthink = 0

end

function ENT:TankWindup()

    self:DoSound( self.Sound_Windup, CHAN_AUTO )

end

function ENT:TankBlaster()

    if not IsValid(self.enemy) then return end

    local frame = self:GetFrame()
    local flash_number = 0

    if frame == self.Frames.attack110 then
        flash_number = MZ2_TANK_BLASTER_1
    elseif frame == self.Frames.attack113 then
        flash_number = MZ2_TANK_BLASTER_2
    else
        flash_number = MZ2_TANK_BLASTER_3
    end

    local start, forward = M_MuzzlePos(self, flash_number )
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight

    local dir = (endpos - start)
    dir:Normalize()

    monster_fire_blaster(self, start, dir, 30, 800, flash_number, EF_BLASTER)

end

local shoot_angles = Angle()
function ENT:TankMachineGun()

    if not IsValid(self.enemy) then return end

    local frame = self:GetFrame()
    local flash_number = MZ2_TANK_MACHINEGUN_1 + (frame - self.Frames.attak406)

    local start, forward = M_MuzzlePos(self, flash_number )

    if IsValid(self.enemy) then
        local endpos = Vector(self.enemy:GetPos())
        endpos.z = endpos.z + self.enemy.viewheight
        local dir = (endpos - start)
        dir:Normalize()
        shoot_angles.p = dir:Angle().p
    else
        shoot_angles.p = 0
    end

    if frame <= self.Frames.attak415 then
        shoot_angles.y = self:GetAngles().y - 8 * (frame - self.Frames.attak411)
    else
        shoot_angles.y = self:GetAngles().y + 8 * (frame - self.Frames.attak419)
    end

    shoot_angles.r = 0

    local forward = shoot_angles:Forward()

    monster_fire_bullet(self, start, forward, 20, 4, DEFAULT_BULLET_HSPREAD, DEFAULT_BULLET_VSPREAD, flash_number)

end

function ENT:TankPostStrike()

    self.enemy = nil
    self:Run()

end

function ENT:TankRocket()

    if not IsValid(self.enemy) then return end

    local frame = self:GetFrame()
    local flash_number = 0

    if frame == self.Frames.attack324 then
        flash_number = MZ2_TANK_ROCKET_1
    elseif frame == self.Frames.attack327 then
        flash_number = MZ2_TANK_ROCKET_2
    else
        flash_number = MZ2_TANK_ROCKET_3
    end

    local start, forward = M_MuzzlePos(self, flash_number )
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight

    local dir = (endpos - start)
    dir:Normalize()

    monster_fire_rocket(self, start, dir, 50, 550, flash_number, EF_BLASTER)

end

function ENT:TankDoAttackRocket()

    self.info.currentmove = self.Tank_Move_Attack_Fire_Rocket

end

function ENT:TankRefireBlaster()

    local skill = session_get().skill
    if skill >= SKILL_HARD then
        if IsValid(self.enemy) and self.enemy:Health() > 0 and ai_visible(self, self.enemy) then
            if math.random() <= 0.6 then
                self.info.currentmove = self.Tank_Move_Attack_Blast
                return
            end
        end
    end

    self.info.currentmove = self.Tank_Move_Attack_Post_Blast

end

function ENT:TankRefireRocket()

    local skill = session_get().skill
    if skill >= SKILL_HARD then
        if IsValid(self.enemy) and self.enemy:Health() > 0 and ai_visible(self, self.enemy) then
            if math.random() <= 0.4 then
                self.info.currentmove = self.Tank_Move_Attack_Fire_Rocket
                return
            end
        end
    end

    self.info.currentmove = self.Tank_Move_Attack_Post_Rocket

end

function ENT:TankFootstep()

    self:DoSound( self.Sound_Step, CHAN_AUTO )

end

function ENT:TankThud()

    self:DoSound( self.Sound_Thud, CHAN_AUTO )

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
    walk01 = 30,
    walk02 = 31,
    walk03 = 32,
    walk04 = 33,
    walk05 = 34,
    walk06 = 35,
    walk07 = 36,
    walk08 = 37,
    walk09 = 38,
    walk10 = 39,
    walk11 = 40,
    walk12 = 41,
    walk13 = 42,
    walk14 = 43,
    walk15 = 44,
    walk16 = 45,
    walk17 = 46,
    walk18 = 47,
    walk19 = 48,
    walk20 = 49,
    walk21 = 50,
    walk22 = 51,
    walk23 = 52,
    walk24 = 53,
    walk25 = 54,
    attak101 = 55,
    attak102 = 56,
    attak103 = 57,
    attak104 = 58,
    attak105 = 59,
    attak106 = 60,
    attak107 = 61,
    attak108 = 62,
    attak109 = 63,
    attak110 = 64,
    attak111 = 65,
    attak112 = 66,
    attak113 = 67,
    attak114 = 68,
    attak115 = 69,
    attak116 = 70,
    attak117 = 71,
    attak118 = 72,
    attak119 = 73,
    attak120 = 74,
    attak121 = 75,
    attak122 = 76,
    attak201 = 77,
    attak202 = 78,
    attak203 = 79,
    attak204 = 80,
    attak205 = 81,
    attak206 = 82,
    attak207 = 83,
    attak208 = 84,
    attak209 = 85,
    attak210 = 86,
    attak211 = 87,
    attak212 = 88,
    attak213 = 89,
    attak214 = 90,
    attak215 = 91,
    attak216 = 92,
    attak217 = 93,
    attak218 = 94,
    attak219 = 95,
    attak220 = 96,
    attak221 = 97,
    attak222 = 98,
    attak223 = 99,
    attak224 = 100,
    attak225 = 101,
    attak226 = 102,
    attak227 = 103,
    attak228 = 104,
    attak229 = 105,
    attak230 = 106,
    attak231 = 107,
    attak232 = 108,
    attak233 = 109,
    attak234 = 110,
    attak235 = 111,
    attak236 = 112,
    attak237 = 113,
    attak238 = 114,
    attak301 = 115,
    attak302 = 116,
    attak303 = 117,
    attak304 = 118,
    attak305 = 119,
    attak306 = 120,
    attak307 = 121,
    attak308 = 122,
    attak309 = 123,
    attak310 = 124,
    attak311 = 125,
    attak312 = 126,
    attak313 = 127,
    attak314 = 128,
    attak315 = 129,
    attak316 = 130,
    attak317 = 131,
    attak318 = 132,
    attak319 = 133,
    attak320 = 134,
    attak321 = 135,
    attak322 = 136,
    attak323 = 137,
    attak324 = 138,
    attak325 = 139,
    attak326 = 140,
    attak327 = 141,
    attak328 = 142,
    attak329 = 143,
    attak330 = 144,
    attak331 = 145,
    attak332 = 146,
    attak333 = 147,
    attak334 = 148,
    attak335 = 149,
    attak336 = 150,
    attak337 = 151,
    attak338 = 152,
    attak339 = 153,
    attak340 = 154,
    attak341 = 155,
    attak342 = 156,
    attak343 = 157,
    attak344 = 158,
    attak345 = 159,
    attak346 = 160,
    attak347 = 161,
    attak348 = 162,
    attak349 = 163,
    attak350 = 164,
    attak351 = 165,
    attak352 = 166,
    attak353 = 167,
    attak401 = 168,
    attak402 = 169,
    attak403 = 170,
    attak404 = 171,
    attak405 = 172,
    attak406 = 173,
    attak407 = 174,
    attak408 = 175,
    attak409 = 176,
    attak410 = 177,
    attak411 = 178,
    attak412 = 179,
    attak413 = 180,
    attak414 = 181,
    attak415 = 182,
    attak416 = 183,
    attak417 = 184,
    attak418 = 185,
    attak419 = 186,
    attak420 = 187,
    attak421 = 188,
    attak422 = 189,
    attak423 = 190,
    attak424 = 191,
    attak425 = 192,
    attak426 = 193,
    attak427 = 194,
    attak428 = 195,
    attak429 = 196,
    pain101 = 197,
    pain102 = 198,
    pain103 = 199,
    pain104 = 200,
    pain201 = 201,
    pain202 = 202,
    pain203 = 203,
    pain204 = 204,
    pain205 = 205,
    pain301 = 206,
    pain302 = 207,
    pain303 = 208,
    pain304 = 209,
    pain305 = 210,
    pain306 = 211,
    pain307 = 212,
    pain308 = 213,
    pain309 = 214,
    pain310 = 215,
    pain311 = 216,
    pain312 = 217,
    pain313 = 218,
    pain314 = 219,
    pain315 = 220,
    pain316 = 221,
    death101 = 222,
    death102 = 223,
    death103 = 224,
    death104 = 225,
    death105 = 226,
    death106 = 227,
    death107 = 228,
    death108 = 229,
    death109 = 230,
    death110 = 231,
    death111 = 232,
    death112 = 233,
    death113 = 234,
    death114 = 235,
    death115 = 236,
    death116 = 237,
    death117 = 238,
    death118 = 239,
    death119 = 240,
    death120 = 241,
    death121 = 242,
    death122 = 243,
    death123 = 244,
    death124 = 245,
    death125 = 246,
    death126 = 247,
    death127 = 248,
    death128 = 249,
    death129 = 250,
    death130 = 251,
    death131 = 252,
    death132 = 253,
    recln101 = 254,
    recln102 = 255,
    recln103 = 256,
    recln104 = 257,
    recln105 = 258,
    recln106 = 259,
    recln107 = 260,
    recln108 = 261,
    recln109 = 262,
    recln110 = 263,
    recln111 = 264,
    recln112 = 265,
    recln113 = 266,
    recln114 = 267,
    recln115 = 268,
    recln116 = 269,
    recln117 = 270,
    recln118 = 271,
    recln119 = 272,
    recln120 = 273,
    recln121 = 274,
    recln122 = 275,
    recln123 = 276,
    recln124 = 277,
    recln125 = 278,
    recln126 = 279,
    recln127 = 280,
    recln128 = 281,
    recln129 = 282,
    recln130 = 283,
    recln131 = 284,
    recln132 = 285,
    recln133 = 286,
    recln134 = 287,
    recln135 = 288,
    recln136 = 289,
    recln137 = 290,
    recln138 = 291,
    recln139 = 292,
    recln140 = 293,
}

ENT.Tank_Frames_Stand = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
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

ENT.Tank_Move_Stand = movedata{
	ENT.Frames.stand01,
   	ENT.Frames.stand30,
   	ENT.Tank_Frames_Stand,
   	nil
};

ENT.Tank_Frames_Start_Walk = mframes{
	{ai_walk, 0, nil},
	{ai_walk, 6, nil},
	{ai_walk, 6, nil},
	{ai_walk, 11, ENT.TankFootstep}
};

ENT.Tank_Move_Start_Walk = movedata{
	ENT.Frames.walk01,
	ENT.Frames.walk04,
   	ENT.Tank_Frames_Start_Walk,
   	ENT.Walk,
};

ENT.Tank_Frames_Walk = mframes{
	{ai_walk, 4, nil},
	{ai_walk, 5, nil},
	{ai_walk, 3, nil},
	{ai_walk, 2, nil},
	{ai_walk, 5, nil},
	{ai_walk, 5, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, ENT.TankFootstep},
	{ai_walk, 3, nil},
	{ai_walk, 5, nil},
	{ai_walk, 4, nil},
	{ai_walk, 5, nil},
	{ai_walk, 7, nil},
	{ai_walk, 7, nil},
	{ai_walk, 6, nil},
	{ai_walk, 6, ENT.TankFootstep}
};

ENT.Tank_Move_Walk = movedata{
	ENT.Frames.walk05,
	ENT.Frames.walk20,
	ENT.Tank_Frames_Walk,
   	nil
};

ENT.Tank_Frames_Stop_Walk = mframes{
	{ai_walk, 3, nil},
	{ai_walk, 3, nil},
	{ai_walk, 2, nil},
	{ai_walk, 2, nil},
	{ai_walk, 4, ENT.TankFootstep}
};

ENT.Tank_Move_Stop_Walk = movedata{
	ENT.Frames.walk21,
   	ENT.Frames.walk25,
	ENT.Tank_Frames_Stop_Walk,
   	ENT.Stand,
};

ENT.Tank_Frames_Start_Run = mframes{
	{ai_run, 0, nil},
	{ai_run, 6, nil},
	{ai_run, 6, nil},
	{ai_run, 11, ENT.TankFootstep}
};

ENT.Tank_Move_Start_Run = movedata{
	ENT.Frames.walk01,
   	ENT.Frames.walk04,
   	ENT.Tank_Frames_Start_Run,
	ENT.Run
};

ENT.Tank_Frames_Run = mframes{
	{ai_run, 4, nil},
	{ai_run, 5, nil},
	{ai_run, 3, nil},
	{ai_run, 2, nil},
	{ai_run, 5, nil},
	{ai_run, 5, nil},
	{ai_run, 4, nil},
	{ai_run, 4, ENT.TankFootstep},
	{ai_run, 3, nil},
	{ai_run, 5, nil},
	{ai_run, 4, nil},
	{ai_run, 5, nil},
	{ai_run, 7, nil},
	{ai_run, 7, nil},
	{ai_run, 6, nil},
	{ai_run, 6, ENT.TankFootstep}
};

ENT.Tank_Move_Run = movedata{
	ENT.Frames.walk05,
   	ENT.Frames.walk20,
   	ENT.Tank_Frames_Run,
   	nil
};

ENT.Tank_Frames_Stop_run = mframes{
	{ai_run, 3, nil},
	{ai_run, 3, nil},
	{ai_run, 2, nil},
	{ai_run, 2, nil},
	{ai_run, 4, ENT.TankFootstep}
};

ENT.Tank_Move_Stop_Run = movedata{
	ENT.Frames.walk21,
   	ENT.Frames.walk25,
   	ENT.Tank_Frames_Stop_run,
   	ENT.Walk
};

ENT.Tank_Frames_Pain1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Tank_Move_Pain1 = movedata{
	ENT.Frames.pain101,
   	ENT.Frames.pain104,
   	ENT.Tank_Frames_Pain1,
   	ENT.Run
};

ENT.Tank_Frames_Pain2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Tank_Move_Pain2 = movedata{
	ENT.Frames.pain201,
   	ENT.Frames.pain205,
   	ENT.Tank_Frames_Pain2,
   	ENT.Run
};

ENT.Tank_Frames_Pain3 = mframes{
	{ai_move, -7, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 3, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, tank_footstep}
};

ENT.Tank_Move_Pain3 = movedata{
	ENT.Frames.pain301,
	ENT.Frames.pain316,
	ENT.Tank_Frames_Pain3,
	ENT.Run
};

ENT.Tank_Frames_Attack_Blast = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, -1, nil},
	{ai_charge, -2, nil},
	{ai_charge, -1, nil},
	{ai_charge, -1, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.TankBlaster},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.TankBlaster},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.TankBlaster}
};

ENT.Tank_Move_Attack_Blast = movedata{
	ENT.Frames.attak101,
	ENT.Frames.attak116,
	ENT.Tank_Frames_Attack_Blast,
	ENT.TankRefireBlaster
};

ENT.Tank_Frames_Reattack_Blast = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.TankBlaster},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.TankBlaster}
};

ENT.Tank_Move_Reattack_Blast = movedata{
	ENT.Frames.attak111,
	ENT.Frames.attak116,
	ENT.Tank_Frames_Reattack_Blast,
	ENT.TankRefireBlaster
};

ENT.Tank_Frames_Attack_Post_Blast = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 3, nil},
	{ai_move, 2, nil},
	{ai_move, -2, ENT.TankFootstep}
};

ENT.Tank_Move_Attack_Post_Blast = movedata{
	ENT.Frames.attak117,
	ENT.Frames.attak122,
	ENT.Tank_Frames_Attack_Post_Blast,
	ENT.Run
};

ENT.Tank_Frames_Attack_Strike = mframes{
	{ai_move, 3, nil},
	{ai_move, 2, nil},
	{ai_move, 2, nil},
	{ai_move, 1, nil},
	{ai_move, 6, nil},
	{ai_move, 7, nil},
	{ai_move, 9, ENT.TankFootstep},
	{ai_move, 2, nil},
	{ai_move, 1, nil},
	{ai_move, 2, nil},
	{ai_move, 2, ENT.TankFootstep},
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -2, nil},
	{ai_move, -2, nil},
	{ai_move, 0, ENT.TankWindup},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.TankStrike},
	{ai_move, 0, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -3, nil},
	{ai_move, -10, nil},
	{ai_move, -10, nil},
	{ai_move, -2, nil},
	{ai_move, -3, nil},
	{ai_move, -2, ENT.TankFootstep}
};

ENT.Tank_Move_Attack_Strike = movedata{
	ENT.Frames.attak201,
   	ENT.Frames.attak238,
   	ENT.Tank_Frames_Attack_Strike,
   	ENT.TankPostStrike,
};

ENT.Tank_Frames_Attack_Pre_Rocket = mframes{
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
	{ai_charge, 1, nil},
	{ai_charge, 2, nil},
	{ai_charge, 7, nil},
	{ai_charge, 7, nil},
	{ai_charge, 7, ENT.TankFootstep},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},

	{ai_charge, -3, nil}
};

ENT.Tank_Move_Attack_Pre_Rocket = movedata{
	ENT.Frames.attak301,
	ENT.Frames.attak321,
	ENT.Tank_Frames_Attack_Pre_Rocket,
	ENT.TankDoAttackRocket,
};

ENT.Tank_Frames_Attack_Fire_Rocket = mframes{
	{ai_charge, -3, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.TankRocket},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.TankRocket},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, -1, ENT.TankRocket}
};

ENT.Tank_Move_Attack_Fire_Rocket = movedata{
	ENT.Frames.attak322,
	ENT.Frames.attak330,
	ENT.Tank_Frames_Attack_Fire_Rocket,
	ENT.TankRefireRocket
};

ENT.Tank_Frames_Attack_Post_Rocket = mframes{
	{ai_charge, 0, nil},
	{ai_charge, -1, nil},
	{ai_charge, -1, nil},
	{ai_charge, 0, nil},
	{ai_charge, 2, nil},
	{ai_charge, 3, nil},
	{ai_charge, 4, nil},
	{ai_charge, 2, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},

	{ai_charge, 0, nil},
	{ai_charge, -9, nil},
	{ai_charge, -8, nil},
	{ai_charge, -7, nil},
	{ai_charge, -1, nil},
	{ai_charge, -1, ENT.TankFootstep},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},

	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Tank_Move_Attack_Post_Rocket = movedata{
	ENT.Frames.attak331,
   	ENT.Frames.attak353,
   	ENT.Tank_Frames_Attack_Post_Rocket,
   	ENT.Run
};

ENT.Tank_Frames_Attack_Chain = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{nil, 0, ENT.TankMachineGun},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
};

ENT.Tank_Move_Attack_Chain = movedata{
	ENT.Frames.attak401,
   	ENT.Frames.attak429,
	ENT.Tank_Frames_Attack_Chain,
	ENT.Run
};

ENT.Tank_Frames_Death1 = mframes{
	{ai_move, -7, nil},
	{ai_move, -2, nil},
	{ai_move, -2, nil},
	{ai_move, 1, nil},
	{ai_move, 3, nil},
	{ai_move, 6, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -3, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -4, nil},
	{ai_move, -6, nil},
	{ai_move, -4, nil},
	{ai_move, -5, nil},
	{ai_move, -7, nil},
	{ai_move, -15, ENT.TankThud},
	{ai_move, -5, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Tank_Move_Death = movedata{
	ENT.Frames.death101,
   	ENT.Frames.death132,
	ENT.Tank_Frames_Death1,
   	ENT.TankDead,
};

