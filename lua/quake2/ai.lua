module("quake2", package.seeall)

function ai_find_target(self)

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