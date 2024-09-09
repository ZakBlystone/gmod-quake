module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Object"
ENT.Author = "Zak"

ENT.DebugColor = Color(80,255,89)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        if self.LoadingSave then return end
        
        self.movetype = MOVETYPE_PUSH

        if self.dmg == 0 then self.dmg = 100 end
        if self.spawnflags == 0 then
            self:SetSolid(SOLID_VPHYSICS)
            self.think = self.ObjectRelease
            self.nextthink = level.time + 2 * level.frametime
        else
            self:SetSolid(SOLID_NONE)
            self.use = self.ObjectUse
            self:SetFlagSV( SVF_NOCLIENT )
        end

        if bit.band(self.spawnflags, 2) ~= 0 then
            self:SetFlagFX(EF_ANIM_ALL)
        end

        if bit.band(self.spawnflags, 4) ~= 0 then
            self:SetFlagFX(EF_ANIM_ALLFAST)
        end

        self.clipmask = MASK_NPCSOLID

    end

end

function ENT:Touch( ent ) end
function ENT:ObjectTouch(other, tr)

    if not IsValid(other) or not tr then return end
    if other.takedamage == DAMAGE_NO then return end

    if tr.plane.normal.z < 1 then return end

    T_Damage(other, self, self, vec3_origin, self.origin, 
    vec3_origin, self.dmg, 1, 0, MOD_CRUSH)

end

function ENT:ObjectRelease()

    self.movetype = MOVETYPE_TOSS
    self.touch = self.ObjectTouch

end

function ENT:ObjectUse(other, activator)

    self:SetSolid(SOLID_VPHYSICS)
    self:ClearFlagSV(SVF_NOCLIENT)
    self.use = nil

    --TODO: KillBox(self)

    self:ObjectRelease()

end