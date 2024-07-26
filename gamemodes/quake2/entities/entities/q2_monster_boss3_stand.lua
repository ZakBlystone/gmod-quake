module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Boss 3 Stand"
ENT.Spawnable = true
ENT.Category = "Quake 2 Monsters"
ENT.Model = "models/monsters/boss3/rider/tris.md2"
ENT.SpawnHeightOffset = 0
ENT.Animated = true
ENT.Interpolated = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox( Vector(-32,-32,0), Vector(32,32,90), MOVETYPE_STEP )

    if SERVER then

        self.think = self.ThinkBoss3
        self.use = self.UseBoss3
        self:SetFrame(414)

        self.nextthink = level.time + level.frametime

	end

end

function ENT:ThinkBoss3()

    if self:GetFrame() == 473 then
        self:SetFrame(414)
    else
        self:SetFrame(self:GetFrame() + 1)
    end

    self.nextthink = level.time + level.frametime

end

function ENT:UseBoss3()

	gi.WriteByte(svc_temp_entity)
	gi.WriteByte(TE_BOSSTPORT)
	gi.WritePosition(self:GetPos())
	gi.multicast(self:GetPos(), MULTICAST_PVS)

    self:Remove()

end