module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Plat"
ENT.Author = "Zak"
ENT.Interpolated = true

ENT.Sound_Start = Sound("quake2/plats/pt1_strt.wav")
ENT.Sound_End = Sound("quake2/plats/pt1_end.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.nextthink = level.time + 1
        self.movetype = MOVETYPE_PUSH
        self.blocked = self.Blocked
        self.move = {
            state = 0,
            start_origin = Vector(0,0,0),
            end_origin = Vector(0,0,0),
            start_angles = Angle(0,0,0),
            end_angles = Angle(0,0,0),
            dir = Vector(0,0,0),
            distance = 0,
            wait = self.wait,
            current_speed = 0,
            move_speed = 0,
            next_speed = 0,
            remaining_distance = 0,
            decel_distance = 0,
            endfunc = nil,
        }
        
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

        self.pos1 = self:GetPos()
        self.pos2 = self:GetPos()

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
    if #player.GetAll() > 1 and waittime > 0 then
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

    if not IsValid(ent) or not ent:IsPlayer() then return end
    if ent:Health() <= 0 then return end

    if self.move.state == STATE_BOTTOM then
        print("GOING UP")
        self:WaitAndChange( self.GoUp )
    elseif self.move.state == STATE_TOP then
        print("WAITING TO GO DOWN")
        self.nextthink = level.time + 1
    end

end

function ENT:Blocked(other)

end

function ENT:DoUse(other, activator)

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

    self.move.remaining_distance = self.move.remaining_distance - self.move.current_speed

    if self.move.current_speed == 0 then
        self:CalcAccelMove()
    end

    self:Accelerate()

    if self.move.remaining_distance <= self.move.current_speed then
        self:MoveFinal()
        return
    end

    self.velocity = self.move.dir * self.move.current_speed * 10
    self.nextthink = level.time + level.frametime
    self.think = self.AccelMove

end

function ENT:CalcAccelMove()

    local function AccelerationDistance(target, rate)
        return target * ((target / rate) + 1) / 2
    end

    self.move.move_speed = self.move.speed

    if self.move.remaining_distance < self.move.accel then
        self.move.current_speed = self.move.remaining_distance
        return
    end

    local accel_dist = AccelerationDistance(self.move.speed, self.move.accel)
	local decel_dist = AccelerationDistance(self.move.speed, self.move.decel)

    if self.move.remaining_distance - accel_dist - decel_dist < 0 then
        local f = (self.move.accel +
        self.move.decel) / (self.move.accel * self.move.decel)

        self.move.move_speed = (-2 + math.sqrt(4-4*f*(-2 * self.move.remaining_distance))) / (2 * f)
        decel_dist = AccelerationDistance(self.move.move_speed, self.move.decel)
    end

    self.move.decel_distance = decel_dist

end

function ENT:Accelerate()

	if self.move.remaining_distance <= self.move.decel_distance then

		if self.move.remaining_distance < self.move.decel_distance then

			if self.move.next_speed ~= 0 then
				self.move.current_speed = self.move.next_speed
				self.move.next_speed = 0
				return;
            end

			if self.move.current_speed > self.move.decel then
				self.move.current_speed = self.move.current_speed - self.move.decel
            end
		end

		return;
	end

	if self.move.current_speed == self.move.move_speed then

		if self.move.remaining_distance - self.move.current_speed <
        self.move.decel_distance then

			local p1_distance = self.move.remaining_distance - self.move.decel_distance
			local p2_distance = self.move.move_speed * (1.0 - (p1_distance / self.move.move_speed))
			local distance = p1_distance + p2_distance
			self.move.current_speed = self.move.move_speed
			self.move.next_speed = self.move.move_speed - self.move.decel *
								   (p2_distance / distance)
			return
		end

	end

	if self.move.current_speed < self.move.speed then

		local old_speed = self.move.current_speed

		self.move.current_speed = self.move.current_speed + self.move.accel;

		if self.move.current_speed > self.move.speed then
			self.move.current_speed = self.move.speed;
        end

		if self.move.remaining_distance - self.move.current_speed >=
        self.move.decel_distance then
			return
		end

		local p1_distance = self.move.remaining_distance - self.move.decel_distance
		local p1_speed = (old_speed + self.move.move_speed) / 2.0
		local p2_distance = self.move.move_speed * (1.0 - (p1_distance / p1_speed))
		local distance = p1_distance + p2_distance
		self.move.current_speed =
			(p1_speed *
			 (p1_distance /
		 distance)) + (self.move.move_speed * (p2_distance / distance));
         self.move.next_speed = self.move.move_speed - self.move.decel *
							   (p2_distance / distance);
		return
	end

end

function ENT:MoveBegin()

    if self.move.speed * level.frametime >= self.move.remaining_distance then
        self:MoveFinal()
        return
    end

    self.velocity = self.move.dir * self.move.speed
    local frames = math.floor( (self.move.remaining_distance / self.move.speed) / level.frametime )

    self.move.remaining_distance = self.move.remaining_distance - frames * self.move.speed * level.frametime
    self.nextthink = level.time + (frames * level.frametime)
    self.think = self.MoveFinal

    print("BEGIN MOVE: " .. tostring(self.velocity) .. " " .. tostring(self.move.dir) .. " " .. self.move.speed)
    print("NEXT MOVE IN: " .. frames * level.frametime)

end

function ENT:MoveCalc(dest, func)

    self.velocity:SetUnpacked(0,0,0)
    self.move.dir:Set( dest - self:GetPos() )
    self.move.remaining_distance = self.move.dir:Length()
    self.move.endfunc = func

    self.move.dir:Normalize()

    print("MOVE DIR: " .. self.move.remaining_distance)

    if self.move.speed == self.move.accel and 
    self.move.speed == self.move.decel then
        if level.current_entity == (self:HasFlag(FL_TEAMSLAVE) and self.teammaster or self) then
            self:MoveBegin()
        else
            self.nextthink = level.time + level.frametime
            self.think = self.MoveBegin
        end
    else
        self.move.current_speed = 0
        self.think = self.AccelMove
        self.nextthink = level.time + level.frametime
    end

end

function ENT:MoveFinal()

    print("MOVE FINAL")
    if self.move.remaining_distance == 0 then self:MoveDone() return end

    self.velocity = self.move.dir * (self.move.remaining_distance / level.frametime)

    self.think = self.MoveDone
    self.nextthink = level.time + level.frametime

end

function ENT:MoveDone()

    print("MOVE DONE")
    self.velocity:SetUnpacked(0,0,0)
    self.move.endfunc(self)

end