module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Soldier"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/soldier/tris.md2"
ENT.StartHealth = 30
ENT.GibHealth = -30
ENT.SpawnHeightOffset = 24

ENT.Sound_Idle = Sound("quake2/soldier/solidle1.wav")
ENT.Sound_Death = Sound("quake2/soldier/soldeth1.wav")
ENT.Sound_Pain = Sound("quake2/soldier/solpain1.wav")
ENT.Sound_Attack = Sound("quake2/soldier/solatck1.wav")
ENT.Sound_Sight = Sound("quake2/soldier/solsght1.wav")
ENT.Sound_Search = Sound("quake2/soldier/solsrch1.wav")
ENT.Sound_Cock = Sound("quake2/infantry/infatck3.wav")
ENT.Skin_Num = 2

ENT.Flashes = {
	MZ2_SOLDIER_SHOTGUN_1,
	MZ2_SOLDIER_SHOTGUN_2,
	MZ2_SOLDIER_SHOTGUN_3,
	MZ2_SOLDIER_SHOTGUN_4,
	MZ2_SOLDIER_SHOTGUN_5,
	MZ2_SOLDIER_SHOTGUN_6,
	MZ2_SOLDIER_SHOTGUN_7,
	MZ2_SOLDIER_SHOTGUN_8,
}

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
		self.info.scale = 1.2

		self.info.stand(self)
		walkmonster_start(self)

		self.pain = self.SoldierPain
		self.die = self.SoldierDie
		self.mass = 100
	end

end

function ENT:Idle()

	if math.random() > 0.8 then

		self:DoSound( self.Sound_Idle, CHAN_VOICE )

	end

end

function ENT:Stand()

	if self.info.currentmove == self.Soldier_Move_Stand3 or math.random() < 0.8 then
		self.info.currentmove = self.Soldier_Move_Stand1
	else
		self.info.currentmove = self.Soldier_Move_Stand3
	end

end

function ENT:SoldierPain(other, dmg)

	if level.time < self.pain_debounce_time then

		if self.velocity.z > 100 and
		(self.info.currentmove == self.Soldier_Move_Pain1 or
		self.info.currentmove == self.Soldier_Move_Pain2 or
		self.info.currentmove == self.Soldier_Move_Pain3) then

			self.info.currentmove = self.Soldier_Move_Pain4

		end

		return

	end

	self.pain_debounce_time = level.time + 3

	self:DoSound(self.Sound_Pain, CHAN_VOICE)

	if self.velocity.z > 100 then
		self.info.currentmove = self.Soldier_Move_Pain4
		return
	end

	if self:Skill() == SKILL_HARDPLUS then return end

	local r = math.random()
	if r < 0.33 then
		self.info.currentmove = self.Soldier_Move_Pain1
	elseif r < 0.66 then
		self.info.currentmove = self.Soldier_Move_Pain2
	else
		self.info.currentmove = self.Soldier_Move_Pain3
	end

end

function ENT:SoldierDie(other, dmg)

	self.deadflag = DEAD_DEAD
	self.takedamage = DAMAGE_YES

	if self:Health() <= self.GibHealth and false then
		self:DoSound( self.Sound_Gib )

		-- throw gibs here
		return
	end

	self:DoSound( self.Sound_Death )

	local headshot = false -- TODO: calculate

	if headshot then
		self.info.currentmove = self.Soldier_Move_Death3
		return
	end

	local r = math.random(5)
	if r == 1 then self.info.currentmove = self.Soldier_Move_Death1
	elseif r == 2 then self.info.currentmove = self.Soldier_Move_Death2
	elseif r == 3 then self.info.currentmove = self.Soldier_Move_Death3 -- remove when headshot calc ready
	elseif r == 4 then self.info.currentmove = self.Soldier_Move_Death4
	elseif r == 5 then self.info.currentmove = self.Soldier_Move_Death5
	else self.info.currentmove = self.Soldier_Move_Death6 end

end

function ENT:Dead()

	self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
	self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	self:SetFlagSV(SVF_DEADMONSTER)
	self.nextthink = 0

end

function ENT:Walk()

	if math.random() < 0.5 then
		self.info.currentmove = self.Soldier_Move_Walk1
	else
		self.info.currentmove = self.Soldier_Move_Walk2
	end

end

