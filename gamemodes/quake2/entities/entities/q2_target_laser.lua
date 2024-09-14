module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_entity"
ENT.PrintName = "Laser"
ENT.Interpolated = false

cvar_debug_lasers = CreateConVar("q2_debug_lasers", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)

function ENT:UpdateTransmitState()

    local base = BaseClass.UpdateTransmitState(self)
    if base == TRANSMIT_ALWAYS then return base end

     -- TODO: Figure out why this won't do PVS
    return self:HasFlagSV( SVF_NOCLIENT ) and TRANSMIT_NEVER or TRANSMIT_ALWAYS

end

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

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
        self.frame = 16
    else
        self.frame = 4
    end

    if bit.band(self.spawnflags, 2) ~= 0 then
        self:SetSkinNum(0xf0)
    elseif bit.band(self.spawnflags, 4) ~= 0 then
        self:SetSkinNum(0xd3)
    elseif bit.band(self.spawnflags, 8) ~= 0 then
        self:SetSkinNum(0xf1)
    elseif bit.band(self.spawnflags, 16) ~= 0 then
        self:SetSkinNum(0xdf)
    elseif bit.band(self.spawnflags, 32) ~= 0 then
        self:SetSkinNum(0xe3)
    else
        print("LASER HAS NO SET SKINNUM")
    end

    if not IsValid(self.enemy) then
        if self.target ~= nil then
            local ent = G_Find(nil, "targetname", self.target)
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

local v_absmin, v_absmax, v_dir = Vector(), Vector(), Vector()
local v_start, v_endpos, v_lastmovedir = Vector(), Vector(), Vector()
function ENT:LaserThink()

    self.nextthink = level.time + level.frametime

    if IsValid(self.enemy) then
        v_lastmovedir:Set(self.movedir)
        local mins, maxs = self.enemy.mins, self.enemy.maxs --:GetCollisionBounds()
        local pos = self.enemy.origin --:GetPos()
        v_absmin:Set(pos)
        v_absmin:Add(mins)
        v_absmax:Set(pos)
        v_absmax:Add(maxs)
        v_dir:Set(v_absmin)
        v_dir:Add(v_absmax)
        v_dir:Div(2)
        v_dir:Sub(self.origin)
        v_dir:Normalize()
        self.movedir:Set(v_dir)

        if self.movedir == v_lastmovedir then
            self.spawnflags = bit.bor(self.spawnflags, 0x80000000)
        end
    end

    local count = 4
    if bit.band(self.spawnflags, 0x80000000) ~= 0 then count = 8 end

    local start = v_start v_start:Set(self:GetPos())
    local endpos = v_endpos v_endpos:Set(self.movedir)
    endpos:Mul(2048)
    endpos:Add(start)
    start:Add(self.movedir)


    local ignore = self
    local tr = nil

    for i=1, 100 do
        tr = gi.trace(start, nil, nil, endpos, ignore, MASK_SHOT, COLLISION_GROUP_NONE, true)

        if not IsValid(tr.ent) then break end

        if tr.ent.takedamage ~= DAMAGE_NO and not HasFlag(tr.ent, FL_IMMUNE_LASER) then
            if tr.ent.client == nil or (tr.ent.Alive == nil or tr.ent:Alive()) then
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

                break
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

        --if true then break end
    end

    local ed = level.edict_data[self.index]
    ed.prev_origin:Set( tr.endpos )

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
        local ed = level_get_edict_data(self:EntIndex())
        self:SetRenderBoundsWS(ed.new_origin,ed.old_origin, 8)
        self:SetRenderMode(RENDERMODE_TRANSCOLOR)
    end

end

function ENT:Draw() end

local beam_col = Color(0,0,0)
function ENT:DrawTranslucent()

    local ed = level_get_edict_data(self:EntIndex())
    local color = self:GetSkinNum()
    local pal = quake2.PCX_GetPalette()
    local col = pal[1 + bit.band(color, 0xFF)]
    local r,g,b,a = CorrectPix(col)
    beam_col:SetUnpacked(r,g,b,80)

    render.SetColorMaterial()

    if cvar_debug_lasers:GetBool() then
        render.DrawBox(ed.new_origin, self:GetAngles(), Vector(-8,-8,-8), Vector(8,8,8), Color(0,255,255))
        render.DrawBox(ed.old_origin, self:GetAngles(), Vector(-8,-8,-7), Vector(8,8,7), Color(255,0,255))
    end

    render.DrawBeam(ed.new_origin,ed.old_origin, 8, 0, 0, beam_col)

end