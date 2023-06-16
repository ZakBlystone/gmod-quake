module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Explosion"

function ENT:Initialize()

    BaseClass.Initialize(self)

    self.use = self.UseExplosion

end

function ENT:UseExplosion(other, activator)

    self.activator = activator

    if self.delay == 0 then
        self:Explode()
        return
    end

    self.think = self.Explode
    self.nextthink = level.time + self.delay

end

function ENT:Explode()

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_EXPLOSION1)
    gi.WritePosition(self:GetPos())
    gi.multicast(self:GetPos(), MULTICAST_PHS)

    --[[local explode = ents.Create("env_explosion")
    explode:SetOwner(self.activator)
    explode:SetPos(self:GetPos())
    explode:Spawn()
    explode:SetKeyValue("iMagnitude", self.dmg or 0)
    explode:Fire("Explode")]]

    T_RadiusDamage(self, self.activator, self.dmg, nil, self.dmg + 40, MOD_EXPLOSIVE )

    local save = self.delay
    self.delay = 0
    G_UseTargets(self, self.activator)
    self.delay = save

end