module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Hover"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/hover/tris.md2"
ENT.StartHealth = 240
ENT.GibHealth = -100
ENT.CanFly = true
ENT.SpawnHeightOffset = 30

ENT.Sound_Idle = Sound("quake2/hover/hovidle1.wav")
ENT.Sound_Pain1 = Sound("quake2/hover/hovpain1.wav")
ENT.Sound_Pain2 = Sound("quake2/hover/hovpain2.wav")
ENT.Sound_Death1 = Sound("quake2/hover/hovdeth1.wav")
ENT.Sound_Death2 = Sound("quake2/hover/hovdeth2.wav")
ENT.Sound_Search1 = Sound("quake2/hover/hovsrch1.wav")
ENT.Sound_Search2 = Sound("quake2/hover/hovsrch2.wav")
ENT.Sound_Sight = Sound("quake2/hover/hovsght1.wav")
ENT.Sound_Attack = Sound("quake2/hover/hovatck1.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

	if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-24,-24,-24), Vector(24,24,32), MOVETYPE_FLY )
        self.die = self.HoverDie
        self.pain = self.HoverPain
        self.mass = 150

        self.info.stand = self.Stand
        self.info.walk = self.Walk
        self.info.run = self.Run
        self.info.dodge = nil
        self.info.attack = self.StartAttack
        self.info.melee = nil
        self.info.sight = self.Sight
        self.info.idle = nil
        self.info.search = self.Search

        self.info.currentmove = self.Hover_Move_Stand
        flymonster_start(self)

    end

end

function ENT:Stand() 

    self.info.currentmove = self.Hover_Move_Stand

end

function ENT:Walk()

    self.info.currentmove = self.Hover_Move_Walk

end

function ENT:Run()

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Hover_Move_Stand

    else

        self.info.currentmove = self.Hover_Move_Run

    end

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight )

end

function ENT:Search()

    self:DoSound( math.random() < 0.5 and self.Sound_Search1 or self.Sound_Search2 )

end

function ENT:StartAttack()

    self.info.currentmove = self.Hover_Move_Start_Attack
    --print("STARTING ATTACK")

end

function ENT:Attack()

    self.info.currentmove = self.Hover_Move_Attack1
    --print("ATTACK")

end

function ENT:HoverFireBlaster()

    if not IsValid(self.enemy) then return end

    local effect = 0
    local frame = self:GetFrame()

    if frame == self.Frames.attack104 then

        effect = EF_HYPERBLASTER

    end

    local start, forward = M_MuzzlePos(self, MZ2_HOVER_BLASTER_1 )
    local endpos = Vector(self.enemy:GetPos())
    endpos.z = endpos.z + self.enemy.viewheight

    local dir = (endpos - start)
    dir:Normalize()

    monster_fire_blaster(self, start, dir, 1, 1000, MZ2_HOVER_BLASTER_1, effect)

end

function ENT:HoverReAttack()

    if not IsValid(self.enemy) then return end

    if self.enemy:Health() > 0 then
        if ai_visible(self, self.enemy) then
            if math.random() <= 0.6 then
                self.info.currentmove = self.Hover_Move_Attack1
                return
            end
        end
    end

    self.info.currentmove = self.Hover_Move_End_Attack

end

function ENT:HoverPain(other, dmg)

	if level.time < self.pain_debounce_time then return end

	self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

    if dmg:GetDamage() <= 25 then
        if math.random() < 0.5 then
            self.info.currentmove = self.Hover_Move_Pain3
            self:DoSound( self.Sound_Pain1, CHAN_VOICE )
        else
            self.info.currentmove = self.Hover_Move_Pain2
            self:DoSound( self.Sound_Pain2, CHAN_VOICE )
        end
    else
        self.info.currentmove = self.Hover_Move_Pain1
        self:DoSound( self.Sound_Pain1, CHAN_VOICE )
    end

end

function ENT:HoverDie(other, dmg)

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    if math.random() < 0.5 then
        self:DoSound( self.Sound_Death1, CHAN_VOICE )
    else
        self:DoSound( self.Sound_Death2, CHAN_VOICE )
    end
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES
    self.info.currentmove = self.Hover_Move_Death1

end

function ENT:DeadThink()

    if self.groundentity == nil and level.time < self.timestamp then
        self.nextthink = level.time + level.frametime
        return
    end

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_EXPLOSION1)
    gi.WritePosition(self:GetPos())
    gi.multicast(self:GetPos(), MULTICAST_PVS)

    self:Remove()

end

