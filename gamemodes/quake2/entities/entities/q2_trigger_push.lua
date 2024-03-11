module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Trigger Push"

ENT.WooshSound = Sound("quake2/misc/windfly.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        G_SetMoveDir(self.q2_angles, self.movedir)
        self:SetTrigger(true)
        self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))

        self.touch = self.PushTouch

        if self.speed == 0 then self.speed = 1000 end
    end

end

function ENT:PushTouch(other)

    if not IsValid(other) then return end
    
    if other.health > 0 then
        if other.client then

            local vel = self.movedir * self.speed * 10
            other.velocity = vel

            print(other.fly_sound_debounce_time)
            if (other.fly_sound_debounce_time or 0) < level.time then
                other.fly_sound_debounce_time = level.time + 1.5
                print("WOOSH SOUND")
                other:EmitSound(self.WooshSound, 75, 100, 1, CHAN_AUTO)
            end
        end
    end

    if bit.band(self.spawnflags, 1) ~= 0 then
        self:Remove()
    end

end

function ENT:Draw()
    if cvar_brush_dbg_color:GetInt() ~= 0 then
        self:DrawModel()
    end
    return 
end