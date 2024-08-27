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

function CL_DiminishingTrail(start, endpos, ent, flags)

    local emitter = ParticleEmitter( start )
    if emitter == nil then return end

    ent.trailcount = ent.trailcount or 1024

    local pal = quake2.PCX_GetPalette()
    local cs = PARTICLE_COLORSCALE
    local move = Vector(start)
    local vec = (endpos - start):GetNormalized() * 5
    local len = math.ceil(endpos:Distance(start))
    local dec = 5

    local velscale, orgscale
    if ent.trailcount > 900 then
        orgscale = 4
        velscale = 15
    elseif ent.trailcount > 800 then
        orgscale = 2
        velscale = 10
    else
        velscale = 1
        orgscale = 5
    end
    velscale = velscale * (QUAKE2_SCALE / level.game_timescale)

    while len > 0 do

        len = len - dec

        if math.random(0,1023) >= ent.trailcount then continue end

        local org = Vector(origin)
        local vel = Vector()
        for j=1, 3 do
            org[j] = move[j] + util.crandom() * orgscale
            vel[j] = util.crandom() * velscale
        end

        local particle = emitter:Add( "color", org )
        if particle then

            particle:SetVelocity(vel)
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetStartSize( PARTICLE_SIZE )
            particle:SetEndSize( PARTICLE_SIZE )

            if bit.band(flags, EF_GIB) ~= 0 then

                local r,g,b,a = CorrectPix(pal[1 + 0xe8 + math.random(0,7)])

                vel.z = vel.z - PARTICLE_GRAVITY * (QUAKE2_SCALE / level.game_timescale)
                particle:SetDieTime( (1 + math.random() * 0.4) * level.game_timescale )
                particle:SetColor( r*cs,g*cs,b*cs )
                particle:SetVelocity(vel)

            elseif bit.band(flags, EF_GREENGIB) ~= 0 then

                local r,g,b,a = CorrectPix(pal[1 + 0xdb + math.random(0,7)])

                vel.z = vel.z - PARTICLE_GRAVITY * (QUAKE2_SCALE / level.game_timescale)
                particle:SetDieTime( (1 + math.random() * 0.4) * level.game_timescale )
                particle:SetColor( r*cs,g*cs,b*cs )
                particle:SetVelocity(vel)

            else

                local r,g,b,a = CorrectPix(pal[1 + 4 + math.random(0,7)])

                particle:SetDieTime( (1 + math.random() * 0.2) * level.game_timescale )
                particle:SetColor( r*cs,g*cs,b*cs )
                particle:SetGravity( Vector(0,0,20) * (QUAKE2_SCALE / level.game_timescale) )

            end

        end

        move:Add(vec)

    end

    emitter:Finish()

end

function CL_RocketTrail(start, endpos, ent)

    local emitter = ParticleEmitter( start )
    if emitter == nil then return end

    CL_DiminishingTrail(start, endpos, ent, EF_ROCKET)

    local pal = quake2.PCX_GetPalette()
    local cs = PARTICLE_COLORSCALE
    local dec = 5

    local move = Vector(start)
    local vec = (endpos - start):GetNormalized() * 5
    local len = math.ceil(endpos:Distance(start))

    while len > 0 do

        len = len - dec

        local col = pal[1 + 0xdc + math.random(0,3)]
        local r,g,b,a = CorrectPix(col)

        local org = Vector(origin)
        local vel = Vector()
        for j=1, 3 do
            org[j] = move[j] + util.crandom()
            vel[j] = util.crandom() * 5
        end

        local particle = emitter:Add( "color", org )
        if particle then

            particle:SetDieTime( (1 + math.random() * 0.2) * level.game_timescale )
            particle:SetStartSize( PARTICLE_SIZE )
            particle:SetEndSize( PARTICLE_SIZE )
            particle:SetColor( r*cs,g*cs,b*cs )
            particle:SetGravity( Vector(0,0,-PARTICLE_GRAVITY) * (QUAKE2_SCALE / level.game_timescale) )
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetVelocity(vel * (QUAKE2_SCALE / level.game_timescale))

        end

        move:Add(vec)

    end

    emitter:Finish()

