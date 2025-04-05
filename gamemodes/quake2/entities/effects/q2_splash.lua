local splash_color = {0x00, 0xe0, 0xb0, 0x50, 0xd0, 0xe0, 0xe8};

EFFECT.SparkSounds = {
    Sound("quake2/world/spark5.wav"),
    Sound("quake2/world/spark6.wav"),
    Sound("quake2/world/spark7.wav"),
}

function EFFECT:Init( data )

	local pos = data:GetOrigin()
	local norm = data:GetNormal()
	local scale = data:GetScale()
    local r = data:GetColor()
    local count = data:GetFlags()

    local color = 0
    if r <= 6 then 
        color = splash_color[ r + 1 ]
    end

    self:SetPos( pos )

    quake2.CL_ParticleEffect( pos, norm, color, count )

    if r == quake2.SPLASH_SPARKS then
        self:EmitSound( self.SparkSounds[ math.random(1,#self.SparkSounds) ] )
    end

end

function EFFECT:Think( )
	return false
end

function EFFECT:Render() end