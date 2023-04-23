module("quake2", package.seeall)

if SERVER then
    util.AddNetworkString("q2_message")
end

-- Emulates the gameinport global

--AFAIK there's no way to avoid util.TraceLine checking hitboxes
--I want to just use the player's bounding box, so here I'm doing it manually

local normals = 
{
    Vector(-1,0,0),
    Vector(1,0,0),
    Vector(0,-1,0),
    Vector(0,1,0),
    Vector(0,0,-1),
    Vector(0,0,1),
    Vector(0,0,0),
}

local fmax = math.max
local fmin = math.min
local function IntersectRayBox(ox, oy, oz, dx, dy, dz, x0, y0, z0, x1, y1, z1)

	local t0 = (x0 - ox) * dx
	local t1 = (x1 - ox) * dx
	local t2 = (y0 - oy) * dy
	local t3 = (y1 - oy) * dy
	local t4 = (z0 - oz) * dz
	local t5 = (z1 - oz) * dz

	local tmax = 
	fmin(
		fmin(
			fmax(t0,t1),
			fmax(t2,t3)
		),
		fmax(t4,t5)
	)

	if tmax < 0 then return false end

	local tmin = 
	fmax(
		fmax(
			fmin(t0,t1),
			fmin(t2,t3)
		),
		fmin(t4,t5)
	)

    local nrm = normals[7]
    if tmin == t0 then nrm = normals[1] end
    if tmin == t1 then nrm = normals[2] end
    if tmin == t2 then nrm = normals[3] end
    if tmin == t3 then nrm = normals[4] end
    if tmin == t4 then nrm = normals[5] end
    if tmin == t5 then nrm = normals[6] end

	if tmin > tmax then return false end
	return true, tmin, nrm

end

local t_dir = Vector()
local t_res = Vector()
local function p_trace(origin, endpos, ent, mask)

    if bit.band(mask, CONTENTS_SOLID) == 0 then return false end

    t_dir:Set(endpos)
    t_dir:Sub(origin)

    local len = t_dir:Length()
    t_dir:Div( len )

    local dx,dy,dz = t_dir:Unpack()
    local ox,oy,oz = origin:Unpack()
    local best_toi = math.huge
    local best_ent = nil
    local best_nrm = nil

    dx = 1/dx
    dy = 1/dy
    dz = 1/dz

    for _,v in ipairs(level.players or player.GetAll()) do

        if v == ent then continue end
        if type(ent) == "table" then
            if table.HasValue(ent, v) then continue end
        end
        local mins, maxs = v:WorldSpaceAABB()
        local x0,y0,z0 = mins:Unpack()
        local x1,y1,z1 = maxs:Unpack()

        local hit, toi, nrm = IntersectRayBox(ox,oy,oz,dx,dy,dz,x0,y0,z0,x1,y1,z1)
        if hit and toi < best_toi then
            best_toi = toi
            best_ent = v
            best_nrm = nrm
        end

    end

    if best_toi ~= math.huge then
        t_res:Set(t_dir)
        t_res:Mul(best_toi)
        t_res:Add(origin)
        return true, t_res, best_toi, best_ent, best_nrm
    else
        return false
    end

end

