EFFECT.BloodMat = Material( "effects/blood_core" )
EFFECT.SmokeMat = Material( "particles/smokey" )

function EFFECT:Init( data )

    self.flash = quake2.MD2_Load("models/objects/flash/tris.md2")
    self.smoke = quake2.MD2_Load("models/objects/smoke/tris.md2")

	local Pos 		= data:GetOrigin()
	local Norm	 	= data:GetNormal()
	local Scale 	= data:GetScale() or 0.5
	if Scale == 0 then Scale = 0.5 end

    self:SetPos( Pos )

    self.FPS = 10

    self.FlashFrames = 2
    self.SmokeFrames = 4

    self.Time = (1/self.FPS) * self.SmokeFrames
    self.Elapsed = 0

    local dlight = DynamicLight( self:EntIndex() )
    if ( dlight ) then
        dlight.pos = self:GetPos()
        dlight.r = 255
        dlight.g = 255
        dlight.b = 255
        dlight.brightness = 2
        dlight.Decay = 1000
        dlight.Size = 256
        dlight.DieTime = CurTime() + 0.02 / quake2.level.game_timescale
    end

end

function EFFECT:Think( )
    self.Elapsed = self.Elapsed + FrameTime() / (quake2.level.game_timescale)
	return self.Time - self.Elapsed > 0
end

function EFFECT:Render()

    local interp = math.fmod(self.Elapsed * self.FPS, 1)
    local base_frame = math.floor(self.Elapsed * self.FPS)
    local dt = self.Elapsed / self.Time

    local skin_num = 0
    local old_frame = base_frame
    local new_frame = base_frame+1
    local frac = interp

    self:SetRenderBounds( self.smoke.mins, self.smoke.maxs )

    self.smoke:Draw( 
        self:GetPos(), 
        self:GetAngles(), 
        skin_num,
        old_frame,
        new_frame,
        frac,
        Color(150,150,150,180 * (1-dt))
    )

    if old_frame >= self.FlashFrames then return end

    self.flash:Draw( 
        self:GetPos(), 
        self:GetAngles(), 
        skin_num,
        old_frame,
        new_frame,
        frac,
        Color(255,255,255,200 * (1-dt))
    )

end