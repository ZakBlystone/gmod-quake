module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Grenade"
ENT.Model = "models/objects/grenade/tris.md2"
ENT.SoundBounce = {
    Sound("quake2/weapons/hgrenb1a.wav"),
    Sound("quake2/weapons/hgrenb2a.wav"),
}
ENT.SoundBounce2 = Sound("quake2/weapons/hgrenb1b.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        local delay = 2.5
        local aimdir = self.aimdir or Vector(0,0,1)
        local speed = self.speed or 100

        local ang = aimdir:Angle()
        local forward = ang:Forward()
        local right = ang:Right()
        local up = ang:Up()

        self.velocity = aimdir * speed + up * (200 + util.crandom() * 10) + right * (util.crandom() * 10)
        self.avelocity = Vector(300,300,300)
        self.movetype = MOVETYPE_BOUNCE
        self.clipmask = MASK_SHOT
        self:SetFlagFX(EF_GRENADE)

        self.nextthink = level.time + (self.delay or delay)
        self.think = self.Explode
        self.touch = self.GrenadeTouch

        --self:SetSolid(SOLID_NONE)
        self:SetSolid(SOLID_BBOX)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionBounds(Vector(-1,-1,-1), Vector(1,1,1))

    end

end

function ENT:GrenadeTouch(other, tr)

    --print("RECEIVE TOUCH: " .. tostring(other) .. " : " .. self.velocity:Length())
    if other == self:GetOwner() then return end

    if not other.takedamage then

        if self.velocity:Length() > 1 then

        --if bit.band(self.spawnflags, 1) ~= 0 then
            self:DoSound( self.SoundBounce )
        --else
            --self:DoSound( self.SoundBounce2 )
        --end

        end

        return

    end

    self.enemy = other
    self:Explode()

end

function ENT:Explode()

    --TODO: proper damage values
    local explode = ents.Create("env_explosion")
    explode:SetOwner(self:GetOwner())
    explode:SetPos(self:GetPos())
    explode:Spawn()
    explode:SetKeyValue("iMagnitude", 50)
    explode:Fire("Explode")
    self:Remove()

end