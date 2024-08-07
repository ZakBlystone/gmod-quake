module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Wall"
ENT.Author = "Zak"

ENT.DebugColor = Color(80,100,255)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        if self.LoadingSave then return end
        
        self.movetype = MOVETYPE_NONE

        if bit.band(self.spawnflags, 8) ~= 0 then
            self:SetFlagFX(EF_ANIM_ALL)
        end

        if bit.band(self.spawnflags, 16) ~= 0 then
            self:SetFlagFX(EF_ANIM_ALLFAST)
        end

        if bit.band(self.spawnflags, 7) == 0 then
            self:SetSolid(SOLID_VPHYSICS)
            return
        end

        if bit.band(self.spawnflags, 1) ~= 0 then
            self.spawnflags = bit.bor(self.spawnflags, 1)
        end

        if bit.band(self.spawnflags, 4) ~= 0 then

            if bit.band(self.spawnflags, 2) == 0 then
                self.spawnflags = bit.bor(self.spawnflags, 2)
            end

        end

        self.use = self.WallUse

        if bit.band(self.spawnflags, 4) ~= 0 then
            self:SetSolid(SOLID_VPHYSICS)
        else
            self:SetSolid(SOLID_NONE)
            self:SetFlagSV(SVF_NOCLIENT)
        end

    end

end

function ENT:WallUse(other, activator)

    if self:GetSolid() == SOLID_NONE then
        self:SetSolid(SOLID_VPHYSICS)
        self:ClearFlagSV(SVF_NOCLIENT)
        --TODO: KillBox(self)
    else
        self:SetSolid(SOLID_NONE)
        self:SetFlagSV(SVF_NOCLIENT)
    end

    if bit.band(self.spawnflags, 2) == 0 then
        self.use = nil
    end

end