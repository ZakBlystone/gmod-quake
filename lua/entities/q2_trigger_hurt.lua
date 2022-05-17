module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Trigger Hurt"

-- TODO: Finish hurt code

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then 
        self:SetTrigger(true)

        if bit.band(self.spawnflags, 1) ~= 0 then
            self:SetSolidFlags(FSOLID_NOT_SOLID)
        else
            self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
        end

        if bit.band(self.spawnflags, 2) ~= 0 then

            self.use = function(self)
                self:HurtUse()
            end

        end

        if self.dmg == 0 then self.dmg = 5 end
    end

end

function ENT:HurtUse()

end

function ENT:Draw() return end