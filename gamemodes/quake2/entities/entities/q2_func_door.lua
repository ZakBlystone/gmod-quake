module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Door"
ENT.Author = "Zak"
ENT.AutomaticFrameAdvance = true
ENT.Interpolated = false
ENT.PhysVirtual = true
ENT.ShouldCreateClientPhysics = true

ENT.DoorStartSound = Sound("quake2/doors/dr1_strt.wav")
ENT.DoorEndSound = Sound("quake2/doors/dr1_end.wav")

local meta = {}
meta.__index = meta
meta.__tostring = function(self)
    return tostring(self.state) .. "+" .. tostring(self.wait)
end

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:SetMoveType(_G.MOVETYPE_PUSH)

    if SERVER then

        -- Don't change anything if loading from savegame
        if self.LoadingSave then return end

        if not self.team or self.team == "" then
            self.teammaster = self
        end

        G_SetMoveDir(self.q2_angles, self.movedir)
        self.blocked = self.DoorBlocked
        self.use = door_use
        self.movetype = MOVETYPE_PUSH
        self.angles:Mul(0)

        if self.speed == 0 then self.speed = 100 end
        if session_get().deathmatch ~= 0 then self.speed = self.speed * 2 end
        if self.accel == 0 then self.accel = self.speed end
        if self.decel == 0 then self.decel = self.speed end
        if self.wait == 0 then self.wait = 3 end
        if spawn_temp.lip == 0 then spawn_temp.lip = 8 end
        if self.dmg == 0 then self.dmg = 2 end

        local mx,my,mz = self.movedir:Unpack()
        local abs_dir = Vector(
            math.abs(mx),
            math.abs(my),
            math.abs(mz)
        )

        self.moveinfo.distance = abs_dir:Dot(self.size) - spawn_temp.lip * QUAKE2_SCALE
        self.pos1 = Vector(self:GetPos())
        self.pos2 = self.pos1 + self.movedir * self.moveinfo.distance

        if bit.band(self.spawnflags, DOOR_START_OPEN) ~= 0 then
            self:SetPos(self.pos2)
            self.pos1, self.pos2 = self.pos2, self.pos1
            self.movedir = self.movedir * -1
        end

        self.moveinfo.state = STATE_BOTTOM

        if self.health ~= 0 then
            self.takedamage = DAMAGE_YES
            self.die = self.DoorKilled
            self.max_health = self.health
            self:SetHealth(self.max_health)
        elseif self.targetname ~= nil and self.message ~= nil then
            self.touch = self.TouchDoor
        end

        self.moveinfo.speed = self.speed
        self.moveinfo.accel = self.accel
        self.moveinfo.decel = self.decel
        self.moveinfo.wait = self.wait

        self.moveinfo.start_origin:Set(self.pos1)
        self.moveinfo.start_angles:Set(self.angles)
        self.moveinfo.end_origin:Set(self.pos2)
        self.moveinfo.end_angles:Set(self.angles)

        if bit.band(self.spawnflags, 16) ~= 0 then
            self:SetFlagFX(EF_ANIM_ALL)
        end

        if bit.band(self.spawnflags, 64) ~= 0 then
            self:SetFlagFX(EF_ANIM_ALLFAST)
        end

        if not self.team then
            self.teammaster = ent
        end

        self.nextthink = level.time + level.frametime

        if self.health ~= 0 or self.targetname ~= nil then
            self.think = door_calc_move_speed
        else
            self.think = door_spawn_trigger
        end

    end

end

function ENT:QThink()

    BaseClass.QThink(self)

    self:UpdateDebugStr()

end

function ENT:FillDebugKeys(t)

    setmetatable(self.moveinfo, meta)

    BaseClass.FillDebugKeys(self, t)

    t[#t+1] = "moveinfo"

end

function ENT:TriggerTouched(other, plane)

    if not IsValid(other) then return end
    if (other.health or 0) <= 0 then return end
    if (other.IsQuake2 and not other:HasFlagSV(SVF_MONSTER)) or not other.client then return end
    if bit.band(self.spawnflags, DOOR_NOMONSTER) ~= 0 and (other.IsQuake2 and other:HasFlagSV(SVF_MONSTER)) then return end

    if level.time < self.touch_debounce_time then return end
    self.touch_debounce_time = level.time + 1

    --print("USING DOOR: " .. tostring(self))
    door_use(self, other, other)

end

function ENT:DoorKilled(other, dmg)

    local ent = self.teammaster
    while ent do
        ent.health = ent.maxhealth
        ent.takedamage = DAMAGE_NO
        ent = ent.teamchain
    end

    local attacker = dmg:GetAttacker()
    door_use(self.teammaster, attacker, attacker)

end

function ENT:DoorBlocked()

    print("DOOR IS BLOCKED")

end

function ENT:TouchDoor(other)

    if not IsValid(other) then return end
    if not other.client then return end

    if level.time < self.touch_debounce_time then return end
    self.touch_debounce_time = level.time + 5

    if self.message ~= nil then
        gi.centerprintf(other, "%s", self.message)
        other:EmitSound("quake2/misc/talk1.wav")
    end

end

--[[function ENT:Think()

    if SERVER then

        if self.move_done_time then

            local remain = self.move_done_time - CurTime()
            if remain <= 0 then
                self.move_done_time = nil
                self:SetLocalVelocity(Vector(0,0,0))
                if self.moveinfo.state == STATE_UP then
                    self.moveinfo.state = STATE_TOP
                    self:SetPos(self.pos2)
                    self:MoveDone()
                elseif self.moveinfo.state == STATE_DOWN then
                    self.moveinfo.state = STATE_BOTTOM
                    self:SetPos(self.pos1)
                    self:MoveDone()
                end
            end

        end

    end

    self:NextThink(CurTime())
    return true

end

function ENT:QPostFrame() end
function ENT:BeginFrame() end]]