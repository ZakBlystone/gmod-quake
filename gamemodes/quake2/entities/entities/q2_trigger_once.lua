module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_trigger_multiple" )

ENT.Base = "q2_trigger_multiple"
ENT.PrintName = "Trigger Once"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        if self.LoadingSave then return end

        self.wait = -1

        if bit.band(self.spawnflags, 1) ~= 0 then
            self.spawnflags = bit.band(self.spawnflags, 0xFFFFFFFE)
            self.spawnflags = bit.bor(self.spawnflags, 4)
        end
    end

end