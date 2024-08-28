module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Medic"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/medic/tris.md2"
ENT.StartHealth = 300
ENT.GibHealth = -130
ENT.SpawnHeightOffset = 24

ENT.Sound_Idle = Sound("quake2/medic/idle.wav")
ENT.Sound_Pain1 = Sound("quake2/medic/medpain1.wav")
ENT.Sound_Pain2 = Sound("quake2/medic/medpain2.wav")
ENT.Sound_Death = Sound("quake2/medic/meddeth1.wav")
ENT.Sound_Search = Sound("quake2/medic/medsrch1.wav")
ENT.Sound_Sight = Sound("quake2/medic/medsght1.wav")
ENT.Sound_Attack = Sound("quake2/medic/medatck1.wav")
ENT.Sound_Hook_Launch = Sound("quake2/medic/medatck2.wav")
ENT.Sound_Hook_Hit = Sound("quake2/medic/medatck3.wav")
ENT.Sound_Hook_Heal = Sound("quake2/medic/medatck4.wav")
ENT.Sound_Hook_Retract = Sound("quake2/medic/medatck5.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-24,-24,-24), Vector(24,24,32), MOVETYPE_STEP )
        self.die = self.MedicDie
        self.pain = self.MedicPain
        self.mass = 400

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.dodge = self.Dodge
        self.info.attack = self.Attack
        self.info.melee = nil
        self.info.sight = self.Sight
        self.info.idle = self.Idle
        self.info.search = self.Search
        self.info.check_attack = self.CheckAttack

        self.info.currentmove = self.Medic_Move_Stand
        walkmonster_start(self)

    end

end

function ENT:Idle()

    self:DoSound(self.Sound_Idle)

    local ent = self:FindDeadMonster()

    if IsValid(ent) then
        self.enemy = ent
        self.enemy.owner = self
        SetFlagAI(self, AI_MEDIC)
        ai_found_target(self)
    end

end

function ENT:Search()

    self:DoSound(self.Sound_Search)

    if not IsValid(self.oldenemy) then
        local ent = self:FindDeadMonster()

        if IsValid(ent) then
            self.oldenemy = self.enemy
            self.enemy = ent
            self.enemy.owner = self
            SetFlagAI(self, AI_MEDIC)
            ai_found_target(self)
        end
    end

end

function ENT:Sight()

    self:DoSound(self.Sound_Sight)

end

function ENT:Stand()

    self.info.currentmove = self.Medic_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Medic_Move_Walk

end

function ENT:Dodge()

    if not IsValid(attacker) then return end

	local r = math.random()
	if r > 0.25 then return end

	if not IsValid(self.enemy) then
		self.enemy = attacker
		ai_found_target(self)
	end

    self.info.currentmove = self.Medic_Move_Duck

end

function ENT:Run()

    if not HasFlagAI(self, AI_MEDIC) then

        local ent = self:FindDeadMonster()
        if IsValid(ent) then
            self.oldenemy = self.enemy
            self.enemy = ent
            self.enemy.owner = self
            SetFlagAI(self, AI_MEDIC)
            ai_found_target(self)
            return
        end

    end

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Medic_Move_Stand

    else

        self.info.currentmove = self.Medic_Move_Run

    end

end

function ENT:MedicDie(other, dmg)

    if IsValid(self.enemy) and self.enemy.owner == self then
        self.enemy.owner = nil
    end

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self:DoSound( self.Sound_Death, CHAN_VOICE )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES

    self.info.currentmove = self.Medic_Move_Death

end

function ENT:MedicPain(other, dmg)

	if level.time < self.pain_debounce_time then return end

	self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

	if math.random() < 0.5 then
		self.info.currentmove = self.Medic_Move_Pain1
        self:DoSound( self.Sound_Pain1, CHAN_VOICE )
	else
        self.info.currentmove = self.Medic_Move_Pain2
        self:DoSound( self.Sound_Pain2, CHAN_VOICE )
	end

end

function ENT:MedicDead()

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
    self.nextthink = 0

end

function ENT:CheckAttack()

    if HasFlagAI(self, AI_MEDIC) then
        self:Attack()
        return true
    end

    return monster_check_attack(self)

end

function ENT:Attack()

    if HasFlagAI(self, AI_MEDIC) then
        self.info.currentmove = self.Medic_Move_AttackCable
    else
        self.info.currentmove = self.Medic_Move_AttackBlaster
    end

end

function ENT:MedicFireBlaster()

    if not IsValid(self.enemy) then return end

    local effect = 0
    local frame = self:GetFrame()

    if frame == self.Frames.attack9 or frame == self.Frames.attack12 then

        effect = EF_BLASTER

    elseif frame == self.Frames.attack19 or 
           frame == self.Frames.attack22 or
           frame == self.Frames.attack25 or
           frame == self.Frames.attack28 then

        effect = EF_HYPERBLASTER

    end

    local start, forward = M_MuzzlePos(self, MZ2_MEDIC_BLASTER_1 )
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight

    local dir = (endpos - start)
    dir:Normalize()

    monster_fire_blaster(self, start, dir, 2, 1000, MZ2_MEDIC_BLASTER_1, effect)

end

function ENT:Continue()

    if ai_visible(self, self.enemy) then

        if math.random() <= 0.95 then
            self.info.currentmove = self.Medic_Move_AttackHyperBlaster
        end

    end

end

local MedicCableOffsets = {
    Vector(45.0, -9.2, 15.5) * QUAKE2_SCALE,
    Vector(48.4, -9.7, 15.2) * QUAKE2_SCALE,
    Vector(47.8, -9.8, 15.8) * QUAKE2_SCALE,
    Vector(47.3, -9.3, 14.3) * QUAKE2_SCALE,
    Vector(45.4, -10.1, 13.1) * QUAKE2_SCALE,
    Vector(41.9, -12.7, 12.0) * QUAKE2_SCALE,
    Vector(37.8, -15.8, 11.2) * QUAKE2_SCALE,
    Vector(34.3, -18.4, 10.7) * QUAKE2_SCALE,
    Vector(32.7, -19.7, 10.4) * QUAKE2_SCALE,
    Vector(32.7, -19.7, 10.4) * QUAKE2_SCALE,
}

function ENT:HookLaunch()

    self:DoSound(self.Sound_Hook_Launch)

end

local v_absmin, v_absmax = Vector(), Vector()
function ENT:HookAttack()

    if not IsValid(self.enemy) then print("Hook attack, but no enemy") return end
    if not HasFlagSV(self.enemy, SVF_MONSTER) then print("Enemy changed to non-monster") return end

    local forward = self:GetForward()
    local right = self:GetRight()
    local start = Vector()
    local offset = MedicCableOffsets[ 1 + self:GetFrame() - self.Frames.attack42 ]
    util.v_project_source( 
        self:GetPos(), 
        offset,
        forward,
        right,
        start
    )

    local dir = start - self.enemy:GetPos()
    local distance = dir:Length()
    dir:Normalize()

    if distance > 256 then print("Out of range") return end

    local angles = dir:Angle()
    if angles.p > 180 then angles.p = angles.p - 360 end
    if angles.p < -180 then angles.p = angles.p + 360 end
    if math.abs(angles.p) > 45 then print("Out of angle: " .. math.abs(angles.p)) return end

    local tr = gi.trace(start, nil, nil, self.enemy:GetPos(), dir)
    if tr.fraction ~= 1.0 and tr.ent ~= self.enemy then print("Didn't hit enemy") return end

    local frame = self:GetFrame()
    if frame == self.Frames.attack43 then
        self:DoSound(self.Sound_Hook_Hit)
        SetFlagAI(self.enemy, AI_RESURRECTING)
    elseif frame == self.Frames.attack50 then
        level_entity_removed(self.enemy) -- we need to unlink, because Initialize will add it again
        self.enemy.spawnflags = 0
        self.enemy.info.aiflags = 0
        self.enemy.target = nil
        self.enemy.targetname = nil
        self.enemy.combattarget = nil
        self.enemy.deathtarget = nil
        self.enemy.owner = self
        self.enemy:Initialize()
        self.enemy.owner = nil

        if self.enemy.think ~= nil then
            self.enemy.nextthink = level.time
            self.enemy.think(self.enemy)
        end

        SetFlagAI(self.enemy, AI_RESURRECTING)

        if IsValid(self.oldenemy) and self.oldenemy.client then
            self.enemy.enemy = self.oldenemy
            ai_found_target(self.enemy)
        end

    else

        if frame == self.Frames.attack44 then
            self:DoSound(self.Sound_Hook_Heal)
        end

    end

    start:Add(forward * 8)

    local endpos = Vector(self.enemy:GetPos())
    local mins, maxs = self.enemy:GetCollisionBounds()
    endpos.z = endpos.z + mins.z + (maxs.z - mins.z) / 2

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_MEDIC_CABLE_ATTACK)
    gi.WriteShort(self:EntIndex())
    gi.WritePosition(start)
    gi.WritePosition(endpos)
    gi.multicast(self:GetPos(), MULTICAST_PVS)

