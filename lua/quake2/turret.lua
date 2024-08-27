module("quake2", package.seeall)

function turret_blocked(self, other)

    if other.takedamage ~= 0 then

        local attacker = nil
        if self.teammaster.owner ~= nil then
            attacker = self.teammaster.owner
        else
            attacker = self.teammaster
        end

        T_Damage(other, self, attacker, vec3_origin, other:GetPos(), 
        vec3_origin, self.teammaster.dmg, 10, 0, MOD_CRUSH)

    end

end

local v_forward = Vector()
local v_right = Vector()
local v_up = Vector()
local v_start = Vector()
function turret_breach_fire(self)

    AngleVectors(self.angles, v_forward, v_right, v_up)
    v_start:Set(v_forward)
    v_start:Mul(self.move_origin.x)
    v_start:Add(self.origin)
    v_right:Mul(self.move_origin.y)
    v_up:Mul(self.move_origin.z)
    v_start:Add(v_right)
    v_start:Add(v_up)

    local damage = 100 + math.random() * 50
    local speed = 550 + 50 * session_get().skill
    weapon_fire_rocket(self, v_start, v_forward, damage, speed, 150, damage)

    self:EmitSound("quake2/weapons/rocklf1a.wav", 75, 100, 1, CHAN_AUTO)

end

function turret_breach_think(self)

    local current_angles = Vector(self.angles)
    AnglesNormalize(current_angles)
    AnglesNormalize(self.move_angles)

    if self.move_angles.x > 180 then
        self.move_angles.x = self.move_angles.x - 360
    end
    self.move_angles.x = math.min(self.move_angles.x, self.pos1.x)
    self.move_angles.x = math.max(self.move_angles.x, self.pos2.x)

    if self.move_angles.y < self.pos1.y 
    or self.move_angles.y > self.pos2.y then
        local dmin = math.NormalizeAngle(math.abs(self.pos1.y - self.move_angles.y))
        local dmax = math.NormalizeAngle(math.abs(self.pos2.y - self.move_angles.y))

        if math.abs(dmin) < math.abs(dmax) then
            self.move_angles.y = self.pos1.y
        else
            self.move_angles.y = self.pos2.y
        end

    end

    local delta = self.move_angles - current_angles
    delta.x = math.NormalizeAngle(delta.x)
    delta.y = math.NormalizeAngle(delta.y)
    delta.z = 0

    delta.x = math.min(delta.x, self.speed * level.frametime)
    delta.x = math.max(delta.x, -1 * self.speed * level.frametime)
    delta.y = math.min(delta.y, self.speed * level.frametime)
    delta.y = math.max(delta.y, -1 * self.speed * level.frametime)

    delta:Mul(1.0 / level.frametime)
    self.avelocity:Set(delta)

    self.nextthink = level.time + level.frametime

    local ent = self.teammaster
    while ent ~= nil do
        ent.avelocity.y = self.avelocity.y
        ent = ent.teamchain
    end

    if IsValid(self.owner) then
        self.owner.avelocity.x = self.avelocity.x
        self.owner.avelocity.y = self.avelocity.y

        local angle = self.angles.y + self.owner.move_origin.y
        angle = angle * (math.pi / 180)

        local target = Vector()
        target.x = self.origin.x + math.cos(angle) * self.owner.move_origin.x
        target.y = self.origin.y + math.sin(angle) * self.owner.move_origin.x
        target.z = self.owner.origin.z

        local dir = target - self.owner.origin
        self.owner.velocity.x = dir.x * (1.0 / level.frametime)
        self.owner.velocity.y = dir.y * (1.0 / level.frametime)

        angle = self.angles.x * (math.pi / 180)
        local target_z = self.origin.z + 
        self.owner.move_origin.x * math.tan(angle) + self.owner.move_origin.z

        local diff = target_z - self.owner.origin.z
        self.owner.velocity.z = diff * (1.0 / level.frametime)

        if bit.band(self.spawnflags, 65536) ~= 0 then
            turret_breach_fire(self)
            self.spawnflags = bit.band(self.spawnflags, bit.bnot(65536))
        end

    end

end

function turret_breach_finish_init(self)

    if self.target == nil then
        -- TODO: error here
    else
        self.target_ent = G_PickTarget(self.target)
        self.move_origin:Set(self.target_ent.origin)
        self.move_origin:Sub(self.origin)
        self.target_ent:Remove()
    end

    self.teammaster.dmg = self.dmg
    self.think = turret_breach_think
    self.think(self)

end

function turret_driver_think(self)

    self.nextthink = level.time + level.frametime

    if not IsValid(self.enemy) or self.enemy:Health() <= 0 then
        self.enemy = nil
    end

    if not self.enemy then

        if not ai_find_target(self) then return end

        self.info.trail_time = level.time
        ClearFlagAI(self, AI_LOST_SIGHT)

    else

        if ai_visible(self, self.enemy) then
            if HasFlagAI(self, AI_LOST_SIGHT) then
                self.info.trail_time = level.time
                ClearFlagAI(self, AI_LOST_SIGHT)
            end
        else
            SetFlagAI(self, AI_LOST_SIGHT)
            return
        end

    end

    local target = Vector(self.enemy:GetPos())
    target.z = target.z + self.enemy.viewheight or 0
    local dir = target - self.target_ent.origin
    vectoangles(dir, self.target_ent.move_angles)

    if level.time < self.info.attack_finished then
        return
    end

    local reaction_time = (3 - session_get().skill)

    if (level.time - self.info.trail_time) < reaction_time then
        return
    end

    self.info.attack_finished = level.time + reaction_time + 1.0
    self.target_ent.spawnflags = bit.bor(self.target_ent.spawnflags, 65536)

end

function turret_driver_link(self)

    self.think = turret_driver_think
    self.nextthink = level.time + level.frametime

    self.target_ent = G_PickTarget(self.target)
    self.target_ent.owner = self
    self.target_ent.teammaster.owner = self
    self.angles:Set( self.target_ent.angles )

    local vec = self.target_ent.origin - self.origin
    vec.z = 0
    self.move_origin.x = vec:Length()

    local vec = self.origin - self.target_ent.origin
    vectoangles(vec, vec)
    AnglesNormalize(vec)

    self.move_origin.y = vec.y
    self.move_origin.z = self.origin.z - self.target_ent.origin.z

    local ent = self.target_ent.teammaster
    while ent.teamchain do
        ent = ent.teamchain
    end
    ent.teamchain = self
    self.teammaster = self.target_ent.teammaster
    self.flags = bit.bor(self.flags, FL_TEAMSLAVE)

end

function turret_driver_die(self, other, dmg)

    self.target_ent.move_angles.x = 0
    local ent = self.target_ent.teammaster
    while ent.teamchain do
        if ent.teamchain == self then break end
        ent = ent.teamchain
    end
    ent.teamchain = nil
    self.teammaster = nil
    self.flags = bit.band(self.flags, bit.bnot(FL_TEAMSLAVE))

    self.target_ent.owner = nil
    self.target_ent.teammaster.owner = nil

end