module("quake2", package.seeall)

PARTICLE_GRAVITY = 40
PARTICLE_SIZE = 0.75
PARTICLE_COLORSCALE = 1

function CL_ParticleEffect(origin, dir, color, count)

    local emitter = ParticleEmitter( origin )
    local pal = quake2.PCX_GetPalette()
    local cs = PARTICLE_COLORSCALE

    for i=1, count do

        local particle = emitter:Add( "color", origin )
        if particle then

            local col = pal[1 + color + math.random(0, 7)]
            local r,g,b,a = util.UnpackPix(col)
            local d = math.random(0, 31)

            local org = Vector(origin)
            local vel = Vector()
            for j=1, 3 do
                org[j] = org[j] + math.random(-4,4) + d * dir[j]
                vel[j] = util.crandom() * 20
            end

            particle:SetDieTime( 0.5 + math.random() * 0.3 )
            particle:SetStartSize( PARTICLE_SIZE )
            particle:SetEndSize( PARTICLE_SIZE )
            particle:SetRoll( 0 )
            particle:SetColor( r*cs,g*cs,b*cs )
            particle:SetGravity( Vector(0,0,-PARTICLE_GRAVITY) * QUAKE2_SCALE )
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetVelocity(vel * QUAKE2_SCALE)

        end

    end

end