end

function ENT:HookRetract()

    if not IsValid(self.enemy) then return end

    self:DoSound(self.Sound_Hook_Retract)

    --TODO: Handle case where enemy is not AI
    if self.enemy.IsQuake2 then
        ClearFlagAI(self.enemy, AI_RESURRECTING)
    end

end

function ENT:FindDeadMonster()

    print("Medic try find dead monster")

    local best = nil
    for _, ent in ipairs(level.entities) do

        if not IsValid(ent) then continue end
        if ent:GetPos():DistToSqr(self:GetPos()) < 1024 * 1024 then

            if ent == self then continue end
            if not HasFlagSV(ent, SVF_MONSTER) then continue end
            if HasFlagAI(ent, AI_GOOD_GUY) then continue end
            if IsValid(ent.owner) then continue end
            if ent:Health() > 0 then continue end
            if ent.nextthink ~= 0 then continue end
            if not ai_visible(self, ent) then continue end
            if best == nil then best = ent continue end
            if ent.max_health <= best.max_health then continue end

            best = ent
        end

    end

    return best

end

function ENT:DuckDown()

	if HasFlagAI(self, AI_DUCKED) then return end

	SetFlagAI(self, AI_DUCKED)

    -- TODO: modify hitbox max z - 32
    self.takedamage = DAMAGE_YES
    self.info.pausetime = level.time + 1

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
    walk1 = 0,
    walk2 = 1,
    walk3 = 2,
    walk4 = 3,
    walk5 = 4,
    walk6 = 5,
    walk7 = 6,
    walk8 = 7,
    walk9 = 8,
    walk10 = 9,
    walk11 = 10,
    walk12 = 11,
    wait1 = 12,
    wait2 = 13,
    wait3 = 14,
    wait4 = 15,
    wait5 = 16,
    wait6 = 17,
    wait7 = 18,
    wait8 = 19,
    wait9 = 20,
    wait10 = 21,
    wait11 = 22,
    wait12 = 23,
    wait13 = 24,
    wait14 = 25,
    wait15 = 26,
    wait16 = 27,
    wait17 = 28,
    wait18 = 29,
    wait19 = 30,
    wait20 = 31,
    wait21 = 32,
    wait22 = 33,
    wait23 = 34,
    wait24 = 35,
    wait25 = 36,
    wait26 = 37,
    wait27 = 38,
    wait28 = 39,
    wait29 = 40,
    wait30 = 41,
    wait31 = 42,
    wait32 = 43,
    wait33 = 44,
    wait34 = 45,
    wait35 = 46,
    wait36 = 47,
    wait37 = 48,
    wait38 = 49,
    wait39 = 50,
    wait40 = 51,
    wait41 = 52,
    wait42 = 53,
    wait43 = 54,
    wait44 = 55,
    wait45 = 56,
    wait46 = 57,
    wait47 = 58,
    wait48 = 59,
    wait49 = 60,
    wait50 = 61,
    wait51 = 62,
    wait52 = 63,
    wait53 = 64,
    wait54 = 65,
    wait55 = 66,
    wait56 = 67,
    wait57 = 68,
    wait58 = 69,
    wait59 = 70,
    wait60 = 71,
    wait61 = 72,
    wait62 = 73,
    wait63 = 74,
    wait64 = 75,
    wait65 = 76,
    wait66 = 77,
    wait67 = 78,
    wait68 = 79,
    wait69 = 80,
    wait70 = 81,
    wait71 = 82,
    wait72 = 83,
    wait73 = 84,
    wait74 = 85,
    wait75 = 86,
    wait76 = 87,
    wait77 = 88,
    wait78 = 89,
    wait79 = 90,
    wait80 = 91,
    wait81 = 92,
    wait82 = 93,
    wait83 = 94,
    wait84 = 95,
    wait85 = 96,
    wait86 = 97,
    wait87 = 98,
    wait88 = 99,
    wait89 = 100,
    wait90 = 101,
    run1 = 102,
    run2 = 103,
    run3 = 104,
    run4 = 105,
    run5 = 106,
    run6 = 107,
    paina1 = 108,
    paina2 = 109,
    paina3 = 110,
    paina4 = 111,
    paina5 = 112,
    paina6 = 113,
    paina7 = 114,
    paina8 = 115,
    painb1 = 116,
    painb2 = 117,
    painb3 = 118,
    painb4 = 119,
    painb5 = 120,
    painb6 = 121,
    painb7 = 122,
    painb8 = 123,
    painb9 = 124,
    painb10 = 125,
    painb11 = 126,
    painb12 = 127,
    painb13 = 128,
    painb14 = 129,
    painb15 = 130,
    duck1 = 131,
    duck2 = 132,
    duck3 = 133,
    duck4 = 134,
    duck5 = 135,
    duck6 = 136,
    duck7 = 137,
    duck8 = 138,
    duck9 = 139,
    duck10 = 140,
    duck11 = 141,
    duck12 = 142,
    duck13 = 143,
    duck14 = 144,
    duck15 = 145,
    duck16 = 146,
    death1 = 147,
    death2 = 148,
    death3 = 149,
    death4 = 150,
    death5 = 151,
    death6 = 152,
    death7 = 153,
    death8 = 154,
    death9 = 155,
    death10 = 156,
    death11 = 157,
    death12 = 158,
    death13 = 159,
    death14 = 160,
    death15 = 161,
    death16 = 162,
    death17 = 163,
    death18 = 164,
    death19 = 165,
    death20 = 166,
    death21 = 167,
    death22 = 168,
    death23 = 169,
    death24 = 170,
    death25 = 171,
    death26 = 172,
    death27 = 173,
    death28 = 174,
    death29 = 175,
    death30 = 176,
    attack1 = 177,
    attack2 = 178,
    attack3 = 179,
    attack4 = 180,
    attack5 = 181,
    attack6 = 182,
    attack7 = 183,
    attack8 = 184,
    attack9 = 185,
    attack10 = 186,
    attack11 = 187,
    attack12 = 188,
    attack13 = 189,
    attack14 = 190,
    attack15 = 191,
    attack16 = 192,
    attack17 = 193,
    attack18 = 194,
    attack19 = 195,
    attack20 = 196,
    attack21 = 197,
    attack22 = 198,
    attack23 = 199,
    attack24 = 200,
    attack25 = 201,
    attack26 = 202,
    attack27 = 203,
    attack28 = 204,
    attack29 = 205,
    attack30 = 206,
    attack31 = 207,
    attack32 = 208,
    attack33 = 209,
    attack34 = 210,
    attack35 = 211,
    attack36 = 212,
    attack37 = 213,
    attack38 = 214,
    attack39 = 215,
    attack40 = 216,
    attack41 = 217,
    attack42 = 218,
    attack43 = 219,
    attack44 = 220,
    attack45 = 221,
    attack46 = 222,
    attack47 = 223,
    attack48 = 224,
    attack49 = 225,
    attack50 = 226,
    attack51 = 227,
    attack52 = 228,
    attack53 = 229,
    attack54 = 230,
    attack55 = 231,
    attack56 = 232,
    attack57 = 233,
    attack58 = 234,
    attack59 = 235,
    attack60 = 236,
}

