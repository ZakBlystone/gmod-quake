module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Explosive"
ENT.Author = "Zak"
ENT.NeverTransmitEventInDebug = true

ENT.DebugColor = Color(255,0,212)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    local sf = self.spawnflags

    self.takedamage = DAMAGE_NO

    if bit.band(sf, 1) ~= 0 then
        -- hide this and show it later
        self:SetSolid(SOLID_NONE)
        self:SetFlagSV(SVF_NOCLIENT)
        self.use = self.ExplosiveSpawn
    else
        self:SetSolid(SOLID_VPHYSICS)
        if self.targetname then
            self.use = self.ExplosiveUse
        end
    end

    if bit.band(sf, 2) ~= 0 then self:SetFlagFX( EF_ANIM_ALL ) end
    if bit.band(sf, 4) ~= 0 then self:SetFlagFX( EF_ANIM_ALLFAST ) end

    if self.use ~= self.ExplosiveUse then

        if self.health == 0 then self.health = 100 end
        self:SetHealth(self.health)

        self.die = self.ExplosiveDie
        self.takedamage = DAMAGE_YES

    else

        --self:SetHealth(self.health or 100)

    end

end

function ENT:ExplosiveSpawn( other )

    self:SetSolid(SOLID_VPHYSICS)
    self:ClearFlagSV(SVF_NOCLIENT)
    self.use = nil
    -- TODO: KillBox inside self

end

function ENT:ExplosiveUse( other, activator )

    self:Explode(self, activator, self.health, vec3_origin)

end

function ENT:ExplosiveDie( attacker, dmg )

    self:Explode( dmg:GetInflictor(), attacker, dmg, vec3_origin )

end

function ENT:ExploTouch( entity )

end

function ENT:Explode(inflictor, attacker, damage, point)

    local mins, maxs = self:GetCollisionBounds()
    local pos = self:GetPos() + (mins + maxs) / 2

    if self.dmg ~= 0 then
        T_RadiusDamage(self, attacker, self.dmg, nil, self.dmg+40, MOD_EXPLOSIVE)
    end

    gi.WriteByte(svc_temp_entity)
	gi.WriteByte(TE_EXPLOSION1)
	gi.WritePosition(pos)
	gi.multicast(pos, MULTICAST_PVS)

    G_UseTargets(self, attacker)

    self:Remove()

    --[[local explode = ents.Create("env_explosion")
    explode:SetOwner(self)
    explode:SetPos(pos)
    explode:Spawn()
    explode:SetKeyValue("iMagnitude", 0)
    explode:Fire("Explode")
    self:Remove()]]

end