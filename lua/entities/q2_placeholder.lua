-- Placeholder entity that doesn't do anything
module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Placeholder"
ENT.Model = "models/objects/grenade/tris.md2"
ENT.IsPlaceholder = true
ENT.Interpolated = false

function ENT:SetupDataTables()

    BaseClass.SetupDataTables(self)

    self:NetworkVar( "String", 0, "MyClass" )

end

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        self:SetSolid(SOLID_NONE)
        self:SetMyClass( spawn_temp.debugstr or "unclassed" )

    end

end

function ENT:QUse()

    MsgC(Color(154,30,255),"Expect: " .. tostring(self:GetMyClass()) .. "\n")

end

function ENT:Draw()

    --BaseClass.Draw(self)

    local eye = EyeAngles()
    local ang = Angle(0,eye.yaw-90,0)
    ang:RotateAroundAxis(ang:Forward(), -eye.pitch + 90)
    cam.Start3D2D(self:GetPos(), ang, 0.25)

    draw.SimpleText(tostring(self:GetMyClass() or "hi"), "DermaDefault", 0, 0, Color(255,50,255), TEXT_ALIGN_CENTER)

    cam.End3D2D()

end