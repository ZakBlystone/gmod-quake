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

function VTF_Write( fdata, pixels, width, height, resample )

    local flags = bit.bor(TEXTUREFLAGS_NOMIP, TEXTUREFLAGS_TRILINEAR, TEXTUREFLAGS_POINTSAMPLE)
    local frames = 1
    local first_frame = 0
    local image_format = IMAGE_FORMAT_RGBA8888
    local lores_image_format = IMAGE_FORMAT_DXT1
    local lores_width = 16
    local lores_height = 16
    local mip_count = 1
    local depth = 1
    local did_resample = false

    if not util.IsPowerOfTwo(width) or not util.IsPowerOfTwo(height) then

        local rwidth, rheight = 
            util.NextPowerOfTwo(width), 
            util.NextPowerOfTwo(height)

        if resample then
            pixels = util.ResampleTex(pixels, width, height, rwidth, rheight)
        else
            pixels = util.PadTex(pixels, width, height, rwidth, rheight)
        end

        width, height = rwidth, rheight
        did_resample = true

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
    for i=1, 3 do f:WriteFloat(0) end --reflectivity vector
    f:WriteULong(0) --padding
    f:WriteFloat(1) --bumpmap scale
    f:WriteULong(image_format)
    f:WriteByte(mip_count)
    f:WriteULong(lores_image_format)
    f:WriteByte(lores_width)
    f:WriteByte(lores_height)
    f:WriteUShort(depth)

    local x = f:Tell()
    print(x)
    for i=1, 80-x do
        f:WriteByte(0)
    end

    -- hard-coded DXT1 for now
    for i=1, 16 do f:Write("\x00\xC8\x00\xC0\xAA\xAA\xAA\xAA") end

    local lshift = bit.lshift
    for i=1, #pixels, 4 do
        f:WriteULong( 
            pixels[i+3] * 0x1000000 +
            pixels[i+2] * 0x10000 +
            pixels[i+1] * 0x100 +
            pixels[i]
        )
    end

    if opened then f:Close() end
    print("Wrote VTF")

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