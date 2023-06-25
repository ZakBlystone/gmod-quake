module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Light"
ENT.Interpolated = false
ENT.Dormant = true
ENT.NeverTransmitEventInDebug = true
ENT.IsLight = true

START_OFF = 1

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.style >= 32 then
        self.analog = ents.Create("light")
        self.analog:SetKeyValue("style", self.style)
        self.analog:SetKeyValue("spawnflags", self.spawnflags)
        self.analog:SetPos( self:GetPos() )
        --self.analog:Spawn()

        if bit.band(self.spawnflags, START_OFF) ~= 0 then
            self:SetPattern("a")
        else
            self:SetPattern("m")
        end
        self.use = self.LightUse
    end

    if self.targetname ~= nil then
        self.NeverTransmitEventInDebug = false
    end

end

function ENT:SetPattern(p)

    self.analog:Fire("SetPattern", p, 0, self, self)

end

function ENT:FillDebugKeys(t)

    BaseClass.FillDebugKeys(self, t)

    t[#t+1] = "style"

end

function ENT:LightUse(other, activator)

    if not IsValid(self.analog) then return end
    --if true then return end

    if bit.band(self.spawnflags, START_OFF) ~= 0 then
        self:SetPattern("m")
        self.spawnflags = bit.band(self.spawnflags, bit.bnot(START_OFF))
    else
        self:SetPattern("a")
        self.spawnflags = bit.bor(self.spawnflags, START_OFF)
    end

end