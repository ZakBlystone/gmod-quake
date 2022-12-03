module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Door"
ENT.Author = "Zak"
ENT.Interpolated = false
ENT.AutomaticFrameAdvance = true

ENT.DoorStartSound = Sound("quake2/doors/dr1_strt.wav")
ENT.DoorEndSound = Sound("quake2/doors/dr1_end.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.touch = self.TouchDoor
        G_SetMoveDir(self.q2_angles, self.movedir)
        self.blocked = self.DoorBlocked
        self.use = self.DoorUse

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

        self.moveinfo.distance = abs_dir:Dot(self.size) - spawn_temp.lip
        self.pos1 = self:GetPos()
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
        end

        self.moveinfo.speed = self.speed
        self.moveinfo.accel = self.accel
        self.moveinfo.devel = self.decel
        self.moveinfo.wait = self.wait

        self.moveinfo.start_origin = self.pos1
        self.moveinfo.start_angles = self:GetAngles()
        self.moveinfo.end_origin = self.pos2
        self.moveinfo.end_angles = self:GetAngles()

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
            -- Think_CalcMoveSpeed
        else
            self.think = self.SpawnTrigger
        end

    end

    self:SetMoveType(_G.MOVETYPE_PUSH)

end

function ENT:SpawnTrigger()

    local mins, maxs = self:GetCollisionBounds()
    local trigger = ents.Create("q2_func_door_trigger")
    trigger:SetPos( (mins + maxs) / 2 )
    local lmins = mins - trigger:GetPos()
    local lmaxs = maxs - trigger:GetPos()

    lmins.x = lmins.x - 60 * QUAKE2_SCALE
    lmins.y = lmins.y - 60 * QUAKE2_SCALE

    lmaxs.x = lmaxs.x + 60 * QUAKE2_SCALE
    lmaxs.y = lmaxs.y + 60 * QUAKE2_SCALE

    trigger:Spawn()
    trigger:SetSolid(SOLID_BBOX)
    trigger:SetMoveType(MOVETYPE_NONE)
    trigger:SetCollisionBounds(lmins, lmaxs)
    trigger:SetTrigger(true)
    trigger.door = self

    if bit.band(self.spawnflags, DOOR_START_OPEN) ~= 0 then
        self:UseAreaPortals(true)
        -- use areaportals
    end

    -- Think_CalcMoveSpeed

end

function ENT:UseAreaPortals(open) end

function ENT:TriggerTouched(other, plane)

    if not IsValid(other) then return end
    if other:Health() <= 0 then return end
    if not HasFlagSV(other, SVF_MONSTER) and not other.client then
        return
    end

    -- TODO: Monster door usage is bugged
    --bit.band(self.spawnflags, DOOR_NOMONSTER) ~= 0 and
    if HasFlagSV(other, SVF_MONSTER) then
        return
    end

    if level.time < self.touch_debounce_time then return end
    self.touch_debounce_time = level.time + 1.0

    self:DoorUse(other, other)

end

function ENT:DoorKilled()

end

function ENT:DoorBlocked()

    print("DOOR IS BLOCKED")

end

function ENT:DoorUse(other, activator)

    if not IsValid(activator) then return end

    if bit.band(self.spawnflags, DOOR_TOGGLE) ~= 0 then
        if self.moveinfo.state == STATE_UP or self.moveinfo.state == STATE_TOP then
            -- TODO teamchain
            self:DoorGoDown()
        end
        return
    end

    -- TODO teamchain
    self:DoorGoUp(activator)

end

function ENT:DoorGoUp(activator)

    if not IsValid(activator) then return end

    if self.moveinfo.state == STATE_UP then return end
    if self.moveinfo.state == STATE_TOP then return end

    -- TODO teamchain
    -- TODO sounds

    self.moveinfo.state = STATE_UP

    G_UseTargets(self, activator)
    self:UseAreaPortals(true)

    local move_time = self.moveinfo.distance / self.moveinfo.speed
    self:SetLocalVelocity(self.movedir * self.moveinfo.speed)
    self:SetSaveValue("m_flMoveDoneTime", CurTime() + move_time)

    self.move_done_time = CurTime() + move_time

    print("DOOR GO UP")

    self:DoSound(self.DoorStartSound)

end

function ENT:DoorGoDown()

    -- TODO teamchain
    -- TODO sounds

    if self.max_health ~= 0 then
        self.takedamage = DAMAGE_YES
        self.health = self.max_health
    end

    self.moveinfo.state = STATE_DOWN

    local move_time = self.moveinfo.distance / self.moveinfo.speed
    self:SetLocalVelocity(self.movedir * (self.moveinfo.speed * -1))
    self:SetSaveValue("m_flMoveDoneTime", CurTime() + move_time)

    self.move_done_time = CurTime() + move_time

    self:DoSound(self.DoorStartSound)

end

function ENT:TouchDoor()

end

function ENT:MoveDone()

    if self.moveinfo.state == STATE_TOP then
        if self.moveinfo.wait >= 0 then
            self.think = self.DoorGoDown
            self.nextthink = level.time + self.moveinfo.wait
        end
    end

    self:DoSound(self.DoorEndSound)

end

function ENT:Think()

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
function ENT:BeginFrame() end