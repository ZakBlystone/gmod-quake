module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Parasite"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/parasite/tris.md2"
ENT.StartHealth = 175
ENT.GibHealth = -50
ENT.SpawnHeightOffset = 24

ENT.Sound_Tap = Sound("quake2/parasite/paridle1.wav")
ENT.Sound_Death = Sound("quake2/parasite/pardeth1.wav")
ENT.Sound_Pain = {
    Sound("quake2/parasite/parpain1.wav"),
    Sound("quake2/parasite/parpain2.wav"),
}
ENT.Sound_Search = Sound("quake2/parasite/parsrch1.wav")
ENT.Sound_Sight = Sound("quake2/parasite/parsght1.wav")
ENT.Sound_Launch = Sound("quake2/parasite/paratck1.wav")
ENT.Sound_Impact = Sound("quake2/parasite/paratck2.wav")
ENT.Sound_Suck = Sound("quake2/parasite/paratck3.wav")
ENT.Sound_ReelIn = Sound("quake2/parasite/paratck4.wav")
ENT.Sound_Scratch = Sound("quake2/parasite/paridle2.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self:InitBox( Vector(-16,-16,-24), Vector(16,16,24), MOVETYPE_STEP )
        self.viewheight = 16
        self.die = self.ParasiteDie
        self.pain = self.ParasitePain
        self.mass = 250

        self.info.stand = self.Stand
        self.info.walk = self.StartWalk
        self.info.run = self.Run
        self.info.attack = self.Attack
        self.info.sight = self.Sight
        self.info.idle = self.Idle

        self.info.currentmove = self.Parasite_Move_Stand
        walkmonster_start(self)

    end

end

function ENT:Stand()

    self.info.currentmove = self.Parasite_Move_Stand

end

function ENT:StartWalk()

    self.info.currentmove = self.Parasite_Move_Start_Walk

end

function ENT:Walk()

    self.info.currentmove = self.Parasite_Move_Walk

end

function ENT:StartRun()

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Parasite_Move_Stand

    else

        self.info.currentmove = self.Parasite_Move_Start_Run

    end

end

function ENT:Run()

    if HasFlagAI( self, AI_STAND_GROUND ) then

        self.info.currentmove = self.Parasite_Move_Stand

    else

        self.info.currentmove = self.Parasite_Move_Run

    end

end

function ENT:Attack()

    self.info.currentmove = self.Parasite_Move_Drain

end

function ENT:Sight()

    self:DoSound( self.Sound_Sight, CHAN_WEAPON )

end

function ENT:Idle()

    self.info.currentmove = self.Parasite_Move_Start_Fidget

end

function ENT:Tap()

    self:DoSound( self.Sound_Tap, CHAN_WEAPON )

end

function ENT:Scratch()

    self:DoSound( self.Sound_Scratch, CHAN_WEAPON )

end

function ENT:DoFidget()

    self.info.currentmove = self.Parasite_Move_Fidget

end

function ENT:ReFidget()

    if math.random() < 0.8 then
        self.info.currentmove = self.Parasite_Move_Fidget
    else
        self.info.currentmove = self.Parasite_Move_End_Fidget
    end

end

-- TODO: This isn't used I think
function ENT:Search()

    self:DoSound( self.Sound_Search, CHAN_WEAPON )

end

function ENT:Launch()

    self:DoSound( self.Sound_Launch, CHAN_WEAPON )

end

function ENT:DrainAttackOk( start, endpos )

    local dir = endpos - start
    if dir:Length() > 256 * QUAKE2_SCALE then return false end

    local angles = dir:Angle()
    if angles.p < -180 then angles.p = angles.p + 360 end
    if angles.p > 180 then angles.p = angles.p - 360 end

    if math.abs(angles.p) > 30 then return false end
    return IsValid(self.enemy)

end

function ENT:DrainAttack()

    if not IsValid(self.enemy) then return end

    local ang = self:GetAngles()
    local f = ang:Forward()
    local r = ang:Right()
    local offset = Vector(24, 0, 6)
    local start = Vector()

    util.v_project_source(self:GetPos(), offset, f, r, start)

    local endpos = Vector(self.enemy:GetPos())
    local mins, maxs = self.enemy:GetCollisionBounds()
    local enemy_z = endpos.z

    -- Try: center, top, bottom
    endpos.z = enemy_z + (maxs.z - mins.z) / 2
    if not self:DrainAttackOk(start, endpos) then
        endpos.z = enemy_z + (maxs.z - 8 * QUAKE2_SCALE)
        debugoverlay.Line(start, endpos, 0.1, Color(255,0,0))
        if not self:DrainAttackOk(start, endpos) then
            endpos.z = enemy_z + (mins.z + 8 * QUAKE2_SCALE)
            if not self:DrainAttackOk(start, endpos) then
                return
            end
        end
    end

    local tr = gi.trace(start, nil, nil, endpos, self, MASK_SHOT)
    if tr.ent ~= self.enemy then return end

    local damage = 5
    local frame = self:GetFrame() 
    if frame == self.Frames.drain03 then
        self:DoSound( self.Sound_Impact, CHAN_WEAPON )
    else
        if frame == self.Frames.drain04 then
            self:DoSound( self.Sound_Suck, CHAN_WEAPON )
        end
        damage = 2
    end

    if cvar_ai_noshoot:GetBool() then return end

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_PARASITE_ATTACK)
    gi.WriteShort(self:EntIndex())
    gi.WritePosition(start)
    gi.WritePosition(endpos)
    gi.multicast(self:GetPos(), MULTICAST_PVS)

    local dir = endpos - start
    T_Damage(self.enemy, self, self, dir, endpos, Vector(), damage, 0, DAMAGE_NO_KNOCKBACK, MOD_UNKNOWN)

