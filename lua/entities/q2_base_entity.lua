
AddCSLuaFile()

DEFINE_BASECLASS( "base_anim" )

ENT.PrintName = "Quake 2 Entity"
ENT.Author = "Zak"

function ENT:SetupDataTables()

	self:NetworkVar( "Int", 0, "Frame" )
    self:NetworkVar( "Int", 1, "Event" )

    if CLIENT then
        self:NetworkVarNotify( "Frame", function( ent, _, old, new )
            ent:OnFrameChanged( old, new )
        end )
    end

    self.FrameInterpTime = 0
    self.OldFrame = 0
    self.NewFrame = 0

end

function ENT:OnFrameChanged( old, new )

    self.FrameInterpTime = RealTime()
    self.OldFrame = old
    self.NewFrame = new

    print(old, new)

end

function ENT:FrameInterp()

    local dt = RealTime() - self.FrameInterpTime
    dt = dt / self:FrameTime()
    dt = math.min(dt, 1)
    return dt

end

function ENT:FrameTime()
    return 0.1
end

function ENT:Initialize()

end