module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Grenade"
ENT.Model = "models/objects/laser/tris.md2"
ENT.SoundFly = Sound("quake2/misc/lasfly.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        local delay = 2.5
        local aimdir = self.aimdir or Vector(0,0,1)
        local speed = self.speed or 100

        self:SetAngles( aimdir:Angle() )

        self.velocity = aimdir * speed
        self.movetype = MOVETYPE_FLYMISSILE
        self.clipmask = MASK_SHOT
        if self.effect ~= nil then self:SetFlagFX(self.effect) end

        self.nextthink = level.time + 0.5
        self.think = self.ReLoop
        self.touch = self.Touch
        self.remove_after = 4

        --self:SetSolid(SOLID_NONE)
        self:SetSolid(SOLID_BBOX)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionBounds(Vector(-1,-1,-1), Vector(1,1,1))
        self:DoSound( self.SoundFly )


    end

end

function ENT:ReLoop()

    self.nextthink = level.time + 0.5
    self:DoSound( self.SoundFly )

    self.remove_after = self.remove_after - 1
    if self.remove_after == 0 then self:Remove() end

end

function ENT:Touch(other, tr)

    if IsValid(self:GetOwner()) and self:GetOwner():IsPlayer() then
        ai_player_noise( self:GetOwner(), self:GetPos(), PNOISE_IMPACT )
    end

    if IsValid(other) and other.takedamage and tr ~= nil then

        local dir = (tr.endpos - tr.start)
        dir:Normalize()
        self:FireBullets({
            Src = tr.start,
            Attacker = self:GetOwner(),
            Damage = self.dmg or 10,
            Force = self.dmg * 1,
            Num = 1,
            Dir = dir,
            Spread = Vector(0,0,0),
            IgnoreEntity = self,
            HullSize = 1,
        })

        if math.random() > 0.8 then
            other:Ignite(0.25, 1)
        end

    end

    self:StopSound( self.SoundFly )
    self:Remove()

end

function ENT:Explode()

end