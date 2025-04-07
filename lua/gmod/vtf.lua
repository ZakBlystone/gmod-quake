module("gmod", package.seeall)

local rshift = bit.rshift
local band = bit.band
local frexp, ldexp, floor, abs = math.frexp, math.ldexp, math.floor, math.abs
local strchar = string.char

IMAGE_FORMAT_NONE = -1
IMAGE_FORMAT_RGBA8888 = 0
IMAGE_FORMAT_ABGR8888 = 1
IMAGE_FORMAT_RGB888 = 2
IMAGE_FORMAT_BGR888 = 3
IMAGE_FORMAT_RGB565 = 4
IMAGE_FORMAT_I8 = 5
IMAGE_FORMAT_IA88 = 6
IMAGE_FORMAT_P8 = 7
IMAGE_FORMAT_A8 = 8
IMAGE_FORMAT_RGB888_BLUESCREEN = 9
IMAGE_FORMAT_BGR888_BLUESCREEN = 10
IMAGE_FORMAT_ARGB8888 = 11
IMAGE_FORMAT_BGRA8888 = 12
IMAGE_FORMAT_DXT1 = 13
IMAGE_FORMAT_DXT3 = 14
IMAGE_FORMAT_DXT5 = 15
IMAGE_FORMAT_BGRX8888 = 16
IMAGE_FORMAT_BGR565 = 17
IMAGE_FORMAT_BGRX5551 = 18
IMAGE_FORMAT_BGRA4444 = 19
IMAGE_FORMAT_DXT1_ONEBITALPHA = 20
IMAGE_FORMAT_BGRA5551 = 21
IMAGE_FORMAT_UV88 = 22
IMAGE_FORMAT_UVWQ8888 = 23
IMAGE_FORMAT_RGBA16161616F = 24
IMAGE_FORMAT_RGBA16161616 = 25
IMAGE_FORMAT_UVLX8888 = 26

TEXTUREFLAGS_POINTSAMPLE = 0x00000001
TEXTUREFLAGS_TRILINEAR = 0x00000002
TEXTUREFLAGS_CLAMPS = 0x00000004
TEXTUREFLAGS_CLAMPT = 0x00000008
TEXTUREFLAGS_ANISOTROPIC = 0x00000010
TEXTUREFLAGS_HINT_DXT5 = 0x00000020
TEXTUREFLAGS_PWL_CORRECTED = 0x00000040
TEXTUREFLAGS_NORMAL = 0x00000080
TEXTUREFLAGS_NOMIP = 0x00000100
TEXTUREFLAGS_NOLOD = 0x00000200
TEXTUREFLAGS_ALL_MIPS = 0x00000400
TEXTUREFLAGS_PROCEDURAL = 0x00000800
TEXTUREFLAGS_ONEBITALPHA = 0x00001000
TEXTUREFLAGS_EIGHTBITALPHA = 0x00002000
TEXTUREFLAGS_ENVMAP = 0x00004000
TEXTUREFLAGS_RENDERTARGET = 0x00008000
TEXTUREFLAGS_DEPTHRENDERTARGET = 0x00010000
TEXTUREFLAGS_NODEBUGOVERRIDE = 0x00020000
TEXTUREFLAGS_SINGLECOPY	= 0x00040000
TEXTUREFLAGS_PRE_SRGB = 0x00080000
TEXTUREFLAGS_UNUSED_00100000 = 0x00100000
TEXTUREFLAGS_UNUSED_00200000 = 0x00200000
TEXTUREFLAGS_UNUSED_00400000 = 0x00400000
TEXTUREFLAGS_NODEPTHBUFFER = 0x00800000
TEXTUREFLAGS_UNUSED_01000000 = 0x01000000
TEXTUREFLAGS_CLAMPU = 0x02000000
TEXTUREFLAGS_VERTEXTEXTURE = 0x04000000
TEXTUREFLAGS_SSBUMP = 0x08000000
TEXTUREFLAGS_UNUSED_10000000 = 0x10000000
TEXTUREFLAGS_BORDER = 0x20000000
TEXTUREFLAGS_UNUSED_40000000 = 0x40000000
TEXTUREFLAGS_UNUSED_80000000 = 0x80000000

local default_params = {
    resample = true,
    mips = false,
    alpha = false,
    srgb = true,
    format = IMAGE_FORMAT_RGBA8888,
    animation = false,
}

local function MipDimensions( level, width, height )

    width = rshift(width, level)
    height = rshift(height, level)
    if width < 0 then width = 1 end
    if height < 0 then height = 1 end
    return width, height

end

local function VTF_GenMipchain( pixels, width, height, mipmap )

    local mips = {}
    local low_res_mip = nil

    mips[1] = pixels

    if mipmap then

        local m_width = width
        local m_height = height
        for i=1, 20 do
            local p_width, p_height = m_width, m_height
            if m_width ~= 1 then m_width = m_width / 2 end
            if m_height ~= 1 then m_height = m_height / 2 end
            if m_width ~= p_width and m_height ~= p_height then
                mips[i+1] = util.Downsample(mips[i], p_width, p_height)
            elseif m_width ~= p_width then
                mips[i+1] = util.DownsampleX(mips[i], p_width, p_height)
            elseif m_height ~= p_height then
                mips[i+1] = util.DownsampleY(mips[i], p_width, p_height)
            end

            if low_res_mip == nil then

                if m_width <= 16 and m_height <= 16 then
                    low_res_mip = {
                        mip = mips[i+1],
                        width = m_width,
                        height = m_height,
                    }
                end

            end

            if m_width == 1 and m_height == 1 then break end
        end

    end

    return mips, low_res_mip

