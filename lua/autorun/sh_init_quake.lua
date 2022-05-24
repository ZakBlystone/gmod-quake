--if true then return end

AddCSLuaFile()

print("INIT QUAKE")

local function Load(file)
    AddCSLuaFile(file)
    include(file)
end

Load("utils/struct.lua")
Load("utils/irt.lua")
Load("utils/util.lua")

AddCSLuaFile("utils/quickhull/face.lua")
AddCSLuaFile("utils/quickhull/halfedge.lua")
AddCSLuaFile("utils/quickhull/quickhull.lua")
AddCSLuaFile("utils/quickhull/vertex.lua")
AddCSLuaFile("utils/quickhull/vertexlist.lua")

quickHull = include("utils/quickhull/quickhull.lua")

Load("gmod/ivp/types.lua")
Load("gmod/ivp/compact_ledge_gen.lua")
Load("gmod/ivp/object_polygon_tetra.lua")
Load("gmod/ivp/point_hash.lua")
Load("gmod/ivp/surbuild_ledge_soup.lua")
Load("gmod/ivp/surbuild_pointsoup.lua")
Load("gmod/ivp/surbuild_polygon_convex.lua")
Load("gmod/ivp/templates.lua")
Load("gmod/ivp/triangle_gen.lua")

Load("gmod/gma.lua")
Load("gmod/pak.lua")
Load("gmod/phy.lua")
Load("gmod/bsp.lua")
Load("gmod/phys.lua")
Load("gmod/vphys.lua")
Load("gmod/vtf.lua")
Load("gmod/hitbox.lua")
Load("gmod/map_transcoder.lua")
Load("gmod/map_tester.lua")

Load("quake2/settings.lua")
Load("quake2/ai.lua")
Load("quake2/fields.lua")
Load("quake2/level.lua")
Load("quake2/utils.lua")
Load("quake2/phys.lua")
Load("quake2/train.lua")
Load("quake2/move.lua")
Load("quake2/pak.lua")
Load("quake2/pcx.lua")
Load("quake2/wal.lua")
Load("quake2/bsp.lua")
Load("quake2/md2.lua")
Load("quake2/flashes.lua")
Load("quake2/particles.lua")

Load("gmod/test.lua")