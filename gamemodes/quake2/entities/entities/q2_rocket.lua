module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Rocket"
ENT.Model = "models/objects/rocket/tris.md2"

function ENT:Initialize()

    BaseClass.Initialize(self)

    self._is_rocket = true

    if SERVER then

        if self.LoadingSave then return end
    
        local aimdir = self.aimdir or Vector(0,0,1)

        self:QSetAngles( aimdir:Angle() )
        self.movetype = MOVETYPE_FLYMISSILE
        self.clipmask = MASK_SHOT
        self:SetFlagFX(EF_GRENADE)

        self.nextthink = level.time + 8000
        self.think = self.Remove
        self.touch = self.RocketTouch

        --self:SetSolid(SOLID_NONE)
        self:SetSolid(SOLID_BBOX)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionBounds(Vector(-1,-1,-1), Vector(1,1,1))
        self:SetFlagFX( EF_ROCKET )
        self:SetCollisionGroup(COLLISION_GROUP_WEAPON)

    end

end

function ENT:PostInitFields()

    if CLIENT then return end

    local aimdir = self.aimdir or Vector(0,0,1)

    self:QSetAngles( aimdir:Angle() )
    self.angles = Vector(aimdir:Angle():Unpack())

end

function ENT:CollisionFilter(other)

    if other._is_rocket then return false end
    return true

end

function ENT:RocketTouch(other, tr)

    if other == self:GetOwner() then return end
    if other:GetClass() == self:GetClass() then return end

    if other.takedamage ~= DAMAGE_NO then

        if tr and tr.plane then

            T_Damage(other, self, self:GetOwner(), self.velocity, self:GetPos(), tr.plane.normal, self.dmg, 0, 0, MOD_ROCKET)

        else

            T_Damage(other, self, self:GetOwner(), self.velocity, self:GetPos(), Vector(0,0,0), self.dmg, 0, 0, MOD_ROCKET)

        end

    else

        -- TODO: Throw debris

    end

    T_RadiusDamage(self, self:GetOwner(), self.radius_dmg, other, self.dmg_radius, MOD_R_SPLASH)

    gi.WriteByte(svc_temp_entity)

    if self:WaterLevel() > 0 then
        gi.WriteByte(TE_ROCKET_EXPLOSION_WATER)
    else
        gi.WriteByte(TE_ROCKET_EXPLOSION)
    end
    gi.WritePosition( self:GetPos() )
    gi.multicast( self:GetPos(), MULTICAST_PHS )

    print("TOUCHED: " .. tostring(other))
    self:Remove()

end

function ENT:Think()

    BaseClass.Think(self)

    if CLIENT then

        if self.__lcurtime == CurTime() then return end
        self.__lcurtime = CurTime()
        self.__lastpos = self.__lastpos or self:GetPos()
        CL_RocketTrail(self.__lastpos, self:GetPos(), self)
        self.__lastpos = self:GetPos()

    end

end