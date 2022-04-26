
AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Dead Soldier"
ENT.Model = "models/deadbods/dude/tris.md2"
ENT.StartHealth = 0
ENT.GibHealth = -80

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:InitBox(Vector(-16,-16,0), Vector(16,16,16))

    if SERVER then
        local flags = self:GetSpawnFlags()
        local frame = 0
        if bit.band(flags, 2) ~= 0 then frame = 1
        elseif bit.band(flags, 4) ~= 0 then frame = 2
        elseif bit.band(flags, 8) ~= 0 then frame = 3
        elseif bit.band(flags, 16) ~= 0 then frame = 4
        elseif bit.band(flags, 32) ~= 0 then frame = 5
        end

        self:SetFrame( 0 )
        timer.Simple(0.1, function()
            self:SetFrame(frame)
        end)
    end

end

function ENT:CurrentFrame() return self:GetFrame() end