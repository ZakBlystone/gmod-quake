module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "base_anim" )

ENT.PrintName = "Quake 2 Entity"
ENT.Author = "Zak"
ENT.Animated = false
ENT.Sound_Gib = Sound("quake2/misc/udeath.wav")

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

function ENT:Skill()

    return SKILL_EASY

end

function ENT:SetupDataTables()

	self:NetworkVar( "Int", 0, "Frame" )
    self:NetworkVar( "Int", 1, "Event" )

    if CLIENT then
        self:NetworkVarNotify( "Frame", function( ent, _, old, new )
            ent:OnFrameChanged( old, new )
        end )
    end

end

function ENT:OnFrameChanged( old, new )

    self.frame_interp_time = RealTime()
    self.old_frame = old
    self.new_frame = new

    --print(old, new)

end

function ENT:Pain( other, dmg )

end

function ENT:Die( other, dmg )

end

function ENT:FrameInterp()

    local dt = RealTime() - self.frame_interp_time
    dt = dt / self:FrameTime()
    dt = math.min(dt, 1)
    return dt

end

function ENT:FrameTime()
    return 0.1
end

function ENT:InitFields()

    self.frame_interp_time = 0
    self.old_frame = 0
    self.new_frame = 0
    self.yaw_speed = 0
    self.ideal_yaw = 0
    self.goalentity = nil
    self.movetarget = nil
    self.viewheight = 0
    self.deadflag = 0
    self.velocity = Vector(0,0,0)

end

function ENT:Initialize()

    self:InitFields()

end