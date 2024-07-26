module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Trigger Hurt"

-- TODO: Finish hurt code

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then 
        self:SetTrigger(true)

        self.touch = self.HurtTouch

        if bit.band(self.spawnflags, 1) ~= 0 then
            self:SetSolidFlags(FSOLID_NOT_SOLID)
        else
            self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
        end

        if bit.band(self.spawnflags, 2) ~= 0 then

            self.use = self.HurtUse

        end

        if self.dmg == 0 then self.dmg = 5 end
    end

end

function ENT:HurtTouch(other)

    if not IsValid(other) then return end
    if other.takedamage == DAMAGE_NO then return end
    if self.timestamp > level.time then return end

    if bit.band(self.spawnflags, 16) ~= 0 then
        self.timestamp = level.time + 1
    else
        self.timestamp = level.time + level.frametime
    end

    if bit.band(self.spawnflags, 4) == 0 then
        if (level.framenum % 10) == 0 then
            -- TODO 
            -- gi.sound(other, CHAN_AUTO, self->noise_index, 1, ATTN_NORM, 0);
        end
    end

    local dflags = 0
    if bit.band(self.spawnflags, 8) ~= 0 then
        dflags = DAMAGE_NO_PROTECTION
    end

    print("Hurt touch with dmg: " .. tostring(self.dmg))

    T_Damage(other, self, self, vec3_origin, other:GetPos(), 
        vec3_origin, self.dmg, self.dmg, dflags, MOD_TRIGGER_HURT)

end

function ENT:HurtUse(other, activator)

    if bit.band(self:GetSolidFlags(), FSOLID_TRIGGER) == 0 then
        -- TODO touch entities inside trigger
        self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
    else
        self:SetSolidFlags(FSOLID_NOT_SOLID)
    end

    if bit.band(self.spawnflags, 2) == 0 then
        self.use = nil
    end

end

function ENT:Draw() return end