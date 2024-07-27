module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Water"
ENT.Author = "Zak"
ENT.UseSourceAnalog = true
ENT.SourceAnalogClass = "func_water_analog"
ENT.PhysVirtual = false

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        if self.LoadingSave then return end

        G_SetMoveDir(self.q2_angles, self.movedir)
        self.use = self.WaterUse
        self.angles:Mul(0)

        if self.speed == 0 then self.speed = 25 end
        if self.wait == 0 then self.wait = -1 end
        if self.wait == -1 then self.spawnflags = bit.bor(self.spawnflags, DOOR_TOGGLE) end

        self.is_closed = true

    end

end

function ENT:WaterUse(other, activator)

    --print("MOVE WATER")
    if self.is_closed then
        self.analog:Fire("open")
    else
        self.analog:Fire("close")
    end
    self.is_closed = not self.is_closed
    --door_use(self, other, activator)

end

function ENT:PreInitAnalog(analog)

    G_SetMoveDir(self.q2_angles, self.movedir)

    if bit.band(self.spawnflags, DOOR_START_OPEN) ~= 0 then
        self.movedir = self.movedir * -1
    end

    if self.speed == 0 then self.speed = 25 end
    analog:SetKeyValue("speed", self.speed)
    analog:SetKeyValue("movedir", tostring(self.movedir:Angle()))

end

function ENT:PostInitAnalog(analog)

    local mx,my,mz = self.movedir:Unpack()
    local abs_dir = Vector(
        math.abs(mx),
        math.abs(my),
        math.abs(mz)
    )

    analog:SetKeyValue("movedistance", abs_dir:Dot(self.size) - spawn_temp.lip)

    if bit.band(self.spawnflags, DOOR_START_OPEN) ~= 0 then
        local pos1 = analog:GetPos() - self.movedir * (abs_dir:Dot(self.size) - spawn_temp.lip)
        local pos2 = analog:GetPos()
        analog:SetSaveValue("m_vecPosition1", tostring(pos1))
        analog:SetSaveValue("m_vecPosition2", tostring(pos2))
        analog:SetPos( pos1 )
    end

    analog:SetSolid(SOLID_BSP)

end