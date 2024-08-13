module("quake2", package.seeall)

TRAIN_START_ON = 1
TRAIN_TOGGLE = 2
TRAIN_BLOCK_STOPS = 4

function func_train_use( self, other, activator )

    if not IsValid(activator) then return end

    self.activator = activator

    if bit.band(self.spawnflags, TRAIN_START_ON) ~= 0 then
        if bit.band(self.spawnflags, TRAIN_TOGGLE) == 0 then
            return
        end

        self.spawnflags = bit.band(self.spawnflags, bit.bnot(TRAIN_START_ON))
        self.velocity = Vector(0,0,0)
        self.nextthink = 0
    else
        if IsValid(self.target_ent) then
            func_train_resume(self)
        else
            func_train_next(self)
        end
    end

end

function func_train_blocked( self, other )

    if not IsValid(other) then print("INVALID OBSTACLE ON TRAIN!") return end

    if not HasFlagSV(other, SVF_MONSTER) and other.client == nil then
        T_Damage(other, self, self, vec3_origin, other.origin, 
            vec3_origin, 100000, 1, 0, MOD_CRUSH)

        -- TODO: additional checking?
        return
    end

    if level.time < self.touch_debounce_time then return end
    if self.dmg == 0 then return end

    T_Damage(other, self, self, vec3_origin, other.origin,
        vec3_origin, self.dmg, 1, 0, MOD_CRUSH)

end

function func_train_wait( self )

    if IsValid(self.target_ent) and self.target_ent.pathtarget ~= nil then
        local ent = self.target_ent
        local savetarget = ent.target
        ent.target = ent.pathtarget
        G_UseTargets(ent, self.activator)
        ent.target = savetarget
    end

    if self.moveinfo.wait ~= 0 then

        if self.moveinfo.wait > 0 then
            self.nextthink = level.time + self.moveinfo.wait
            self.think = func_train_next
        elseif bit.band(self.spawnflags, TRAIN_TOGGLE) ~= 0 then
            func_train_next(self)
            self.spawnflags = bit.band(self.spawnflags, bit.bnot(TRAIN_START_ON))
            self.velocity = Vector(0,0,0)
            self.nextthink = 0
        end

        if not self:HasFlag(FL_TEAMSLAVE) then

            if self.moveinfo.sound_end ~= nil then

                self:EmitSound( self.moveinfo.sound_end )

            end
            --TODO: stop looping sound

        end

    else

        func_train_next(self)

    end

end

function func_train_find( self )

    if self.target == nil then
        print("NO TARGET SPECIFIED")
        return
    end

    local ent = G_PickTarget(self.target)
    if not IsValid(ent) then
        print("NO TARGET FOR : " .. self.target)
        return 
    end

    self.target = ent.target

    local mins, maxs = self:GetCollisionBounds()
    self:SetPos( ent:GetPos() - mins )

    if self.targetname == nil then
        self.spawnflags = bit.bor(self.spawnflags, TRAIN_START_ON)
    end

    if bit.band(self.spawnflags, TRAIN_START_ON) ~= 0 then
        self.nextthink = level.time + level.frametime
        self.think = func_train_next
        self.activator = self
    end

end

function func_train_next( self )

    local first = true

::again::
    if self.target == nil then return end
    local ent = G_PickTarget(self.target)
    if not IsValid(ent) then return end

    self.target = ent.target

    local mins, maxs = self:GetCollisionBounds()
    if bit.band(ent.spawnflags, 1) ~= 0 then
        if not first then
            return
        end

        first = false
        self:SetPos( ent:GetPos() - mins )
        self:SetPosition( self:GetPos() )
        self:SetOldPosition( self:GetPos() )
        self:PostEvent( EV_OTHER_TELEPORT )
        -- TODO: self.s.old_origin = self.origin
        --       self.s.event = EV_OTHER_TELEPORT
        goto again
    end

    self.moveinfo.wait = ent.wait
    self.target_ent = ent

    if not self:HasFlag(FL_TEAMSLAVE) then

        if self.moveinfo.sound_start ~= nil then

            self:EmitSound( self.moveinfo.sound_start )

        end
        --TODO: start looping sound

    end

    local dest = ent:GetPos() - mins
    self.moveinfo.state = STATE_TOP
    self.moveinfo.start_origin = Vector(self:GetPos())
    self.moveinfo.end_origin = dest
    phys_move_calc(self, dest, func_train_wait)
    self.spawnflags = bit.bor(self.spawnflags, TRAIN_START_ON)

end

function func_train_resume( self )

    local ent = self.target_ent
    if not IsValid(ent) then return end

    local mins, maxs = self:GetCollisionBounds()
    local dest = ent:GetPos() - mins
    self.moveinfo.state = STATE_TOP
    self.moveinfo.start_origin = Vector(self:GetPos())
    self.moveinfo.end_origin = dest
    phys_move_calc(self, dest, func_train_wait)
    self.spawnflags = bit.bor(self.spawnflags, TRAIN_START_ON)

end