function ENT:Walk1_Random()

	if math.random() > 0.1 then
		self.info.next_frame = self.Frames.walk101
	end

end

function ENT:Run()

	if bit.band(self.info.ai_flags, AI_STAND_GROUND) ~= 0 then
		self.info.currentmove = self.Soldier_Move_Stand1
		return
	end

	if self.info.currentmove == self.Soldier_Move_Walk1 or
	self.info.currentmove == self.Soldier_Move_Walk2 or 
	self.info.currentmove == self.Soldier_Move_Start_Run then
		self.info.currentmove = self.Soldier_Move_Run
	else
		self.info.currentmove = self.Soldier_Move_Start_Run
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

	if self:Skill() == SKILL_EASY then
		self.info.currentmove = self.Soldier_Move_Duck
		return
	end

	self.info.pause_time = level.time + eta + 0.3
	r = math.random()

	if self:Skill() == SKILL_MEDIUM then
		if r > 0.33 then
			self.info.currentmove = self.Soldier_Move_Duck
		else
			self.info.currentmove = self.Soldier_Move_Attack3
		end
		return
	end

	if self:Skill() >= SKILL_HARD then
		if r > 0.66 then
			self.info.currentmove = self.Soldier_Move_Duck
		else
			self.info.currentmove = self.Soldier_Move_Attack3
		end
		return
	end

	self.info.currentmove = self.Soldier_Move_Attack3

end

function ENT:Attack()

	loop_safe()

	self.info.currentmove = self.Soldier_Move_Attack4

end

function ENT:Sight()

	if math.random() < 0.5 then
		self:DoSound( self.Sound_Sight, CHAN_VOICE )
	else
		self:DoSound( self.Sound_Search, CHAN_VOICE )
	end
	
	if self:Skill() > SKILL_EASY and ai_range(self, self.enemy) >= RANGE_MID then
		if math.random() > 0.5 then
			self.info.currentmove = self.Soldier_Move_Attack6
		end
	end

end

function ENT:Cock()

	if self:GetFrame() == self.Frames.stand322 then
		self:DoSound( self.Sound_Cock, CHAN_WEAPON ) -- softer cock
	else
		self:DoSound( self.Sound_Cock, CHAN_WEAPON ) -- harder cock
	end

end

function ENT:FireWeapon( start, aim, flashindex )

	monster_fire_shotgun(self, start, aim, 2, 1, 1000, 500, 12, flashindex)

end

function ENT:CalcSpread(start, target)

	local aim = (target - start)
	local ang = aim:Angle()
	local r = ang:Right() * (util.crandom() * 500)
	local u = ang:Up() * (util.crandom() * 250)
	local ep = start + ang:Forward() * 8192
	ep:Add(r)
	ep:Add(u)
	aim = ep - start
	aim:Normalize()
	return aim

end

function ENT:DoOptShoot() return false end
function ENT:OptShoot( framenum )

	if self:DoOptShoot() then self:Shoot(0) end

end

function ENT:Shoot( flash_number )

	if not IsValid(self.enemy) then return end

	local ang = self:GetAngles()
	local forward = ang:Forward()
	local flashindex = self.Flashes[flash_number+1]

	local start = M_MuzzlePos(self, flashindex )
	local aim = nil

	if flash_number == 5 or flash_number == 6 then
		aim = forward
	else
		local target = self.enemy:GetPos() + Vector(0,0,self.viewheight+16)
		aim = self:CalcSpread(start, target)
	end

	self:FireWeapon( start, aim, flashindex )

end

function ENT:Refire(k)

	if k == 2 then

		if not IsValid(self.enemy) or self.enemy:Health() <= 0 then return end

		if (self:Skill() == SKILL_HARDPLUS and math.random() < 0.5) or ai_range(self, self.enemy) == RANGE_MELEE then
			self.info.next_frame = self.Frames.attak102
		end

	elseif k == 3 then

		if level.time + 0.4 < self.info.pause_time then
			self.info.next_frame = self.Frames.attak303
		end

	elseif k == 6 then

		if not IsValid(self.enemy) or self.enemy:Health() <= 0 then return end
		if ai_range(self, self.enemy) < RANGE_MID then return end
		if self:Skill() == SKILL_HARDPLUS then
			self.info.next_frame = self.Frames.runs03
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

