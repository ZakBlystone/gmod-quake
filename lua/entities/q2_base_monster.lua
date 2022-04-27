module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.Skin_Num = 0
ENT.Animated = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:NextThink( CurTime() + self:FrameTime() )

    if CLIENT then

        print("CLIENT INIT")
        self:InitFrames()

    end

    if SERVER then

        self.dead_monster = false
        self.is_monster = true
        self.info = {
            current_move = nil,
            ai_flags = 0,
            next_frame = 0,
            scale = 1.0,

            stand = function(ent) end,
            idle = function(ent) end,
            search = function(ent) end,
            walk = function(ent) end,
            run = function(ent) end,
            dodge = function(ent) end,
            attack = function(ent) end,
            melee = function(ent) end,
            sight = function(ent) end,
            check_attack = function(ent) end,

            pause_time = 0,
            attack_finished = 0,

            saved_goal = Vector(0,0,0),
            search_time = 0,
            trail_time = 0,
            last_sighting = Vector(0,0,0),
            attack_state = 0,
            lefty = 0,
            idle_time = 0,
            link_count = 0,

            power_armor_type = 0,
            power_armor_power = 0,
        }
        
        self.pain_debounce_time = 0


    end

end

function ENT:MuzzlePos( flashtype )

    local ang = self:GetAngles()
	local forward = ang:Forward()
	local right = ang:Right()
	local start = Vector()

	util.v_project_source( 
	self:GetPos(), 
	monster_flash_offset[flashtype] * (self.Scale),
	forward,
	right,
	start
	)

    return start, forward

end

function ENT:SimpleFlash( flashtype )

    local flash, forward = self:MuzzlePos(flashtype)

    flash = flash + Vector(0,0,6)

    local effectdata = EffectData()
    effectdata:SetEntity(self)
    effectdata:SetStart( flash )
    effectdata:SetFlags(5)
    effectdata:SetOrigin( flash )
    effectdata:SetNormal( forward )
    effectdata:SetAngles( self:GetAngles() )
    effectdata:SetScale(2)
    effectdata:SetMagnitude(2)
    util.Effect( "ManhackSparks", effectdata )

end

function ENT:FireBullet( start, dir, damage, kick, hspread, vspread, flashtype )

    --print("DAMAGE: " .. tostring(damage))

    debugoverlay.Line(start, start+dir*1000, 0.5, Color(100,255,100))

    self:SimpleFlash( flashtype )
    self:FireBullets({
        Src = start,
        Attacker = self,
        Damage = damage * 4,
        Force = kick / 4,
        Dir = dir,
        Spread = Vector(hspread / 5000, vspread / 5000),
        IgnoreEntity = self,
    })

end

function ENT:FireShotgun( start, dir, damage, kick, hspread, vspread, count, flashtype )

    start = start + Vector(0,0,6)
    self:SimpleFlash( flashtype )
    self:FireBullets({
        Src = start,
        Attacker = self,
        Damage = damage * 4,
        Force = kick / 4,
        Num = count,
        Dir = dir,
        Spread = Vector(hspread / 5000, vspread / 5000),
        IgnoreEntity = self,
    })

end

function ENT:FireBlaster( start, dir, damage, speed, flashtype, effect )

    self:SimpleFlash( flashtype )

end

function ENT:FireGrenade( start, dir, damage, speed, flashtype )

end

function ENT:FireRocket( start, dir, damage, speed, flashtype )

end

function ENT:FireRailgun( start, dir, damage, kick, flashtype )

end

function ENT:FireBFG( start, dir, damage, speed, kick, damage_radius, flashtype )

end

function ENT:MoveFrame()

    local move = self.info.current_move
    if move == nil then return end

    local info = self.info
    if info.next_frame ~= 0 and 
    info.next_frame >= move.first_frame and
    info.next_frame <= move.last_frame then

        if self:GetFrame() ~= info.next_frame then
            self:SetFrame( info.next_frame )
            info.ai_flags = bit.band(info.ai_flags, bit.bnot( AI_HOLD_FRAME ))
        end

        info.next_frame = 0

    else

        info.next_frame = 0

        if self:GetFrame() == move.last_frame then
            if move.end_func then
                move.end_func(self)
                move = info.current_move
                if self.dead_monster then return end
            end
        end

        if self:GetFrame() < move.first_frame or
        self:GetFrame() > move.last_frame then
            info.ai_flags = bit.band(info.ai_flags, bit.bnot( AI_HOLD_FRAME ))
            self:SetFrame( move.first_frame )
        else
            if bit.band(info.ai_flags, AI_HOLD_FRAME) == 0 then
                self:SetFrame( self:GetFrame() + 1 )

                if self:GetFrame() > move.last_frame then
                    self:SetFrame( move.first_frame )
                end
            end
        end

    end

    local index = 1 + (self:GetFrame() - move.first_frame)
    if move.frame[index].ai ~= nil then
        if bit.band(info.ai_flags, AI_HOLD_FRAME) == 0 then
            move.frame[index].ai(self, move.frame[index].dist * info.scale)
        else
            move.frame[index].ai(self, 0)
        end
    end

    if move.frame[index].think ~= nil then
        move.frame[index].think(self, unpack(move.frame[index].args))
    end

end

function ENT:Start_Triggered()
    -- Hide until activated
end

function ENT:Start_Go()

    self.think = self.MonsterThink

end

function ENT:Start()

end

function ENT:Start_Walk_Go()

    local flags = self:GetSpawnFlags()
    if bit.band(flags, 2) == 0 and CurTime() < 2 then
        self:DropToFloor()
    end

    if self.yaw_speed == 0 then self.yaw_speed = 20 end
    if self.viewheight == 0 then self.viewheight = 25 end

    if bit.band(flags, 2) ~= 0 then
        self:Start_Triggered()
    else
        self:Start_Go()
    end

end

function ENT:Start_Walk()

    self.think = self.Start_Walk_Go
    self:Start()

end

function ENT:MonsterThink()

    self:MoveFrame()

end

function ENT:Think()

    if CLIENT then return end

    if self.think then self.think( self ) end

    self:NextThink( CurTime() + self:FrameTime() )

    return true

end

function ENT:InitFrames()

    --[[print("INIT FRAMES")
    self.StandingFrames = {}
    local frame_index = {}
    for k,v in pairs(self.Frames) do
        local x = k:match("stand(%d+)")
        if x then
            frame_index[#frame_index+1] = {tonumber(x), k}
        end
    end
    table.sort(frame_index, function(a,b) return a[1] < b[1] end)

    for _, idx in ipairs(frame_index) do
        self.StandingFrames[#self.StandingFrames+1] = self.Frames[ idx[2] ]
    end]]

end

if false then

    function ENT:CurrentFrame()

        --[[if self.StandingFrames == nil then return 0 end
        if #self.StandingFrames > 0 then
            local f = (CurTime() + math.abs(self:GetPos().x) ) * 12
            f = math.fmod(f, #self.StandingFrames-1)
            local frac = math.fmod(f, 1)
            local frame = (self.StandingFrames[math.floor(f)+1] or 0) + frac
            return frame
        end]]
        return self:GetFrame()
    end

end

function ENT:CurrentSkin() 
    local current_skin = self.Skin_Num
    if self:Health() < self.StartHealth / 2 then
        current_skin = current_skin + 1
    end
    return current_skin
end

print("RELOAD MONSTER")