module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Rotating"
ENT.Author = "Zak"
ENT.AutomaticFrameAdvance = true
ENT.Interpolated = false
ENT.PhysVirtual = true
ENT.PhysVirtualSync = true
ENT.ShouldCreateClientPhysics = true
ENT.StopForPlayer = true

ENT.DoorStartSound = Sound("quake2/doors/dr1_strt.wav")
ENT.DoorEndSound = Sound("quake2/doors/dr1_end.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        if self.LoadingSave then return end

        if bit.band(self.spawnflags, 32) ~= 0 then
            self.movetype = MOVETYPE_STOP
        else
            self.movetype = MOVETYPE_PUSH
        end

        self.movedir:Mul(0)
        if bit.band(self.spawnflags, 4) ~= 0 then
            self.movedir.z = 1.0
        elseif bit.band(self.spawnflags, 8) ~= 0 then
            self.movedir.x = 1.0
        else
            self.movedir.y = 1.0
        end

        if bit.band(self.spawnflags, 2) ~= 0 then
            self.movedir:Mul(-1)
        end

        if self.speed == 0 then self.speed = 100 end
        if self.dmg == 0 then self.dmg = 2 end

        self.use = self.RotatingUse
        --self.blocked = rotating_blocked

        if bit.band(self.spawnflags, 1) ~= 0 then
            self.use(self, nil, nil)
        end

        if bit.band(self.spawnflags, 64) ~= 0 then
            self:AddFlagFX(EF_ANIM_ALL)
        end

        if bit.band(self.spawnflags, 128) ~= 0 then
            self:AddFlagFX(EF_ANIM_ALLFAST)
        end

    end

    self:SetMoveType(_G.MOVETYPE_PUSH)
    self:SetSolid(SOLID_VPHYSICS)

end

function ENT:RotatingUse(other, activator)

    if self.avelocity:Length() > 0 then

        -- TODO sound
        self.avelocity:Mul(0)
        self.touch = nil

    else

        -- TODO sound
        self.avelocity:Set(self.movedir)
        self.avelocity:Mul(self.speed)

        if bit.band(self.spawnflags, 16) ~= 0 then
            self.touch = self.RotatingTouch
        end
    end

end

function ENT:RotatingTouch(other, tr)

    if not IsValid(other) then return end

    if self.avelocity:Length() > 0 then
        T_Damage(other, self, self, vec3_origin, other:GetPos(), vec3_origin, self.dmg, 1, 0, MOD_CRUSH)
    end

end