function ENT:Gib(damage)

    self:DoSound(self.Sound_Gib, CHAN_BODY)

    for i=1,3 do
        ThrowGib(self, "models/objects/gibs/sm_meat/tris.md2", damage, GIB_ORGANIC)
    end

	ThrowGib(self, "models/objects/gibs/chest/tris.md2", damage, GIB_ORGANIC)
    ThrowGib(self, "models/objects/gibs/head2/tris.md2", damage, GIB_ORGANIC)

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
	attak201 = 12,
	attak202 = 13,
	attak203 = 14,
	attak204 = 15,
	attak205 = 16,
	attak206 = 17,
	attak207 = 18,
	attak208 = 19,
	attak209 = 20,
	attak210 = 21,
	attak211 = 22,
	attak212 = 23,
	attak213 = 24,
	attak214 = 25,
	attak215 = 26,
	attak216 = 27,
	attak217 = 28,
	attak218 = 29,
	attak301 = 30,
	attak302 = 31,
	attak303 = 32,
	attak304 = 33,
	attak305 = 34,
	attak306 = 35,
	attak307 = 36,
	attak308 = 37,
	attak309 = 38,
	attak401 = 39,
	attak402 = 40,
	attak403 = 41,
	attak404 = 42,
	attak405 = 43,
	attak406 = 44,
	duck01 = 45,
	duck02 = 46,
	duck03 = 47,
	duck04 = 48,
	duck05 = 49,
	pain101 = 50,
	pain102 = 51,
	pain103 = 52,
	pain104 = 53,
	pain105 = 54,
	pain201 = 55,
	pain202 = 56,
	pain203 = 57,
	pain204 = 58,
	pain205 = 59,
	pain206 = 60,
	pain207 = 61,
	pain301 = 62,
	pain302 = 63,
	pain303 = 64,
	pain304 = 65,
	pain305 = 66,
	pain306 = 67,
	pain307 = 68,
	pain308 = 69,
	pain309 = 70,
	pain310 = 71,
	pain311 = 72,
	pain312 = 73,
	pain313 = 74,
	pain314 = 75,
	pain315 = 76,
	pain316 = 77,
	pain317 = 78,
	pain318 = 79,
	pain401 = 80,
	pain402 = 81,
	pain403 = 82,
	pain404 = 83,
	pain405 = 84,
	pain406 = 85,
	pain407 = 86,
	pain408 = 87,
	pain409 = 88,
	pain410 = 89,
	pain411 = 90,
	pain412 = 91,
	pain413 = 92,
	pain414 = 93,
	pain415 = 94,
	pain416 = 95,
	pain417 = 96,
	run01 = 97,
	run02 = 98,
	run03 = 99,
	run04 = 100,
	run05 = 101,
	run06 = 102,
	run07 = 103,
	run08 = 104,
	run09 = 105,
	run10 = 106,
	run11 = 107,
	run12 = 108,
	runs01 = 109,
	runs02 = 110,
	runs03 = 111,
	runs04 = 112,
	runs05 = 113,
	runs06 = 114,
	runs07 = 115,
	runs08 = 116,
	runs09 = 117,
	runs10 = 118,
	runs11 = 119,
	runs12 = 120,
	runs13 = 121,
	runs14 = 122,
	runs15 = 123,
	runs16 = 124,
	runs17 = 125,
	runs18 = 126,
	runt01 = 127,
	runt02 = 128,
	runt03 = 129,
	runt04 = 130,
	runt05 = 131,
	runt06 = 132,
	runt07 = 133,
	runt08 = 134,
	runt09 = 135,
	runt10 = 136,
	runt11 = 137,
	runt12 = 138,
	runt13 = 139,
	runt14 = 140,
	runt15 = 141,
	runt16 = 142,
	runt17 = 143,
	runt18 = 144,
	runt19 = 145,
	stand101 = 146,
	stand102 = 147,
	stand103 = 148,
	stand104 = 149,
	stand105 = 150,
	stand106 = 151,
	stand107 = 152,
	stand108 = 153,
	stand109 = 154,
	stand110 = 155,
	stand111 = 156,
	stand112 = 157,
	stand113 = 158,
	stand114 = 159,
	stand115 = 160,
	stand116 = 161,
	stand117 = 162,
	stand118 = 163,
	stand119 = 164,
	stand120 = 165,
	stand121 = 166,
	stand122 = 167,
	stand123 = 168,
	stand124 = 169,
	stand125 = 170,
	stand126 = 171,
	stand127 = 172,
	stand128 = 173,
	stand129 = 174,
	stand130 = 175,
	stand301 = 176,
	stand302 = 177,
	stand303 = 178,
	stand304 = 179,
	stand305 = 180,
	stand306 = 181,
	stand307 = 182,
	stand308 = 183,
	stand309 = 184,
	stand310 = 185,
	stand311 = 186,
	stand312 = 187,
	stand313 = 188,
	stand314 = 189,
	stand315 = 190,
	stand316 = 191,
	stand317 = 192,
	stand318 = 193,
	stand319 = 194,
	stand320 = 195,
	stand321 = 196,
	stand322 = 197,
	stand323 = 198,
	stand324 = 199,
	stand325 = 200,
	stand326 = 201,
	stand327 = 202,
	stand328 = 203,
	stand329 = 204,
	stand330 = 205,
	stand331 = 206,
	stand332 = 207,
	stand333 = 208,
	stand334 = 209,
	stand335 = 210,
	stand336 = 211,
	stand337 = 212,
	stand338 = 213,
	stand339 = 214,
	walk101 = 215,
	walk102 = 216,
	walk103 = 217,
	walk104 = 218,
	walk105 = 219,
	walk106 = 220,
	walk107 = 221,
	walk108 = 222,
	walk109 = 223,
	walk110 = 224,
	walk111 = 225,
	walk112 = 226,
	walk113 = 227,
	walk114 = 228,
	walk115 = 229,
	walk116 = 230,
	walk117 = 231,
	walk118 = 232,
	walk119 = 233,
	walk120 = 234,
	walk121 = 235,
	walk122 = 236,
	walk123 = 237,
	walk124 = 238,
	walk125 = 239,
	walk126 = 240,
	walk127 = 241,
	walk128 = 242,
	walk129 = 243,
	walk130 = 244,
	walk131 = 245,
	walk132 = 246,
	walk133 = 247,
	walk201 = 248,
	walk202 = 249,
	walk203 = 250,
	walk204 = 251,
	walk205 = 252,
	walk206 = 253,
	walk207 = 254,
	walk208 = 255,
	walk209 = 256,
	walk210 = 257,
	walk211 = 258,
	walk212 = 259,
	walk213 = 260,
	walk214 = 261,
	walk215 = 262,
	walk216 = 263,
	walk217 = 264,
	walk218 = 265,
	walk219 = 266,
	walk220 = 267,
	walk221 = 268,
	walk222 = 269,
	walk223 = 270,
	walk224 = 271,
	death101 = 272,
	death102 = 273,
	death103 = 274,
	death104 = 275,
	death105 = 276,
	death106 = 277,
	death107 = 278,
	death108 = 279,
	death109 = 280,
	death110 = 281,
	death111 = 282,
	death112 = 283,
	death113 = 284,
	death114 = 285,
	death115 = 286,
	death116 = 287,
	death117 = 288,
	death118 = 289,
	death119 = 290,
	death120 = 291,
	death121 = 292,
	death122 = 293,
	death123 = 294,
	death124 = 295,
	death125 = 296,
	death126 = 297,
	death127 = 298,
	death128 = 299,
	death129 = 300,
	death130 = 301,
	death131 = 302,
	death132 = 303,
	death133 = 304,
	death134 = 305,
	death135 = 306,
	death136 = 307,
	death201 = 308,
	death202 = 309,
	death203 = 310,
	death204 = 311,
	death205 = 312,
	death206 = 313,
	death207 = 314,
	death208 = 315,
	death209 = 316,
	death210 = 317,
	death211 = 318,
	death212 = 319,
	death213 = 320,
	death214 = 321,
	death215 = 322,
	death216 = 323,
	death217 = 324,
	death218 = 325,
	death219 = 326,
	death220 = 327,
	death221 = 328,
	death222 = 329,
	death223 = 330,
	death224 = 331,
	death225 = 332,
	death226 = 333,
	death227 = 334,
	death228 = 335,
	death229 = 336,
	death230 = 337,
	death231 = 338,
	death232 = 339,
	death233 = 340,
	death234 = 341,
	death235 = 342,
	death301 = 343,
	death302 = 344,
	death303 = 345,
	death304 = 346,
	death305 = 347,
	death306 = 348,
	death307 = 349,
	death308 = 350,
	death309 = 351,
	death310 = 352,
	death311 = 353,
	death312 = 354,
	death313 = 355,
	death314 = 356,
	death315 = 357,
	death316 = 358,
	death317 = 359,
	death318 = 360,
	death319 = 361,
	death320 = 362,
	death321 = 363,
	death322 = 364,
	death323 = 365,
	death324 = 366,
	death325 = 367,
	death326 = 368,
	death327 = 369,
	death328 = 370,
	death329 = 371,
	death330 = 372,
	death331 = 373,
	death332 = 374,
	death333 = 375,
	death334 = 376,
	death335 = 377,
	death336 = 378,
	death337 = 379,
	death338 = 380,
	death339 = 381,
	death340 = 382,
	death341 = 383,
	death342 = 384,
	death343 = 385,
	death344 = 386,
	death345 = 387,
	death401 = 388,
	death402 = 389,
	death403 = 390,
	death404 = 391,
	death405 = 392,
	death406 = 393,
	death407 = 394,
	death408 = 395,
	death409 = 396,
	death410 = 397,
	death411 = 398,
	death412 = 399,
	death413 = 400,
	death414 = 401,
	death415 = 402,
	death416 = 403,
	death417 = 404,
	death418 = 405,
	death419 = 406,
	death420 = 407,
	death421 = 408,
	death422 = 409,
	death423 = 410,
	death424 = 411,
	death425 = 412,
	death426 = 413,
	death427 = 414,
	death428 = 415,
	death429 = 416,
	death430 = 417,
	death431 = 418,
	death432 = 419,
	death433 = 420,
	death434 = 421,
	death435 = 422,
	death436 = 423,
	death437 = 424,
	death438 = 425,
	death439 = 426,
	death440 = 427,
	death441 = 428,
	death442 = 429,
	death443 = 430,
	death444 = 431,
	death445 = 432,
	death446 = 433,
	death447 = 434,
	death448 = 435,
	death449 = 436,
	death450 = 437,
	death451 = 438,
	death452 = 439,
	death453 = 440,
	death501 = 441,
	death502 = 442,
	death503 = 443,
	death504 = 444,
	death505 = 445,
	death506 = 446,
	death507 = 447,
	death508 = 448,
	death509 = 449,
	death510 = 450,
	death511 = 451,
	death512 = 452,
	death513 = 453,
	death514 = 454,
	death515 = 455,
	death516 = 456,
	death517 = 457,
	death518 = 458,
	death519 = 459,
	death520 = 460,
	death521 = 461,
	death522 = 462,
	death523 = 463,
	death524 = 464,
	death601 = 465,
	death602 = 466,
	death603 = 467,
	death604 = 468,
	death605 = 469,
	death606 = 470,
	death607 = 471,
	death608 = 472,
	death609 = 473,
	death610 = 474,
}

