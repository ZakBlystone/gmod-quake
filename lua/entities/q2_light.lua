module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Light"

START_OFF = 1

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.style >= 32 then
        self.use = self.LightUse

        print("LIGHT INIT STYLE: " .. tostring(self.style))

        if bit.band(self.spawnflags, START_OFF) ~= 0 then
            level_update_lightstyle(self.style, "a", self)
        else
            level_update_lightstyle(self.style, "m", self)
        end

    end

end

function ENT:LightUse(other, activator)

    if bit.band(self.spawnflags, START_OFF) ~= 0 then
        level_update_lightstyle(self.style, "m", self)
        self.spawnflags = bit.band(self.spawnflags, bit.bnot(START_OFF))
    else
        level_update_lightstyle(self.style, "a", self)
        self.spawnflags = bit.bor(self.spawnflags, START_OFF)
    end

end