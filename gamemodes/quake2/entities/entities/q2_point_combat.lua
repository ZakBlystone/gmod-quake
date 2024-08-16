module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_entity" )

ENT.Base = "q2_base_entity"
ENT.PrintName = "Point Combat"
ENT.Author = "Zak"

function ENT:UpdateTransmitState()
    return TRANSMIT_NEVER
end

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then
        self:InitBox(Vector(-8,-8,-16), Vector(8,8,16), MOVETYPE_NONE)
        self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
        self.touch = self.CombatTouch
    end

end

function ENT:CombatTouch(other)

    if not IsValid(other) then return end

    if other.movetarget ~= self then return end

    if self.target ~= nil then

        other.target = self.target
        other.movetarget = G_PickTarget(other.target)
        other.goalentity = other.movetarget

        if not IsValid(other.goalentity) then

            print( "point_combat at " .. tostring(self:GetPos()) .. " target " .. self.target .. " does not exist" )

        end

        self.target = nil

    elseif bit.band(self.spawnflags, 1) ~= 0 and not (HasFlag(other, FL_SWIM) or HasFlag(other, FL_FLY)) then

        other.info.pause_time = level.time + 100000000
        SetFlagAI( other, AI_STAND_GROUND )
        other.info.stand(other)

    end

    if other.movetarget == self then
        other.target = nil
        other.movetarget = nil
        other.goalentity = other.enemy
        ClearFlagAI( other, AI_COMBAT_POINT )
    end

    if self.pathtarget ~= nil then

        local activator = nil
        local savetarget = self.target
        self.target = self.pathtarget

        if IsValid(other.enemy) and other.enemy.client then
            activator = other.enemy
        elseif IsValid(other.oldenemy) and other.oldenemy.client then
            activator = other.oldenemy
        elseif IsValid(other.activator) and other.activator.client then
            activator = other.activator
        else
            activator = other
        end

        G_UseTargets(self, activator)
        self.target = savetarget

    end

end

--EntDebugMarker(ENT, "COMBAT POINT")