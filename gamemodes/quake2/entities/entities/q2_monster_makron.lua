module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Makron"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/boss3/rider/tris.md2"
ENT.StartHealth = 3000
ENT.GibHealth = -math.huge
ENT.SpawnHeightOffset = 0

ENT.Sound_Death = Sound("quake2/makron/death.wav")
ENT.Sound_Pain6 = Sound("quake2/makron/pain1.wav")
ENT.Sound_Pain5 = Sound("quake2/makron/pain2.wav")
ENT.Sound_Pain4 = Sound("quake2/makron/pain3.wav")
ENT.Sound_StepLeft = Sound("quake2/makron/step1.wav")
ENT.Sound_StepRight = Sound("quake2/makron/step2.wav")
ENT.Sound_AttackBFG = Sound("quake2/makron/bfg_fire.wav")
ENT.Sound_BrainSplorch = Sound("quake2/makron/brain1.wav")
ENT.Sound_PreRail = Sound("quake2/makron/rail_up.wav")
ENT.Sound_Hit = Sound("quake2/makron/bhit.wav")
ENT.Sound_Popup = Sound("quake2/makron/popup.wav")
ENT.Sound_Taunt = {
    Sound("quake2/makron/voice.wav"),
    Sound("quake2/makron/voice3.wav"),
    Sound("quake2/makron/voice4.wav"),
}

function ENT:Initialize()

    BaseClass.Initialize(self)

	if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-30,-30,0), Vector(30,30,90), MOVETYPE_STEP )
        self.die = self.MakronDie
        self.pain = self.MakronPain
        self.mass = 500

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.attack = self.Attack
        self.info.sight = self.Sight
        self.info.check_attack = self.CheckAttack

        self.info.currentmove = self.Makron_Move_Sight
        walkmonster_start(self)

    end

end

function ENT:Stand()

    self.info.currentmove = self.Makron_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Makron_Move_Walk

end

function ENT:Run()

    if HasFlagAI(self, AI_STAND_GROUND) then
        self.info.currentmove = self.Makron_Move_Stand
    else
        self.info.currentmove = self.Makron_Move_Run
    end

end

function ENT:Attack()

	local r = math.random()

	if r <= 0.3 then
		self.info.currentmove = self.Makron_Move_Attack3
	elseif r <= 0.6 then
		self.info.currentmove = self.Makron_Move_Attack4
	else
		self.info.currentmove = self.Makron_Move_Attack5
	end

end

function ENT:Sight()

	self.info.currentmove = self.Makron_Move_Sight

end

function ENT:CheckAttack()

	if self.enemy:Health() > 0 then

        local spot1 = self:GetPos() + Vector(0,0,self.viewheight)
        local spot2 = self.enemy:GetPos() + Vector(0,0,self.enemy.viewheight)

        local tr = gi.trace( spot1, nil, nil, spot2, self, bit.bor(
            CONTENTS_SOLID, 
            CONTENTS_MONSTER,
            CONTENTS_SLIME, 
            CONTENTS_LAVA))

        if tr.ent ~= self.enemy then return false end

    end

    local range = ai_range(self, self.enemy)
    local temp = self.enemy:GetPos() - self:GetPos()
    local enemy_yaw = util.v_to_yaw(temp)

    self.ideal_yaw = enemy_yaw

    if range == RANGE_MELEE then
        if self.info.melee then
            self.info.attack_state = AS_MELEE
        else
            self.info.attack_state = AS_MISSILE
        end

        return true
    end

	local chance = 0

    if not self.info.attack then return false end
    if level.time < self.info.attack_finished then return false end
    if range == RANGE_FAR then return false end
    if HasFlagAI(self, AI_STAND_GROUND) then
        chance = 0.4
    elseif range == RANGE_NEAR then
        chance = 0.8
    elseif range == RANGE_MID then
        chance = 0.8
    else
        return false
    end

	if math.random() < chance then
        self.info.attack_state = AS_MISSILE
        self.info.attack_finished = level.time + 2 * math.random()
        return true
    end

    if HasFlag(self, FL_FLY) then
        if math.random() < 0.3 then
            self.info.attack_state = AS_SLIDING
        else
            self.info.attack_state = AS_STRAIGHT
        end
    end

    return false

end

