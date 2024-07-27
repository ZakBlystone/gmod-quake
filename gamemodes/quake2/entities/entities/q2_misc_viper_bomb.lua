module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Viper Bomb"
ENT.Model = "models/objects/bomb/tris.md2"
ENT.StartHealth = 0
ENT.Interpolated = true
ENT.Animated = false

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    self:InitBox(Vector(-8,-8,-8), Vector(8,8,8), MOVETYPE_NONE)

    if SERVER then
        if self.speed == 0 then self.speed = 300 end

        self.movetype = MOVETYPE_NONE
        self.use = self.BombUse
        self:SetSolid(SOLID_NONE)
        self:SetFlagSV(SVF_NOCLIENT)

        if self.dmg == 0 then self.dmg = 1000 end

    end

end

function ENT:BombUse( other, activator )

    self:SetSolid(SOLID_BBOX)
    self:SetFlagFX(EF_ROCKET)
    self.use = nil
    self:ClearFlagSV(SVF_NOCLIENT)
    self.movetype = MOVETYPE_TOSS
    self.prethink = self.BombPrethink
    self.touch = self.BombTouch
    self.activator = activator

    local viper = G_Find(nil, "classname", "q2_misc_viper")
    if not IsValid(viper) then return end

    self.velocity = viper.moveinfo.dir * viper.moveinfo.speed
    self.timestamp = level.time
    self.moveinfo.dir = viper.moveinfo.dir

end

function ENT:BombPrethink()

    self.groundentity = nil

    local diff = math.max(self.timestamp - level.time, -1)
    local v = self.moveinfo.dir * (1 + diff)
    v.z = diff

    diff = self:GetAngles().r
    local ang = v:Angle()
    ang.r = diff + 10

    self:QSetAngles(ang)

end

function ENT:BombTouch(other, tr)

    --print("BOMB TOUCHED, REMOVE")

    G_UseTargets(self, self.activator)

    --TODO: local org = self:GetPos()
    --self->s.origin[2] = self->absmin[2] + 1;

    T_RadiusDamage(self, self, self.dmg, nil, self.dmg + 40, MOD_BOMB)

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_EXPLOSION2)
    gi.WritePosition( self:GetPos() )
    gi.multicast( self:GetPos(), MULTICAST_PVS )

    self:Remove()

end