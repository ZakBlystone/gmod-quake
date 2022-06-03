module("quake2", package.seeall)

PS_M_TYPE = 0x1
PS_M_ORIGIN = 0x2
PS_M_VELOCITY = 0x4
PS_M_TIME = 0x8
PS_M_FLAGS = 0x10
PS_M_GRAVITY = 0x20
PS_M_DELTA_ANGLES = 0x40
PS_VIEWOFFSET = 0x80
PS_VIEWANGLES = 0x100
PS_KICKANGLES = 0x200
PS_BLEND = 0x400
PS_FOV = 0x800
PS_WEAPONINDEX = 0x1000
PS_WEAPONFRAME = 0x2000
PS_RDFLAGS = 0x4000
PS_STATBITS = 0x8000

function playerstate_make()

    local t = {
        --pmove_state_t

        viewangles = Angle(0,0,0),
        viewoffset = Vector(0,0,0),
        kick_angles = Angle(0,0,0),

        gunangles = Angle(0,0,0),
        gunoffset = Vector(0,0,0),
        gunindex = 0,
        gunframe = 0,

        blend = {0,0,0,0},
        fov = 0,
        rdflags = 0,
        stats = {}
    }

    for i=0, 31 do t.stats[i] = 0 end

    return t

end

local function get_diff_bits(from, to)

    local pflags = 0
    if to.viewoffset ~= from.viewoffset then
        pflags = bit.bor(pflags, PS_VIEWOFFSET)
    end

    if to.viewangles ~= from.viewangles then
        pflags = bit.bor(pflags, PS_VIEWANGLES)
    end

    if to.kick_angles ~= from.kick_angles then
        pflags = bit.bor(pflags, PS_KICKANGLES)
    end

    if to.blend[1] ~= from.blend[1] or to.blend[2] ~= from.blend[2]
    or to.blend[3] ~= from.blend[3] or to.blend[4] ~= from.blend[4] then
        pflags = bit.bor(pflags, PS_BLEND)
    end

    if to.fov ~= from.fov then
        pflags = bit.bor(pflags, PS_FOV)
    end

    if to.rdflags ~= from.rdflags then
        pflags = bit.bor(pflags, PS_RDFLAGS)
    end

    for i=0, 31 do
        if to.stats[i] ~= from.stats[i] then
            pflags = bit.bor(pflags, PS_STATBITS)
            break
        end
    end

    return pflags

end

function playerstate_copyinto(from, to)

    to.viewoffset:Set( from.viewoffset )
    to.viewangles:Set( from.viewangles )
    to.kick_angles:Set( from.kick_angles )
    to.gunindex = from.gunindex
    to.gunframe = from.gunframe
    to.gunoffset:Set( from.gunoffset )
    to.gunangles:Set( from.gunangles )
    for i=1, 4 do to.blend[i] = from.blend[i] end
    to.fov = from.fov
    to.rdflags = from.rdflags
    for i=0, 31 do to.stats[i] = from.stats[i] end

end

-- we might not use all of these, but it's good to support them just in case
local dummy_state = playerstate_make()