function ENT:MakronPopup()

    self:DoSound(self.Sound_Popup, CHAN_AUTO)

end

function ENT:MakronTaunt()

    self:DoSound(self.Sound_Taunt, CHAN_VOICE)

end

function ENT:MakronStep(foot)

    local snd = foot == 0 and self.Sound_StepLeft or self.Sound_StepRight
    self:DoSound(snd, CHAN_AUTO)

end

function ENT:MakronHit()

    self:DoSound(self.Sound_Hit, CHAN_AUTO)

end

function ENT:MakronBrainSplorch()

    self:DoSound(self.Sound_BrainSplorch, CHAN_VOICE)

end

function ENT:MakronHyperblaster()

	local frame = self:GetFrame()
	local flash_number = MZ2_MAKRON_BLASTER_1 + (frame - self.Frames.attak405)

	local start, forward = M_MuzzlePos(self, flash_number )
	local my_angles = self:GetAngles()
	local angle = Angle()

	if IsValid(self.enemy) then
		local endpos = Vector(self.enemy:GetPos())
		endpos.z = endpos.z + self.enemy.viewheight
		angle.p = (endpos - start):Angle().p
	else
		angle.p = 0
	end

	if frame <= self.Frames.attak413 then
		angle.y = my_angles.y - 10 * (frame - self.Frames.attak413)
	else
		angle.y = my_angles.y + 10 * (frame - self.Frames.attak421)
	end

    local dir = angle:Forward()
    monster_fire_blaster(self, start, dir, 15, 1000, 
		MZ2_MAKRON_BLASTER_1, 
		EF_BLASTER)

end

function ENT:MakronBFG()

	if not IsValid(self.enemy) then return end

	local start = M_MuzzlePos(self, MZ2_MAKRON_BFG )
	local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight
	local dir = (endpos - start)
    dir:Normalize()

	monster_fire_bfg(self, start, dir, 50, 300, 100, 300, MZ2_MAKRON_BFG)

	self:DoSound(self.Sound_AttackBFG, CHAN_WEAPON)

end

function ENT:MakronPrerailgun() 

    self:DoSound(self.Sound_PreRail, CHAN_WEAPON)

end

function ENT:MakronSaveloc()

	if not IsValid(self.enemy) then return end

	self.pos1 = Vector(self.enemy:GetPos())
	self.pos1.z = self.pos1.z + self.enemy.viewheight

end

function ENT:MakronRailgun()

	local ang = self:GetAngles()
    local forward = ang:Forward()
    local start = M_MuzzlePos(self, MZ2_MAKRON_RAILGUN_1 )
    local dir = self.pos1 - start
    dir:Normalize()

    monster_fire_railgun(self, start, dir, 50, 100, MZ2_MAKRON_RAILGUN_1)

end

function ENT:MakronPain(other, dmg)

    if level.time < self.pain_debounce_time then return end

    if dmg:GetDamage() <= 25 and math.random() < 0.2 then return end

    self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

    local damage = dmg:GetDamage()
    if damage <= 40 then
        self:DoSound( self.Sound_Pain4, CHAN_VOICE )
        self.info.currentmove = self.Makron_Move_Pain4
    elseif damage <= 110 then
        self:DoSound( self.Sound_Pain5, CHAN_VOICE )
        self.info.currentmove = self.Makron_Move_Pain5
    else
        if damage <= 150 then
            if math.random() <= 0.45 then
                self:DoSound( self.Sound_Pain6, CHAN_VOICE )
                self.info.currentmove = self.Makron_Move_Pain6
            end
        else
            if math.random() <= 0.35 then
                self:DoSound( self.Sound_Pain6, CHAN_VOICE )
                self.info.currentmove = self.Makron_Move_Pain6
            end
        end
    end

end

function ENT:MakronDie(other, dmg)

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    self:DoSound( self.Sound_Death, CHAN_VOICE )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    self.info.currentmove = self.Makron_Move_Death2

end

