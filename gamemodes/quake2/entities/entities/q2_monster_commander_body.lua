module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Commander Body"
ENT.Model = "models/monsters/commandr/tris.md2"
ENT.Sound_Thud = Sound("quake2/tank/thud.wav")
ENT.Sound_Pain = Sound("quake2/tank/pain.wav")
ENT.StartHealth = 0
ENT.Interpolated = true
ENT.Animated = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox(Vector(-32,-32,0), Vector(32,32,48), MOVETYPE_TOSS)
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)

    if SERVER then
        self.movetype = MOVETYPE_TOSS
        self.use = self.BodyUse
        self.takedamage = DAMAGE_YES
        self:SetFlag(FL_GODMODE)
    end

end

function ENT:BodyUse()

    self.think = self.BodyThink
    self.nextthink = level.time + level.frametime
    self:SetFrame(0)
    self:DoSound( self.Sound_Pain, CHAN_AUTO )

end

function ENT:BodyThink()

    self:SetFrame(self:GetFrame()+1)
    if self:GetFrame() < 24 then
        self.nextthink = level.time + level.frametime
    else
        self.nextthink = 0
    end

    if self:GetFrame() == 22 then
        self:DoSound( self.Sound_Thud, CHAN_AUTO )
    end

end