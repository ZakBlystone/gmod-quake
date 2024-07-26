module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Trigger Multiple"
ENT.DebugColor = Color(200,160,0)
ENT.DebugAsTranslucent = true

ENT.TriggerSounds = {
    Sound("quake2/misc/secret.wav"),
    Sound("quake2/misc/talk.wav"),
    Sound("quake2/misc/trigger1.wav"),
}

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then 
        self:SetTrigger(true)
        self.sound_to_play = self.TriggerSounds[ self.sounds ]

        if self.LoadingSave then return end

        if self.wait == 0 then
            self.wait = 0.2
        end

        if bit.band(self.spawnflags, 4) ~= 0 then
            self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID))
            self.use = self.TriggerEnable
        else
            self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
            self.use = self.UseMulti
        end

        self.touch = self.TouchMulti

    end

end

function ENT:TriggerEnable()

    self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
    self.use = self.UseMulti

end

function ENT:UseMulti(other, activator)

    if not IsValid(activator) then return end

    self.activator = activator
    self:MultiTrigger()

end

function ENT:TouchMulti(ent)

    if not IsValid(ent) then return end

    if ent.client then

        if bit.band(self.spawnflags, 2) ~= 0 then return end

    elseif HasFlagSV(ent, SVF_MONSTER) then

        if bit.band(self.spawnflags, 1) == 0 then return end

    else

        return

    end

    if self.movedir:LengthSqr() > 0 then

        local forward = ent:GetAngles():Forward()

        if forward:Dot(self.movedir) < 0 then return end

    end

    self.activator = ent
    self:MultiTrigger()

end

function ENT:MultiTrigger()

    if self.nextthink ~= 0 then return end

    print("Touched trigger: " .. tostring(self) .. " " .. tostring(self.activator))

    G_UseTargets(self, self.activator)

    if self.wait > 0 then
        self.think = self.MultiWait
        self.nextthink = level.time + self.wait
    else
        self.touch = nil
        self.think = self.Remove
        self.nextthink = level.time + level.frametime + self.delay
    end

end

function ENT:MultiWait()

    self.nextthink = 0

end

function ENT:EndTouch(ent)

end

function ENT:Draw()
    if cvar_brush_dbg_color:GetInt() ~= 0 then
        self:DrawModel()
    end
    return 
end