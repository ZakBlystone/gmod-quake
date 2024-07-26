module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Goal"

function ENT:Initialize()

    BaseClass.Initialize(self)

    -- TODO: handle for savegames

    if SERVER then
        self.use = self.GoalUse
        level.total_goals = level.total_goals + 1

        if spawn_temp.noise == nil then spawn_temp.noise = "misc/secret.wav" end
        self.sound_to_play = Sound("quake2/" .. spawn_temp.noise)
    end

end

function ENT:GoalUse(other, activator)

    if level.intermissiontime ~= 0 then return end

    level.found_goals = level.found_goals + 1

    self:EmitSound(self.sound_to_play, 75, 100, 1, CHAN_VOICE)
    self:Remove()

end