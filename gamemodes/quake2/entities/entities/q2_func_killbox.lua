module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Killbox"
ENT.Author = "Zak"
ENT.DebugColor = Color(255,100,0)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        
        if self.LoadingSave then return end

        self.use = self.UseKillbox
        self:SetFlagSV(SVF_NOCLIENT)
        self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID))

    end

end

function ENT:UseKillbox()

    KillBox(self)

    self.count = self.count - 1

    if self.count == 0 then
        self.think = self.QRemove
        self.nextthink = level.time + 1
    end

end