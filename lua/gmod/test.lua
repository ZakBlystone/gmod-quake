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