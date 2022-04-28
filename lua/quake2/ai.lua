module("quake2", package.seeall)

local function anglemod(yaw)
    if yaw < 0 then yaw = yaw + 360 end
    return math.fmod(yaw, 360)
end

function ai_set_sight_client()

    level.sight_client = nil

    local function test(client)
        if client:Health() > 0 and not client:IsFlagSet(FL_NOTARGET) then
            level.sight_client = client
            return true
        end
    end

    local players = player.GetAll()
    if #players == 1 then
        test(players[1])
        return
    end

    -- TODO: Solve this for multiple clients
    for k, v in ipairs(player.GetAll()) do
        if test(v) then return end
    end

end

function ai_move(self, dist)

    print("AI MOVE")

    move_walk(self, self:GetAngles().yaw, dist)

end

function ai_stand(self, dist)

    if dist ~= 0 then

        move_walk(self, self:GetAngles().yaw, dist)

    end

    if bit.band(self.info.ai_flags, AI_STAND_GROUND) ~= 0 then
        if IsValid(self.enemy) then
            local v = self.enemy:GetPos() - self:GetPos()
            self.ideal_yaw = util.v_to_yaw(v)

            local angles = self:GetAngles()
            if angles.yaw ~= self.ideal_yaw and bit.band(self.info.ai_flags, AI_TEMP_STAND_GROUND) ~= 0 then
                self.info.ai_flags = bit.band(self.info.ai_flags, bit.bnot( bit.bor( AI_STAND_GROUND, AI_TEMP_STAND_GROUND ) ))
            end

            move_change_yaw(self)
            ai_check_attack(self)

        else

            ai_find_target(self)

        end
        return
    end

    if ai_find_target(self) then return end

    if CurTime() > self.info.pause_time then
        self.info.walk(self)
        return
    end

    local spawnflags = self:GetSpawnFlags()
    if bit.band(spawnflags, 1) ~= 0 and CurTime() > self.info.idle_time then
        if self.info.idle_time ~= 0 then
            self.info.idle(self)
            self.info.idle_time = CurTime() + 15 + math.random() * 15
        else
            self.info.idle_time = CurTime() + math.random() * 15
        end
    end

end

function ai_walk(self, dist)

    if not IsValid(self) then return false end

    move_to_goal(self, dist)

    if ai_find_target(self) then return end

    if self.info.search ~= nil and CurTime() > self.info.idle_time then
        if self.info.idle_time ~= 0 then
            self.info.search(self)
            self.info.idle_time = CurTime() + 15 + math.random() * 15
        else
            self.info.idle_time = CurTime() + math.random() * 15
        end
    end
    
end

function ai_charge(self, dist)

    local v = Vector()
    if IsValid(self.enemy) then

        v = self.enemy:GetPos() - self:GetPos()

    end

    self.ideal_yaw = v_to_yaw(v)
    move_change_yaw(self)

    if dist ~= 0 then
        move_walk(self, self:GetAngles().yaw, dist)
    end

end

function ai_turn(self, dist)

    if dist ~= 0 then
        move_walk(self, self:GetAngles().yaw, dist)
    end

    if ai_find_target(self) then
        return
    end

    move_change_yaw(self)

end

function ai_range(self, other)

    if not IsValid(self) or not IsValid(other) then return 0 end

    local len = self:GetPos():Distance(other:GetPos())
    if len < MELEE_DISTANCE then return RANGE_MELEE end
    if len < 500 then return RANGE_NEAR end
    if len < 1000 then return RANGE_MID end
    return RANGE_FAR

end

function ai_visible(self, other)

    if not IsValid(self) or not IsValid(other) then return false end

    local spot1 = self:GetPos()
    spot1.z = spot1.z + (self.viewheight or 24)

    local spot2 = other:GetPos()
    spot2.z = spot2.z + (self.viewheight or 24)

    local trace = g_trace(spot1, nil, nil, spot2, self, MASK_OPAQUE)
    return trace.fraction == 1

end

function ai_infront(self, other)

    if not IsValid(self) or not IsValid(other) then return false end

    local forward = self:GetAngles():Forward()
    local delta = other:GetPos() - self:GetPos()
    delta:Normalize()

    return delta:Dot( forward ) > 0.3

end

function ai_found_target(self)

end

function ai_find_target(self)

    if not IsValid(self) then return false end

    if bit.band(self.info.ai_flags, AI_GOOD_GUY) ~= 0 then return false end
    if bit.band(self.info.ai_flags, AI_COMBAT_POINT) ~= 0 then return false end

    local heard_it = false
    local spawnflags = self:GetSpawnFlags()
    local client = nil

    if level.sight_entity_framenum >= (level.framenum-1) and
    bit.band(spawnflags, 1) == 0 then
        client = level.sight_entity
        if IsValid(client) and client.enemy == self.enemy then
            return false
        end
    elseif level.sound_entity_framenum >= (level.framenum-1) then
        client = level.sound_entity
        heard_it = true
    elseif not IsValid(self.enemy) and 
    level.sound2_entity_framenum >= (level.framenum-1) and 
    bit.band(spawnflags, 1) == 0 then
        client = level.sound2_entity
        heard_it = true
    else
        client = level.sight_client
        if not IsValid(client) then return false end
    end

    if not IsValid(client) then return false end
    if client == self.enemy then return true end

    if client:IsPlayer() then
        if client:IsFlagSet(FL_NOTARGET) then return false end
    elseif client.is_monster then
        if not IsValid(client.enemy) then return false end
        if client.enemy:IsFlagSet(FL_NOTARGET) then return false end
    elseif heard_it then
        local owner = client:GetOwner()
        if owner:IsFlagSet(FL_NOTARGET) then return false end
    else
        return false
    end

    if not heard_it then
        local r = ai_range(self, client)
        if r == RANGE_FAR then return false end
        
        -- TODO: can't really do light checks just yet
        --if client.light_level <= 5 then return false end

        if not ai_visible(self, client) then return false end
        if r == RANGE_NEAR then
            if client.show_hostile and client.show_hostile < CurTime() 
            and not ai_infront(self, client) then
                return false
            end
        elseif r == RANGE_MID then
            if not ai_infront(self, client) then return false end
        end

        self.enemy = client