end

function ENT:ReelIn()

    self:DoSound( self.Sound_ReelIn, CHAN_WEAPON )

end

function ENT:ParasiteDie()

    --TODO: Gibs

    if self:Health() <= self.GibHealth then

        self.deadflag = DEAD_DEAD

    end

    if self.deadflag == DEAD_DEAD then return end

    self:DoSound( self.Sound_Death )
    self.deadflag = DEAD_DEAD
    self.takedamage = DAMAGE_YES
    self.info.currentmove = self.Parasite_Move_Death

end

function ENT:ParasitePain(other, dmg)

    if level.time < self.pain_debounce_time then return end

    self.pain_debounce_time = level.time + 3

    if self:Skill() == SKILL_HARDPLUS then return end

    self:DoSound( self.Sound_Pain )

    self.info.currentmove = self.Parasite_Move_Pain1

end

function ENT:ParasiteDead()

    self:InitBox( Vector(-16,-16,-24), Vector(16,16,-8), MOVETYPE_TOSS )
    self:SetFlagSV( SVF_DEADMONSTER )
    self.nextthink = 0

end

ENT.Frames = {
    break01 = 0,
    break02 = 1,
    break03 = 2,
    break04 = 3,
    break05 = 4,
    break06 = 5,
    break07 = 6,
    break08 = 7,
    break09 = 8,
    break10 = 9,
    break11 = 10,
    break12 = 11,
    break13 = 12,
    break14 = 13,
    break15 = 14,
    break16 = 15,
    break17 = 16,
    break18 = 17,
    break19 = 18,
    break20 = 19,
    break21 = 20,
    break22 = 21,
    break23 = 22,
    break24 = 23,
    break25 = 24,
    break26 = 25,
    break27 = 26,
    break28 = 27,
    break29 = 28,
    break30 = 29,
    break31 = 30,
    break32 = 31,
    death101 = 32,
    death102 = 33,
    death103 = 34,
    death104 = 35,
    death105 = 36,
    death106 = 37,
    death107 = 38,
    drain01 = 39,
    drain02 = 40,
    drain03 = 41,
    drain04 = 42,
    drain05 = 43,
    drain06 = 44,
    drain07 = 45,
    drain08 = 46,
    drain09 = 47,
    drain10 = 48,
    drain11 = 49,
    drain12 = 50,
    drain13 = 51,
    drain14 = 52,
    drain15 = 53,
    drain16 = 54,
    drain17 = 55,
    drain18 = 56,
    pain101 = 57,
    pain102 = 58,
    pain103 = 59,
    pain104 = 60,
    pain105 = 61,
    pain106 = 62,
    pain107 = 63,
    pain108 = 64,
    pain109 = 65,
    pain110 = 66,
    pain111 = 67,
    run01 = 68,
    run02 = 69,
    run03 = 70,
    run04 = 71,
    run05 = 72,
    run06 = 73,
    run07 = 74,
    run08 = 75,
    run09 = 76,
    run10 = 77,
    run11 = 78,
    run12 = 79,
    run13 = 80,
    run14 = 81,
    run15 = 82,
    stand01 = 83,
    stand02 = 84,
    stand03 = 85,
    stand04 = 86,
    stand05 = 87,
    stand06 = 88,
    stand07 = 89,
    stand08 = 90,
    stand09 = 91,
    stand10 = 92,
    stand11 = 93,
    stand12 = 94,
    stand13 = 95,
    stand14 = 96,
    stand15 = 97,
    stand16 = 98,
    stand17 = 99,
    stand18 = 100,
    stand19 = 101,
    stand20 = 102,
    stand21 = 103,
    stand22 = 104,
    stand23 = 105,
    stand24 = 106,
    stand25 = 107,
    stand26 = 108,
    stand27 = 109,
    stand28 = 110,
    stand29 = 111,
    stand30 = 112,
    stand31 = 113,
    stand32 = 114,
    stand33 = 115,
    stand34 = 116,
    stand35 = 117,
}