ENT.Medic_Frames_Stand = mframes{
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
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
};

ENT.Medic_Move_Stand = movedata{
	ENT.Frames.wait1,
   	ENT.Frames.wait90,
   	ENT.Medic_Frames_Stand,
    nil,
};

ENT.Medic_Frames_Walk = mframes{
	{ai_walk, 6.2, nil},
	{ai_walk, 18.1, nil},
	{ai_walk, 1, nil},
	{ai_walk, 9, nil},
	{ai_walk, 10, nil},
	{ai_walk, 9, nil},
	{ai_walk, 11, nil},
	{ai_walk, 11.6, nil},
	{ai_walk, 2, nil},
	{ai_walk, 9.9, nil},
	{ai_walk, 14, nil},
	{ai_walk, 9.3, nil},
};

ENT.Medic_Move_Walk = movedata{
	ENT.Frames.walk1,
   	ENT.Frames.walk12,
   	ENT.Medic_Frames_Walk,
    nil,
};

ENT.Medic_Frames_Run = mframes{
	{ai_run, 18, nil},
	{ai_run, 22.5, nil},
	{ai_run, 25.4, nil},
	{ai_run, 23.4, nil},
	{ai_run, 24, nil},
	{ai_run, 35.6, nil},
};

ENT.Medic_Move_Run = movedata{
	ENT.Frames.run1,
   	ENT.Frames.run6,
   	ENT.Medic_Frames_Run,
    nil,
};