--[[
		if (strcmp(self->enemy->classname, "player_noise") != 0)
		{
			self->monsterinfo.aiflags &= ~AI_SOUND_TARGET;

			if (!self->enemy->client)
			{
				self->enemy = self->enemy->enemy;

				if (!self->enemy->client)
				{
					self->enemy = NULL;
					return false;
				}
			}
		}
]]
    else

        -- TODO: we don't have PAS at the moment, so just use distance
        if bit.band(spawnflags, 1) ~= 0 then
            if not ai_visible(self, client) then return false end
        end

        local delta = self:GetPos():Distance(client:GetPos())
        if delta > 1000 then return false end

        -- TODO: we don't have access to area info either :(
        
        self.ideal_yaw = v_to_yaw( delta )
        move_change_yaw(self)

        self.info.ai_flags = bit.bor(self.info.ai_flags, AI_SOUND_TARGET)
        self.enemy = client

    end

    ai_found_target(self)

    if bit.band(self.info.ai_flags, AI_SOUND_TARGET) == 0 and self.info.sight then
        self.info.sight(self, self.enemy)
    end

    return true

end

function ai_facing_ideal(self)

    if not IsValid(self) then return false end

    local delta = anglemod( self:GetAngles().yaw - self.ideal_yaw )

    if delta > 45 and delta < 315 then return false end
    return true

end

local enemy_range = 0
local enemy_yaw = 0
function monster_check_attack(self)

    if not IsValid(self) or not IsValid(self.enemy) then return false end

    if self.enemy:Health() > 0 then
        local spot1 = self:GetPos()
        spot1.z = spot1.z + (self.viewheight or 24)
    
        local spot2 = self.enemy:GetPos()
        spot2.z = spot2.z + (self.viewheight or 24)

        -- check for clear shot
        local trace = g_trace(spot1, nil, nil, spot2, self, bit.bor(CONTENTS_SOLID, CONTENTS_MONSTER, CONTENTS_SLIME, CONTENTS_WINDOW))
        if trace.ent ~= self.enemy then return false end
    end

    if enemy_range == RANGE_MELEE then
        if self:Skill() == SKILL_EASY and math.random(3) ~= 0 then
            return false
        end

        if self.info.melee then
            self.info.attack_state = AS_MELEE
        else
            self.info.attack_state = AS_MISSILE
        end

        return true
    end

    if self.info.attack == nil then return false end
    if CurTime() < self.info.attack_finished then return false end
    if enemy_range == RANGE_FAR then return false end

    local chance = 0
    if bit.band(self.info.ai_flags, AI_STAND_GROUND) ~= 0 then
        chance = 0.4
    elseif enemy_range == RANGE_NEAR then
        chance = 0.1
    elseif enemy_range == RANGE_MID then
        chance = 0.02
    else
        return false
    end

    if self:Skill() == SKILL_EASY then chance = chance * 0.5 end
    if self:Skill() >= SKILL_HARD then chance = chance * 2 end

    if math.random() < chance then
        self.info.attack_state = AS_MISSILE
        self.info.attack_finished = CurTime() + 2 * math.random()
        return true
    end

    if self.CanFly then
        if math.random() < 0.3 then
            self.info.attack_state = AS_SLIDING
        else
            self.info.attack_state = AS_STRAIGHT
        end
    end

    return false

end

function ai_run_melee(self)
    
    if not IsValid(self) then return false end

    self.ideal_yaw = enemy_yaw
    move_change_yaw(self)

    if ai_facing_ideal(self) then

        if self.info.melee ~= nil then
            self.info.melee(self)
            self.info.attack_state = AS_STRAIGHT
        end

    end

end

function ai_run_missile(self)

    if not IsValid(self) then return false end

    self.ideal_yaw = enemy_yaw
    move_change_yaw(self)

    if ai_facing_ideal(self) then

        if self.info.attack ~= nil then
            self.info.attack(self)
            self.info.attack_state = AS_STRAIGHT
        end

    end

end

function ai_run_slide(arguments, distance)
   
    if not IsValid(self) then return false end

    self.ideal_yaw = enemy_yaw
    move_change_yaw(self)

    local ofs = self.info.lefty and 90 or -90
    
    if move_walk(self, self.ideal_yaw + ofs, distance) then
        return
    end

    self.info.lefty = not self.info.lefty
    move_walk(self, self.ideal_yaw - ofs, distance)
    
end

function ai_check_attack(self)

end

function mframes(t)

    for _,v in ipairs(t) do
        v.ai = v[1]
        v.dist = v[2]
        v.think = v[3]
        v.args = {v[4]} --todo, pack remaining args
    end
    return t

end

function movedata(t)

    local x = {}
    x.first_frame = t[1]
    x.last_frame = t[2]
    x.frame = t[3]
    x.end_func = t[4]
    return x

end