function ENT:Dead()

    self:InitBox( Vector(-60,-60,0), Vector(60,60,72), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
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
	attak201 = 18,
	attak202 = 19,
	attak203 = 20,
	attak204 = 21,
	attak205 = 22,
	attak206 = 23,
	attak207 = 24,
	attak208 = 25,
	attak209 = 26,
	attak210 = 27,
	attak211 = 28,
	attak212 = 29,
	attak213 = 30,
	death01 = 31,
	death02 = 32,
	death03 = 33,
	death04 = 34,
	death05 = 35,
	death06 = 36,
	death07 = 37,
	death08 = 38,
	death09 = 39,
	death10 = 40,
	death11 = 41,
	death12 = 42,
	death13 = 43,
	death14 = 44,
	death15 = 45,
	death16 = 46,
	death17 = 47,
	death18 = 48,
	death19 = 49,
	death20 = 50,
	death21 = 51,
	death22 = 52,
	death23 = 53,
	death24 = 54,
	death25 = 55,
	death26 = 56,
	death27 = 57,
	death28 = 58,
	death29 = 59,
	death30 = 60,
	death31 = 61,
	death32 = 62,
	death33 = 63,
	death34 = 64,
	death35 = 65,
	death36 = 66,
	death37 = 67,
	death38 = 68,
	death39 = 69,
	death40 = 70,
	death41 = 71,
	death42 = 72,
	death43 = 73,
	death44 = 74,
	death45 = 75,
	death46 = 76,
	death47 = 77,
	death48 = 78,
	death49 = 79,
	death50 = 80,
	pain101 = 81,
	pain102 = 82,
	pain103 = 83,
	pain201 = 84,
	pain202 = 85,
	pain203 = 86,
	pain301 = 87,
	pain302 = 88,
	pain303 = 89,
	pain304 = 90,
	pain305 = 91,
	pain306 = 92,
	pain307 = 93,
	pain308 = 94,
	pain309 = 95,
	pain310 = 96,
	pain311 = 97,
	pain312 = 98,
	pain313 = 99,
	pain314 = 100,
	pain315 = 101,
	pain316 = 102,
	pain317 = 103,
	pain318 = 104,
	pain319 = 105,
	pain320 = 106,
	pain321 = 107,
	pain322 = 108,
	pain323 = 109,
	pain324 = 110,
	pain325 = 111,
	stand01 = 112,
	stand02 = 113,
	stand03 = 114,
	stand04 = 115,
	stand05 = 116,
	stand06 = 117,
	stand07 = 118,
	stand08 = 119,
	stand09 = 120,
	stand10 = 121,
	stand11 = 122,
	stand12 = 123,
	stand13 = 124,
	stand14 = 125,
	stand15 = 126,
	stand16 = 127,
	stand17 = 128,
	stand18 = 129,
	stand19 = 130,
	stand20 = 131,
	stand21 = 132,
	stand22 = 133,
	stand23 = 134,
	stand24 = 135,
	stand25 = 136,
	stand26 = 137,
	stand27 = 138,
	stand28 = 139,
	stand29 = 140,
	stand30 = 141,
	stand31 = 142,
	stand32 = 143,
	stand33 = 144,
	stand34 = 145,
	stand35 = 146,
	stand36 = 147,
	stand37 = 148,
	stand38 = 149,
	stand39 = 150,
	stand40 = 151,
	stand41 = 152,
	stand42 = 153,
	stand43 = 154,
	stand44 = 155,
	stand45 = 156,
	stand46 = 157,
	stand47 = 158,
	stand48 = 159,
	stand49 = 160,
	stand50 = 161,
	stand51 = 162,
	walk01 = 163,
	walk02 = 164,
	walk03 = 165,
	walk04 = 166,
	walk05 = 167,
	walk06 = 168,
	walk07 = 169,
	walk08 = 170,
	walk09 = 171,
	walk10 = 172,
	walk11 = 173,
	walk12 = 174,
	walk13 = 175,
	walk14 = 176,
	walk15 = 177,
	walk16 = 178,
	walk17 = 179,
	walk18 = 180,
	walk19 = 181,
	walk20 = 182,
	walk21 = 183,
	walk22 = 184,
	walk23 = 185,
	walk24 = 186,
	walk25 = 187,
	active01 = 188,
	active02 = 189,
	active03 = 190,
	active04 = 191,
	active05 = 192,
	active06 = 193,
	active07 = 194,
	active08 = 195,
	active09 = 196,
	active10 = 197,
	active11 = 198,
	active12 = 199,
	active13 = 200,
	attak301 = 201,
	attak302 = 202,
	attak303 = 203,
	attak304 = 204,
	attak305 = 205,
	attak306 = 206,
	attak307 = 207,
	attak308 = 208,
	attak401 = 209,
	attak402 = 210,
	attak403 = 211,
	attak404 = 212,
	attak405 = 213,
	attak406 = 214,
	attak407 = 215,
	attak408 = 216,
	attak409 = 217,
	attak410 = 218,
	attak411 = 219,
	attak412 = 220,
	attak413 = 221,
	attak414 = 222,
	attak415 = 223,
	attak416 = 224,
	attak417 = 225,
	attak418 = 226,
	attak419 = 227,
	attak420 = 228,
	attak421 = 229,
	attak422 = 230,
	attak423 = 231,
	attak424 = 232,
	attak425 = 233,
	attak426 = 234,
	attak501 = 235,
	attak502 = 236,
	attak503 = 237,
	attak504 = 238,
	attak505 = 239,
	attak506 = 240,
	attak507 = 241,
	attak508 = 242,
	attak509 = 243,
	attak510 = 244,
	attak511 = 245,
	attak512 = 246,
	attak513 = 247,
	attak514 = 248,
	attak515 = 249,
	attak516 = 250,
	death201 = 251,
	death202 = 252,
	death203 = 253,
	death204 = 254,
	death205 = 255,
	death206 = 256,
	death207 = 257,
	death208 = 258,
	death209 = 259,
	death210 = 260,
	death211 = 261,
	death212 = 262,
	death213 = 263,
	death214 = 264,
	death215 = 265,
	death216 = 266,
	death217 = 267,
	death218 = 268,
	death219 = 269,
	death220 = 270,
	death221 = 271,
	death222 = 272,
	death223 = 273,
	death224 = 274,
	death225 = 275,
	death226 = 276,
	death227 = 277,
	death228 = 278,
	death229 = 279,
	death230 = 280,
	death231 = 281,
	death232 = 282,
	death233 = 283,
	death234 = 284,
	death235 = 285,
	death236 = 286,
	death237 = 287,
	death238 = 288,
	death239 = 289,
	death240 = 290,
	death241 = 291,
	death242 = 292,
	death243 = 293,
	death244 = 294,
	death245 = 295,
	death246 = 296,
	death247 = 297,
	death248 = 298,
	death249 = 299,
	death250 = 300,
	death251 = 301,
	death252 = 302,
	death253 = 303,
	death254 = 304,
	death255 = 305,
	death256 = 306,
	death257 = 307,
	death258 = 308,
	death259 = 309,
	death260 = 310,
	death261 = 311,
	death262 = 312,
	death263 = 313,
	death264 = 314,
	death265 = 315,
	death266 = 316,
	death267 = 317,
	death268 = 318,
	death269 = 319,
	death270 = 320,
	death271 = 321,
	death272 = 322,
	death273 = 323,
	death274 = 324,
	death275 = 325,
	death276 = 326,
	death277 = 327,
	death278 = 328,
	death279 = 329,
	death280 = 330,
	death281 = 331,
	death282 = 332,
	death283 = 333,
	death284 = 334,
	death285 = 335,
	death286 = 336,
	death287 = 337,
	death288 = 338,
	death289 = 339,
	death290 = 340,
	death291 = 341,
	death292 = 342,
	death293 = 343,
	death294 = 344,
	death295 = 345,
	death301 = 346,
	death302 = 347,
	death303 = 348,
	death304 = 349,
	death305 = 350,
	death306 = 351,
	death307 = 352,
	death308 = 353,
	death309 = 354,
	death310 = 355,
	death311 = 356,
	death312 = 357,
	death313 = 358,
	death314 = 359,
	death315 = 360,
	death316 = 361,
	death317 = 362,
	death318 = 363,
	death319 = 364,
	death320 = 365,
	jump01 = 366,
	jump02 = 367,
	jump03 = 368,
	jump04 = 369,
	jump05 = 370,
	jump06 = 371,
	jump07 = 372,
	jump08 = 373,
	jump09 = 374,
	jump10 = 375,
	jump11 = 376,
	jump12 = 377,
	jump13 = 378,
	pain401 = 379,
	pain402 = 380,
	pain403 = 381,
	pain404 = 382,
	pain501 = 383,
	pain502 = 384,
	pain503 = 385,
	pain504 = 386,
	pain601 = 387,
	pain602 = 388,
	pain603 = 389,
	pain604 = 390,
	pain605 = 391,
	pain606 = 392,
	pain607 = 393,
	pain608 = 394,
	pain609 = 395,
	pain610 = 396,
	pain611 = 397,
	pain612 = 398,
	pain613 = 399,
	pain614 = 400,
	pain615 = 401,
	pain616 = 402,
	pain617 = 403,
	pain618 = 404,
	pain619 = 405,
	pain620 = 406,
	pain621 = 407,
	pain622 = 408,
	pain623 = 409,
	pain624 = 410,
	pain625 = 411,
	pain626 = 412,
	pain627 = 413,
	stand201 = 414,
	stand202 = 415,
	stand203 = 416,
	stand204 = 417,
	stand205 = 418,
	stand206 = 419,
	stand207 = 420,
	stand208 = 421,
	stand209 = 422,
	stand210 = 423,
	stand211 = 424,
	stand212 = 425,
	stand213 = 426,
	stand214 = 427,
	stand215 = 428,
	stand216 = 429,
	stand217 = 430,
	stand218 = 431,
	stand219 = 432,
	stand220 = 433,
	stand221 = 434,
	stand222 = 435,
	stand223 = 436,
	stand224 = 437,
	stand225 = 438,
	stand226 = 439,
	stand227 = 440,
	stand228 = 441,
	stand229 = 442,
	stand230 = 443,
	stand231 = 444,
	stand232 = 445,
	stand233 = 446,
	stand234 = 447,
	stand235 = 448,
	stand236 = 449,
	stand237 = 450,
	stand238 = 451,
	stand239 = 452,
	stand240 = 453,
	stand241 = 454,
	stand242 = 455,
	stand243 = 456,
	stand244 = 457,
	stand245 = 458,
	stand246 = 459,
	stand247 = 460,
	stand248 = 461,
	stand249 = 462,
	stand250 = 463,
	stand251 = 464,
	stand252 = 465,
	stand253 = 466,
	stand254 = 467,
	stand255 = 468,
	stand256 = 469,
	stand257 = 470,
	stand258 = 471,
	stand259 = 472,
	stand260 = 473,
	walk201 = 474,
	walk202 = 475,
	walk203 = 476,
	walk204 = 477,
	walk205 = 478,
	walk206 = 479,
	walk207 = 480,
	walk208 = 481,
	walk209 = 482,
	walk210 = 483,
	walk211 = 484,
	walk212 = 485,
	walk213 = 486,
	walk214 = 487,
	walk215 = 488,
	walk216 = 489,
	walk217 = 490,
}

