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

quake2.PAK_Load( "quake2/pak0.pak" )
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

function ConvertPCX( path, resample )

    local pal = quake2.PCX_GetPalette()

    local images = {}
    local files = quake2.PAK_List(path)
    for _,f in ipairs(files) do
        local pcx = quake2.PCX_Load(f)
        if not pcx then continue end
        images[#images+1] = pcx
    end

    for _,pcx in ipairs(images) do

        local path = string.GetPathFromFilename(pcx.path)
        local out_file = pcx.path:gsub("%.pcx", "") .. ".vtf"
        out_file = out_file:gsub("%.%.", "_")
        path = path:gsub("%.%.", "_")

        local pix = {}
        for _, p in ipairs(pcx.data) do
            local c = pal[p+1]
            pix[#pix+1] = c.r 
            pix[#pix+1] = c.g 
            pix[#pix+1] = c.b 
            pix[#pix+1] = (p == 255 and 0 or 255)
        end

        file.CreateDir("quake2_tex/" .. path)
        VTF_Write("quake2_tex/" .. out_file, 
            pix, pcx.width, pcx.height, resample)

    end

end

function ConvertPCXAtlas( paths, filename )

    local atlas_width, atlas_height = 1024, 1024
    local pal = quake2.PCX_GetPalette()
    local s = SysTime()

    local images = {}
    for _,path in ipairs(paths) do
        local files = quake2.PAK_List(path)
        for _,f in ipairs(files) do
            if f == "pics/colormap.pcx" then continue end
            local pcx = quake2.PCX_Load(f)
            if not pcx then continue end
            images[#images+1] = pcx
        end
    end

    print("PCX Load took: " .. (SysTime() - s) * 1000 .. "ms")

    table.sort(images, function(a, b)
        if a.width == b.width then
            return a.height > b.height
        else
            return a.width > b.width
        end
    end)

    local packed = {}
    local function tryPack(w,h)
        local packer = util.AtlasPacker( w, h )
        for k,pcx in ipairs(images) do
            local n = packer(pcx.width, pcx.height)
            if not n then return false end
            packed[k] = n
        end
        return true
    end

    s = SysTime()
    if not tryPack( atlas_width, atlas_height ) then
        atlas_width = atlas_width * 2 
    end
    if not tryPack( atlas_width, atlas_height ) then
        atlas_height = atlas_height * 2 
    end
    if not tryPack( atlas_width, atlas_height ) then
        atlas_width = atlas_width * 2 
    end
    if not tryPack( atlas_width, atlas_height ) then
        atlas_height = atlas_height * 2 
    end
    if not tryPack( atlas_width, atlas_height ) then return false end

    print("Atlas pack took: " .. (SysTime() - s) * 1000 .. "ms")

    s = SysTime()

    local pixlist = {}
    for k,pcx in ipairs(images) do
        local pix = {}
        for _, p in ipairs(pcx.data) do
            local c = pal[p+1]
            pix[#pix+1] = c.r 
            pix[#pix+1] = c.g 
            pix[#pix+1] = c.b 
            pix[#pix+1] = (p == 255 and 0 or 255)
        end
        pixlist[k] = pix
    end
    print("Palettize took: " .. (SysTime() - s) * 1000 .. "ms")

    s = SysTime()
    local atlas = util.AllocTex( atlas_width, atlas_height )
    for k,pcx in ipairs(images) do

        local path = string.GetPathFromFilename(pcx.path)
        local out_file = pcx.path:gsub("%.pcx", "") .. ".vtf"
        out_file = out_file:gsub("%.%.", "_")
        path = path:gsub("%.%.", "_")

        local n = packed[k]
        local pix = pixlist[k]

        util.BlitTex(pix, pcx.width, pcx.height, atlas, atlas_width, atlas_height, n.x, n.y)

    end

    print("Atlas blit took: " .. (SysTime() - s) * 1000 .. "ms")

    s = SysTime()
    VTF_Write(filename, atlas, atlas_width, atlas_height, false)

    print("VTF write took: " .. (SysTime() - s) * 1000 .. "ms")

end

function ConvertWAL( path )

    local pal = quake2.PCX_GetPalette()
    local files = quake2.PAK_List(path)
    for _,f in ipairs(files) do
    
        local path = string.GetPathFromFilename(f)
        local out_file = f:gsub("%.wal", "") .. ".vtf"
        print(path)
        file.CreateDir("quake2_tex/" .. path)
    
        local wal = quake2.WAL_Load(f)
        local pix = {}
        for _, p in ipairs(wal.data) do
            local c = pal[p+1]
            pix[#pix+1] = c.r 
            pix[#pix+1] = c.g 
            pix[#pix+1] = c.b 
            pix[#pix+1] = (p == 255 and 0 or 255)
        end

        VTF_Write("quake2_tex/" .. out_file, 
            pix, wal.width, wal.height, true)
    
    end

end

--[[local listing = {}
for _,f in ipairs( quake2.PAK_List("*.md2") ) do

    local stream, base, size = quake2.PAK_Open(f)
    local head = quake2.MD2.Model.read(stream)
    listing[#listing+1] = {
        file = f,
        tris = head.num_tris,
        verts = head.num_xyz,
    }

end

table.sort(listing, function(a,b) return a.verts > b.verts end)

for _,v in ipairs(listing) do
    print( ("%-48s : verts: %-5d, tris %-5d"):format(
        v.file,
        v.verts,
        v.tris
    ) )
end]]

--ConvertPCXAtlas({"pics/*.pcx", "sprites/*.pcx"}, "quake2_tex/picatlas2.vtf")
--ConvertPCXAtlas({"models/*.pcx"}, "quake2_tex/modelatlas.vtf")
--ConvertPCX("env/*.pcx", false)
--ConvertWAL("*.wal")

-- WAL CONVERSION TEST

--[[]]