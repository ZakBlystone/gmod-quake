module("quake2", package.seeall)

local enemy_vis = false
local enemy_infront = false
local enemy_range = 0
local enemy_yaw = 0

cvar_ai_notarget = CreateConVar("q2_ai_notarget", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)

G_LOOP_SAFE = 0

local function anglemod(yaw)
    if yaw < 0 then yaw = yaw + 360 end
    return math.fmod(yaw, 360)
end

function ai_set_sight_client()

    loop_safe()
    level.sight_client = nil

    if level.intermissiontime ~= 0 then return end

    local function test(client)
        if client:Health() > 0 and not HasFlag(client, FL_NOTARGET) then
            level.sight_client = client
            return true
        end
    end

    local players = level.players
    if #players == 1 then
        test(players[1])
        return
    end

    local players = level.players
    local ply = players[math.random(1,#players)]

    if not IsValid(ply) then return end

    if test(ply) then return end
    -- TODO: Solve this for multiple clients
    --[[for k, v in ipairs(player.GetAll()) do
        if test(ply) then return end
    end]]

end

function ai_move(self, dist)

    --print("AI MOVE")

    loop_safe()
    move_walk(self, self:GetAngles().yaw, dist)

end

local v_ai_stand_delta = Vector()
function ai_stand(self, dist)

    loop_safe()

    if dist ~= 0 then

        move_walk(self, self:GetAngles().yaw, dist)

    end

    --print("STAND: " .. self.info.pause_time)

    if self:HasFlagAI(AI_STAND_GROUND) then
        --print("WE ARE STANDING GROUND")
        if IsValid(self.enemy) then
            v_ai_stand_delta:Set(self.enemy:GetPos())
            v_ai_stand_delta:Sub(self:GetPos())
            self.ideal_yaw = util.v_to_yaw(v_ai_stand_delta)

            local angles = self:GetAngles()
            if angles.yaw ~= self.ideal_yaw and self:HasFlagAI(AI_TEMP_STAND_GROUND) then
                self:ClearFlagAI( AI_STAND_GROUND )
                self:ClearFlagAI( AI_TEMP_STAND_GROUND )
            end

            move_change_yaw(self)
            ai_check_attack(self)

        else

            ai_find_target(self)

        end
        return
    end

    if ai_find_target(self) then return end

    if level.time > self.info.pause_time then
        --print("WE WANT TO WALK")
        self.info.walk(self)
        return
    end

    --print("IDLE CHECK")

    local spawnflags = self.spawnflags
    if bit.band(spawnflags, 1) == 0 and level.time > self.info.idle_time and self.info.idle ~= nil then
        if self.info.idle_time ~= 0 then
            self.info.idle(self)
            self.info.idle_time = level.time + 15 + math.random() * 15
        else
            self.info.idle_time = level.time + math.random() * 15
        end
    end

end

function ai_walk(self, dist)

    loop_safe()

    if not IsValid(self) then return false end

    --print("WE ARE TRYING TO MOVE TO GOAL: " .. dist)
    move_to_goal(self, dist)

    if ai_find_target(self) then return end

    if self.info.search ~= nil and level.time > self.info.idle_time then
        if self.info.idle_time ~= 0 then
            self.info.search(self)
            self.info.idle_time = level.time + 15 + math.random() * 15
        else
            self.info.idle_time = level.time + math.random() * 15
        end
    end
    
end

function ai_charge(self, dist)

    loop_safe()

    local v = Vector()
    if IsValid(self.enemy) then

        v = self.enemy:GetPos() - self:GetPos()

    end

    self.ideal_yaw = util.v_to_yaw(v)
    move_change_yaw(self)

    if dist ~= 0 then
        move_walk(self, self:GetAngles().yaw, dist)
    end

end

function ai_turn(self, dist)

    loop_safe()

    if dist ~= 0 then
        move_walk(self, self:GetAngles().yaw, dist)
    end

    if ai_find_target(self) then
        return
    end

    move_change_yaw(self)

end

function ai_range(self, other)

    loop_safe()

    if not IsValid(self) or not IsValid(other) then return 0 end

    local len = self:GetPos():Distance(other:GetPos())
    if len < MELEE_DISTANCE then return RANGE_MELEE end
    if len < 500 then return RANGE_NEAR end
    if len < 1000 then return RANGE_MID end
    return RANGE_FAR

end

local v_spot1, v_spot2 = Vector(), Vector()
function ai_visible(self, other)

    loop_safe()

    if not IsValid(self) or not IsValid(other) then return false end

    local spot1 = v_spot1 v_spot1:Set(self:GetPos())
    spot1.z = spot1.z + (self.viewheight or 24)

    --TODO: doublecheck this
    local spot2 = v_spot2 v_spot2:Set(other:GetPos())
    spot2.z = spot2.z + (other.viewheight or self.viewheight or 24)

    local trace = gi.trace(spot1, nil, nil, spot2, self, MASK_OPAQUE)
    return trace.fraction == 1 or trace.ent == other

end

local v_ai_infront_delta = Vector()
function ai_infront(self, other)

    if not IsValid(self) or not IsValid(other) then return false end

    local forward = self:GetForward()
    v_ai_infront_delta:Set(other:GetPos())
    v_ai_infront_delta:Sub(self:GetPos())
    v_ai_infront_delta:Normalize()

    return v_ai_infront_delta:Dot( forward ) > 0.3

end

local v_ai_hunt_target_vec = Vector()
function ai_hunt_target(self)

    loop_safe()

    if not IsValid(self) then return false end

    self.goalentity = self.enemy

    if self:HasFlagAI(AI_STAND_GROUND) then
        self.info.stand(self)
    else
        self.info.run(self)
    end

    v_ai_hunt_target_vec:SetUnpacked(0,0,0)
    if ai_visible(self, self.enemy) then
        v_ai_hunt_target_vec:Set(self.enemy:GetPos())
        v_ai_hunt_target_vec:Sub(self:GetPos())
    end

    self.ideal_yaw = util.v_to_yaw(v_ai_hunt_target_vec)

    if not self:HasFlagAI(AI_STAND_GROUND) then
        ai_attack_finished(self, 1)
    end

end

function ai_attack_finished(self, time)

    loop_safe()

    if not IsValid(self) then return end

    self.info.attack_finished = level.time + time;

end

function ai_found_target(self)

    loop_safe()

    if cvar_ai_notarget:GetBool() then self.enemy = nil return end
    if not IsValid(self) or not IsValid(self.enemy) then
        return
    end

    if self.enemy.client then
        level.sight_entity = self
        level.sight_entity_framenum = level.framenum
        --level.sight_entity.light_level = 128
    end

    self.show_hostile = level.time + 1
    self.info.last_sighting:Set(self.enemy:GetPos())

    if self.combattarget == nil then
        ai_hunt_target(self)
        return
    end

    self.movetarget = G_Find(nil, "targetname", self.combattarget)
    self.goalentity = self.movetarget

    if not IsValid(self.movetarget) then
        self.movetarget = self.enemy
        self.goalentity = self.movetarget
        ai_hunt_target(self)
        return
    end

    self.combattarget = nil
    self:SetFlagAI( AI_COMBAT_POINT )

    self.movetarget:SetName("")
    self.info.pause_time = 0

    self.info.run(self)

end

local v_ai_find_target_delta = Vector()
function ai_find_target(self)

    loop_safe()

    if cvar_ai_notarget:GetBool() then return false end
    if not IsValid(self) then return false end

    if self:HasFlagAI(AI_GOOD_GUY) then return false end
    if self:HasFlagAI(AI_COMBAT_POINT) then return false end

    local heard_it = false
    local spawnflags = self.spawnflags
    local client = nil

    --print("Trying to find target: " .. tostring(self))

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

    if client.client then
        if HasFlag(client, FL_NOTARGET) then return false end
    elseif HasFlagSV(client, SVF_MONSTER) then
        if not IsValid(client.enemy) then return false end
        if HasFlag(client.enemy, FL_NOTARGET) then return false end
        --print( tostring(self) .. " was alerted by another monster: " .. tostring(client) .. " and their enemy is " .. tostring(client.enemy))
    elseif heard_it then
        local owner = client:GetOwner()
        if HasFlag(owner, FL_NOTARGET) then return false end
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
            if client.show_hostile < level.time 
            and not ai_infront(self, client) then
                return false
            end
        elseif r == RANGE_MID then
            if not ai_infront(self, client) then return false end
        end

        self.enemy = client

        print("FOUND TARGET (SEEN): " .. tostring(client))

        if self.enemy:GetName() ~= "player_noise" then

            self:ClearFlagAI( AI_SOUND_TARGET )

            if not self.enemy.client then

                self.enemy = self.enemy.enemy
                if not self.enemy or not self.enemy.client then

                    self.enemy = nil
                    return false

                end

            end

        end

    else

        -- TODO: we don't have PAS at the moment, so just use distance
        if bit.band(spawnflags, 1) ~= 0 then
            if not ai_visible(self, client) then return false end
        end

        v_ai_find_target_delta:Set(self:GetPos())
        v_ai_find_target_delta:Sub(client:GetPos())
        local delta = v_ai_find_target_delta
        if delta:Length() > 1000 then return false end

        -- TODO: we don't have access to area info either :(
        
        self.ideal_yaw = util.v_to_yaw( delta )
        move_change_yaw(self)

        self:SetFlagAI( AI_SOUND_TARGET )
        self.enemy = client

        print("FOUND TARGET (HEARD): " .. tostring(client))

    end

    ai_found_target(self)

    if not self:HasFlagAI(AI_SOUND_TARGET) and self.info.sight ~= nil then
        self.info.sight(self, self.enemy)
    end

    return true

end

function ai_facing_ideal(self)

    loop_safe()

    if not IsValid(self) then return false end

    local delta = anglemod( self:GetAngles().yaw - self.ideal_yaw )

    if delta > 45 and delta < 315 then return false end
    return true

end

function monster_check_attack(self)

    loop_safe()

    if not IsValid(self) or not IsValid(self.enemy) then return false end

    if self.enemy:Health() > 0 then
        local spot1 = v_spot1 v_spot1:Set(self:GetPos())
        spot1.z = spot1.z + (self.viewheight or 24)
    
        local spot2 = v_spot2 v_spot2:Set(self.enemy:GetPos())
        spot2.z = spot2.z + (self.viewheight or 24)

        --debugoverlay.Line(spot1, spot2, 1, Color(255,255,255))

        -- check for clear shot
        -- aabb to clear hitbox holes
        local trace = gi.trace(spot1, nil, nil, spot2, self, bit.bor(CONTENTS_SOLID, CONTENTS_MONSTER, CONTENTS_SLIME, CONTENTS_WINDOW))
        --PrintTable(trace)
        if trace.ent ~= self.enemy then print("NO CLEAR SHOT") return false end
    end

    --print("CHECKING RANGE")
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
    if level.time < self.info.attack_finished then return false end
    if enemy_range == RANGE_FAR then return false end

    local chance = 0
    if self:HasFlagAI(AI_STAND_GROUND) then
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
        self.info.attack_finished = level.time + 2 * math.random()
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

    loop_safe()
    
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

    loop_safe()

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

    loop_safe()
   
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

    loop_safe()

    print("CHECKING ATTACK...")

    if not IsValid(self) then enemy_vis = false return false end

    if IsValid(self.goalentity) then

        print("CHECK ATTACK, HAS GOAL: " .. tostring(self.goalentity))
        print("AI_SOUND_TARGET: " .. tostring(self:HasFlagAI(AI_SOUND_TARGET)))

        if self:HasFlagAI(AI_COMBAT_POINT) then 
            return false 
        end

                                                --not sure about this check
        if self:HasFlagAI(AI_SOUND_TARGET) then --and not ai_visible(self, self.goalentity) then

            --print("GOAL IS A NON-VISIBLE SOUND TARGET")

            if IsValid(self.enemy) and level.time - self.enemy.last_sound_time > 5.0 then
                if self.goalentity == self.enemy then
                    if self.movetarget then
                        self.goalentity = self.movetarget
                    else
                        self.goalentity = nil
                    end
                end

                --print("CLEAR SOUND TARGET")
                self:ClearFlagAI(AI_SOUND_TARGET)

                if self:HasFlagAI(AI_TEMP_STAND_GROUND) ~= 0 then
                    self:ClearFlagAI(AI_TEMP_STAND_GROUND)
                    self:ClearFlagAI(AI_STAND_GROUND)
                end
            else
                self.show_hostile = level.time + 1
                return false
            end

        else

            --print("WHAT? " .. tostring(ai_visible(self, self.goalentity)))

        end

    end

    enemy_vis = false

    local dead = false

    if not IsValid(self.enemy) then
        dead = true
    elseif self:HasFlagAI(AI_MEDIC) then
        if self.enemy:Health() > 0 then
            dead = true
            self:ClearFlagAI(AI_MEDIC)
        end
    else
        if self:HasFlagAI(AI_BRUTAL) then
            if self.enemy:Health() <= -80 then
                dead = true
            end
        else
            if self.enemy:Health() <= 0 then
                dead = true
            end
        end
    end

    -- don't target players during intermission
    if not dead and self.enemy.client ~= nil and level.intermissiontime ~= 0 then
        dead = true
    end

    if dead then
        self.enemy = nil

        if IsValid(self.oldenemy) and self.oldenemy:Health() > 0 then
            self.enemy = self.oldenemy
            self.oldenemy = nil
            ai_hunt_target(self)
        else
            if IsValid(self.movetarget) then
                self.goalentity = self.movetarget
                self.info.walk(self)
            else
                self.info.pause_time = level.time + 100000000
                self.info.stand(self)
            end

            return true
        end
    end

    self.show_hostile = level.time + 1

    enemy_vis = ai_visible(self, self.enemy)

    if enemy_vis then
        self.info.search_time = level.time + 5
        self.info.last_sighting = Vector(self.enemy:GetPos())
    end

    if #level.players > 1 and self.info.search_time < level.time then
        if ai_find_target(self) then return true end
    end

    if IsValid(self.enemy) then
        enemy_infront = ai_infront(self, self.enemy)
        enemy_range = ai_range(self, self.enemy)
        local d = self.enemy:GetPos() - self:GetPos()
        enemy_yaw = util.v_to_yaw(d)
    end

    if self.info.attack_state == AS_MISSILE then
        ai_run_missile(self)
        return true
    end

    if self.info.attack_state == AS_MELEE then
        ai_run_melee(self)
        return true
    end

    if not enemy_vis then return false end

    return self.info.check_attack(self)

end

local v_ai_run_delta = Vector()
function ai_run(self, dist)

    loop_safe()

    if not IsValid(self) then return end

    if self:HasFlagAI(AI_COMBAT_POINT) then
        --print("COMBAT POINT!")
        move_to_goal(self, dist)
        return
    end

    if self:HasFlagAI(AI_SOUND_TARGET) then
        --print("SOUND TARGET!!!")
        if IsValid(self.enemy) then

            v_ai_run_delta:Set(self.enemy:GetPos())
            v_ai_run_delta:Sub(self:GetPos())
            if v_ai_run_delta:Length() < 64 then
                self:SetFlagAI( AI_STAND_GROUND )
                self:SetFlagAI( AI_TEMP_STAND_GROUND )
                self.info.stand(self)
                print("stand codepath")
                return
            end

        end

        if IsValid(self.enemy) then
            --print("I'm moving to: " .. tostring(self.enemy) .. " " .. tostring(self.enemy:GetPos()))
        else
            print("The sound is gone, I cannot find it")
        end

        move_to_goal(self, dist)

        if not ai_find_target(self) then return end
    end

    if ai_check_attack(self) then return end

    if self.info.attack_state == AS_SLIDING then
        --print("SLIDE!")
        ai_run_slide(self, dist)
        return
    end

    --print("KEEP GOING")

    if enemy_vis then
        move_to_goal(self, dist)
        self:ClearFlagAI(AI_LOST_SIGHT)
        self.info.last_sighting = Vector(self.enemy:GetPos())
        return
    end

    if self.info.search_time ~= 0 and level.time > self.info.search_time + 20 then
        move_to_goal(self, dist)
        self.info.search_time = 0
        return
    end

    local temp_goal = level.ai_temp_goal
    local save = self.goalentity
    self.goalentity = temp_goal

    local new = false
    local marker = nil
    if not self:HasFlagAI(AI_LOST_SIGHT) then
        self:SetFlagAI( AI_LOST_SIGHT )
        self:SetFlagAI( AI_PURSUIT_LAST_SEEN )
        self:ClearFlagAI( AI_PURSUE_NEXT )
        self:ClearFlagAI( AI_PURSUE_TEMP )
        new = true
    end

    if self:HasFlagAI(AI_PURSUE_NEXT) then
        self:ClearFlagAI(AI_PURSUE_NEXT)
        self.info.search_time = level.time + 5

        if self:HasFlagAI(AI_PURSUE_TEMP) then
            self:ClearFlagAI(AI_PURSUE_TEMP)
            marker = nil
            self.info.last_sighting = self.info.saved_goal
            new = true
        elseif self:HasFlagAI(AI_PURSUIT_LAST_SEEN) then
            self:ClearFlagAI(AI_PURSUIT_LAST_SEEN)
            --TODO: player trails
            --marker = ptrail_pickfirst(self)
        else
            --marker = ptrail_picknext(self)
        end

        if IsValid(marker) then
            self.info.last_sighting = Vector(marker:GetPos())
            self.info.trail_time = marker.timestamp
            local p,y,r = self:GetAngles():Unpack()
            y = marker:GetAngles().yaw
            self.ideal_yaw = y
            new = true
        end
    end

    local v = self:GetPos() - self.info.last_sighting
    local d1 = v:Length()
    if d1 <= dist then
        self:SetFlagAI( AI_PURSUE_NEXT )
        dist = d1
    end

    self.goalentity:SetPos(self.info.last_sighting)


    if new then
        local mins, maxs = self:GetCollisionBounds()
        local tr = gi.trace( self:GetPos(), mins, maxs, self.info.last_sighting, self, MASK_PLAYERSOLID )

        if tr.fraction < 1 then
            --print("CLOSE?")
        end
    end

    move_to_goal(self, dist)

    self.goalentity = save

end

function mframes(t)

    for _,v in ipairs(t) do
        v.ai = v[1]
        v.dist = v[2]
        v.think = v[3]
        v.args = {v[4], v[5]} --todo, pack remaining args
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