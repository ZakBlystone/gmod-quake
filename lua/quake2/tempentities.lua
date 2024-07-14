module("quake2", package.seeall)

if SERVER then return end

local ex_free = 0
local ex_explosion = 1
local ex_misc = 2
local ex_flash = 3
local ex_mflash = 4
local ex_poly = 5
local ex_poly2 = 6

local cl_sfx_ric = {
    Sound("quake2/world/ric1.wav"),
    Sound("quake2/world/ric2.wav"),
    Sound("quake2/world/ric3.wav"),
}

local cl_sfx_sparks = {
    Sound("quake2/world/spark5.wav"),
    Sound("quake2/world/spark6.wav"),
    Sound("quake2/world/spark7.wav"),
}

local cl_sfx_lashit = Sound("quake2/weapons/lashit.wav")
local cl_sfx_rockexp = Sound("quake2/weapons/rocklx1a.wav")
local cl_sfx_watrexp = Sound("quake2/weapons/xpld_wat.wav")
local cl_sfx_grenexp = Sound("quake2/weapons/grenlx1a.wav")
local cl_sfx_railg = Sound("quake2/weapons/railgf1a.wav")

local splash_color = {0x00, 0xe0, 0xb0, 0x50, 0xd0, 0xe0, 0xe8};

local cl_mod_explode = nil
local cl_mod_explo4 = nil
local cl_mod_smoke = nil
local cl_mod_flash = nil
local cl_mod_parasite_segment = nil
local cl_mod_bfg_explo = nil

hook.Add("Quake2ContentMounted", "q2_tempentities", function()

    cl_mod_explode = MD2_Load("models/objects/explode/tris.md2")
    cl_mod_explo4 = MD2_Load("models/objects/r_explode/tris.md2")
    cl_mod_smoke = MD2_Load("models/objects/smoke/tris.md2")
    cl_mod_flash = MD2_Load("models/objects/flash/tris.md2")
    cl_mod_parasite_segment = MD2_Load("models/monsters/parasite/segment/tris.md2")
    cl_mod_bfg_explo = SP2_Load("sprites/s_bfg2.sp2")

end)

local function unboost(x)
    return math.pow(x/255, GAMMA_CORRECTION) * 255
end
local function CorrectPix(col)
    local r,g,b,a = util.UnpackPix(col)
    return unboost(r), unboost(g), unboost(b), unboost(a)
end

function CL_SmokeAndFlash(pos)

    local ex = CL_AllocExplosion()
    ex.origin:Set(pos)
    ex.type = ex_misc
    ex.frames = 4
    ex.translucent = true
    ex.start = level.servertime
    ex.model = cl_mod_smoke
    ex.alpha = 0.8
    ex.r = 0.7
    ex.g = 0.7
    ex.b = 0.7

    local ex = CL_AllocExplosion()
    ex.origin:Set(pos)
    ex.type = ex_misc
    ex.frames = 2
    ex.fullbright = true
    ex.start = level.servertime
    ex.model = cl_mod_flash

end

local beam_startpos = Vector()
local beam_endpos = Vector()
local beam_offset = Vector()
function CL_ParseBeam( model, withoffset )

    local index = MSG_ReadShort()

    MSG_ReadPos(beam_startpos)
    MSG_ReadPos(beam_endpos)

    if withoffset then
        MSG_ReadPos(beam_offset)
    else
        beam_offset:Mul(0)
    end

    for k,v in ipairs( cl_beams ) do
        if v.entity == index then
            v.model = model
            v.endtime = level.time + 200
            v.start:Set( beam_startpos )
            v.endpos:Set( beam_endpos )
            v.offset:Set( beam_offset )
            return
        end
    end

    for k,v in ipairs( cl_beams ) do
        if v.model == nil or v.endtime < level.time then
            v.entity = index
            v.model = model
            v.endtime = level.time + 200
            v.start:Set( beam_startpos )
            v.endpos:Set( beam_endpos )
            v.offset:Set( beam_offset )
            return
        end
    end

    print("beam list overflow")
    return

end

function CL_ParseBeam2( model )
    return CL_ParseBeam( model, true )
end