function ENT:HoverDead()

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    self.think = self.DeadThink
    self.nextthink = level.time + level.frametime
    self.timestamp = level.time + 15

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
    forwrd01 = 30,
    forwrd02 = 31,
    forwrd03 = 32,
    forwrd04 = 33,
    forwrd05 = 34,
    forwrd06 = 35,
    forwrd07 = 36,
    forwrd08 = 37,
    forwrd09 = 38,
    forwrd10 = 39,
    forwrd11 = 40,
    forwrd12 = 41,
    forwrd13 = 42,
    forwrd14 = 43,
    forwrd15 = 44,
    forwrd16 = 45,
    forwrd17 = 46,
    forwrd18 = 47,
    forwrd19 = 48,
    forwrd20 = 49,
    forwrd21 = 50,
    forwrd22 = 51,
    forwrd23 = 52,
    forwrd24 = 53,
    forwrd25 = 54,
    forwrd26 = 55,
    forwrd27 = 56,
    forwrd28 = 57,
    forwrd29 = 58,
    forwrd30 = 59,
    forwrd31 = 60,
    forwrd32 = 61,
    forwrd33 = 62,
    forwrd34 = 63,
    forwrd35 = 64,
    stop101 = 65,
    stop102 = 66,
    stop103 = 67,
    stop104 = 68,
    stop105 = 69,
    stop106 = 70,
    stop107 = 71,
    stop108 = 72,
    stop109 = 73,
    stop201 = 74,
    stop202 = 75,
    stop203 = 76,
    stop204 = 77,
    stop205 = 78,
    stop206 = 79,
    stop207 = 80,
    stop208 = 81,
    takeof01 = 82,
    takeof02 = 83,
    takeof03 = 84,
    takeof04 = 85,
    takeof05 = 86,
    takeof06 = 87,
    takeof07 = 88,
    takeof08 = 89,
    takeof09 = 90,
    takeof10 = 91,
    takeof11 = 92,
    takeof12 = 93,
    takeof13 = 94,
    takeof14 = 95,
    takeof15 = 96,
    takeof16 = 97,
    takeof17 = 98,
    takeof18 = 99,
    takeof19 = 100,
    takeof20 = 101,
    takeof21 = 102,
    takeof22 = 103,
    takeof23 = 104,
    takeof24 = 105,
    takeof25 = 106,
    takeof26 = 107,
    takeof27 = 108,
    takeof28 = 109,
    takeof29 = 110,
    takeof30 = 111,
    land01 = 112,
    pain101 = 113,
    pain102 = 114,
    pain103 = 115,
    pain104 = 116,
    pain105 = 117,
    pain106 = 118,
    pain107 = 119,
    pain108 = 120,
    pain109 = 121,
    pain110 = 122,
    pain111 = 123,
    pain112 = 124,
    pain113 = 125,
    pain114 = 126,
    pain115 = 127,
    pain116 = 128,
    pain117 = 129,
    pain118 = 130,
    pain119 = 131,
    pain120 = 132,
    pain121 = 133,
    pain122 = 134,
    pain123 = 135,
    pain124 = 136,
    pain125 = 137,
    pain126 = 138,
    pain127 = 139,
    pain128 = 140,
    pain201 = 141,
    pain202 = 142,
    pain203 = 143,
    pain204 = 144,
    pain205 = 145,
    pain206 = 146,
    pain207 = 147,
    pain208 = 148,
    pain209 = 149,
    pain210 = 150,
    pain211 = 151,
    pain212 = 152,
    pain301 = 153,
    pain302 = 154,
    pain303 = 155,
    pain304 = 156,
    pain305 = 157,
    pain306 = 158,
    pain307 = 159,
    pain308 = 160,
    pain309 = 161,
    death101 = 162,
    death102 = 163,
    death103 = 164,
    death104 = 165,
    death105 = 166,
    death106 = 167,
    death107 = 168,
    death108 = 169,
    death109 = 170,
    death110 = 171,
    death111 = 172,
    backwd01 = 173,
    backwd02 = 174,
    backwd03 = 175,
    backwd04 = 176,
    backwd05 = 177,
    backwd06 = 178,
    backwd07 = 179,
    backwd08 = 180,
    backwd09 = 181,
    backwd10 = 182,
    backwd11 = 183,
    backwd12 = 184,
    backwd13 = 185,
    backwd14 = 186,
    backwd15 = 187,
    backwd16 = 188,
    backwd17 = 189,
    backwd18 = 190,
    backwd19 = 191,
    backwd20 = 192,
    backwd21 = 193,
    backwd22 = 194,
    backwd23 = 195,
    backwd24 = 196,
    attak101 = 197,
    attak102 = 198,
    attak103 = 199,
    attak104 = 200,
    attak105 = 201,
    attak106 = 202,
    attak107 = 203,
    attak108 = 204,
}

ENT.Hover_Frames_Stand = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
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

ENT.Hover_Move_Stand = movedata{
	ENT.Frames.stand01,
	ENT.Frames.stand30,
	ENT.Hover_Frames_Stand,
	nil
};

