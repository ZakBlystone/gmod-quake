module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_monster" )

ENT.Base = "q2_base_monster"
ENT.PrintName = "Explode Box"
ENT.Model = "models/objects/barrels/tris.md2"
ENT.StartHealth = 0
ENT.GibHealth = -80
ENT.ShouldGib = false
ENT.Interpolated = false

function ENT:Initialize()

    BaseClass.Initialize(self)

    self._is_explobox = true

    if self.LoadingSave then return end

    self:InitBox(Vector(-16,-16,0), Vector(16,16,40), MOVETYPE_STEP)

    if SERVER then
        if self.mass == 0 then self.mass = 400 end
        if self.health == 0 then self.health = 10 end
        if self.dmg == 0 then self.dmg = 150 end

        --TODO: do this in q2_base_entity
        self:SetHealth( self.health or 10 )

        SetFlagAI( self, AI_NOSTEP )
        self:ClearFlagSV( SVF_MONSTER )
        self.takedamage = DAMAGE_YES
        self.touch = self.BarrelTouch
        self.think = self.QDropToFloor
        self.die = self.ExploBoxDie
        self.nextthink = level.time + 2 * level.frametime
    end

end

function ENT:ExploBoxDie( attacker, dmg )

    if not IsValid(attacker) then return end

    self.think = self.Explode
    self.nextthink = level.time + 2 * level.frametime
    self.activator = attacker
    self.takedamage = DAMAGE_NO

end

function ENT:Explode()

    --[[local explode = ents.Create("env_explosion")
    explode:SetOwner(self:GetOwner())
    explode:SetPos(self:GetPos())
    explode:Spawn()
    explode:SetKeyValue("iMagnitude", self.dmg)
    explode:Fire("Explode")
    self:Remove()]]

    T_RadiusDamage(self, self.activator, self.dmg, nil, self.dmg + 40, MOD_BARREL )

    local te = TE_EXPLOSION1
    if self.groundentity then
        te = TE_EXPLOSION2
    end

    gi.WriteByte(svc_temp_entity)
	gi.WriteByte(te)
	gi.WritePosition(self:GetPos())
	gi.multicast(self:GetPos(), MULTICAST_PVS)

    self:Remove()

end

function ENT:BarrelTouch(other, tr)

    --TODO: Push physics

end