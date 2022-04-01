AddCSLuaFile()

print("INIT QUAKE")

local function Load(file)
    AddCSLuaFile(file)
    include(file)
end

Load("utils/struct.lua")

Load("gmod/gma.lua")
Load("gmod/bsp.lua")
Load("gmod/map_transcoder.lua")
Load("gmod/map_tester.lua")
Load("gmod/test.lua")

Load("quake2/pak.lua")
Load("quake2/pcx.lua")
Load("quake2/wal.lua")
Load("quake2/bsp.lua")