module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.m_iClass = CLASS_CITIZEN_PASSIVE
ENT.Base = "q2_base_monster"
ENT.PrintName = "Dead Soldier"
ENT.Model = "models/deadbods/dude/tris.md2"
ENT.StartHealth = 0
ENT.GibHealth = -80
ENT.ShouldGib = true
ENT.Animated = false

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:InitBox(Vector(-16,-16,0), Vector(16,16,16))
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    self:SetSolidFlags(bit.bor(FSOLID_CUSTOMRAYTEST, FSOLID_CUSTOMBOXTEST))

    if SERVER then
        if self.LoadingSave then return end

        local flags = self.spawnflags
        local frame = 0
        if bit.band(flags, 2) ~= 0 then frame = 1
        elseif bit.band(flags, 4) ~= 0 then frame = 2
        elseif bit.band(flags, 8) ~= 0 then frame = 3
        elseif bit.band(flags, 16) ~= 0 then frame = 4
        elseif bit.band(flags, 32) ~= 0 then frame = 5
        end

        self.movetype = MOVETYPE_NONE
        self.deadflag = DEAD_DEAD
        self:SetFlagSV( SVF_MONSTER )
        self:SetFlagSV( SVF_DEADMONSTER )
        self:SetFlagAI( AI_GOOD_GUY )
        self.takedamage = DAMAGE_YES

        --print("MY FLAGS: " .. flags)

        self:SetFrame(frame)
    end

end

function ENT:CurrentSkin() return 0 end
function ENT:CurrentFrame() return self:GetFrame() end

function ENT:TestCollision( start, delta, isbox, extents, mask )

    if bit.band(mask, _G.CONTENTS_HITBOX) ~= 0 then return true end
    return false

end

function ENT:Gib(damage)

    self:DoSound(self.Sound_Gib, CHAN_BODY)

    for i=1,4 do
        ThrowGib(self, "models/objects/gibs/sm_meat/tris.md2", damage, GIB_ORGANIC)
    end

    ThrowGib(self, "models/objects/gibs/head2/tris.md2", damage, GIB_ORGANIC)

end