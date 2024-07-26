module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Path Corner"
ENT.Author = "Zak"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then
        self:InitBox(Vector(-8,-8,-8), Vector(8,8,8), MOVETYPE_NONE)
        self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
        self.touch = self.CornerTouch
    end

end

--TODO: Temporary
function ENT:Touch( ent )

    if self.touch then self.touch(self, ent, {}) end

end

function ENT:CornerTouch(other)

    if not IsValid(other) then return end
    if other.movetarget ~= self then return end
    if IsValid(other.enemy) then return end

    if self.pathtarget ~= nil then
        local savetarget = self.target
        self.target = self.pathtarget
        G_UseTargets(self, other)
        self.target = savetarget
    end

    local next_target = nil
    if self.target ~= nil then
        next_target = G_PickTarget(self.target)
    end

    if IsValid(next_target) and bit.band(self.spawnflags, 1) ~= 0 then
        local v = Vector(next_target:GetPos())
        local next_min = next_target:GetCollisionBounds()
        local other_min = other:GetCollisionBounds()
        v.z = v.z + next_min.z
        v.z = v.z - other_min.z
        next_target = G_PickTarget(next_target.target)
        -- TODO: other->s.event = EV_OTHER_TELEPORT
    end

    other.movetarget = next_target
    other.goalentity = other.movetarget

    if self.wait ~= 0 then
        if HasFlagSV(other, SVF_MONSTER) then

            other.info.pause_time = level.time + self.wait
            other.info.stand(other)
            return

        end
    end

    if not IsValid(other.movetarget) then
        if HasFlagSV(other, SVF_MONSTER) then

            other.info.pause_time = level.time + 100000000
            other.info.stand(other)
            return

        end
    else
        local v = other.goalentity:GetPos() - other:GetPos()
        other.ideal_yaw = util.v_to_yaw(v)
    end

end