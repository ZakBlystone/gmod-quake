module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Button"
ENT.Author = "Zak"
ENT.Sound_Press = Sound("quake2/switches/butn2.wav")
ENT.DebugColor = Color(0,255,0)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.touch = self.TouchButton

        if self.health ~= 0 then
            self.die = self.ButtonKilled
            self.takedamage = DAMAGE_YES
            self:SetHealth(self.health) --TODO: unify this so it is automatic
        end
    end

end

function ENT:ButtonKilled(attacker, dmg)

    self.activator = attacker
    self.health = self.max_health
    self.takedamage = DAMAGE_NO
    self:ButtonFire()

end

function ENT:TouchButton( entity )

    if self.debounce_touch and self.debounce_touch > level.time then return end

    self:DoSound( self.Sound_Press )

    G_UseTargets( self, entity )

    -- TODO: temporary
    self.debounce_touch = level.time + 1

end

function ENT:ButtonFire()

    G_UseTargets( self, self.activator )

end