ENT.Parasite_Frames_Start_Fidget = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}
};

ENT.Parasite_Move_Start_Fidget = movedata{
	ENT.Frames.stand18,
   	ENT.Frames.stand21,
   	ENT.Parasite_Frames_Start_Fidget,
    ENT.DoFidget,
};

ENT.Parasite_Frames_Fidget = mframes{
	{ai_stand, 0, ENT.Scratch},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Scratch},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}
};

ENT.Parasite_Move_Fidget = movedata{
	ENT.Frames.stand22,
   	ENT.Frames.stand27,
   	ENT.Parasite_Frames_Fidget,
    ENT.ReFidget,
};

ENT.Parasite_Frames_End_Fidget = mframes{
	{ai_stand, 0, ENT.Scratch},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil}
};

ENT.Parasite_Move_End_Fidget = movedata{
	ENT.Frames.stand28,
   	ENT.Frames.stand35,
   	ENT.Parasite_Frames_End_Fidget,
    ENT.Stand,
};

ENT.Parasite_Frames_Stand = mframes{
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Tap},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Tap},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Tap},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Tap},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Tap},
	{ai_stand, 0, nil},
	{ai_stand, 0, ENT.Tap}
};

ENT.Parasite_Move_Stand = movedata{
	ENT.Frames.stand01,
   	ENT.Frames.stand17,
   	ENT.Parasite_Frames_Stand,
    ENT.Stand,
};

ENT.Parasite_Frames_Run = mframes{
	{ai_run, 30, nil},
	{ai_run, 30, nil},
	{ai_run, 22, nil},
	{ai_run, 19, nil},
	{ai_run, 24, nil},
	{ai_run, 28, nil},
	{ai_run, 25, nil}
};

ENT.Parasite_Move_Run = movedata{
	ENT.Frames.run03,
   	ENT.Frames.run09,
   	ENT.Parasite_Frames_Run,
    nil,
};

ENT.Parasite_Frames_Start_Run = mframes{
	{ai_run, 0, nil},
	{ai_run, 30, nil},
};

ENT.Parasite_Move_Start_Run = movedata{
	ENT.Frames.run01,
   	ENT.Frames.run02,
   	ENT.Parasite_Frames_Start_Run,
    ENT.Run,
};

ENT.Parasite_Frames_Stop_Run = mframes{
	{ai_run, 20, nil},
	{ai_run, 20, nil},
	{ai_run, 12, nil},
	{ai_run, 10, nil},
	{ai_run, 0, nil},
	{ai_run, 0, nil}
};

ENT.Parasite_Move_Stop_Run = movedata{
	ENT.Frames.run10,
   	ENT.Frames.run15,
   	ENT.Parasite_Frames_Stop_Run,
    nil,
};

ENT.Parasite_Frames_Walk = mframes{
	{ai_walk, 30, nil},
	{ai_walk, 30, nil},
	{ai_walk, 22, nil},
	{ai_walk, 19, nil},
	{ai_walk, 24, nil},
	{ai_walk, 28, nil},
	{ai_walk, 25, nil}
};

ENT.Parasite_Move_Walk = movedata{
	ENT.Frames.run03,
   	ENT.Frames.run09,
   	ENT.Parasite_Frames_Walk,
    ENT.Walk,
};

ENT.Parasite_Frames_Start_Walk = mframes{
	{ai_walk, 0, nil},
	{ai_walk, 30, ENT.Walk}
};

