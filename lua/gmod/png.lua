module("gmod", package.seeall)

local lshift = bit.lshift
local rshift = bit.rshift
local band = bit.band
local bor = bit.bor
local min = math.min
local strchar = string.char

local function write_chunk( chunk )

    binwrite.uint32be(#chunk - 4)
    binwrite.raw(chunk)
    binwrite.uint32be(util.CRC(chunk))

end

function PNG_Write( pixels, width, height, params )

    params = params or {
        alpha = false,
    }

    local bpp, color_type
    if params.alpha then 
        bpp, color_type = 32,6
    else
        bpp, color_type = 24,2
    end

    local bytes_per_pixel = bpp / 8
    local line_size = (width * bytes_per_pixel) + 1
    local remain = line_size * height

    -- IDAT
    binwrite.begin()
    binwrite.raw("IDAT")
    binwrite.uint8(0x08)
    binwrite.uint8(0xD7)

    local adler_a = 1
    local adler_b = 0
    local i_pixel = 1
    local pixel = pixels[i_pixel]
    local bitofs = 0
    local pos = width
    local block_data = {}
    while remain > 0 do

        local block_size = math.min(remain, 0xFFFF)
        local block_remain = block_size
        local block_ptr = 1
        binwrite.uint8(remain <= 0xFFFF and 1 or 0)
        binwrite.uint16(block_size)
        binwrite.uint16(0xFFFF - block_size)

        while block_remain > 0 do

            if pos == width then

                block_data[block_ptr] = '\0'
                block_ptr = block_ptr + 1
                adler_b = (adler_b + adler_a) % 65521
                pos = 0
                block_remain = block_remain - 1
                continue

            end

            if bitofs == 0 and block_remain >= bytes_per_pixel then

                -- write entire pixel
                local r = band(pixel, 0xFF)
                local g = band(rshift(pixel, 8), 0xFF)
                local b = band(rshift(pixel, 16), 0xFF)

                adler_a = (adler_a + r) % 65521
                adler_b = (adler_b + adler_a) % 65521
                adler_a = (adler_a + g) % 65521
                adler_b = (adler_b + adler_a) % 65521
                adler_a = (adler_a + b) % 65521
                adler_b = (adler_b + adler_a) % 65521

                if bytes_per_pixel == 4 then

                    local a = band(rshift(pixel, 24), 0xFF)

                    adler_a = (adler_a + a) % 65521
                    adler_b = (adler_b + adler_a) % 65521

                    block_data[block_ptr] = strchar(r,g,b,a)

                else

                    block_data[block_ptr] = strchar(r,g,b)

                end

                i_pixel = i_pixel + 1
                pixel = pixels[i_pixel]
                pos = pos + 1
                block_remain = block_remain - bytes_per_pixel
                block_ptr = block_ptr + 1

            else

                -- write a byte of the pixel
                local byte = band( rshift(pixel, bitofs), 0xFF )
                block_data[block_ptr] = strchar(byte)

                adler_a = (adler_a + byte) % 65521
                adler_b = (adler_b + adler_a) % 65521

                bitofs = (bitofs + 8) % bpp
                if bitofs == 0 then

                    i_pixel = i_pixel + 1
                    pixel = pixels[i_pixel]
                    pos = pos + 1

                end

                block_remain = block_remain - 1
                block_ptr = block_ptr + 1

            end

        end

        binwrite.raw(table.concat(block_data, nil, 1, block_ptr-1))
        remain = remain - block_size

    end

    binwrite.uint32be( bor( lshift(adler_b, 16), adler_a ) )
    local idat = binwrite.finish()

    -- IHDR
    binwrite.begin()
    binwrite.raw("IHDR")
    binwrite.uint32be(width)
    binwrite.uint32be(height)
    binwrite.uint8(0x08)
    binwrite.uint8(color_type)
    binwrite.raw("\0\0\0")
    local ihdr = binwrite.finish()

    -- PNG
    binwrite.begin()
    binwrite.raw("\x89PNG\x0D\x0A\x1A\x0A")

    write_chunk(ihdr)
    write_chunk(idat)
    write_chunk("IEND")

    return binwrite.finish()

end

--[[if CLIENT then

    local w,h = 512,512
    local pixels = {}
    for y = 1, h do
        for x = 1, w do

            pixels[#pixels+1] = util.PackPix(x/3,y/3,255,255)

        end
    end

    local t0 = SysTime()
    local png = PNG_Write(pixels,w,h,{alpha = false})
    local t1 = SysTime() - t0
    print("PNG WRITE TOOK: " .. (t1 * 1000) .. "ms")
    file.Write("pngtest.png", png)

end]]