ENT.Soldier_Frames_Stand1 = mframes{
	{ai_stand, 0, ENT.Idle},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},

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
}

ENT.Soldier_Frames_Stand3 = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},

	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},

	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Cock},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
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
}

ENT.Soldier_Frames_Pain1 = mframes{
	{ai_move, -3, nil},
	{ai_move, 4, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
}

ENT.Soldier_Frames_Pain2 = mframes{
	{ai_move, -13, nil},
	{ai_move, -1, nil},
	{ai_move, 2, nil},
	{ai_move, 4, nil},
	{ai_move, 2, nil},
	{ai_move, 3, nil},
	{ai_move, 2, nil},
}

ENT.Soldier_Frames_Pain3 = mframes{
	{ai_move, -8, nil},
	{ai_move, 10, nil},
	{ai_move, -4, nil},
	{ai_move, -1, nil},
	{ai_move, -3, nil},
	{ai_move, 0, nil},
	{ai_move, 3, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, 1, nil},
	{ai_move, 2, nil},
	{ai_move, 4, nil},
	{ai_move, 3, nil},
	{ai_move, 2, nil}
};

ENT.Soldier_Frames_Pain4 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -10, nil},
	{ai_move, -6, nil},
	{ai_move, 8, nil},
	{ai_move, 4, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 5, nil},
	{ai_move, 2, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, 3, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil}
};

