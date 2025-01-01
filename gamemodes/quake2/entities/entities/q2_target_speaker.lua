module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_entity" )

ENT.Base = "q2_base_entity"
ENT.PrintName = "Speaker"
ENT.OnlyPVS = false

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:SetFlagSV(SVF_NOCLIENT)

    if SERVER then

        if self.LoadingSave then
            self.sound_to_play = Sound("quake2/" .. configstrings[CS_SOUNDS + self.sounds])
            return
        end

        if self.sounds == 0 then
            if spawn_temp.noise == nil then
                print("target_speaker with no noise set at: " .. tostring(self:GetPos()))
                return
            else
                spawn_temp.noise = string.lower(spawn_temp.noise)
            end
            -- TODO: some kind of fallback for missing sounds
            self.sounds = SV_SoundIndex(spawn_temp.noise)
        end

        self.sound_to_play = Sound("quake2/" .. configstrings[CS_SOUNDS + self.sounds])
        if self.volume == 0 then self.volume = 1 end
        if self.attenuation == 0 then 
            self.attenuation = 1.0
        elseif self.attenuation == -1 then
            self.attenuation = 0
        end

        --print("SPEAKER SETUP: " .. tostring(self.sound_to_play) .. " : " .. self.volume)
        --if spawn_temp.noise then print("SRC: " .. tostring(spawn_temp.noise)) end

        if bit.band(self.spawnflags, 1) ~= 0 then
            self.loop_sound = true
            --self:EmitSound(self.sound_to_play, 75, 100, self.volume, chan, 0, 0)
            self:ClearFlagSV(SVF_NOCLIENT)
            self:SetSkinNum(self.sounds)
        end
        
        self.use = self.UseSpeaker
    end

end

function ENT:Think()

    BaseClass.Think(self)

    if CLIENT then
        --print("Process loop sound")
        local loop = self:GetSkinNum()
        if loop ~= 0 then

            if not self.created_sound_channel then

                self.created_sound_channel = true

                local filename = "sound/quake2/" .. configstrings[CS_SOUNDS + loop]
                --print("LOOPING SOUND START: " .. filename)
                sound.PlayFile(filename, "noblock 3d", function(chan, errid, errstr)

                    if not errid then
                        self.sound_chan = chan
                        self.sound_chan:EnableLooping(true)
                        self.sound_chan:SetPos(self:GetPos())
                        self.sound_chan:Set3DEnabled(true)
                        self.sound_chan:Set3DFadeDistance( 100, 1000 )
                        self.sound_chan:SetVolume(0.5)
                    else
                        print("Error playing sound: " .. filename)
                    end

                end)

            end

        elseif loop == 0 then

            if self.created_sound_channel and self.sound_chan then

                self.sound_chan:Stop()
                self.sound_chan = nil
                self.created_sound_channel = false

            end

        end
    end

end

function ENT:UseSpeaker()

    if bit.band(self.spawnflags, 3) ~= 0 then

        --toggle looping sound here
        if self:GetSkinNum() ~= 0 then
            --print("STOP LOOP: " .. self:GetSkinNum())
            self:SetSkinNum(0)
        else
            if self.sounds ~= nil then 
                self:SetSkinNum(self.sounds)
                self:ClearFlagSV(SVF_NOCLIENT)
                --print("START LOOP: " .. self.sounds)
            else
                print("NO SOUND INDEX")
            end
        end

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

function ENT:Draw()

    --BaseClass.Draw(self)

    if true then return end
    local eye = EyeAngles()
    local ang = Angle(0,eye.yaw-90,0)
    ang:RotateAroundAxis(ang:Forward(), -eye.pitch + 90)
    cam.Start3D2D(self:GetPos(), ang, 0.25)

    if self:GetSkinNum() ~= 0 then
        draw.SimpleText(tostring(configstrings[CS_SOUNDS + self:GetSkinNum()] or "hi"), "DermaDefault", 0, 0, Color(80,255,255), TEXT_ALIGN_CENTER)
    end

    cam.End3D2D()

end