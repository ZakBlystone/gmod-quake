module("quake2", package.seeall)

if SERVER then
    util.AddNetworkString("q2_message")
end

-- Emulates the gameinport global

local function g_trace(origin, mins, maxs, endpos, ent, mask)

    local tr = nil

    if mins ~= nil and maxs ~= nil then
        tr = util.TraceHull( {
            start = origin,
            endpos = endpos,
            filter = ent,
            mins = mins,
            maxs = maxs,
            mask = mask or CONTENTS_SOLID,
        } )
    else
        tr = util.TraceLine( {
            start = origin,
            endpos = endpos,
            filter = ent,
            mask = mask or CONTENTS_SOLID,
        } )
    end

    local vec = endpos - origin
    return {
        original = tr,
        start = origin,
        fraction = tr.Fraction,
        endpos = origin + vec * tr.Fraction,
        startsolid = tr.StartSolid,
        allsolid = tr.AllSolid,
        plane = {normal = tr.HitNormal, dist = tr.HitNormal:Dot( tr.HitPos ) },
        contents = tr.Contents,
        ent = tr.Entity,
    }

end

local netdata = {}
local function StartMessage()
    if not netdata.pending then
        netdata.pending = {}
    end
end

local function NetAppend(func, p0, p1)
    StartMessage()
    netdata.pending[#netdata.pending+1] = {
        func = func,
        p0 = p0,
        p1 = p1,
    }
end

local fn_WriteInt = net.WriteInt
local fn_WriteFloat = net.WriteFloat
local fn_WriteString = net.WriteString
local fn_WriteVector = net.WriteVector
local fn_WriteNormal = net.WriteNormal
local fn_WriteAngle = net.WriteAngle

local function PF_WriteChar(val) NetAppend(fn_WriteInt, val, 8) end
local function PF_WriteByte(val) NetAppend(fn_WriteInt, val, 8) end
local function PF_WriteShort(val) NetAppend(fn_WriteInt, val, 16) end
local function PF_WriteLong(val) NetAppend(fn_WriteInt, val, 32) end
local function PF_WriteFloat(val) NetAppend(fn_WriteFloat, val) end
local function PF_WriteString(val) NetAppend(fn_WriteString, val) end
local function PF_WritePosition(val) NetAppend(fn_WriteVector, val) end
local function PF_WriteDir(val) NetAppend(fn_WriteNormal, val) end
local function PF_WriteAngle(val) NetAppend(fn_WriteInt, bit.band((val*256)/360 ), 0xFF) end

-- for the client
function MSG_ReadChar() return net.ReadUInt(8) end
function MSG_ReadByte() return net.ReadUInt(8) end
function MSG_ReadShort() return net.ReadUInt(16) end
function MSG_ReadLong() return net.ReadUInt(32) end
function MSG_ReadFloat() return net.ReadFloat() end
function MSG_ReadString() return net.ReadString() end
-- MSG_ReadStringLine
function MSG_ReadCoord() return net.ReadUInt(16) * 0.125 end
function MSG_ReadPos(v)
    local r = net.ReadVector() 
    if v then v:Set(r) end
    return r
end
function MSG_ReadDir(v)
    local r = net.ReadNormal()
    if v then v:Set(r) end
    return r
end


local function SV_Multicast(pos, mode)

    if not netdata.pending then return end

    if mode >= MULTICAST_ALL_R then
        net.Start("q2_message", false)
    else
        net.Start("q2_message", true)
    end

    for _, v in ipairs(netdata.pending) do
        v.func(v.p0, v.p1)
    end

    netdata.pending = nil

    if mode == MULTICAST_ALL then
        net.Broadcast()
    elseif mode == MULTICAST_PVS then
        net.SendPVS( pos )
    elseif mode == MULTICAST_PHS then
        net.SendPAS( pos )
    end

end

local function PF_Unicast(ent, reliable)

    if not netdata.pending then return end

    if reliable == true then
        net.Start("q2_message", false)
    else
        net.Start("q2_message", true)
    end

    for _, v in ipairs(netdata.pending) do
        v.func(v.p0, v.p1)
    end

    netdata.pending = nil

    net.Send(ent)

end

local function PF_CenterPrint(ent, fmt, ...)

    local str = fmt:format(...)

    PF_WriteByte()

end

if SERVER then

    gi = {
        multicast = SV_Multicast,
        unicast = PF_Unicast,

        trace = g_trace,
        WriteChar = PF_WriteChar,
        WriteByte = PF_WriteByte,
        WriteShort = PF_WriteShort,
        WriteLong = PF_WriteLong,
        WriteFloat = PF_WriteFloat,
        WriteString = PF_WriteString,
        WritePosition = PF_WritePosition,
        WriteDir = PF_WriteDir,
        WriteAngle = PF_WriteAngle,
    }

else

    gi = setmetatable({}, {__index = function(s, k)
        ErrorNoHalt("Tried to access gi." .. k .. " on client!")
        return function() end
    end})

end