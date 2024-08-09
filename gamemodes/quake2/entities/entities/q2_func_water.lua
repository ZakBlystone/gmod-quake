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

        --G_SetMoveDir(self.q2_angles, self.movedir)
        self.use = self.WaterUse
        self.angles:Mul(0)

        if self.speed == 0 then self.speed = 25 end
        if self.wait == 0 then self.wait = -1 end
        if self.wait == -1 then self.spawnflags = bit.bor(self.spawnflags, DOOR_TOGGLE) end

        self.count = 1

    end

end

function ENT:WaterUse(other, activator)

    if self.count == 1 then
        self.analog:Fire("open")
    else
        self.analog:Fire("close")
    end
    self.count = (self.count == 0) and 1 or 0

end

function ENT:PreInitAnalog(analog)

    if not self.LoadingSave then

        G_SetMoveDir(self.q2_angles, self.movedir)

        if self.speed == 0 then self.speed = 25 end

        if bit.band(self.spawnflags, DOOR_START_OPEN) ~= 0 then
            --self.movedir = self.movedir * -1
        end

    end

end

function ENT:PostInitAnalog(analog)

    if not self.LoadingSave then

        local mx,my,mz = self.movedir:Unpack()
        local abs_dir = Vector(
            math.abs(mx),
            math.abs(my),
            math.abs(mz)
        )    

        self.moveinfo.distance = abs_dir:Dot(self.size) - spawn_temp.lip

        -- TODO: Check
        local pos1 = self.origin + self.movedir * (abs_dir:Dot(self.size) - spawn_temp.lip)
        local pos2 = self.origin

        self.pos1 = pos2
        self.pos2 = pos1

        if bit.band(self.spawnflags, DOOR_START_OPEN) ~= 0 then
            self.pos1 = pos1
            self.pos2 = pos2
        end

    end

    analog:SetKeyValue("speed", self.speed)
    analog:SetKeyValue("movedir", tostring(self.movedir:Angle()))
    analog:SetKeyValue("movedistance", self.moveinfo.distance)

    analog:SetSaveValue("m_vecPosition1", tostring(self.pos1))
    analog:SetSaveValue("m_vecPosition2", tostring(self.pos2))
    analog:SetPos( self.pos1 )

    analog:SetSolid(SOLID_BSP)

    if self.LoadingSave and self.count == 0 then
        self.analog:Fire("open")
    end

end