function CL_ParseLaser( colors )

    MSG_ReadPos(beam_startpos)
    MSG_ReadPos(beam_endpos)

    for k,v in ipairs( cl_lasers ) do
        if v.endtime < level.time then
            v.frame = 4
            v.flags = bit.bor(RF_TRANSLUCENT, RF_BEAM)
            v.skinnum = bit.band(bit.rshift(colors, (math.random(0,4) * 8)), 0xFF)
            v.endtime = level.time + 100
            v.start:Set( beam_startpos )
            v.endpos:Set( beam_endpos )
            return
        end
    end

end

local pos = Vector()
local pos2 = Vector()
local dir = Vector()
function CL_ParseTEnt()

    local type = MSG_ReadByte()

    if type == TE_BLOOD then

        MSG_ReadPos(pos)
        MSG_ReadDir(dir)
        CL_ParticleEffect(pos, dir, 0xe8, 60)

    elseif type == TE_GUNSHOT or type == TE_SPARKS or type == TE_BULLET_SPARKS then

        MSG_ReadPos(pos)
        MSG_ReadDir(dir)

        if type == TE_GUNSHOT then
            CL_ParticleEffect(pos, dir, 0x0, 40)
        else
            CL_ParticleEffect(pos, dir, 0xe0, 6)
        end

        if type ~= TE_SPARKS then
            CL_SmokeAndFlash(pos)

            sound.Play(cl_sfx_ric[math.random(1,#cl_sfx_ric)], pos, 75, 100, 1)
        end

    elseif type == TE_SCREEN_SPARKS or type == TE_SHIELD_SPARKS then

        MSG_ReadPos(pos)
        MSG_ReadDir(dir)

        if type == TE_SCREEN_SPARKS then
            CL_ParticleEffect(pos, dir, 0xd0, 40)
        else
            CL_ParticleEffect(pos, dir, 0xb0, 6)
        end

        sound.Play(cl_sfx_lashit, pos, 75, 100, 1)

    elseif type == TE_SHOTGUN then

        MSG_ReadPos(pos)
        MSG_ReadDir(dir)

        CL_ParticleEffect(pos, dir, 0, 20)
        CL_SmokeAndFlash(pos)

    elseif type == TE_SPLASH then

        local cnt = MSG_ReadByte()
        MSG_ReadPos(pos)
        MSG_ReadDir(dir)
        local r = MSG_ReadByte()

        local color = 0
        if r <= 6 then 
            color = splash_color[ r + 1 ]
        end

        CL_ParticleEffect( pos, dir, color, cnt )

        if r == SPLASH_SPARKS then
            sound.Play(cl_sfx_sparks[math.random(1,#cl_sfx_sparks)], pos, 75, 100, 1)
        end

    elseif type == TE_LASER_SPARKS then --error("TE_LASER_SPARKS NYI")
    elseif type == TE_BLUEHYPERBLASTER then error("TE_BLUEHYPERBLASTER NYI")
    elseif type == TE_BLASTER then

        MSG_ReadPos(pos)
        MSG_ReadDir(dir)
        CL_BlasterParticles(pos, dir)

        local ang = dir:Angle()
        ang:RotateAroundAxis(ang:Right(), -90)

        local ex = CL_AllocExplosion()
        ex.origin:Set( pos )
        ex.angles:Set( ang )
        ex.type = ex_misc
        ex.start = level.servertime
        ex.light = 150
        ex.lightcolor:SetUnpacked(1, 1, 0)
        ex.model = cl_mod_explode
        ex.frames = 4

        sound.Play(cl_sfx_lashit, pos, 75, 100, 1)

    elseif type == TE_RAILTRAIL then
        
        MSG_ReadPos(pos)
        MSG_ReadPos(pos2)
        CL_RailTrail(pos, pos2)

        sound.Play(cl_sfx_railg, pos2, 75, 100, 1)


    elseif type == TE_EXPLOSION2 or type == TE_GRENADE_EXPLOSION or type == TE_GRENADE_EXPLOSION_WATER then

        MSG_ReadPos(pos)
        local ex = CL_AllocExplosion()
        ex.origin:Set(pos)
        ex.type = ex_poly
        ex.fullbright = true
        ex.start = level.servertime
        ex.light = 350
        ex.lightcolor:SetUnpacked(1,0.5,0.2)
        ex.model = cl_mod_explo4
        ex.frames = 19
        ex.baseframe = 30
        ex.angles:SetUnpacked(0, math.random() * 360, 0)

        CL_ExplosionParticles( pos )

        if type == TE_GRENADE_EXPLOSION_WATER then
            sound.Play(cl_sfx_watrexp, pos, 75, 100, 1)
        else
            sound.Play(cl_sfx_grenexp, pos, 75, 100, 1)
        end

    elseif type == TE_PLASMA_EXPLOSION then error("TE_PLASMA_EXPLOSION NYI")

    elseif type == TE_EXPLOSION1 or type == TE_EXPLOSION1_BIG or type == TE_EXPLOSION1_NP or type == TE_ROCKET_EXPLOSION or type == TE_ROCKET_EXPLOSION_WATER then
        
        MSG_ReadPos(pos)
        local ex = CL_AllocExplosion()
        ex.origin:Set(pos)
        ex.type = ex_poly
        ex.fullbright = true
        ex.start = level.servertime
        ex.light = 350
        ex.lightcolor:SetUnpacked(1,0.5,0.2)
        ex.model = cl_mod_explo4
        ex.frames = 15
        if math.random() < 0.5 then ex.baseframe = 15 end
        ex.angles:SetUnpacked(0, math.random() * 360, 0)

        CL_ExplosionParticles( pos )

        if type == TE_ROCKET_EXPLOSION_WATER then
            sound.Play(cl_sfx_watrexp, pos, 75, 100, 1)
        else
            sound.Play(cl_sfx_rockexp, pos, 75, 100, 1)
        end

    elseif type == TE_BFG_EXPLOSION then

        MSG_ReadPos(pos)
        local ex = CL_AllocExplosion()
        ex.origin:Set(pos)
        ex.type = ex_poly
        ex.fullbright = true
        ex.start = level.servertime - 100
        ex.light = 350
        ex.lightcolor:SetUnpacked(0,1,0)
        ex.model = cl_mod_bfg_explo
        ex.alpha = 0.30
        ex.frames = 4

    elseif type == TE_BFG_BIGEXPLOSION then

        MSG_ReadPos(pos)
        CL_BFGExplosionParticles(pos)

    elseif type == TE_BFG_LASER then

        CL_ParseLaser(0xd0d1d2d3)

    elseif type == TE_PARASITE_ATTACK or type == TE_MEDIC_CABLE_ATTACK then

        CL_ParseBeam(cl_mod_parasite_segment)

    else

        print("UNHANDLED EFFECT: " .. tostring(type))

    end

end

local function make_beam()
    return {
        entity = nil,
        dest_entity = nil,
        model = nil,
        endtime = 0,
        offset = Vector(),
        start = Vector(),
        endpos = Vector(),
    }
end

local function make_laser()
    return {
        flags = 0,
        alpha = 0xFF,
        skinnum = 0,
        frame = 0,
        endtime = 0,
        start = Vector(),
        endpos = Vector(),
    }
end

function CL_InitTempEntities()

    cl_beams = {}
    cl_lasers = {}
    cl_playerbeams = {}
    cl_explosions = {}
    for i=1, 64 do
        cl_explosions[i] = {
            type = ex_free,
            frames = 0,
            light = 0,
            lightcolor = Vector(),
            start = 0,
            baseframe = 0,
            alpha = 1,
            r = 1,
            g = 1,
            b = 1,
            skinnum = 0,
            translucent = false,
            fullbright = false,
            model = nil,
            origin = Vector(0,0,0),
            angles = Angle(0,0,0),
            index = i,
        }
    end

    for i=1, 64 do
        cl_beams[i] = make_beam()
        cl_lasers[i] = make_laser()
        cl_playerbeams[i] = make_beam()
    end

end

CL_InitTempEntities()

local function CL_InitExplosion(e)

    e.frames = 0
    e.light = 0
    e.lightcolor:SetUnpacked(0,0,0)
    e.start = 0
    e.baseframe = 0
    e.alpha = 1
    e.r = 1
    e.g = 1
    e.b = 1
    e.skinnum = 0
    e.translucent = false
    e.fullbright = false
    e.model = nil
    e.origin:SetUnpacked(0,0,0)
    e.angles:SetUnpacked(0,0,0)
    return e

end

function CL_AllocExplosion()

    for i=1, #cl_explosions do
        if cl_explosions[i].type == ex_free then
            return CL_InitExplosion(cl_explosions[i])
        end
    end

    local time = level.time
    local index = 0
    for i=1, #cl_explosions do
        if cl_explosions[i].start < time then
            time = cl_explosions[i].start
            index = i
        end
    end

    return CL_InitExplosion(cl_explosions[index])

end

local function CL_RenderExplosions()

    for _,ex in ipairs(cl_explosions) do
        if ex.type == ex_free then continue end

        local frac = (level.time - ex.start) / level.client_frametime_ms
        local f = math.floor(frac)

        if ex.type == ex_mflash then
            if f >= ex.frames - 1 then ex.type = ex_free end
        elseif ex.type == ex_misc then
            if f >= ex.frames - 1 then ex.type = ex_free end
            ex.alpha = 1 - frac / (ex.frames - 1)
        elseif ex.type == ex_flash then
            if f > 1 then ex.type = ex_free end
            ex.alpha = 1
        elseif ex.type == ex_poly then
            if f >= ex.frames - 1 then ex.type = ex_free end
            ex.alpha = (16 - f) / 16
            if f < 10 then
                ex.skinnum = bit.rshift(f, 1)
                if ex.skinnum < 0 then
                    ex.skinnum = 0
                end
            else
                ex.translucent = true
                if f < 13 then
                    ex.skinnum = 5
                else
                    ex.skinnum = 6
                end
            end
        elseif ex.type == ex_poly2 then
            if f >= ex.frames - 1 then ex.type = ex_free end

            ex.alpha = (5 - f) / 5
            ex.skinnum = 0
            ex.translucent = true
        end

        if ex.type == ex_free then continue end

        if ex.light ~= 0 then
            local dlight = DynamicLight(ex.index + 1024)
            if dlight then
                local time = ex.light / 100
                local r,g,b = ex.lightcolor:Unpack()
                dlight.pos = ex.origin
                dlight.r = r * 255
                dlight.g = g * 255
                dlight.b = b * 255
                dlight.brightness = ex.light / 80
                dlight.decay = 1000 / time
                dlight.size = ex.light
                dlight.dietime = CurTime() + time
            end
            ex.light = 0
        end

        if f < 0 then f = 0 end

        local frame = ex.baseframe + f + 1
        local oldframe = ex.baseframe + f
        local backlerp = frac - f

        if ex.model then

            ex.model:Draw( 
                ex.origin, 
                ex.angles, 
                ex.skinnum,
                oldframe,
                frame,
                backlerp,
                Color(255*ex.r,255*ex.g,255*ex.b,255*ex.alpha)
            )

        end

    end

end

local rbeam_org = Vector()
local rbeam_vec = Vector()
local rbeam_m_pos = Vector()
local rbeam_incr = Vector()
local function CL_RenderBeams()

    local yaw, pitch = 0, 0
    local model_length = 30

    for k, b in ipairs( cl_beams ) do

        if b.model == nil or b.endtime < level.time then
            continue
        end

        --TODO: update start position for player

        rbeam_org:Set( b.start )
        rbeam_org:Add( b.offset )

        rbeam_vec:Set( b.endpos )
        rbeam_vec:Sub( rbeam_org )

        local d = rbeam_vec:Length()
        local steps = math.ceil( d / model_length )
        local len = ( d - model_length ) / ( steps - 1 )

        rbeam_vec:Normalize()
        rbeam_incr:Set( rbeam_vec )
        rbeam_incr:Mul( len )

        while d > 0 do

            b.model:Draw( 
                rbeam_org, 
                rbeam_vec:Angle(), 
                0,
                0,
                0,
                0
            )

            rbeam_org:Add( rbeam_incr )
            d = d - model_length

        end

    end

    local pal = quake2.PCX_GetPalette()
    for k, l in ipairs(cl_lasers) do

        if l.endtime < level.time then
            continue
        end

        local color = l.skinnum
        local col = pal[1 + bit.band(color, 0xFF)]
        local r,g,b,a = CorrectPix(col)
        
        render.SetColorMaterial()
        render.DrawBeam(l.start,l.endpos, 8, 0, 0, Color(r,g,b,80))

    end

end

hook.Add("PostDrawTranslucentRenderables", "q2_draw_explosions", CL_RenderExplosions)
hook.Add("PostDrawTranslucentRenderables", "q2_draw_beams", CL_RenderBeams)