ENT.Medic_Frames_Pain1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
};

ENT.Medic_Move_Pain1 = movedata{
	ENT.Frames.paina1,
   	ENT.Frames.paina8,
   	ENT.Medic_Frames_Pain1,
    ENT.Run,
};

ENT.Medic_Frames_Pain2 = mframes{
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

ENT.Medic_Move_Pain2 = movedata{
	ENT.Frames.painb1,
   	ENT.Frames.painb15,
   	ENT.Medic_Frames_Pain2,
    ENT.Run,
};

ENT.Medic_Frames_Death = mframes{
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

ENT.Medic_Move_Death = movedata{
	ENT.Frames.death1,
   	ENT.Frames.death30,
   	ENT.Medic_Frames_Death,
    ENT.MedicDead,
};

ENT.Medic_Frames_Duck = mframes{
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, ENT.DuckDown},
	{ai_move, -1, ENT.DuckHold},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, ENT.DuckUp},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
};

ENT.Medic_Move_Duck = movedata{
	ENT.Frames.duck1,
   	ENT.Frames.duck16,
   	ENT.Medic_Frames_Duck,
    ENT.Run,
};

ENT.Medic_Frames_AttackHyperBlaster = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, ENT.MedicFireBlaster},
};

ENT.Medic_Move_AttackHyperBlaster = movedata{
	ENT.Frames.attack15,
   	ENT.Frames.attack30,
   	ENT.Medic_Frames_AttackHyperBlaster,
    ENT.Run,
};