ENT.Soldier_Frames_Death1 = mframes{
	{ai_move, 0, nil},
	{ai_move, -10, nil},
	{ai_move, -10, nil},
	{ai_move, -10, nil},
	{ai_move, -5, nil},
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
	{ai_move, 0, ENT.Shoot, 5},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.Shoot, 6},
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

ENT.Soldier_Frames_Death2 = mframes{
	{ai_move, -5, nil},
	{ai_move, -5, nil},
	{ai_move, -5, nil},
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
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Soldier_Frames_Death3 = mframes{
	{ai_move, -5, nil},
	{ai_move, -5, nil},
	{ai_move, -5, nil},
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
};

ENT.Soldier_Frames_Death4 = mframes{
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

ENT.Soldier_Frames_Death5 = mframes{
	{ai_move, -5, nil},
	{ai_move, -5, nil},
	{ai_move, -5, nil},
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

ENT.Soldier_Frames_Death6 = mframes{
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

ENT.Soldier_Move_Stand1 = movedata{
	ENT.Frames.stand101,
	ENT.Frames.stand130,
	ENT.Soldier_Frames_Stand1,
	ENT.Stand,
}

ENT.Soldier_Move_Stand3 = movedata{
	ENT.Frames.stand301,
	ENT.Frames.stand339,
	ENT.Soldier_Frames_Stand3,
	ENT.Stand,
}

ENT.Soldier_Move_Pain1 = movedata{
	ENT.Frames.pain101,
   	ENT.Frames.pain105,
   	ENT.Soldier_Frames_Pain1,
   	ENT.Run,
};

ENT.Soldier_Move_Pain2 = movedata{
	ENT.Frames.pain201,
   	ENT.Frames.pain207,
   	ENT.Soldier_Frames_Pain2,
   	ENT.Run,
};

ENT.Soldier_Move_Pain3 = movedata{
	ENT.Frames.pain301,
   	ENT.Frames.pain318,
   	ENT.Soldier_Frames_Pain3,
   	ENT.Run,
};

ENT.Soldier_Move_Pain4 = movedata{
	ENT.Frames.pain401,
   	ENT.Frames.pain417,
   	ENT.Soldier_Frames_Pain4,
   	ENT.Run,
};

ENT.Soldier_Move_Death1 = movedata{
	ENT.Frames.death101,
   	ENT.Frames.death136,
   	ENT.Soldier_Frames_Death1,
   	ENT.Dead,
};

ENT.Soldier_Move_Death2 = movedata{
	ENT.Frames.death201,
   	ENT.Frames.death235,
   	ENT.Soldier_Frames_Death2,
   	ENT.Dead,
};

ENT.Soldier_Move_Death3 = movedata{
	ENT.Frames.death301,
   	ENT.Frames.death345,
   	ENT.Soldier_Frames_Death3,
   	ENT.Dead,
};

ENT.Soldier_Move_Death4 = movedata{
	ENT.Frames.death401,
   	ENT.Frames.death453,
   	ENT.Soldier_Frames_Death4,
   	ENT.Dead,
};

ENT.Soldier_Move_Death5 = movedata{
	ENT.Frames.death501,
   	ENT.Frames.death524,
   	ENT.Soldier_Frames_Death5,
   	ENT.Dead,
};

ENT.Soldier_Move_Death6 = movedata{
	ENT.Frames.death601,
   	ENT.Frames.death610,
   	ENT.Soldier_Frames_Death6,
   	ENT.Dead,
};

ENT.Soldier_Frames_Walk1 = mframes{
	{ai_walk, 3, nil},
	{ai_walk, 6, nil},
	{ai_walk, 2, nil},
	{ai_walk, 2, nil},
	{ai_walk, 2, nil},
	{ai_walk, 1, nil},
	{ai_walk, 6, nil},
	{ai_walk, 5, nil},
	{ai_walk, 3, nil},
	{ai_walk, -1, ENT.Walk1_Random},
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
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil}
}

ENT.Soldier_Move_Walk1 = movedata{
	ENT.Frames.walk101,
   	ENT.Frames.walk133,
   	ENT.Soldier_Frames_Walk1,
   	nil,
};

ENT.Soldier_Frames_Walk2 = mframes{
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 9, nil},
	{ai_walk, 8, nil},
	{ai_walk, 5, nil},
	{ai_walk, 1, nil},
	{ai_walk, 3, nil},
	{ai_walk, 7, nil},
	{ai_walk, 6, nil},
	{ai_walk, 7, nil}
}

ENT.Soldier_Move_Walk2 = movedata{
	ENT.Frames.walk209,
   	ENT.Frames.walk218,
   	ENT.Soldier_Frames_Walk2,
   	nil,
};

ENT.Soldier_Frames_Start_Run = mframes{
	{ai_run, 7, nil},
	{ai_run, 5, nil}
}

ENT.Soldier_Move_Start_Run = movedata{
	ENT.Frames.run01,
   	ENT.Frames.run02,
   	ENT.Soldier_Frames_Start_Run,
   	ENT.Run,
};

ENT.Soldier_Frames_Run = mframes{
	{ai_run, 10, nil},
	{ai_run, 11, nil},
	{ai_run, 11, nil},
	{ai_run, 16, nil},
	{ai_run, 10, nil},
	{ai_run, 15, nil}
}

ENT.Soldier_Move_Run = movedata{
	ENT.Frames.run03,
   	ENT.Frames.run08,
   	ENT.Soldier_Frames_Run,
   	nil,
};

ENT.Soldier_Frames_Attack1 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Shoot, 0},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Refire, 1},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Cock},
	{ai_charge, 0, ENT.Refire, 2},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
}

