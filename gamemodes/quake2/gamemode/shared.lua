--if true then return end

AddCSLuaFile()

print("INIT QUAKE")

DeriveGamemode("sandbox")
DEFINE_BASECLASS("gamemode_sandbox")

GM.Name 	= "Quake 2"
GM.Author 	= "Zak Blystone"
GM.Email 	= "zakblystone@gmail.com"
GM.Website 	= ""

local function Load(file)
    AddCSLuaFile(file)
    include(file)
end

Q2PATH_ROOT = "quake2/"
Q2PATH_BASEQ2 = Q2PATH_ROOT .. "baseq2/"

Load("utils/struct.lua")
Load("utils/irt.lua")
Load("utils/util.lua")
Load("utils/bitvector.lua")
Load("utils/binarybuffer.lua")
Load("utils/polygon.lua")
Load("utils/vtree.lua")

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
Load("gmod/png.lua")
Load("gmod/bsp.lua")
Load("gmod/phys.lua")
Load("gmod/vphys.lua")
Load("gmod/vtf.lua")
Load("gmod/map_transcoder.lua")
Load("gmod/map_tester.lua")
Load("gmod/software_render.lua")

Load("quake2/globals.lua")
Load("quake2/pak.lua")
Load("quake2/configstrings.lua")
Load("quake2/game.lua")
Load("quake2/parse.lua")
Load("quake2/settings.lua")
Load("quake2/session.lua")
Load("quake2/pcx.lua")
Load("quake2/wal.lua")
Load("quake2/md2.lua")
Load("quake2/sp2.lua")
Load("quake2/items.lua")
Load("quake2/combat.lua")
Load("quake2/ai.lua")
Load("quake2/fields.lua")
Load("quake2/playerstate.lua")
Load("quake2/savegame.lua")
Load("quake2/level.lua")
Load("quake2/utils.lua")
Load("quake2/phys.lua")
Load("quake2/train.lua")
Load("quake2/turret.lua")
Load("quake2/move.lua")
Load("quake2/monster.lua")
Load("quake2/hud.lua")
Load("quake2/console.lua")
Load("quake2/menusystem.lua")
Load("quake2/bsp.lua")
Load("quake2/flashes.lua")
Load("quake2/particles.lua")
Load("quake2/effects.lua")
Load("quake2/view.lua")
Load("quake2/weapon.lua")
Load("quake2/tempentities.lua")
Load("quake2/cin.lua")
Load("quake2/cmds.lua")

Load("gmod/commands.lua")
Load("gmod/utils.lua")
Load("gmod/icon_capture.lua")
Load("gmod/mount.lua")
Load("gmod/test.lua")
Load("gmod/map_raycaster.lua")

Load("player_class/player_quake2.lua")

function GM:IsStartLevel()

    return game.GetMap() == "quake2_start"

end

local hit_sound_debounce = {}
local burn_sound_debounce = {}
function GM:EntityEmitSound(t)

    if not IsValid(t.Entity) then return end
    if string.find(t.SoundName, "physics/flesh/flesh_impact") ~= nil then
        if (hit_sound_debounce[t.Entity] or 0) > CurTime() then
            return false
        end
        hit_sound_debounce[t.Entity] = CurTime() + 0.1
    end
    if string.find(t.SoundName, "player/pl_burnpain") ~= nil then
        if (burn_sound_debounce[t.Entity] or 0) > CurTime() then
            return false
        end
        burn_sound_debounce[t.Entity] = CurTime() + 1
    end

end

function GM:ShouldCollide( ent1, ent2 )

    if ent1:IsPlayer() and ent2:IsPlayer() then return false end
    return BaseClass.ShouldCollide( self, ent1, ent2 )

end