ENT.Makron_Frames_Stand = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 10 */
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 20 */
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 30 */
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 40 */
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}, /* 50 */
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}  /* 60 */
};

ENT.Makron_Move_Stand = movedata{
	ENT.Frames.stand201,
	ENT.Frames.stand260,
	ENT.Makron_Frames_Stand,
	nil
};

ENT.Makron_Frames_Run = mframes{
	{ai_run, 3, ENT.MakronStep, 0},
	{ai_run, 12, nil},
	{ai_run, 8, nil},
	{ai_run, 8, nil},
	{ai_run, 8, ENT.MakronStep, 1},
	{ai_run, 6, nil},
	{ai_run, 12, nil},
	{ai_run, 9, nil},
	{ai_run, 6, nil},
	{ai_run, 12, nil}
};

ENT.Makron_Move_Run = movedata{
	ENT.Frames.walk204,
	ENT.Frames.walk213,
	ENT.Makron_Frames_Run,
	nil
};

ENT.Makron_Frames_Walk = mframes{
	{ai_walk, 3, ENT.MakronStep, 0},
	{ai_walk, 12, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, nil},
	{ai_walk, 8, ENT.MakronStep, 1},
	{ai_walk, 6, nil},
	{ai_walk, 12, nil},
	{ai_walk, 9, nil},
	{ai_walk, 6, nil},
	{ai_walk, 12, nil}
};

