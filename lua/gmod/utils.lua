module("gmod", package.seeall)

local rshift = bit.rshift
local band = bit.band
local frexp, ldexp, floor, abs = math.frexp, math.ldexp, math.floor, math.abs
local strchar = string.char

function StrUShort(x)

    return strchar(
        band(x, 0xFF), 
        band(rshift(x, 8), 0xFF)
    )

end

function StrULong(x)

    return strchar(
        band(x, 0xFF), 
        band(rshift(x, 8), 0xFF),
        band(rshift(x, 16), 0xFF),
        band(rshift(x, 24), 0xFF)
    )

end

function StrFloat(x)

    local fr,exp = frexp(abs(x)) exp,fr = exp + 126, floor(ldexp(fr, 24))
    if x == 0.0 then fr,exp = 0,0 end
    return strchar(
        fr%256, 
        rshift(fr,8)%256, 
        (exp%2)*128+rshift(fr,16)%128, 
        (x<0 and 128 or 0)+rshift(exp,1))

end

function StrVec(v)
    return StrFloat(v.x) .. StrFloat(v.y) .. StrFloat(v.z)
end

function PatchString(str, offset, newvalue)

    local len = string.len(newvalue)
    local s0 = string.sub(str, 0, offset)
    local s1 = string.sub(str, offset + len + 1, -1)
    return s0 .. newvalue .. s1

end

function GetHitboxTemplates()

    if G_CACHED_HITBOX_TEMPLATES then return G_CACHED_HITBOX_TEMPLATES end
    local templates = {
        mdl = file.Read("models/quake2/q2_hitbox_000.mdl", "GAME"),
        vvd = file.Read("models/quake2/q2_hitbox_000.vvd", "GAME"),
        vtx80 = file.Read("models/quake2/q2_hitbox_000.dx80.vtx", "GAME"),
        vtx90 = file.Read("models/quake2/q2_hitbox_000.dx90.vtx", "GAME"),
        vtxsw = file.Read("models/quake2/q2_hitbox_000.sw.vtx", "GAME"),
    }
    
    G_CACHED_HITBOX_TEMPLATES = templates
    return G_CACHED_HITBOX_TEMPLATES

end

function GenerateHitboxModel(id, min, max, assets)

    assert(#id == 3)

    assets = assets or {}

    min = min * quake2.QUAKE2_SCALE
    max = max * quake2.QUAKE2_SCALE

    local template = GetHitboxTemplates()
    local checksum = StrULong(math.random(0,4294967295))
    local mdl = string.gsub(template.mdl, "q2_hitbox_000", "q2_hitbox_" .. id)
    mdl = PatchString(mdl, 8, checksum)

    local minmax = StrVec(min) .. StrVec(max)

    mdl = PatchString(mdl, 104, minmax)
    mdl = PatchString(mdl, 900, minmax)
    mdl = PatchString(mdl, 1120, minmax)

    local vvd = PatchString(template.vvd, 8, checksum)
    local vtx80 = PatchString(template.vtx80, 16, checksum)
    local vtx90 = PatchString(template.vtx90, 16, checksum)
    local vtxsw = PatchString(template.vtxsw, 16, checksum)

    assets["models/quake2/q2_hitbox_" .. id .. ".mdl"] = GMA_StringFile(mdl)
    assets["models/quake2/q2_hitbox_" .. id .. ".vvd"] = GMA_StringFile(vvd)
    assets["models/quake2/q2_hitbox_" .. id .. ".dx80.vtx"] = GMA_StringFile(vtx80)
    assets["models/quake2/q2_hitbox_" .. id .. ".dx90.vtx"] = GMA_StringFile(vtx90)
    assets["models/quake2/q2_hitbox_" .. id .. ".sw.vtx"] = GMA_StringFile(vtxsw)
    
    return assets

end