ENT.Hover_Frames_Stop1 = mframes{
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

ENT.Hover_Move_Stop1 = movedata{
	ENT.Frames.stop101,
	ENT.Frames.stop109,
	ENT.Hover_Frames_Stop1,
	nil
};

ENT.Hover_Frames_Stop2 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Hover_Move_Stop2 = movedata{
	ENT.Frames.stop201,
	ENT.Frames.stop208,
    ENT.Hover_Frames_Stop2,
   	nil
};

ENT.Hover_Frames_Takeoff = mframes{
	{ai_move, 0, nil},
	{ai_move, -2, nil},
	{ai_move, 5, nil},
	{ai_move, -1, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, -1, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 2, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, -6, nil},
	{ai_move, -9, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 2, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, 1, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 3, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil}
};

ENT.Hover_Move_Takeoff = movedata{
	ENT.Frames.takeof01,
   	ENT.Frames.takeof30,
   	ENT.Hover_Frames_Takeoff,
   	nil
};

ENT.Hover_Frames_Pain3 = mframes{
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

ENT.Hover_Move_Pain3 = movedata{
	ENT.Frames.pain301,
   	ENT.Frames.pain309,
    ENT.Hover_Frames_Pain3,
   	ENT.Run,
};

ENT.Hover_Frames_Pain2 = mframes{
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

ENT.Hover_Move_Pain2 = movedata{
	ENT.Frames.pain201,
	ENT.Frames.pain212,
    ENT.Hover_Frames_Pain2,
   	ENT.Run,
};

ENT.Hover_Frames_Pain1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, -8, nil},
	{ai_move, -4, nil},
	{ai_move, -6, nil},
	{ai_move, -4, nil},
	{ai_move, -3, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 3, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 3, nil},
	{ai_move, 2, nil},
	{ai_move, 7, nil},
	{ai_move, 1, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 2, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 5, nil},
	{ai_move, 3, nil},
	{ai_move, 4, nil}
};

ENT.Hover_Move_Pain1 = movedata{
	ENT.Frames.pain101,
   	ENT.Frames.pain128,
   	ENT.Hover_Frames_Pain1,
   	ENT.Run,
};

ENT.Hover_Frames_Land = mframes{
	{ai_move, 0, nil}
};

ENT.Hover_Move_Land = movedata{
	ENT.Frames.land01,
	ENT.Frames.land01,
	ENT.Hover_Frames_Land,
	nil
};

ENT.Hover_Frames_Forward = mframes{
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

ENT.Hover_Move_Forward = movedata{
	ENT.Frames.forwrd01,
	ENT.Frames.forwrd35,
	ENT.Hover_Frames_Forward,
	nil
};

ENT.Hover_Frames_Walk = mframes{
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil},
	{ai_walk, 4, nil}
};

ENT.Hover_Move_Walk = movedata{
	ENT.Frames.forwrd01,
	ENT.Frames.forwrd35,
	ENT.Hover_Frames_Walk,
	nil
};

ENT.Hover_Frames_Run = mframes{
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

ENT.Hover_Move_Run = movedata{
	ENT.Frames.forwrd01,
	ENT.Frames.forwrd35,
	ENT.Hover_Frames_Run,
   	nil
};

ENT.Hover_Frames_Death1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, -10, nil},
	{ai_move, 3, nil},
	{ai_move, 5, nil},
	{ai_move, 4, nil},
	{ai_move, 7, nil}
};

ENT.Hover_Move_Death1 = movedata{
	ENT.Frames.death101,
   	ENT.Frames.death111,
   	ENT.Hover_Frames_Death1,
   	ENT.HoverDead,
};

ENT.Hover_Frames_Backward = mframes{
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

ENT.Hover_Move_Backward = movedata{
	ENT.Frames.backwd01,
   	ENT.Frames.backwd24,
    ENT.Hover_Frames_Backward,
   	nil
};

ENT.Hover_Frames_Start_Attack = mframes{
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil}
};

ENT.Hover_Move_Start_Attack = movedata{
	ENT.Frames.attak101,
	ENT.Frames.attak103,
	ENT.Hover_Frames_Start_Attack,
	ENT.Attack,
};

ENT.Hover_Frames_Attack1 = mframes{
	{ai_charge, -10, ENT.HoverFireBlaster},
	{ai_charge, -10, ENT.HoverFireBlaster},
	{ai_charge, 0, ENT.HoverReAttack},
};

ENT.Hover_Move_Attack1 = movedata{
	ENT.Frames.attak104,
	ENT.Frames.attak106,
	ENT.Hover_Frames_Attack1,
	nil
};

ENT.Hover_Frames_End_Attack = mframes{
	{ai_charge, 1, nil},
	{ai_charge, 1, nil}
};

ENT.Hover_Move_End_Attack = movedata{
	ENT.Frames.attak107,
	ENT.Frames.attak108,
	ENT.Hover_Frames_End_Attack,
	ENT.Run,
};

