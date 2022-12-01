module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_entity"
ENT.PrintName = "Laser"
ENT.Interpolated = false

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.think = self.LaserStart
        self.nextthink = level.time + 1
    end

end

function ENT:LaserStart()

    self.movetype = MOVETYPE_NONE
    self.solid = SOLID_NONE
    self:SetFlagRFX(RF_BEAM)
    self:SetFlagRFX(RF_TRANSLUCENT)

    if bit.band(self.spawnflags, 64) ~= 0 then
        self:SetFrame(16)
    else
        self:SetFrame(4)
    end

    if bit.band(self.spawnflags, 2) ~= 0 then
        print("LASER SKIN 0")
        self:SetSkinNum(0xf0)
    elseif bit.band(self.spawnflags, 4) ~= 0 then
        print("LASER SKIN 1")
        self:SetSkinNum(0xd3)
    elseif bit.band(self.spawnflags, 8) ~= 0 then
        print("LASER SKIN 2")
        self:SetSkinNum(0xf1)
    elseif bit.band(self.spawnflags, 16) ~= 0 then
        print("LASER SKIN 3")
        self:SetSkinNum(0xdf)
    elseif bit.band(self.spawnflags, 32) ~= 0 then
        print("LASER SKIN 4")
        self:SetSkinNum(0xe3)
    else
        print("LASER HAS NO SET SKINNUM")
    end

    if not IsValid(self.enemy) then
        if self.target ~= nil then
            local ent = ents.FindByClass(self.target)[1]
            self.enemy = ent
        else
            G_SetMoveDir(self:GetAngles(), self.movedir)
        end
    end

    self.use = self.LaserUse
    self.think = self.LaserThink

    if self.dmg == 0 then self.dmg = 1 end

    self:SetCollisionBounds(Vector(-8,-8,-8), Vector(8,8,8))

    if bit.band(self.spawnflags, 1) ~= 0 then
        self:LaserOn()
    else
        self:LaserOff()
    end

    self:AddEFlags( EFL_FORCE_CHECK_TRANSMIT )

end

function ENT:LaserUse(other, activator)

    if not IsValid(activator) then return end
    self.activator = activator

    if bit.band(self.spawnflags, 1) ~= 0 then
        self:LaserOff()
    else
        self:LaserOn()
    end

end

function ENT:LaserThink()

    self.nextthink = level.time + level.frametime

    if IsValid(self.enemy) then
        local last_movedir = Vector(self.movedir)
        -- TODO
    end

    local count = 4
    if bit.band(self.spawnflags, 0x80000000) ~= 0 then count = 8 end

    local start = self:GetPos()
    local endpos = Vector(self.movedir)
    endpos:Mul(2048)
    endpos:Add(start)


    local ignore = self
    local tr = nil

    for i=1, 1000 do
        tr = gi.trace(start, nil, nil, endpos, ignore)
        if not IsValid(tr.ent) then break end

        if tr.ent.takedamage ~= DAMAGE_NO and not HasFlag(tr.ent, FL_IMMUNE_LASER) then
            if tr.ent.client == nil or tr.ent:Alive() then
                T_Damage(
                    tr.ent,
                    self,
                    self.activator or self, 
                    self.movedir,
                    tr.endpos,
                    vec3_origin,
                    self.dmg,
                    1,
                    DAMAGE_ENERGY,
                    MOD_TARGET_LASER)
            end
        end

        if not HasFlagSV(tr.ent, SVF_MONSTER) and tr.ent.client == nil then
            if bit.band(self.spawnflags, 0x80000000) ~= 0 then
                self.spawnflags = bit.band(self.spawnflags, bit.bnot(0x80000000))
                gi.WriteByte(svc_temp_entity)
                gi.WriteByte(TE_LASER_SPARKS)
                gi.WriteByte(count)
                gi.WritePosition(tr.endpos)
                gi.WriteDir(tr.plane.normal)
                gi.WriteByte(self:GetSkinNum())
                gi.multicast(tr.endpos, MULTICAST_PVS)
            end

            break
        end

        ignore = tr.ent
        start = tr.endpos
    end

    self:SetPosition(self:GetPos())
    self:SetOldPosition(tr.endpos)

end

function ENT:LaserOn()

    self.spawnflags = bit.bor(self.spawnflags, 1)
    self:ClearFlagSV(SVF_NOCLIENT)
    self:LaserThink()

end

function ENT:LaserOff()

    self.spawnflags = bit.band(self.spawnflags, bit.bnot(1))
    self:SetFlagSV(SVF_NOCLIENT)
    self.nextthink = 0

end

local function unboost(x)
    return math.pow(x/255, GAMMA_CORRECTION) * 255
end
local function CorrectPix(col)
    local r,g,b,a = util.UnpackPix(col)
    return unboost(r), unboost(g), unboost(b), unboost(a)
end

function ENT:Think()

    BaseClass.Think(self)
    if CLIENT then
        self:SetRenderBoundsWS(self:GetPosition(),self:GetOldPosition(), 8)
    end

end

function ENT:Draw()

    local color = self:GetSkinNum()
    local pal = quake2.PCX_GetPalette()
    local col = pal[1 + bit.band(color, 0xFF)]
    local r,g,b,a = CorrectPix(col)
    
    render.SetColorMaterial()
    --render.DrawBox(self:GetPosition(), self:GetAngles(), Vector(-8,-8,-8), Vector(8,8,8), Color(0,255,255))
    --render.DrawBox(self:GetOldPosition(), self:GetAngles(), Vector(-8,-8,-8), Vector(8,8,8), Color(255,0,255))

    render.DrawBeam(self:GetPosition(),self:GetOldPosition(), 8, 0, 0, Color(r,g,b))

end