local t_num = 0
local t_line = {}
local t_hull = {}
local t_vec = Vector()
local function g_trace(origin, mins, maxs, endpos, ent, mask)

    local tr = nil
    --print("TRACE: " .. t_num)
    t_num = t_num + 1

    if mins ~= nil and maxs ~= nil then
        t_hull.start = origin
        t_hull.endpos = endpos
        t_hull.filter = ent
        t_hull.mins = mins
        t_hull.maxs = maxs
        t_hull.mask = mask or CONTENTS_SOLID
        tr = util.TraceHull( t_hull )
    else
        t_line.start = origin
        t_line.endpos = endpos
        t_line.filter = ent
        t_line.mask = mask or CONTENTS_SOLID
        tr = util.TraceLine( t_line )
    end

    t_vec:Set(endpos)
    t_vec:Sub(origin)
    local len = t_vec:Length()
    local toi = len * tr.Fraction

    -- do manual bbox trace if trace is a line
    if mins == nil or maxs == nil then
        local p_hit, p_res, p_toi, p_ent, p_nrm = p_trace(
            origin, 
            endpos, 
            ent, 
            mask or CONTENTS_SOLID)

        if p_hit then
            if p_toi <= toi then
                --print("P_HIT: " .. tostring(p_toi / len))
                tr.Fraction = p_toi / len
                tr.StartSolid = false
                tr.AllSolid = false
                tr.HitNormal = p_nrm
                tr.HitPos = p_res
                tr.Contents = CONTENTS_SOLID
                tr.Entity = p_ent
            end
        end
    end

    t_vec:Mul(tr.Fraction)

    return {
        original = tr,
        start = origin,
        fraction = tr.Fraction,
        endpos = origin + t_vec,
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

local function ANGLE2SHORT(x) return bit.band((x * 65536) / 360, 65535) end
local function SHORT2ANGLE(x) return (x * 360) / 65536 end

local fn_WriteInt = net.WriteInt
local fn_WriteUInt = net.WriteInt
local fn_WriteFloat = net.WriteFloat
local fn_WriteString = net.WriteString
local fn_WriteVector = net.WriteVector
local fn_WriteNormal = net.WriteNormal
local fn_WriteAngle = net.WriteAngle

function MSG_WriteChar(val) net.WriteInt(val, 8) end
function MSG_WriteByte(val) net.WriteUInt(val, 8) end
function MSG_WriteShort(val) net.WriteInt(val, 16) end
function MSG_WriteLong(val) net.WriteInt(val, 32) end
function MSG_WriteUChar(val) net.WriteUInt(val, 8) end
function MSG_WriteUByte(val) net.WriteUInt(val, 8) end
function MSG_WriteUShort(val) net.WriteUInt(val, 16) end
function MSG_WriteULong(val) net.WriteUInt(val, 32) end
function MSG_WriteFloat(val) net.WriteFloat(val) end
function MSG_WriteString(val) net.WriteString(val) end
function MSG_WritePosition(val) net.WriteVector(val) end
function MSG_WriteDir(val) net.WriteNormal(val) end
function MSG_WriteAngle(val) net.WriteInt(bit.band((val*256)/360, 0xFF), 8) end
function MSG_WriteAngle16(val) net.WriteInt(ANGLE2SHORT(val), 16) end

local function PF_WriteChar(val) NetAppend(fn_WriteInt, val, 8) end
local function PF_WriteByte(val) NetAppend(fn_WriteUInt, val, 8) end
local function PF_WriteShort(val) NetAppend(fn_WriteInt, val, 16) end
local function PF_WriteLong(val) NetAppend(fn_WriteInt, val, 32) end
local function PF_WriteFloat(val) NetAppend(fn_WriteFloat, val) end
local function PF_WriteString(val) NetAppend(fn_WriteString, val) end
local function PF_WritePosition(val) NetAppend(fn_WriteVector, val) end
local function PF_WriteDir(val) NetAppend(fn_WriteNormal, val) end
local function PF_WriteAngle(val) NetAppend(fn_WriteInt, bit.band((val*256)/360, 0xFF), 8) end
local function PF_WriteAngle16(val) NetAppend(fn_WriteInt, ANGLE2SHORT(val), 16) end

-- for the client
function MSG_ReadChar() return net.ReadInt(8) end
function MSG_ReadByte() return net.ReadUInt(8) end
function MSG_ReadShort() return net.ReadInt(16) end
function MSG_ReadLong() return net.ReadInt(32) end
function MSG_ReadUChar() return net.ReadInt(8) end
function MSG_ReadUByte() return net.ReadUInt(8) end
function MSG_ReadUShort() return net.ReadUInt(16) end
function MSG_ReadULong() return net.ReadUInt(32) end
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
function MSG_ReadAngle16()
    return SHORT2ANGLE(net.ReadUInt(16))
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


local function PF_centerprintf(ent, fmt, ...)

    local str = fmt:format(...)

    PF_WriteByte(svc_centerprint)
    PF_WriteString(str)
    PF_Unicast(ent, true)

end

if SERVER then

    gi = {
        multicast = SV_Multicast,
        unicast = PF_Unicast,
        centerprintf = PF_centerprintf,

        imageindex = SV_ImageIndex,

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