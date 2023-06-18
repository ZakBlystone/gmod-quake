module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Plat"
ENT.Author = "Zak"
ENT.AutomaticFrameAdvance = true
ENT.Interpolated = false
ENT.ShouldNormalize = false
ENT.PhysVirtual = true

ENT.Sound_Start = Sound("quake2/plats/pt1_strt.wav")
ENT.Sound_End = Sound("quake2/plats/pt1_end.wav")

ENT.DebugColor = Color(255,0,255)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.nextthink = level.time + 1
        self.movetype = MOVETYPE_PUSH
        self.blocked = self.Blocked
        self.move = self.moveinfo
        
        if self.speed == 0 then
            self.speed = 20
        else
            self.speed = self.speed * 0.1 -- TODO: probably frametime
        end

        if self.accel == 0 then
            self.accel = 5
        else
            self.accel = self.accel * 0.1 -- TODO: probably frametime
        end

        if self.decel == 0 then
            self.decel = 5
        else
            self.decel = self.decel * 0.1 -- TODO: probably frametime
        end

        if self.dmg == 0 then self.dmg = 2 end
        if spawn_temp.lip == 0 then spawn_temp.lip = 8 end
        print("SPAWN WITH LIP: " .. spawn_temp.lip)

        self.pos1 = self:QGetPos()
        self.pos2 = self:QGetPos()

        if spawn_temp.height ~= 0 then
            self.pos2.z = self.pos2.z - spawn_temp.height * QUAKE2_SCALE
        else
            local mins, maxs = self:GetCollisionBounds()
            self.pos2.z = self.pos2.z - ((maxs.z - mins.z) - spawn_temp.lip * QUAKE2_SCALE)
        end

        self.use = self.DoUse

        self:SpawnTrigger()

        if self.targetname ~= nil then
            self.move.state = STATE_UP
        else
            self:QSetPos( self.pos2 )
            self:SetPos( self.pos2 )
            self.move.state = STATE_BOTTOM
        end

        self.move.start_origin = self.pos1
        self.move.start_angles = self:GetAngles()
        self.move.end_origin = self.pos2
        self.move.end_angles = self:GetAngles()

        self.move.speed = self.speed
        self.move.accel = self.accel
        self.move.decel = self.decel

        print("INIT NEXT THINK: " .. self.nextthink)
        --self:SetMoveType(_G.MOVETYPE_PUSH) -- WE PUSH
        --self:SetSaveValue("m_flMoveDoneTime", CurTime() + 1000)

        self.velocity:Set(Vector(0,0,0))
    end

end

function ENT:SpawnTrigger()

    local mins, maxs = self:GetCollisionBounds()
    local trigger = ents.Create("q2_func_plat_trigger")
    trigger:SetPos( (mins + maxs) / 2 )
    local lmins = mins - trigger:GetPos()
    local lmaxs = maxs - trigger:GetPos()

    lmins.x = lmins.x + 25 * QUAKE2_SCALE
    lmins.y = lmins.y + 25 * QUAKE2_SCALE

    lmaxs.x = lmaxs.x - 25 * QUAKE2_SCALE
    lmaxs.y = lmaxs.y - 25 * QUAKE2_SCALE
    lmaxs.z = lmaxs.z + 8 * QUAKE2_SCALE

    lmins.z = lmaxs.z - (self.pos1.z - self.pos2.z + spawn_temp.lip * QUAKE2_SCALE)

    if bit.band(self.spawnflags, PLAT_LOW_TRIGGER) ~= 0 then
        lmaxs.z = lmins.z + 8 * QUAKE2_SCALE
    end

    if lmaxs.x - lmins.x <= 0 then
        lmins.x = (mins.x - maxs.x) * 0.5
        lmaxs.x = lmins.x + 1 * QUAKE2_SCALE
    end

    if lmaxs.y - lmins.y <= 0 then
        lmins.y = (mins.y - maxs.y) * 0.5
        lmaxs.y = lmins.y + 1 * QUAKE2_SCALE
    end

    print(lmins, lmaxs)

    trigger:Spawn()
    trigger:SetSolid(SOLID_BBOX)
    trigger:SetMoveType(MOVETYPE_NONE)
    trigger:SetCollisionBounds(lmins, lmaxs)
    trigger:SetTrigger(true)
    trigger.plat = self

end

function ENT:WaitAndChangeThink()

    local after_wait_func = self.move.endfunc
    self.move.endfunc = nil
    after_wait_func(self)

end

function ENT:WaitAndChange(func)

    local waittime = 1.0 --TODO: coop_elevator_delay
    if #level.players > 1 and waittime > 0 then
        if self.nextthink == 0 then
            self.move.endfunc = func
            self.think = self.WaitAndChangeThink
            self.nextthink = level.time + waittime
        end
    else
        func(self)
    end

end

function ENT:TriggerTouched(ent)

    if not IsValid(ent) or not ent.client then return end
    if ent:Health() <= 0 then return end

    if self.move.state == STATE_BOTTOM then
        --print("GOING UP")
        self:WaitAndChange( self.GoUp )
    elseif self.move.state == STATE_TOP then
        --print("WAITING TO GO DOWN")
        self.nextthink = level.time + 1
    end

end

function ENT:Blocked(other)

end

function ENT:DoUse(other, activator)

    if self.think then return end
    self:GoDown()

end

function ENT:GoDown()

    -- TODO: Team slave

    self.move.state = STATE_DOWN
    self:MoveCalc(self.move.end_origin, self.HitBottom)

    self:DoSound( self.Sound_Start )

end

function ENT:GoUp()

    -- TODO: Team slave

    print("GO UP HAPPEN")
    self.move.state = STATE_UP
    self:MoveCalc(self.move.start_origin, self.HitTop)

    self:DoSound( self.Sound_Start )

end

function ENT:HitTop()

    -- TODO: Team slave

    self.move.state = STATE_TOP
    self.think = self.GoDown
    self.nextthink = level.time + 3
    self:DoSound( self.Sound_End )

end

function ENT:HitBottom()

    -- TODO: Team slave

    self.move.state = STATE_BOTTOM
    self:DoSound( self.Sound_End )

end

function ENT:AccelMove()

    phys_accel_move(self)

end

function ENT:CalcAccelMove()

    phys_calc_accel_move(self)

end

function ENT:Accelerate()

    phys_accelerate(self)

end

function ENT:MoveBegin()

    phys_move_begin(self)

end

function ENT:MoveCalc(dest, func)

    phys_move_calc(self, dest, func)

end

function ENT:MoveFinal()

    phys_move_final(self)

end

function ENT:MoveDone()

    phys_move_done(self)

end

if SERVER then

function ENT:Think()

    self:NextThink(CurTime())
    return true

end

function ENT:QPreFrame()

    self:QSetPos( self.origin )

end

function ENT:QPostFrame()

    local vel = self.velocity

    self:SetLocalVelocity( vel )
    self:SetMoveType(_G.MOVETYPE_PUSH)
    self:SetSaveValue("m_flMoveDoneTime", CurTime() + 10)

end

end