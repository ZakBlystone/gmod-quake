module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "base_anim" )

ENT.IsQuake2 = true
ENT.PrintName = "Quake 2 Entity"
ENT.Author = "Zak"
ENT.Animated = false
ENT.Sound_Gib = Sound("quake2/misc/udeath.wav")
ENT.AutomaticFrameAdvance = true

-- dead flags
DEAD_NO = 0
DEAD_DYING = 1
DEAD_DEAD = 2
DEAD_RESPAWNABLE = 3

-- range
RANGE_MELEE = 0
RANGE_NEAR = 1
RANGE_MID = 2
RANGE_FAR = 3

-- gib types
GIB_ORGANIC = 0
GIB_METALLIC = 1

-- monster ai flags
AI_STAND_GROUND = 0x00000001
AI_TEMP_STAND_GROUND = 0x00000002
AI_SOUND_TARGET = 0x00000004
AI_LOST_SIGHT = 0x00000008
AI_PURSUIT_LAST_SEEN = 0x00000010
AI_PURSUE_NEXT = 0x00000020
AI_PURSUE_TEMP = 0x00000040
AI_HOLD_FRAME = 0x00000080
AI_GOOD_GUY = 0x00000100
AI_BRUTAL = 0x00000200
AI_NOSTEP = 0x00000400
AI_DUCKED = 0x00000800
AI_COMBAT_POINT = 0x00001000
AI_MEDIC = 0x00002000
AI_RESURRECTING = 0x00004000

-- monster attack state
AS_STRAIGHT = 1
AS_SLIDING = 2
AS_MELEE = 3
AS_MISSILE = 4

-- game skill
SKILL_EASY = 0
SKILL_MEDIUM = 1
SKILL_HARD = 2
SKILL_HARDPLUS = 3

MELEE_DISTANCE = 80

DAMAGE_NO = 0
DAMAGE_YES = 1
DAMAGE_AIM = 2

function ENT:Skill()

    return SKILL_HARDPLUS

end

function ENT:SetupDataTables()

	self:NetworkVar( "Int", 0, "Frame" )
    self:NetworkVar( "Int", 1, "Event" )

end

function ENT:Pain( other, dmg )

end

function ENT:Die( other, dmg )

end

function ENT:Think()

    if CLIENT then
        if self.old_pos:Length() == 0 then
            return
        end

        local dt = self:FrameInterp()
        self:SetPos( self.old_pos * (1-dt) + self.new_pos * dt )
    end

end

function ENT:QThink()

end

function ENT:QPostThink()

end

function ENT:FrameInterp()

    local dt = RealTime() - level.sync_time
    dt = dt / self:FrameTime()
    dt = math.min(dt, 1)
    return dt

end

-- A new network frame as come in
function ENT:BeginFrame()

    self.old_pos = self.new_pos
    self.new_pos = self:GetPos()

    self.old_frame = self.new_frame
    self.new_frame = self:GetFrame()

end

function ENT:FrameTime()
    return 0.1
end

function ENT:InitFields()

    self.frame_interp_time = 0
    self.pos_interp_time = 0
    self.old_pos = self:GetPos()
    self.new_pos = self:GetPos()
    self.old_frame = 0
    self.new_frame = 0
    self.yaw_speed = 0
    self.ideal_yaw = 0
    self.goalentity = nil
    self.movetarget = nil
    self.viewheight = 0
    self.deadflag = 0
    self.velocity = Vector(0,0,0)
    self.takedamage = DAMAGE_YES

end

function ENT:Initialize()

    self:InitFields()

end

function ENT:Draw()

end