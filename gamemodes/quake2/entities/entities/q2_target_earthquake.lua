module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Earthquake"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.count == 0 then self.count = 5 end
    if self.speed == 0 then self.speed = 200 end

    self.use = self.EarthquakeUse
    self.think = self.EarthquakeThink

end

function ENT:EarthquakeThink()

    if self.last_move_time < level.time then

        self:EmitSound("quake2/world/quake.wav", 75, 100, 1, CHAN_AUTO)
        self.last_move_time = level.time + 0.5

    end

    for _,v in ipairs(level.players) do

        if not v.client then continue end

        local jitter = Vector(
            util.crandom() * 150,
            util.crandom() * 150,
            0 -- no vertical jitter
            --self.speed * (100 / v.mass)
        )

        v:SetGroundEntity(nil)
        v.velocity:Add(jitter)

    end

    if level.time < self.timestamp then
        self.nextthink = level.time + level.frametime
    end

end

function ENT:EarthquakeUse(other, activator)

    if not IsValid(activator) then return end

    self.timestamp = level.time + self.count
    self.nextthink = level.time + level.frametime
    self.activator = activator
    self.last_move_time = 0

end