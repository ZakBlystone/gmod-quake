module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Speaker"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        if spawn_temp.noise == nil then
            print("target_speaker with no noise set at: " .. tostring(self:GetPos()))
            return
        end

        self.sound_to_play = Sound("quake2/" .. spawn_temp.noise)
        if self.volume == 0 then self.volume = 1 end
        if self.attenuation == 0 then 
            self.attenuation = 1.0
        elseif self.attenuation == -1 then
            self.attenuation = 0
        end

        if bit.band(self.spawnflags, 1) ~= 0 then
            self.loop_sound = true
        end
        
        self.use = self.UseSpeaker
    end

end

function ENT:UseSpeaker()

    if bit.band(self.spawnflags, 3) ~= 0 then

        --toggle looping sound here

    else

        local chan = CHAN_VOICE
        if bit.band(self.spawnflags, 4) ~= 0 then

            -- make reliable
            -- probably not a thing we need to do here

        end

        -- TODO handle attenuation values
        self:EmitSound(self.sound_to_play, 75, 100, self.volume, chan, 0, 0)

    end

end