module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Light Ramp"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then
        if self.message == nil or #self.message ~= 2 or 
            self.message[1] < 'a' or self.message[1] > 'z' or
            self.message[2] < 'a' or self.message[2] > 'z' or
            self.message[1] == self.message[2] then

            ErrorNoHalt("invalid lightramp")
            self:Remove()

        else

            print("LIGHTRAMP: " .. tostring(self.message))
            
        end

        if session_get().deathmatch ~= 0 then self:Remove() return end

        --[[self.analog = ents.Create("light")
        self.analog:SetKeyValue("style", self.style)
        self.analog:SetKeyValue("spawnflags", self.spawnflags)
        self.analog:SetPos( self:GetPos() )]]
        self.use = self.LightUse
        self.think = self.LightThink

        self.movedir.x = string.byte(self.message[1]) - string.byte('a')
        self.movedir.y = string.byte(self.message[2]) - string.byte('a')
        self.movedir.z = (self.movedir.y - self.movedir.x) / (self.speed / level.frametime)
    end

end

function ENT:LightUse(other, activator)

    self.timestamp = level.time
    self:LightThink()

end

function ENT:LightThink()

    local dt = (level.time - self.timestamp) / level.frametime * self.movedir.z
    local style = string.char( string.byte('a') + self.movedir.x + dt )

    print("STYLE: " .. style)

    for _,v in ipairs(level.entities) do

        if not v.IsLight then continue end
        if v.targetname == self.target then

            -- probably a better way to do this...
            v:SetPattern(style)

        end

    end

    -- hack, really shouldn't need to do this, but brush entities won't refresh
    level_update_lightstyle()

    if level.time - self.timestamp < self.speed then
        self.nextthink = level.time + level.frametime
    elseif bit.band(self.spawnflags, 1) ~= 0 then
        local t = self.movedir.x
        self.movedir.x = self.movedir.y
        self.movedir.y = t
        self.movedir.z = self.movedir.z * -1
    end

end