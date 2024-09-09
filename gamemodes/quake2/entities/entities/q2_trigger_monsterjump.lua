module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Trigger Monster Jump"
ENT.DebugColor = Color(184,29,255)
ENT.DebugAsTranslucent = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then 
        self.sound_to_play = self.TriggerSounds[ self.sounds ]

        if self.LoadingSave then return end

        self:SetTrigger(true)
        G_SetMoveDir(self.q2_angles, self.movedir)

        if self.speed == 0 then self.speed = 200 end
        if spawn_temp.height == 0 then spawn_temp.height = 200 end
        if self.angles.y == 0 then self.angles.y = 360 end

        self.movedir.z = spawn_temp.height
        self.touch = self.MonsterJumpTouch

    end

end

function ENT:MonsterJumpTouch(other, activator)

    if not IsValid(other) or not IsValid(activator) then return end
    if HasFlag(other, FL_FLY) or HasFlag(other, FL_SWIM) then return end
    if HasFlagSV(other, SVF_DEADMONSTER) then return end
    if not HasFlagSV(other, SVF_MONSTER) then return end

    other.velocity.x = self.movedir.x * self.speed
    other.velocity.y = self.movedir.y * self.speed

    if other.groundentity == nil then return end

    other.groundentity = nil
    other.velocity.z = self.movedir.z

end

function ENT:Draw()
    if cvar_brush_dbg_color:GetInt() ~= 0 then
        self:DrawModel()
    end
    return 
end