ENT.Makron_Move_Walk = movedata{
	ENT.Frames.walk204,
	ENT.Frames.walk213,
	ENT.Makron_Frames_Run,
	nil
};

ENT.Makron_Frames_Pain6 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}, /* 10 */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.MakronPopup},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}, /* 20 */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, ENT.MakronTaunt},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Makron_Move_Pain6 = movedata{
	ENT.Frames.pain601,
   	ENT.Frames.pain627,
   	ENT.Makron_Frames_Pain6,
   	ENT.Run
};

ENT.Makron_Frames_Pain5 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Makron_Move_Pain5 = movedata{
	ENT.Frames.pain501,
	ENT.Frames.pain504,
	ENT.Makron_Frames_Pain5,
	ENT.Run
};

ENT.Makron_Frames_Pain4 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Makron_Move_Pain4 = movedata{
	ENT.Frames.pain401,
	ENT.Frames.pain404,
	ENT.Makron_Frames_Pain4,
	ENT.Run
};

ENT.Makron_Frames_Death2 = mframes{
	{ai_move, -15, nil},
	{ai_move, 3, nil},
	{ai_move, -12, nil},
	{ai_move, 0, ENT.MakronStep, 0},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}, /* 10 */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 11, nil},
	{ai_move, 12, nil},
	{ai_move, 11, ENT.MakronStep, 1},
	{ai_move, 0, nil},
	{ai_move, 0, nil}, /* 20 */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}, /* 30 */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 5, nil},
	{ai_move, 7, nil},
	{ai_move, 6, ENT.MakronStep, 0},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -1, nil},
	{ai_move, 2, nil}, /* 40 */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}, /* 50 */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -6, nil},
	{ai_move, -4, nil},
	{ai_move, -6, ENT.MakronStep, 1},
	{ai_move, -4, nil},
	{ai_move, -4, ENT.MakronStep, 0},
	{ai_move, 0, nil},
	{ai_move, 0, nil}, /* 60 */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -2, nil},
	{ai_move, -5, nil},
	{ai_move, -3, ENT.MakronStep, 1},
	{ai_move, -8, nil},
	{ai_move, -3, ENT.MakronStep, 0},
	{ai_move, -7, nil},
	{ai_move, -4, nil},
	{ai_move, -4, ENT.MakronStep, 1}, /* 70 */
	{ai_move, -6, nil},
	{ai_move, -7, nil},
	{ai_move, 0, ENT.MakronStep, 0},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}, /* 80 */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil}, /* 90 */
	{ai_move, 27, ENT.MakronHit},
	{ai_move, 26, nil},
	{ai_move, 0, ENT.MakronBrainSplorch},
	{ai_move, 0, nil},
	{ai_move, 0, nil}  /* 95 */
};

