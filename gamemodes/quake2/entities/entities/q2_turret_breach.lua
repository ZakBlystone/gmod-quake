module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Turret Breach"
ENT.Interpolated = false
ENT.PhysVirtual = true
ENT.ShouldCreateClientPhysics = true
ENT.DebugColor = Color(80,255,197)

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then
        
        self.movetype = MOVETYPE_PUSH
        self:SetSolid(SOLID_VPHYSICS)

        if self.speed == 0 then self.speed = 50 end
        if self.dmg == 0 then self.dmg = 10 end
        if spawn_temp.minpitch == 0 then spawn_temp.minpitch = -30 end
        if spawn_temp.maxpitch == 0 then spawn_temp.maxpitch = 30 end
        if spawn_temp.maxyaw == 0 then spawn_temp.maxyaw = 360 end

        self.pos1.x = -1 * spawn_temp.minpitch
        self.pos1.y = spawn_temp.minyaw
        self.pos2.x = -1 * spawn_temp.maxpitch
        self.pos2.y = spawn_temp.maxyaw

        self.ideal_yaw = self:GetAngles().y
        self.move_angles.y = self.ideal_yaw

        self.think = turret_breach_finish_init
        self.nextthink = level.time + level.frametime
        self.blocked = turret_blocked

    end

end