function playerstate_write(from, to)

    from = from or dummy_state
    local ps, ops = to, from
    local pflags = get_diff_bits(from, to)

    --TODO: pmove stuff (maybe)

    MSG_WriteUShort(pflags)

    if bit.band(pflags, PS_VIEWOFFSET) ~= 0 then
        MSG_WriteChar(ps.viewoffset[1] * 4)
        MSG_WriteChar(ps.viewoffset[2] * 4)
        MSG_WriteChar(ps.viewoffset[3] * 4)
    end

    if bit.band(pflags, PS_VIEWANGLES) ~= 0 then
        MSG_WriteAngle16(ps.viewangles[1])
        MSG_WriteAngle16(ps.viewangles[2])
        MSG_WriteAngle16(ps.viewangles[3])
    end

    if bit.band(pflags, PS_KICKANGLES) ~= 0 then
        MSG_WriteChar(ps.kick_angles[1] * 4)
        MSG_WriteChar(ps.kick_angles[2] * 4)
        MSG_WriteChar(ps.kick_angles[3] * 4)
    end

    if bit.band(pflags, PS_WEAPONINDEX) ~= 0 then
        MSG_WriteByte(ps.gunindex)
    end

    if bit.band(pflags, PS_WEAPONFRAME) ~= 0 then
        MSG_WriteByte(ps.gunframe)
        MSG_WriteChar(ps.gunoffset[1] * 4)
        MSG_WriteChar(ps.gunoffset[2] * 4)
        MSG_WriteChar(ps.gunoffset[3] * 4)
        MSG_WriteChar(ps.gunangles[1] * 4)
        MSG_WriteChar(ps.gunangles[2] * 4)
        MSG_WriteChar(ps.gunangles[3] * 4)
    end

    if bit.band(pflags, PS_BLEND) ~= 0 then
        MSG_WriteByte(math.min(ps.blend[1], 1) * 255)
        MSG_WriteByte(math.min(ps.blend[2], 1) * 255)
        MSG_WriteByte(math.min(ps.blend[3], 1) * 255)
        MSG_WriteByte(math.min(ps.blend[4], 1) * 255)
    end

    if bit.band(pflags, PS_FOV) ~= 0 then
        MSG_WriteByte(ps.fov)
    end

    if bit.band(pflags, PS_RDFLAGS) ~= 0 then
        MSG_WriteByte(ps.rdflags)
    end

    if bit.band(pflags, PS_STATBITS) ~= 0 then

        local statbits = 0
        for i=0, 31 do

            if ps.stats[i] ~= ops.stats[i] then
                statbits = bit.bor(statbits, bit.lshift(1, i))
            end

        end

        MSG_WriteULong(statbits)

        for i=0, 31 do

            if bit.band( statbits, bit.lshift(1, i) ) ~= 0 then

                MSG_WriteShort( ps.stats[i] )

            end

        end

    end

end

function playerstate_get(ply)

    if SERVER then
        return ply.client.ps, ply.client.old_ps
    else
        return level.playerstate, level.old_playerstate
    end

end

function CL_ParsePlayerInfo()

    local flags = MSG_ReadUShort()
    local ps, ops = level.playerstate, level.old_playerstate

    --playerstate_copyinto(ops, ps)

    if bit.band(flags, PS_VIEWOFFSET) ~= 0 then
        ps.viewoffset[1] = MSG_ReadChar() * 0.25
        ps.viewoffset[2] = MSG_ReadChar() * 0.25
        ps.viewoffset[3] = MSG_ReadChar() * 0.25
    end

    if bit.band(flags, PS_VIEWANGLES) ~= 0 then
        ps.viewangles[1] = MSG_ReadAngle16()
        ps.viewangles[2] = MSG_ReadAngle16()
        ps.viewangles[3] = MSG_ReadAngle16()
    end

    if bit.band(flags, PS_KICKANGLES) ~= 0 then
        ps.kick_angles[1] = MSG_ReadChar() * 0.25
        ps.kick_angles[2] = MSG_ReadChar() * 0.25
        ps.kick_angles[3] = MSG_ReadChar() * 0.25
    end

    if bit.band(flags, PS_WEAPONINDEX) ~= 0 then
        ps.gunindex = MSG_ReadByte()
    end

    if bit.band(flags, PS_WEAPONFRAME) ~= 0 then
        ps.gunframe = MSG_ReadByte()
        ps.gunoffset[1] = MSG_ReadChar() * 0.25
        ps.gunoffset[2] = MSG_ReadChar() * 0.25
        ps.gunoffset[3] = MSG_ReadChar() * 0.25
        ps.gunangles[1] = MSG_ReadChar() * 0.25
        ps.gunangles[2] = MSG_ReadChar() * 0.25
        ps.gunangles[3] = MSG_ReadChar() * 0.25
    end

    if bit.band(flags, PS_BLEND) ~= 0 then
        ps.blend[1] = MSG_ReadByte() / 255
        ps.blend[2] = MSG_ReadByte() / 255
        ps.blend[3] = MSG_ReadByte() / 255
        ps.blend[4] = MSG_ReadByte() / 255
    end

    if bit.band(flags, PS_FOV) ~= 0 then
        ps.fov = MSG_ReadByte()
    end

    if bit.band(flags, PS_RDFLAGS) ~= 0 then
        ps.rdflags = MSG_ReadByte()
    end

    if bit.band(flags, PS_STATBITS) ~= 0 then
        local statbits = MSG_ReadULong()
        for i=0, 31 do
            if bit.band( statbits, bit.lshift(1, i) ) ~= 0 then
                ps.stats[i] = MSG_ReadShort()
            end
        end
    end

end