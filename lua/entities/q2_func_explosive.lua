module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Explosive"
ENT.Author = "Zak"

function ENT:Initialize()

    BaseClass.Initialize(self)

    local sf = self.spawnflags
    print("SPAWNFLAGS: " .. sf)

    self.takedamage = DAMAGE_NO

    if bit.band(sf, 1) ~= 0 then
        -- hide this and show it later
        self:SetSolid(SOLID_NONE)
    else
        self:SetSolid(SOLID_BSP)
        if self.targetname then
            self.use = function(self, other, activator)
                self:Explode(self, other, self.health, vec3_origin)
            end
        end
    end

    if bit.band(sf, 2) ~= 0 then self:SetFlagFX( EF_ANIM_ALL ) end
    if bit.band(sf, 4) ~= 0 then self:SetFlagFX( EF_ANIM_ALLFAST ) end

    if self.use == nil then
        self:SetHealth(100)

        self.die = function( self, attacker, dmg )
            self:Explode( dmg:GetInflictor(), attacker, dmg, vec3_origin )
        end

        self.takedamage = DAMAGE_YES

    else

        self:SetHealth(self.health or 100)

    end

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