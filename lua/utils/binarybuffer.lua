AddCSLuaFile()

print("BIN")

module("binwrite", package.seeall)

local str_byte, ldexp = string.byte, math.ldexp
local str_sub = string.sub
local str_find = string.find
local str_char = string.char
local frexp, floor, abs = math.frexp, math.floor, math.abs
local lshift, rshift, band, bor, bnot = bit.lshift, bit.rshift, bit.band, bit.bor, bit.bnot
local m_ptr, m_blobs, m_idx

function begin()

    m_idx = 1
    m_ptr = 0
    m_blobs = {}

end

function array_of( f, tbl, count )

	for i=1, count do f(tbl[i]) end 

end

function raw(x)

    m_blobs[m_idx] = x
    m_ptr = m_ptr + #x
    m_idx = m_idx + 1

end

function uint8(x)

    m_ptr = m_ptr + 1
    m_blobs[m_idx] = str_char( band(x, 0xFF) )
    m_idx = m_idx + 1

end

function uint16(x)

    m_ptr = m_ptr + 2
    m_blobs[m_idx] = str_char(
        band(x, 0xFF), 
        band(rshift(x, 8), 0xFF)
    )
    m_idx = m_idx + 1

end

function uint32(x)

    m_ptr = m_ptr + 4
    m_blobs[m_idx] = str_char(
        band(x, 0xFF), 
        band(rshift(x, 8), 0xFF),
        band(rshift(x, 16), 0xFF),
        band(rshift(x, 24), 0xFF)
    )
    m_idx = m_idx + 1

end

function uint16be(x)

    m_ptr = m_ptr + 2
    m_blobs[m_idx] = str_char(
        band(rshift(x, 8), 0xFF),
        band(x, 0xFF)
    )
    m_idx = m_idx + 1

end

function uint32be(x)

    m_ptr = m_ptr + 4
    m_blobs[m_idx] = str_char(
        band(rshift(x, 24), 0xFF),
        band(rshift(x, 16), 0xFF),
        band(rshift(x, 8), 0xFF),
        band(x, 0xFF)
    )
    m_idx = m_idx + 1

end

int8 = uint8
int16 = uint16
int32 = uint32

local function float32tostr(x)

    local fr,exp = frexp(abs(x)) exp,fr = exp + 126, floor(ldexp(fr, 24))
    if x == 0.0 or exp <= 0 then fr,exp = 0,0 end
    return str_char(
        fr%256, 
        rshift(fr,8)%256, 
        (exp%2)*128+rshift(fr,16)%128, 
        (x<0 and 128 or 0)+rshift(exp,1))

end

function float32(x)

    m_ptr = m_ptr + 4
    m_blobs[m_idx] = float32tostr(x)
    m_idx = m_idx + 1

end

function charstr(str, n)

    if not n then
        m_ptr = m_ptr + #str
        m_blobs[m_idx] = str
    else
        m_ptr = m_ptr + n
        m_blobs[m_idx] = string.sub(str, 1, n)
    end
    m_idx = m_idx + 1

end

function vcharstr(str, n)

    if not n then
        m_ptr = m_ptr + (#str + 1)
        m_blobs[m_idx] = str .. "\0"
    else
        m_ptr = m_ptr + (n + 1)
        m_blobs[m_idx] = string.sub(str, 1, n) .. "\0"
    end
    m_idx = m_idx + 1

end

function nullstr(str)
    return vcharstr(str)
end

function point3f(v)

    m_ptr = m_ptr + 12
	m_blobs[m_idx] = float32tostr(v.x) .. float32tostr(v.y) .. float32tostr(v.z)
    m_idx = m_idx + 1

end

vector3f = point3f

function angle3f(v)

    m_ptr = m_ptr + 12
	m_blobs[m_idx] = float32tostr(v.pitch) .. float32tostr(v.yaw) .. float32tostr(v.roll)
    m_idx = m_idx + 1

end

function tell()

    return m_ptr

end

function stream_adapter()

    return {
        WriteByte = function(x, v) uint8(v) end,
        WriteUShort = function(x, v) uint16(v) end,
        WriteULong = function(x, v) uint32(v) end,
        WriteShort = function(x, v) int16(v) end,
        WriteLong = function(x, v) int32(v) end,
        WriteFloat = function(x, v) float32(v) end,
        Write = function(x, v) raw(v) end,
        Tell = function(x) return tell() end,
    }

end

function finish(keep_open)

    local str = table.concat(m_blobs)
    if not keep_open then m_blobs = nil end
    return str

end

module("binread", package.seeall)

local str_byte, ldexp = string.byte, math.ldexp
local str_sub = string.sub
local str_find = string.find
local lshift, rshift, band, bor, bnot = bit.lshift, bit.rshift, bit.band, bit.bor, bit.bnot
local m_ptr, m_size, m_data, m_stack

function begin_str(str)
    m_ptr, m_stack = 1, {}
	m_size = string.len(str)
    m_data = str
end

function finish()
    m_ptr = nil
    m_data = nil
end

function skip_data( n ) m_ptr = m_ptr + n end
function seek_data( pos ) m_ptr = pos + 1 end
function tell_data() return m_ptr - 1 end
function array_of( f, count )
	local t = {} for i=1, count do t[#t+1] = f() end 
	return t
end

function float32()
	local a,b,c,d = str_byte(m_data, m_ptr, m_ptr + 4) m_ptr = m_ptr + 4
	local fr = bor( lshift( band(c, 0x7F), 16), lshift(b, 8), a )
	local exp = bor( band( d, 0x7F ) * 2, rshift( c, 7 ) )
	if exp == 0 then return 0 end
	return ldexp( ( ldexp(fr, -23) + 1 ) * (d > 127 and -1 or 1), exp - 127 )
end

function uint32()
    local a,b,c,d = str_byte(m_data, m_ptr, m_ptr + 4) m_ptr = m_ptr + 4
    local n = bor( lshift(d,24), lshift(c,16), lshift(b, 8), a )
    if n < 0 then n = (0x1p32) - 1 - bnot(n) end
    return n
end

function uint16()
    local a,b = str_byte(m_data, m_ptr, m_ptr + 2) m_ptr = m_ptr + 2
    return bor( lshift(b, 8), a )
end

function uint8()
    local a = str_byte(m_data, m_ptr, m_ptr) m_ptr = m_ptr + 1
    return a
end

function int32()
    local a,b,c,d = str_byte(m_data, m_ptr, m_ptr + 4) m_ptr = m_ptr + 4
    local n = bor( lshift(d,24), lshift(c,16), lshift(b, 8), a )
    return n
end

function int16()
    local a,b = str_byte(m_data, m_ptr, m_ptr + 2) m_ptr = m_ptr + 2
    local n = bor( lshift(b, 8), a )
    if band( b, 0x80 ) ~= 0 then n = -(0x1p16) + n end
    return n
end

function charstr(n)
    local a = str_sub(m_data, m_ptr, m_ptr + n - 1)
    m_ptr = m_ptr + n
    return a
end

function nullstr()

    local k = str_find(m_data, "\0", m_ptr, true)
    if k then 
        local str = str_sub(m_data, m_ptr, k-1)
        m_ptr = k+1
        return str
    end

end

function vcharstr(n)
    local str = charstr(n)
    local k = str_find(str, "\0", 0, true)
    if k then str = str_sub(str, 1, k-1) end
    return str
end

function point3f()
	return Vector(float32(), float32(), float32())
end

vector3f = point3f

function angle3f()
    return Angle(float32(), float32(), float32())
end

function point3s()
	return Vector(int16(), int16(), int16())
end