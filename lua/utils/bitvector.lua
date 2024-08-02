AddCSLuaFile()

module("bitvector", package.seeall)

local meta = {}
meta.__index = meta

function meta:WriteBit(v)

    assert(self.bits ~= self.expect_len, 
    "Exceeded expected length: " .. tostring(self.expect_len))

    local cbyte = 1 + bit.rshift(self.bits, 3)
    local cbit = bit.band(self.bits, 0x7)

    self.bytes[cbyte] = self.bytes[cbyte] or 0

    if type(v) == "number" then v = v ~= 0 end
    if v then
        self.bytes[cbyte] = bit.bor(self.bytes[cbyte], bit.lshift(1, cbit))
    end

    self.bits = self.bits + 1

end

function meta:ReadBit()

    assert(self.bits ~= self.expect_len, 
    "Exceeded expected length: " .. tostring(self.expect_len))

    local cbyte = 1 + bit.rshift(self.bits, 3)
    local cbit = bit.band(self.bits, 0x7)
    local v = bit.band(self.bytes[cbyte], bit.lshift(1, cbit)) ~= 0

    self.bits = self.bits + 1

    return v

end

function meta:GetBit(n)

    local cbyte = 1 + bit.rshift(n, 3)
    local cbit = bit.band(n, 0x7)
    return bit.band(self.bytes[cbyte], bit.lshift(1, cbit)) ~= 0

end

function meta:WriteToBuf()

    if not self.expect_len then
        binwrite.uint32(self.bits)
    end

    for i=1, (1+bit.rshift(self.expect_len or self.bits, 3)) do
        binwrite.uint8(self.bytes[i] or 0)
    end

end

function meta:ReadFromBuf()

    if not self.expect_len then
        self.expect_len = binread.uint32()
    end

    for i=1, (1+bit.rshift(self.expect_len, 3)) do
        self.bytes[i] = binread.uint8()
    end

end

function meta:NumBytes()

    return bit.rshift(self.bits, 3) + 1

end

function new(expect_len)

    return setmetatable({
        bytes = {},
        bits = 0,
        expect_len = expect_len,
    }, meta)

end