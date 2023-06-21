module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Changelevel"

function ENT:Initialize()

    BaseClass.Initialize(self)

    self.use = self.DoChangeLevel

    if level.mapname == "fact1" and self.map == "fact3" then
        self.map = "fact3$secret1"
    end

end

function ENT:DoChangeLevel(other, activator)

    if level.intermissiontime ~= 0 then return end

    print("CHANGELEVEL REACHED: " .. tostring(self.map))
    --TODO: intermission then changelevel

end