ENT.Makron_Move_Death2 = movedata{
	ENT.Frames.death201,
	ENT.Frames.death295,
    ENT.Makron_Frames_Death2,
    ENT.Dead
};

ENT.Makron_Frames_Death3 = mframes{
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

ENT.Makron_Move_Death3 = movedata{
	ENT.Frames.death301,
   	ENT.Frames.death320,
   	ENT.Makron_Frames_Death3,
	nil
};

ENT.Makron_Frames_Sight = mframes{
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

ENT.Makron_Move_Sight = movedata{
	ENT.Frames.active01,
	ENT.Frames.active13,
	ENT.Makron_Frames_Sight,
	ENT.Run
};

ENT.Makron_Frames_Attack3 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.MakronBFG},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Makron_Move_Attack3 = movedata{
	ENT.Frames.attak301,
	ENT.Frames.attak308,
	ENT.Makron_Frames_Attack3,
	ENT.Run
};

ENT.Makron_Frames_Attack4 = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, ENT.MakronHyperblaster}, /* fire */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Makron_Move_Attack4 = movedata{
	ENT.Frames.attak401,
   	ENT.Frames.attak426,
   	ENT.Makron_Frames_Attack4,
   	ENT.Run
};

ENT.Makron_Frames_Attack5 = mframes{
	{ai_charge, 0, ENT.MakronPrerailgun},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.MakronSaveloc},
	{ai_move, 0, ENT.MakronRailgun}, /* Fire railgun */
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Makron_Move_Attack5 = movedata{
	ENT.Frames.attak501,
	ENT.Frames.attak516,
	ENT.Makron_Frames_Attack5,
	ENT.Run
};