end

local function MakeNormalVectors(forward, right, up)

    right.y = -forward.x
    right.z = forward.y
    right.x = forward.z

    local d = right:Dot(forward)
    right = right - d * forward
    right:Normalize()
    up:Set( right:Cross(forward) )

end

function CL_RailTrail(start, endpos)

    local move = Vector()
    local vec = Vector()
    local vel = Vector()
    local org = Vector()
    local dec = 0
    local right, up = Vector(), Vector()
    local dir, dir2 = Vector(), Vector()
    local clr = 0x74
    local rv = Vector()

    local pal = quake2.PCX_GetPalette()
    local cs = PARTICLE_COLORSCALE

    local time = level.time

    move:Set(start)
    vec:Set(endpos)
    vec:Sub(start)

    local len = math.floor(vec:Length())
    vec:Normalize()

    MakeNormalVectors(vec, right, up)

    local emitter = ParticleEmitter( start )
    if emitter == nil then return end

    for i=0, len do
        local d = i * 0.1
        local c = math.cos(d)
        local s = math.sin(d)

        dir:Set( right )
        dir:Mul(c)
        dir2:Set(up)
        dir2:Mul(s)
        dir:Add(dir2)

        org:Set(dir)
        org:Mul(3)
        org:Add(move)

        vel:Set(dir)
        vel:Mul(6)

        local col = pal[1 + clr + math.random(0, 7)]
        local r,g,b,a = CorrectPix(col)

        local particle = emitter:Add( "color", org )
        if particle then

            particle:SetDieTime( 1.0 / (1 + math.random() * 0.2) * level.game_timescale )
            particle:SetStartSize( PARTICLE_SIZE )
            particle:SetEndSize( PARTICLE_SIZE )
            particle:SetColor( r*cs,g*cs,b*cs )
            particle:SetGravity( vec3_origin )
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetVelocity(vel * (QUAKE2_SCALE / level.game_timescale))

        end

        move:Add(vec)

    end

    dec = 0.75
    vec:Mul(dec)
    move:Set(start)

    while len > 0 do
        len = len - dec

        org:Set(move)
        rv:SetUnpacked(util.crandom() * 3, util.crandom() * 3, util.crandom() * 3)
        org:Add(rv)

        rv:SetUnpacked(util.crandom() * 3, util.crandom() * 3, util.crandom() * 3)
        vel:Set(rv)

        local col = pal[1 + math.random(0, 15)]
        local r,g,b,a = CorrectPix(col)

        local particle = emitter:Add( "color", org )
        if particle then

            particle:SetDieTime( 1.0 / (0.6 + math.random() * 0.2) * level.game_timescale )
            particle:SetStartSize( PARTICLE_SIZE )
            particle:SetEndSize( PARTICLE_SIZE )
            particle:SetColor( r*cs,g*cs,b*cs )
            particle:SetGravity( vec3_origin )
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

function CL_BFGExplosionParticles(pos)

    local emitter = ParticleEmitter( pos )
    if emitter == nil then return end

    local pal = quake2.PCX_GetPalette()
    local cs = PARTICLE_COLORSCALE
    local grav = Vector(0,0,-PARTICLE_GRAVITY) * (QUAKE2_SCALE / level.game_timescale)

    for i=0, 256 do

        local col = pal[1 + 0xd0 + math.random(0, 7)]
        local r,g,b,a = CorrectPix(col)

        local org = Vector(pos) + VectorRand(-16,16)
        local vel = VectorRand(-192, 192)
        local particle = emitter:Add( "color", org )
        if particle then

            particle:SetDieTime( 0.8 / (0.5 + math.random() * 0.3) * level.game_timescale )
            particle:SetStartSize( PARTICLE_SIZE )
            particle:SetEndSize( PARTICLE_SIZE )
            particle:SetColor( r*cs,g*cs,b*cs )
            particle:SetGravity( grav )
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetVelocity(vel * (QUAKE2_SCALE / level.game_timescale))

        end

    end

end