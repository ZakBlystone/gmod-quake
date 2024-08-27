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

        if self.LoadingSave then return end

        self.nextthink = level.time + (self.delay or 0)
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

    local mod = 0
    if IsValid(self.owner) and self.owner.client then
        PlayerNoise(self.owner, self.origin, PNOISE_IMPACT)
    end

    if IsValid(self.enemy) then

        local v = Vector()
        local dir = Vector()
        local mins, maxs = self.enemy:GetCollisionBounds()
        v:Set(mins)
        v:Add(maxs)
        v:Mul(0.5)
        v:Add( self.enemy:GetPos() )
        v:Sub( self.origin )
        local points = self.dmg - 0.5 * v:Length()
        local dir = self.enemy:GetPos() - self.origin

        if bit.band(self.spawnflags, 1) ~= 0 then
            mod = MOD_HANDGRENADE
        else
            mod = MOD_GRENADE
        end

        T_Damage(self.enemy, self, self.owner, dir, self.origin, vec3_origin, 
        math.floor(points), math.floor(points), DAMAGE_RADIUS, mod)

    end

    if bit.band(self.spawnflags, 2) ~= 0 then
        mod = MOD_HELD_GRENADE
    elseif bit.band(self.spawnflags, 1) ~= 0 then
        mod = MOD_HG_SPLASH
    else
        mod = MOD_G_SPLASH
    end

    T_RadiusDamage(self, self.owner, self.dmg, self.enemy, self.dmg_radius, mod)

    self.origin = self.origin - self.velocity * 0.02

    gi.WriteByte(svc_temp_entity)
    
    if self.waterlevel ~= 0 then
        if IsValid(self.groundentity) or self.groundentity == Entity(0) then
            gi.WriteByte(TE_GRENADE_EXPLOSION_WATER)
        else
            gi.WriteByte(TE_ROCKET_EXPLOSION_WATER)
        end
    else
        if IsValid(self.groundentity) or self.groundentity == Entity(0) then
            gi.WriteByte(TE_GRENADE_EXPLOSION)
        else
            gi.WriteByte(TE_ROCKET_EXPLOSION)
        end
    end

    gi.WritePosition(self.origin)
    gi.multicast(self.origin, MULTICAST_PHS)

    self:Remove()

    --TODO: proper damage values
    --[[local explode = ents.Create("env_explosion")
    explode:SetOwner(self:GetOwner())
    explode:SetPos(self:GetPos())
    explode:Spawn()
    explode:SetKeyValue("iMagnitude", 50)
    explode:Fire("Explode")
    self:Remove()]]

end

function ENT:Think()

    BaseClass.Think(self)

    if CLIENT then

        if self.__lcurtime == CurTime() then return end
        local pos = self:GetPos()
        self.__lcurtime = CurTime()
        self.__lastpos = self.__lastpos or pos
        if self.__lastpos:DistToSqr(pos) > 1 then
            CL_DiminishingTrail(self.__lastpos, pos, self, EF_GRENADE)
        end
        self.__lastpos = self:GetPos()

    end

end