module("gmod", package.seeall)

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
}

local function MipDimensions( level, width, height )

    width = bit.rshift(width, level)
    height = bit.rshift(height, level)
    if width < 0 then width = 1 end
    if height < 0 then height = 1 end
    return width, height

end

function VTF_Write( fdata, pixels, width, height, params )

    if params == nil then 
        params = default_params
    else
        for k,v in pairs(default_params) do
            if params[k] == nil then params[k] = default_params[k] end
        end
    end

    --TEXTUREFLAGS_POINTSAMPLE
    --, TEXTUREFLAGS_TRILINEAR, TEXTUREFLAGS_EIGHTBITALPHA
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
        flags = bit.bor(flags, TEXTUREFLAGS_NOMIP)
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

        if params.resample then
            pixels = util.ResampleTex(pixels, width, height, rwidth, rheight)
        else
            pixels = util.PadTex(pixels, width, height, rwidth, rheight)
        end

        width, height = rwidth, rheight
        did_resample = true

    end

    mips[1] = pixels

    local low_res_mip = nil

    if params.mips then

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

    if low_res_mip then

        lores_image_format = IMAGE_FORMAT_RGBA8888
        lores_width = low_res_mip.width
        lores_height = low_res_mip.height

    end

    local f = nil
    local opened = false
    if type(fdata) == "string" then 
        f = file.Open(fdata, "wb", "DATA")
        opened = true
    else
        f = fdata
    end
    f:Write("VTF") f:WriteByte(0)
    f:WriteULong(7) f:WriteULong(2)
    f:WriteULong(80)
    f:WriteUShort(width) f:WriteUShort(height)
    f:WriteULong(flags)
    f:WriteUShort(frames)
    f:WriteUShort(first_frame)
    f:WriteULong(0) --padding
    for i=1, 3 do f:WriteFloat(1) end --reflectivity vector
    f:WriteULong(0) --padding
    f:WriteFloat(1) --bumpmap scale
    f:WriteULong(image_format)
    f:WriteByte(#mips)
    f:WriteULong(lores_image_format)
    f:WriteByte(lores_width)
    f:WriteByte(lores_height)
    f:WriteUShort(depth)

    local x = f:Tell()
    --print(x)
    for i=1, 80-x do
        f:WriteByte(0)
    end

    if low_res_mip then

        for i=1, #low_res_mip.mip do f:WriteULong( low_res_mip.mip[i] ) end

    else

        -- hard-coded DXT1 for now as default
        for i=1, 16 do f:Write("\x00\xC8\x00\xC0\xAA\xAA\xAA\xAA") end

    end

    if image_format == IMAGE_FORMAT_RGBA8888 then

        for i=#mips, 1, -1 do
            local mip = mips[i]
            for i=1, #mip do f:WriteULong( mip[i] ) end
        end

    elseif image_format == IMAGE_FORMAT_BGR888 then

        for i=#mips, 1, -1 do
            local mip = mips[i]
            for i=1, #mip do 
                local r,g,b,a = util.UnpackPix(mip[i])
                f:WriteByte(b)
                f:WriteByte(g)
                f:WriteByte(r)
            end
        end

    else

        error("Unsupported image format: " .. tostring(image_format))

    end

    if opened then f:Close() end
    --print("Wrote VTF")

    return did_resample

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