ENT.Soldier_Move_Attack1 = movedata{
	ENT.Frames.attak101,
   	ENT.Frames.attak112,
   	ENT.Soldier_Frames_Attack1,
   	ENT.Run,
};

ENT.Soldier_Frames_Attack2 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Shoot, 1},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Refire, 1},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Cock},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Refire, 2},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}
}

ENT.Soldier_Move_Attack2 = movedata{
	ENT.Frames.attak201,
   	ENT.Frames.attak218,
   	ENT.Soldier_Frames_Attack2,
   	ENT.Run,
};

ENT.Soldier_Frames_Attack3 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Shoot, 2},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Refire, 3},
	{ai_charge, 0, ENT.DuckUp},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},	
}

ENT.Soldier_Move_Attack3 = movedata{
	ENT.Frames.attak301,
   	ENT.Frames.attak309,
   	ENT.Soldier_Frames_Attack3,
   	ENT.Run,
};

ENT.Soldier_Frames_Attack4 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Shoot, 3},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},	
}

ENT.Soldier_Move_Attack4 = movedata{
	ENT.Frames.attak401,
   	ENT.Frames.attak406,
   	ENT.Soldier_Frames_Attack4,
   	ENT.Run,
};

ENT.Soldier_Frames_Attack6 = mframes{
	{ai_charge, 10, nil},
	{ai_charge, 4, nil},
	{ai_charge, 12, nil},
	{ai_charge, 11, ENT.Shoot, 7},
	{ai_charge, 13, ENT.OptShoot, 1},
	{ai_charge, 18, ENT.OptShoot, 2},
	{ai_charge, 15, ENT.OptShoot, 3},
	{ai_charge, 14, ENT.OptShoot, 4},
	{ai_charge, 11, ENT.OptShoot, 5},
	{ai_charge, 8, ENT.OptShoot, 6},
	{ai_charge, 11, nil},
	{ai_charge, 12, nil},
	{ai_charge, 12, nil},
	{ai_charge, 17, ENT.Refire, 6}
}

ENT.Soldier_Move_Attack6 = movedata{
	ENT.Frames.runs01,
   	ENT.Frames.runs14,
   	ENT.Soldier_Frames_Attack6,
   	ENT.Run,
};

ENT.Soldier_Frames_Duck = mframes{
	{ai_move, 5, ENT.DuckDown},
	{ai_move, -1, ENT.DuckHold},
	{ai_move, 1, nil},
	{ai_move, 0, ENT.DuckUp},
	{ai_move, 5, nil},
};

ENT.Soldier_Move_Duck = movedata{
	ENT.Frames.duck01,
   	ENT.Frames.duck05,
   	ENT.Soldier_Frames_Duck,
   	ENT.Run
};