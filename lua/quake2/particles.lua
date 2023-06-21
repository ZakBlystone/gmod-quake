module("quake2", package.seeall)

if SERVER then return end

PARTICLE_GRAVITY = 40
PARTICLE_SIZE = 0.5
PARTICLE_COLORSCALE = 1

-- un-gammacorrect color palette
-- TODO: could store uncorrected palette separately
local function unboost(x)
    return math.pow(x/255, GAMMA_CORRECTION) * 255
end
local function CorrectPix(col)
    local r,g,b,a = util.UnpackPix(col)
    return unboost(r), unboost(g), unboost(b), unboost(a)
end

function CL_ParticleEffect(origin, dir, color, count)

    local emitter = ParticleEmitter( origin )
    if emitter == nil then return end

    local pal = quake2.PCX_GetPalette()
    local cs = PARTICLE_COLORSCALE

    for i=1, count do

        local col = pal[1 + color + math.random(0, 7)]
        local r,g,b,a = CorrectPix(col)
        local d = math.random(0, 31)

        local org = Vector(origin)
        local vel = Vector()
        for j=1, 3 do
            org[j] = org[j] + math.random(-4,4) + d * dir[j]
            vel[j] = util.crandom() * 20
        end

        local particle = emitter:Add( "color", org )
        if particle then

            particle:SetDieTime( (0.5 + math.random() * 0.3) * level.game_timescale )
            particle:SetStartSize( PARTICLE_SIZE )
            particle:SetEndSize( PARTICLE_SIZE )
            particle:SetColor( r*cs,g*cs,b*cs )
            particle:SetGravity( Vector(0,0,-PARTICLE_GRAVITY + 0.2) * (QUAKE2_SCALE / level.game_timescale) )
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetVelocity(vel * (QUAKE2_SCALE / level.game_timescale))

        end

    end

    emitter:Finish()

end

function CL_BlasterParticles(origin, dir)

    local emitter = ParticleEmitter( origin )
    if emitter == nil then return end

    local pal = quake2.PCX_GetPalette()
    local cs = PARTICLE_COLORSCALE

    for i=1, 40 do

        local col = pal[1 + 0xe0 + math.random(0, 7)]
        local r,g,b,a = CorrectPix(col)
        local d = math.random(0, 15)

        local org = Vector(origin)
        local vel = Vector()
        for j=1, 3 do
            org[j] = org[j] + math.random(-4,4) + d * dir[j]
            vel[j] = dir[j] * 30 + (util.crandom() * 40)
        end

        local particle = emitter:Add( "color", org )
        if particle then

            particle:SetDieTime( (0.5 + math.random() * 0.3) * level.game_timescale )
            particle:SetStartSize( PARTICLE_SIZE )
            particle:SetEndSize( PARTICLE_SIZE )
            particle:SetColor( r*cs,g*cs,b*cs )
            particle:SetGravity( Vector(0,0,-PARTICLE_GRAVITY) * (QUAKE2_SCALE / level.game_timescale) )
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetVelocity(vel * (QUAKE2_SCALE / level.game_timescale))

        end

    end

    emitter:Finish()

end

function CL_BlasterTrail(start, endpos)

    local emitter = ParticleEmitter( start )
    if emitter == nil then return end

    local pal = quake2.PCX_GetPalette()
    local cs = PARTICLE_COLORSCALE
    local dec = 5

    local move = Vector(start)
    local vec = (endpos - start):GetNormalized() * 5
    local len = math.ceil(endpos:Distance(start))

    while len > 0 do

        len = len - dec

        local col = pal[1 + 0xe0]
        local r,g,b,a = CorrectPix(col)

        local org = Vector(origin)
        local vel = Vector()
        for j=1, 3 do
            org[j] = move[j] + util.crandom()
            vel[j] = util.crandom() * 5
        end

        local particle = emitter:Add( "color", org )
        if particle then

            particle:SetDieTime( (0.3 + math.random() * 0.3) * level.game_timescale )
            particle:SetStartSize( PARTICLE_SIZE )
            particle:SetEndSize( PARTICLE_SIZE )
            particle:SetColor( r*cs,g*cs,b*cs )
            particle:SetGravity( Vector(0,0,0) )
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetVelocity(vel * (QUAKE2_SCALE / level.game_timescale))

        end

        move:Add(vec)

    end

    emitter:Finish()

end

function CL_ExplosionParticles(pos)

end