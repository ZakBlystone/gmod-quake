module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Plat"
ENT.Author = "Zak"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.nextthink = level.time + 1
        self.movetype = MOVETYPE_PUSH
        print("INIT NEXT THINK: " .. self.nextthink)
    end

end

function ENT:QThink()

    self.nextthink = level.time + self:FrameTime()

    --self:SetPos( self:GetPos() + Vector(0,0,10))

end