end

function VTF_Write( inputs, width, height, params )

    if params == nil then 
        params = default_params
    else
        for k,v in pairs(default_params) do
            if params[k] == nil then params[k] = default_params[k] end
        end
    end

    --TEXTUREFLAGS_POINTSAMPLE
    --, TEXTUREFLAGS_TRILINEAR, TEXTUREFLAGS_EIGHTBITALPHA
    local animation = params.animation
    local flags = 0
    local frames = 1
    local first_frame = 0
    local image_format = params.format
    local lores_image_format = IMAGE_FORMAT_DXT1
    local lores_width = 16
    local lores_height = 16
    local depth = 1
    local did_resample = false
    local mips = {}

    --params.mips = false

    if not params.mips then
        flags = bit.bor(flags, TEXTUREFLAGS_NOMIP, TEXTUREFLAGS_NOLOD)
    end

    if animation then
        frames = #inputs
    end

    if params.clamp_s then flags = bit.bor(flags, TEXTUREFLAGS_CLAMPS) end
    if params.clamp_t then flags = bit.bor(flags, TEXTUREFLAGS_CLAMPT) end
    if params.alpha then flags = bit.bor(flags, TEXTUREFLAGS_EIGHTBITALPHA) end
    if params.add_flags then flags = bit.bor(flags, params.add_flags) end
    if params.nolod then flags = bit.bor(flags, TEXTUREFLAGS_NOLOD) end
    if params.srgb then flags = bit.bor(flags, TEXTUREFLAGS_PWL_CORRECTED) end
    if params.point_sample then flags = bit.bor(flags, TEXTUREFLAGS_POINTSAMPLE) end

    if not util.IsPowerOfTwo(width) or not util.IsPowerOfTwo(height) then

        local rwidth, rheight = 
            util.NextPowerOfTwo(width), 
            util.NextPowerOfTwo(height)

        if animation then

            for k, frame in ipairs(inputs) do
                if params.resample then
                    inputs[k] = util.ResampleTex(inputs[k], width, height, rwidth, rheight)
                else
                    inputs[k] = util.PadTex(inputs[k], width, height, rwidth, rheight)
                end
            end

        else

            if params.resample then
                inputs = util.ResampleTex(inputs, width, height, rwidth, rheight)
            else
                inputs = util.PadTex(inputs, width, height, rwidth, rheight)
            end

        end

        width, height = rwidth, rheight
        did_resample = true

    end

    local mips, low_res_mip = VTF_GenMipchain( 
        animation and inputs[1] or inputs,
        width, 
        height, 
        params.mips )

    if low_res_mip then

        lores_image_format = IMAGE_FORMAT_RGBA8888
        lores_width = low_res_mip.width
        lores_height = low_res_mip.height

    end

    local fl_one = StrFloat(1)
    local output = {
        "VTF\x00\x07\x00\x00\x00\x02\x00\x00\x00",
        "\x50\x00\x00\x00",
        StrUShort(width),
        StrUShort(height),
        StrULong(flags),
        StrUShort(frames),
        StrUShort(first_frame),
        "\x00\x00\x00\x00", --padding
        fl_one,
        fl_one,
        fl_one,
        "\x00\x00\x00\x00", --padding
        fl_one,
        StrULong(image_format),
        strchar(#mips),
        StrULong(lores_image_format),
        strchar(lores_width),
        strchar(lores_height),
        StrUShort(depth),
        string.rep("\x00", 15), -- padding (remainder)
    }

    if low_res_mip then

        for i=1, #low_res_mip.mip do 
            output[#output+1] = StrULong( low_res_mip.mip[i] )
        end

    else

        -- hard-coded DXT1 for now as default
        for i=1, 16 do 
            output[#output+1] = "\x00\xC8\x00\xC0\xAA\xAA\xAA\xAA"
        end

    end

    local frame_mips = {}
    if animation then
        frame_mips[1] = mips
        for i=2, #inputs do
            frame_mips[i] = VTF_GenMipchain( 
                inputs[i],
                width, 
                height, 
                params.mips )
        end
    else
        frame_mips[1] = mips
    end

    local band = bit.band
    local rshift = bit.rshift

    if image_format == IMAGE_FORMAT_RGBA8888 then

        for i=#mips, 1, -1 do
            for j=1, #frame_mips do
                local mip = frame_mips[j][i]
                local n = #output
                for k=1, #mip do
                    local x = mip[k]
                    output[n+k] = strchar(
                        band(x, 0xFF), 
                        band(rshift(x, 8), 0xFF),
                        band(rshift(x, 16), 0xFF),
                        rshift(x, 24)
                    )
                end
            end
        end

    elseif image_format == IMAGE_FORMAT_BGR888 then

        for i=#mips, 1, -1 do
            for j=1, #frame_mips do
                local mip = frame_mips[j][i]
                local n = #output
                for k=1, #mip do 
                    local x = mip[k]
                    n = n + 1
                    output[n] = strchar(
                        band(rshift(x, 16), 0xFF),
                        band(rshift(x, 8), 0xFF),
                        band(x, 0xFF)
                    )
                end
            end
        end

    else

        error("Unsupported image format: " .. tostring(image_format))

    end

    return table.concat(output)

end

if SERVER then return end

--[[local pix = {
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
    255,0,0,0,
}

VTF_Write("out.vtf", pix, 4, 4)]]