ENT.Medic_Frames_AttackBlaster = mframes{
	{ai_charge, 0, nil},
	{ai_charge, 5, nil},
	{ai_charge, 5, nil},
	{ai_charge, 3, nil},
	{ai_charge, 2, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.MedicFireBlaster},
	{ai_charge, 0, nil},
	{ai_charge, 0, ENT.Continue}
};

ENT.Medic_Move_AttackBlaster = movedata{
	ENT.Frames.attack1,
   	ENT.Frames.attack14,
   	ENT.Medic_Frames_AttackBlaster,
    ENT.Run,
};

ENT.Medic_Frames_AttackCable = mframes{
	{ai_move, 2, nil},
	{ai_move, 3, nil},
	{ai_move, 5, nil},
	{ai_move, 4.4, nil},
	{ai_charge, 4.7, nil},
	{ai_charge, 5, nil},
	{ai_charge, 6, nil},
	{ai_charge, 4, nil},
	{ai_charge, 0, nil},
	{ai_move, 0, ENT.HookLaunch},
	{ai_move, 0, ENT.HookAttack},
	{ai_move, 0, ENT.HookAttack},
	{ai_move, 0, ENT.HookAttack},
	{ai_move, 0, ENT.HookAttack},
	{ai_move, 0, ENT.HookAttack},
	{ai_move, 0, ENT.HookAttack},
	{ai_move, 0, ENT.HookAttack},
	{ai_move, 0, ENT.HookAttack},
	{ai_move, 0, ENT.HookAttack},
	{ai_move, -15, ENT.HookRetract},
	{ai_move, -1.5, nil},
	{ai_move, -1.2, nil},
	{ai_move, -3, nil},
	{ai_move, -2, nil},
	{ai_move, 0.3, nil},
	{ai_move, 0.7, nil},
	{ai_move, 1.2, nil},
	{ai_move, 1.3, nil}
};

ENT.Medic_Move_AttackCable = movedata{
	ENT.Frames.attack33,
   	ENT.Frames.attack60,
   	ENT.Medic_Frames_AttackCable,
    ENT.Run,
};