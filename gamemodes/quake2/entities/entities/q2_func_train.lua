module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Train"
ENT.Author = "Zak"
ENT.AutomaticFrameAdvance = true
ENT.Interpolated = false
ENT.PhysVirtual = true
ENT.ShouldCreateClientPhysics = true

ENT.DebugColor = Color(255,100,0)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        
        if self.LoadingSave then return end

        self.nextthink = level.time + 1
        self.movetype = MOVETYPE_PUSH
        self.blocked = func_train_blocked

        if bit.band(self.spawnflags, TRAIN_BLOCK_STOPS) ~= 0 then
            self.dmg = 0
        else
            if self.dmg == 0 then
                self.dmg = 100
            end
        end

        if spawn_temp.noise ~= nil then
            self.moveinfo.sound_middle = Sound("quake2/" .. spawn_temp.noise)
        end

        if self.speed == 0 then self.speed = 100 end

        self.speed = self.speed * QUAKE2_SCALE

        self.moveinfo.speed = self.speed
        self.moveinfo.decel = self.speed
        self.moveinfo.accel = self.moveinfo.decel

        self.use = func_train_use

        if self.target ~= nil then
            self.nextthink = level.time + level.frametime
            self.think = func_train_find
        end

    end

end