ENT.Parasite_Move_Start_Walk = movedata{
	ENT.Frames.run01,
   	ENT.Frames.run02,
   	ENT.Parasite_Frames_Start_Walk,
    nil,
};

ENT.Parasite_Frames_Stop_Walk = mframes{
	{ai_walk, 20, nil},
	{ai_walk, 20, nil},
	{ai_walk, 12, nil},
	{ai_walk, 10, nil},
	{ai_walk, 0, nil},
	{ai_walk, 0, nil}
};

ENT.Parasite_Move_Stop_Walk = movedata{
	ENT.Frames.run10,
   	ENT.Frames.run15,
   	ENT.Parasite_Frames_Stop_Walk,
    nil,
};

ENT.Parasite_Frames_Pain1 = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 6, nil},
	{ai_move, 16, nil},
	{ai_move, -6, nil},
	{ai_move, -7, nil},
	{ai_move, 0, nil}
};

ENT.Parasite_Move_Pain1 = movedata{
	ENT.Frames.pain101,
   	ENT.Frames.pain111,
   	ENT.Parasite_Frames_Pain1,
    ENT.Run,
};

ENT.Parasite_Frames_Drain = mframes{
	{ai_charge, 0, ENT.Launch},
	{ai_charge, 0, nil},
	{ai_charge, 15, ENT.DrainAttack}, /* Target hits */
	{ai_charge, 0, ENT.DrainAttack}, /* drain */
	{ai_charge, 0, ENT.DrainAttack}, /* drain */
	{ai_charge, 0, ENT.DrainAttack}, /* drain */
	{ai_charge, 0, ENT.DrainAttack}, /* drain */
	{ai_charge, -2, ENT.DrainAttack}, /* drain */
	{ai_charge, -2, ENT.DrainAttack}, /* drain */
	{ai_charge, -3, ENT.DrainAttack}, /* drain */
	{ai_charge, -2, ENT.DrainAttack}, /* drain */
	{ai_charge, 0, ENT.DrainAttack}, /* drain */
	{ai_charge, -1, ENT.DrainAttack}, /* drain */
	{ai_charge, 0, ENT.ReelIn}, /* let go */
	{ai_charge, -2, nil},
	{ai_charge, -2, nil},
	{ai_charge, -3, nil},
	{ai_charge, 0, nil}
};

ENT.Parasite_Move_Drain = movedata{
	ENT.Frames.drain01,
   	ENT.Frames.drain18,
   	ENT.Parasite_Frames_Drain,
    ENT.StartRun,
};

ENT.Parasite_Frames_Break = mframes{
	{ai_charge, 0, nil},
	{ai_charge, -3, nil},
	{ai_charge, 1, nil},
	{ai_charge, 2, nil},
	{ai_charge, -3, nil},
	{ai_charge, 1, nil},
	{ai_charge, 1, nil},
	{ai_charge, 3, nil},
	{ai_charge, 0, nil},
	{ai_charge, -18, nil},
	{ai_charge, 3, nil},
	{ai_charge, 9, nil},
	{ai_charge, 6, nil},
	{ai_charge, 0, nil},
	{ai_charge, -18, nil},
	{ai_charge, 0, nil},
	{ai_charge, 8, nil},
	{ai_charge, 9, nil},
	{ai_charge, 0, nil},
	{ai_charge, -18, nil},
	{ai_charge, 0, nil},
	{ai_charge, 0, nil}, /* airborne */
	{ai_charge, 0, nil}, /* airborne */
	{ai_charge, 0, nil}, /* slides */
	{ai_charge, 0, nil}, /* slides */
	{ai_charge, 0, nil}, /* slides */
	{ai_charge, 0, nil}, /* slides */
	{ai_charge, 4, nil},
	{ai_charge, 11, nil},
	{ai_charge, -2, nil},
	{ai_charge, -5, nil},
	{ai_charge, 1, nil}
};

ENT.Parasite_Move_Break = movedata{
	ENT.Frames.break01,
   	ENT.Frames.break32,
   	ENT.Parasite_Frames_Break,
    ENT.StartRun,
};

ENT.Parasite_Frames_Death = mframes{
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil},
	{ai_move, 0, nil}
};

ENT.Parasite_Move_Death = movedata{
	ENT.Frames.death101,
   	ENT.Frames.death107,
   	ENT.Parasite_Frames_Death,
    ENT.ParasiteDead,
};