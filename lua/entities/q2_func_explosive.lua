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

    self.takedamage = false

    if bit.band(sf, 1) ~= 0 then
        -- hide this and show it later
        self:SetSolid(SOLID_NONE)
    else
        self:SetSolid(SOLID_BSP)
        if self.targetname then
            self.use = function(self)
                self:Explode()
            end
        end
    end

    if bit.band(sf, 2) ~= 0 then self:SetFlagFX( EF_ANIM_ALL ) end
    if bit.band(sf, 4) ~= 0 then self:SetFlagFX( EF_ANIM_ALLFAST ) end

    if self.use == nil then
        self:SetHealth(100)

        self.Die = function( self, other, dmg )
            self:Explode()
        end

        self.takedamage = DAMAGE_YES

    else

        self:SetHealth(self.health or 100)

    end

end

function ENT:ExploTouch( entity )

end

function ENT:Explode()

    local mins, maxs = self:GetCollisionBounds()
    local pos = self:GetPos() + (mins + maxs) / 2

    local explode = ents.Create("env_explosion")
    explode:SetOwner(self)
    explode:SetPos(pos)
    explode:Spawn()
    explode:SetKeyValue("iMagnitude", 0)
    explode:Fire("Explode")
    self:Remove()

end