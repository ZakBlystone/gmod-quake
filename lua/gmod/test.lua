module("gmod", package.seeall)

if SERVER then return end

function TranscoderTest()

    quake2.PAK_Load("quake2/pak0.pak")
    local src_map = quake2.BSP_Load("maps/base1.bsp", true)
    if src_map then print("bsp loaded") else print("bsp not found") return end

    gmod.Transcode_Quake2( src_map, "map_generation.dat" )
    gmod.GMA_Write("basetest", {
        ["maps/base1.bsp"] = GMA_DiskFile("map_generation.dat")
    })
    gmod.GMA_Mount("basetest")

end

concommand.Add("transcode_test", function(p,c,a)
    TranscoderTest()
end)

quake2.PAK_Load("quake2/pak0.pak")
quake2.PCX_Load( "pics/colormap.pcx", true )

local dims = {}

--[[for _,f in ipairs(files) do

    local stream, base, size = quake2.PAK_Open( f )
	local wal = quake2.WAL.MipTex.read(stream)
    if not IsPowerOfTwo(wal.width) or not IsPowerOfTwo(wal.height) then
        local k = wal.width .. "x" .. wal.height .. " | " .. NextPowerOfTwo(wal.width) .. "x" .. NextPowerOfTwo(wal.height)
        dims[k] = dims[k] or {}
        dims[k][#dims[k]+1] = f
    end

end

for k, v in pairs(dims) do
    print(k)
    for _,f in ipairs(v) do
        print("\t" .. f)
    end
end]]

-- PCX CONVERSION TEST

--[[local pal = quake2.PCX_GetPalette()

local files = quake2.PAK_List("*.pcx")
for _,f in ipairs(files) do

    local pcx = quake2.PCX_Load(f)
    if not pcx then continue end

    local path = string.GetPathFromFilename(f)
    local out_file = f:gsub("%.pcx", "") .. ".vtf"
    out_file = out_file:gsub("%.%.", "_")
    path = path:gsub("%.%.", "_")

    file.CreateDir("quake2_tex/" .. path)
    print(out_file .. " " .. pcx.width .. "x" .. pcx.height)
    local pix = {}
    for _, p in ipairs(pcx.data) do
        local c = pal[p+1]
        pix[#pix+1] = c.r 
        pix[#pix+1] = c.g 
        pix[#pix+1] = c.b 
        pix[#pix+1] = (p == 255 and 0 or 255)
    end

    if util.IsPowerOfTwo(pcx.width) and util.IsPowerOfTwo(pcx.height) then
        VTF_Write("quake2_tex/" .. out_file, pix, pcx.width, pcx.height)
    else
        print("RESAMPLE: " .. f)
        local w, h = 
            util.NextPowerOfTwo(pcx.width), 
            util.NextPowerOfTwo(pcx.height)

        local rpix = util.ResampleTex(pix, pcx.width, pcx.height, w, h)
        VTF_Write("quake2_tex/" .. out_file, rpix, w, h)
    end

end]]

-- WAL CONVERSION TEST

--[[local files = quake2.PAK_List("*xsky1.wal")
for _,f in ipairs(files) do

    local path = string.GetPathFromFilename(f)
    local out_file = f:gsub("%.wal", "") .. ".vtf"
    print(path)
    file.CreateDir("quake2_tex/" .. path)

    local wal = quake2.WAL_Load(f)
    if util.IsPowerOfTwo(wal.width) and util.IsPowerOfTwo(wal.height) then
        local pix = {}
        for _, p in ipairs(wal.data) do
            local c = pal[p+1]
            pix[#pix+1] = c.r 
            pix[#pix+1] = c.g 
            pix[#pix+1] = c.b 
            pix[#pix+1] = (p == 255 and 0 or 255)
        end

        VTF_Write("quake2_tex/" .. out_file, pix, wal.width, wal.height)
    end

end]]