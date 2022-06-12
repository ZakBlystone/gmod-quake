module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Help"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.use = self.HelpUse
    end

end

function ENT:HelpUse(other, activator)

    if level.intermissiontime ~= 0 then return end

    level.helpchanged = level.helpchanged + 1

    local formatted = self.message:gsub("\\n", " ")
    for _,v in ipairs(player.GetAll()) do
        if bit.band(self.spawnflags, 1) ~= 0 then
            v:ChatPrint( "1. " .. formatted )
            level.helpmessage1 = self.message
            print(level.helpmessage1)
        else
            v:ChatPrint( "2. " .. formatted )
            level.helpmessage2 = self.message
            print(level.helpmessage2)
        end

    end

    --TODO: Fire an event when help changes

end