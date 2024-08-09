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

cvar_debug_triggers = CreateConVar("q2_debug_triggers", "0", FCVAR_REPLICATED + FCVAR_ARCHIVE, "Report all trigger activations")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then 
        self.sound_to_play = self.TriggerSounds[ self.sounds ]

        if self.LoadingSave then return end

        self:SetTrigger(true)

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

    if not IsValid(ent) then print("INVALID TOUCH ENT") return end

    if cvar_debug_triggers:GetBool() then MsgC(Color(255,160,0), tostring(ent) .. " touched trigger: " .. self:EntIndex() .. ": ") end

    if ent.client then

        if bit.band(self.spawnflags, 2) ~= 0 then
            if cvar_debug_triggers:GetBool() then MsgC(Color(255,0,0), "cancelled due to spawnflag 2\n") end
            return 
        end

    elseif HasFlagSV(ent, SVF_MONSTER) then

        if bit.band(self.spawnflags, 1) == 0 then 
            if cvar_debug_triggers:GetBool() then MsgC(Color(255,0,0), "cancelled due to spawnflag 1\n") end
            return 
        end

    else

        if cvar_debug_triggers:GetBool() then MsgC(Color(255,0,0), "cancelled due to invalid entity\n") end
        return

    end

    if self.movedir:LengthSqr() > 0 then

        local forward = ent:GetAngles():Forward()

        if forward:Dot(self.movedir) < 0 then return end

    end

    if cvar_debug_triggers:GetBool() then MsgC(Color(255,255,0), "passes!\n") end

    self.activator = ent
    self:MultiTrigger()

end

function ENT:MultiTrigger()

    if self.nextthink ~= 0 then return end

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