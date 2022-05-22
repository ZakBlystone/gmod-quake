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

    print("TARGET EXPLOSION SHOULD HAPPEN: " .. tostring(self.delay))

    if self.delay == 0 then
        self:Explode()
        return
    end

    self.think = self.Explode
    self.nextthink = level.time + self.delay

end

function ENT:Explode()

    --TODO: proper damage values
    local explode = ents.Create("env_explosion")
    explode:SetOwner(self.activator)
    explode:SetPos(self:GetPos())
    explode:Spawn()
    explode:SetKeyValue("iMagnitude", self.dmg or 0)
    explode:Fire("Explode")

    local save = self.delay
    self.delay = 0
    G_UseTargets(self, self.activator)
    self.delay = save

end

EntDebugMarker(ENT, "TARGET EXPLOSION")