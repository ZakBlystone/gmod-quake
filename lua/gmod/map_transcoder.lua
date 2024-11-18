module("gmod", package.seeall)

cvar_transcode_dump_output = CreateConVar("q2_debug_transcode_dump", "0")

local KNOWN = {}
local structs = {
	[LUMP_ENTITIES] = KNOWN,
	[LUMP_PLANES] = BSP.Plane_t,
	[LUMP_TEXDATA] = BSP.TexData_t,
	[LUMP_VERTEXES] = BSP.Vertex_t,
	[LUMP_NODES] = BSP.Node_t,
	[LUMP_TEXINFO] = BSP.TexInfo_t,
	[LUMP_FACES] = BSP.Face_t,
	[LUMP_OCCLUSION] = KNOWN,
	[LUMP_LEAFS] = BSP.Leaf_t,
	[LUMP_FACEIDS] = UINT16,
	[LUMP_EDGES] = BSP.Edge_t,
	[LUMP_SURFEDGES] = BSP.SurfEdge_t,
	[LUMP_MODELS] = BSP.Model_t,
	[LUMP_LEAFFACES] = UINT16,
	[LUMP_LEAFBRUSHES] = UINT16,
	[LUMP_BRUSHES] = BSP.Brush_t,
	[LUMP_BRUSHSIDES] = BSP.BrushSide_t,
	[LUMP_AREAS] = BSP.Area_t,
	[LUMP_AREAPORTALS] = BSP.AreaPortal_t,
	[LUMP_ORIGINALFACES] = BSP.Face_t,
	[LUMP_VERTNORMALS] = VECTOR,
	[LUMP_VERTNORMALINDICES] = UINT16,
	[LUMP_GAME_LUMP] = KNOWN,
	[LUMP_PAKFILE] = KNOWN,
	[LUMP_TEXDATA_STRING_DATA] = KNOWN,
	[LUMP_TEXDATA_STRING_TABLE] = UINT32,
	[LUMP_LEAFMINDISTTOWATER] = UINT16,
	[LUMP_FACE_MACRO_TEXTURE_INFO] = UINT16, -- TexDataStringTable -> TexDataStringData
	[LUMP_MAP_FLAGS] = UINT32,
}

local versions = {
    [LUMP_FACES] = 1,
    [LUMP_LIGHTING] = 1,
    [LUMP_OCCLUSION] = 2,
    [LUMP_LEAFS] = 1,
    [LUMP_LEAF_AMBIENT_LIGHTING_HDR] = 1,
    [LUMP_LEAF_AMBIENT_LIGHTING] = 1,
}
local can_convert = {
	[LUMP_PLANES] = true,
	[LUMP_TEXDATA] = true,
	[LUMP_VERTEXES] = true,
	[LUMP_NODES] = true,
	[LUMP_TEXINFO] = true,
	[LUMP_LEAFS] = true,
	[LUMP_FACEIDS] = true,
	[LUMP_FACES] = true,
    [LUMP_LIGHTING] = true,
	[LUMP_OCCLUSION] = true,
	[LUMP_MODELS] = true,
	[LUMP_BRUSHES] = true,
	[LUMP_BRUSHSIDES] = true,
	[LUMP_EDGES] = true,
	[LUMP_SURFEDGES] = true,
	[LUMP_LEAFFACES] = true,
	[LUMP_LEAFBRUSHES] = true,
	[LUMP_AREAS] = true,
	[LUMP_AREAPORTALS] = true,
	[LUMP_ORIGINALFACES] = true,
	[LUMP_VERTNORMALS] = true,
	[LUMP_VERTNORMALINDICES] = true,
	[LUMP_GAME_LUMP] = true,
	[LUMP_PAKFILE] = true,
	[LUMP_TEXDATA_STRING_TABLE] = true,
	[LUMP_LEAFMINDISTTOWATER] = true,
	[LUMP_FACE_MACRO_TEXTURE_INFO] = true,
	[LUMP_MAP_FLAGS] = true,
	[LUMP_PHYSDISP] = true,
}

local skip_convert = {
    --[LUMP_VISIBILITY] = true,
    --[LUMP_WORLDLIGHTS] = true,
    --[LUMP_PAKFILE] = true,
}

local dev_textures = false
local lightmap_exponent = 1

local converters = {
    ["monster_soldier_light"] = "q2_monster_soldier_light",
    ["monster_soldier_ss"] = "q2_monster_soldier_ss",
    ["monster_soldier"] = "q2_monster_soldier",
    ["monster_infantry"] = "q2_monster_infantry",
    ["monster_parasite"] = "q2_monster_parasite",
    ["monster_berserk"] = "q2_monster_berserk",
    ["monster_boss2"] = "q2_monster_boss2",
    ["monster_boss3_stand"] = "q2_monster_boss3_stand",
    ["monster_brain"] = "q2_monster_brain",
    ["monster_chick"] = "q2_monster_chick",
    ["monster_flipper"] = "q2_monster_flipper",
    ["monster_floater"] = "q2_monster_floater",
    ["monster_flyer"] = "q2_monster_flyer",
    ["monster_gladiator"] = "q2_monster_gladiator",
    ["monster_gunner"] = "q2_monster_gunner",
    ["monster_hover"] = "q2_monster_hover",
    ["monster_jorg"] = "q2_monster_jorg",
    ["monster_makron"] = "q2_monster_makron",
    ["monster_medic"] = "q2_monster_medic",
    ["monster_mutant"] = "q2_monster_mutant",
    ["monster_supertank"] = "q2_monster_supertank",
    ["monster_tank"] = "q2_monster_tank",
    ["monster_tank_commander"] = "q2_monster_tank_commander",
    ["monster_commander_body"] = "q2_monster_commander_body",
    ["light"] = "q2_light",
    ["light_mine1"] = "q2_light_mine1",
    ["light_mine2"] = "q2_light_mine2",
    ["info_null"] = false, -- info_null, don't spawn
    ["func_group"] = false, -- also info_null, don't spawn
    ["misc_banner"] = "q2_misc_banner",
    ["misc_blackhole"] = "q2_misc_blackhole",
    ["misc_deadsoldier"] = "q2_misc_deadsoldier",
    ["misc_easterchick"] = "q2_misc_easterchick",
    ["misc_easterchick2"] = "q2_misc_easterchick2",
    ["misc_eastertank"] = "q2_misc_eastertank",
    ["misc_explobox"] = "q2_misc_explobox",
    ["misc_gib_head"] = "q2_misc_gib_head",
    ["misc_insane"] = "q2_misc_insane",
    ["misc_satellite_dish"] = "q2_misc_satellite_dish",
    ["misc_strogg_ship"] = "q2_misc_strogg_ship",
    ["misc_teleporter_dest"] = "q2_teleporter_dest",
    ["misc_teleporter"] = "q2_teleporter",
    ["misc_viper_bomb"] = "q2_misc_viper_bomb",
    ["misc_viper"] = "q2_misc_viper",
    ["func_areaportal"] = "q2_func_areaportal",
    ["func_button"] = "q2_func_button",
    ["func_clock"] = "q2_func_clock",
    ["func_water"] = "q2_func_water",
    --["func_water"] = "func_water_analog",
    ["func_door_rotating"] = "q2_func_door_rotating",
    ["func_door_secret"] = "q2_func_door_secret",
    ["func_explosive"] = "q2_func_explosive",
    ["func_killbox"] = "q2_func_killbox",
    ["func_object"] = "q2_func_object",
    ["func_plat"] = "q2_func_plat",
    ["func_rotating"] = "q2_func_rotating",
    ["func_timer"] = "q2_func_timer",
    ["func_train"] = "q2_func_train",
    ["func_wall"] = "q2_func_wall",
    ["info_notnull"] = "q2_info_notnull",
    ["info_player_start"] = "q2_info_player_start",
    ["info_player_coop"] = "q2_info_player_coop",
    ["info_player_intermission"] = "q2_info_player_intermission",
    ["info_player_deathmatch"] = "q2_info_player_deathmatch",
    ["path_corner"] = "q2_path_corner",
    ["point_combat"] = "q2_point_combat",
    ["target_actor"] = false, -- there is no target_actor
    ["target_blaster"] = "q2_target_blaster",
    ["target_changelevel"] = "q2_target_changelevel",
    ["target_character"] = "q2_target_character",
    ["target_crosslevel_target"] = "q2_target_crosslevel_target",
    ["target_crosslevel_trigger"] = "q2_target_crosslevel_trigger",
    ["target_earthquake"] = "q2_target_earthquake",
    ["target_explosion"] = "q2_target_explosion",
    ["target_goal"] = "q2_target_goal",
    ["target_help"] = "q2_target_help",
    ["target_laser"] = "q2_target_laser",
    ["target_lightramp"] = "q2_target_lightramp",
    ["target_secret"] = "q2_target_secret",
    ["target_spawner"] = "q2_target_spawner",
    ["target_speaker"] = "q2_target_speaker",
    ["target_splash"] = "q2_target_splash",
    ["target_string"] = "q2_target_string",
    ["target_temp_entity"] = "q2_target_temp_entity",
    ["trigger_always"] = "q2_trigger_always",
    ["trigger_counter"] = "q2_trigger_counter",
    ["trigger_elevator"] = "q2_trigger_elevator",
    ["trigger_hurt"] = "q2_trigger_hurt",
    ["trigger_key"] = "q2_trigger_key",
    ["trigger_monsterjump"] = "q2_trigger_monsterjump",
    ["trigger_multiple"] = "q2_trigger_multiple",
    ["trigger_once"] = "q2_trigger_once",
    ["trigger_push"] = "q2_trigger_push",
    ["trigger_relay"] = "q2_trigger_relay",
    ["turret_base"] = "q2_turret_base",
    ["turret_breach"] = "q2_turret_breach",
    ["turret_driver"] = "q2_turret_driver",
    ["worldspawn"] = "q2_worldspawn",
}

local function MoveDir(angles)

    local movedir = Angle(0,0,0)
    local angles = angles or Angle(0,0,0)

    if angles.y == -1 then
        movedir.p = -90
    elseif angles.y == -2 then
        movedir.p = 90
    else
        movedir = angles
    end

    return movedir

end

--[[converters["func_areaportal"] = function( ent )

    return {
        portalnumber = ent.style,
        StartOpen = "0",
        PortalVersion = "0",
    }

end]]

--[[converters["func_button"] = function( ent )

    local angles = ent.angles or Angle(0,0,0)
    local movedir = MoveDir(angles)

    local ret = {
        model = ent.model,
        spawnflags = bit.bor(256,512,1024),
        angles = Angle(0,0,0),
        angle = 0,
        wait = ent.wait or 3,
        lip = ent.lip,
        speed = ent.speed or 80,
        movedir = movedir,
    }

    PrintTable(ent)

    --error("FOUND BUTTON")

    return ret

end]]

--[[converters["func_door"] = function( ent )

    local sf = tonumber(ent.spawnflags or "0")
    local START_OPEN = bit.band(sf, 1) ~= 0
    local REVERSE = bit.band(sf, 2) ~= 0
    local CRUSHER = bit.band(sf, 4) ~= 0
    local NOMONSTER = bit.band(sf, 8) ~= 0
    local TOGGLE = bit.band(sf, 32) ~= 0

    local angles = ent.angles or Angle(0,0,0)
    local movedir = MoveDir(angles)

    local spawnflags = 0
    if ent.targetname == nil then spawnflags = bit.bor(spawnflags, 1024) end
    if NOMONSTER then spawnflags = bit.bor(spawnflags, 512) end

    local ret = {
        dmg = ent.dmg or 2,
        speed = ent.speed,
        lip = ent.lip,
        model = ent.model,
        movedir = movedir,
        spawnflags = spawnflags,
        wait = ent.wait or 3,
        angles = Angle(0,0,0),
        noise1 = "quake2/doors/dr1_strt.wav",
        noise2 = "quake2/doors/dr1_end.wav",
        spawnpos = START_OPEN and 1 or 0,
    }

    -- Emulate crusher behavior by just killing the player really hard
    if CRUSHER then ret.dmg = 9999 end

    return ret
end]]

converters["func_door"] = "q2_func_door"

function EntityClassGetConverter( classname )

    local item = quake2.item_find_by_class( classname )
    if item ~= nil then
        return "q2_base_item"
    end

    return converters[classname]

end

local function ConvertEntity( ent )

    --MsgC(Color(80,255,100), ent.classname .. "\n")

    local item = quake2.item_find_by_class( ent.classname )
    if item ~= nil then
        return { classname = "q2_base_item", q2_item = ent.classname }
    end

    local converter = converters[ent.classname]
    if converter == true then
        return {}
    elseif converter == false then
        return nil
    elseif type(converter) == "string" then
        return { classname = converter }
    elseif type(converter) == "function" then
        return converter( ent )
    end
    MsgC(Color(200,80,20), "Unconverted Entity: " .. tostring(ent.classname) .. "\n")
    return { classname = "q2_placeholder", q2_debugstr = ent.classname }
end

local function OpenLump( lump, write )

	if lump > 60 then return nil end
	local name = BSP.LumpNames[lump+1]
	if not name then error("Not a valid lump: " .. lump) end

	local filename = "quake2/transcode_dump/lump_" .. name:lower() .. ".dat"
	if write then file.Delete(filename) end
	local f = file.Open(filename, write and "wb" or "rb", "DATA")
	if not f and write then 
        error("Failed to open: " .. filename .. " for writing") 
    end
	return f

end

local function ConvertPCX( filename, params )

    local pal = quake2.PCX_GetPalette()
    local pcx = quake2.PCX_Load( filename )
    local pix = {}
    for _, p in ipairs(pcx.data) do pix[#pix+1] = pal[p+1] end
    return VTF_Write(pix, pcx.width, pcx.height, params or {resample = true, mips = true})

end

local function ConvertWAL( filename )

    local pal = quake2.PCX_GetPalette()
    local wal = quake2.WAL_Load( filename )
    local pix = {}
    for _, p in ipairs(wal.data) do pix[#pix+1] = pal[p+1] end
    return VTF_Write(pix, wal.width, wal.height, {
        resample = true, 
        mips = true, 
        format = IMAGE_FORMAT_BGR888
    })
    
end

local function ConvertWALChain( chain )

    if #chain == 1 then
        return ConvertWAL( "textures/" .. chain[1] .. ".wal" )
    end

    local pal = quake2.PCX_GetPalette()
    local frames = {}
    local width, height
    for _,v in ipairs(chain) do
        local wal = quake2.WAL_Load( "textures/" .. v .. ".wal" )
        if not width then width, height = wal.width, wal.height end
        assert(wal.width == width and wal.height == height)
        local pix = {}
        for _, p in ipairs(wal.data) do pix[#pix+1] = pal[p+1] end
        frames[#frames+1] = pix
    end
    return VTF_Write(frames, width, height, {
        resample = true, 
        mips = true, 
        format = IMAGE_FORMAT_BGR888,
        animation = true,
    })

end

function Transcode_Quake2( src_map, map_name, no_textures )

    no_textures = true

    local zero_vector = Vector()
    local QUAKE2_SCALE = quake2.QUAKE2_SCALE
    local QUAKE2_TEX_SCALE = quake2.QUAKE2_TEX_SCALE
    local defer_texture_info = {}
    local repr_textures = {}

    local function PathLeafs(model, index)
        local function visit_node(id, d)
            if id >= 0 then -- node
                local node = src_map.nodes[ id + 1 ]
                node.model = index
                local k0 = visit_node( node.back, d+1 )
                local k1 = visit_node( node.front, d+1 )
                local area = k0 == k1 and k0 or -1
                node.area = area
                return area
            end
            local leaf = src_map.leafs[ -(id+1)+1 ]
            leaf.model = index
            return leaf.area
        end

        visit_node(model.head, 0)
    end

    for i=1, #src_map.models do
        PathLeafs(src_map.models[i], i)
    end

    local function GrabLeafs(model)

        local leafs = {}
        local function visit_node(id)
            if id >= 0 then -- node
                local node = src_map.nodes[ id + 1 ]
                local plane = src_map.planes[ node.plane + 1]
                visit_node( node.back )
                visit_node( node.front )
                return
            end
            leafs[#leafs+1] = src_map.leafs[ -(id+1)+1 ]
        end

        visit_node(model.head)

        return leafs

    end

    local function GrabBrushes(model)

        local leafs = GrabLeafs(model)
        local brushes = {}
        for _, leaf in ipairs(leafs) do
            for i=leaf.first_leaf_brush, leaf.first_leaf_brush + leaf.num_leaf_brushes-1 do
                local idx = src_map.leafbrushes[i+1]
                local brush = src_map.brushes[idx+1]
                if table.HasValue(brushes, brush) then continue end
                brushes[#brushes+1] = brush
            end
        end
        return brushes

    end

    local function dumpContents(contents)
        for i=0, 31 do
            local v = bit.lshift(1, i)
            if bit.band(contents, v) == v then
                local entry = quake2.CONTENTS_LIST[v]
                if entry then
                    print(" -" .. entry .. " (" .. v .. ")")
                else
                    print(" -UNKNOWN (" .. v .. ")")
                end
            end
        end
    end

    local function remapContents(contents)

        if bit.band(contents, quake2.CONTENTS_LAVA) ~= 0 then
            contents = bit.band(contents, bit.bnot(quake2.CONTENTS_LAVA))
            contents = bit.bor(contents, CONTENTS_SLIME)
            --print("REMAPPED CONTENTS FOR LAVA: " .. contents)
            --contents = CONTENTS_SLIME
            --dumpContents(contents)
            return contents
        end

        -- trying something here
        if bit.band(contents, quake2.CONTENTS_WATER) ~= 0 then
            contents = bit.bor(contents, _G.CONTENTS_TRANSLUCENT)
            --contents = bit.band(contents, bit.bnot(quake2.CONTENTS_WATER))
            --print("REMAPPED CONTENTS FOR WATER: " .. contents)
            --contents = CONTENTS_SLIME
            --dumpContents(contents)
        end

        if bit.band(contents, quake2.CONTENTS_SLIME) ~= 0 then
            contents = bit.bor(contents, _G.CONTENTS_TRANSLUCENT)
        end

        return contents

    end

    local function reverseFaceWinding(face)

        local temp = {}
        for j=face.first_edge+1, face.first_edge+face.num_edges do
            local e = src_map.faceedges[j]
            temp[#temp+1] = e
        end
        for j=face.first_edge+1, face.first_edge+face.num_edges do
            local e = -temp[#temp]
            table.remove(temp, #temp)
            src_map.faceedges[j] = e
        end

    end

    local function triangulateFace(face, indices, vertices)

        local prim_index_hash = {}
        local function edge(i)

            local l = src_map.faceedges[i]
            local edges = src_map.edges
            local verts = src_map.verts
            if l > 0 then
                return verts[1+edges[l+1][1]], verts[1+edges[l+1][2]]
            else
                return verts[1+edges[-l+1][2]], verts[1+edges[-l+1][1]]
            end
    
        end

        local num_verts = 0
        local num_indices = 0
        local function emit_vertex(v)
            local hash = util.hash_vec(v)
            if prim_index_hash[hash] then
                indices[#indices+1] = prim_index_hash[hash]
                num_indices = num_indices + 1
            else
                prim_index_hash[hash] = #vertices
                indices[#indices+1] = #vertices
                vertices[#vertices+1] = v
                num_verts = num_verts + 1
                num_indices = num_indices + 1
            end
        end

        for i=face.first_edge+2, face.first_edge + face.num_edges do

            local v0, v1 = edge(face.first_edge+1)
            local v2, v3 = edge(i)

            emit_vertex(v0)
            emit_vertex(v2)
            emit_vertex(v3)

		end

        return num_indices, num_verts

    end

    --if true then return end

    -- conversion steps

    local entities, worldspawn_entity = quake2.BSP_ParseEntities(src_map, QUAKE2_SCALE)
    local skyname = nil
    local map_skyname = "sky_day01_01"

    if worldspawn_entity ~= nil and worldspawn_entity.sky then
        skyname = worldspawn_entity.sky
        skyname = skyname:gsub("_$", "")
        map_skyname = "q2sky_" .. skyname
        worldspawn_entity.realmap = tostring(map_name)
    end

    print("SKYNAME IS: '" .. map_skyname .. "'")

    -- initial entity data
    local entity_data = [[
{
"world_maxs" "8192 8192 8192"
"world_mins" "-8192 -8192 -8192"
"detailmaterial" "detail/detailsprites"
"detailvbsp" "detail.vbsp"
"maxpropscreenwidth" "-1"
"skyname" "]] .. map_skyname .. [["
"classname" "worldspawn"
"mapversion" "2"
"hammerid" "1"
}]]

    local world_lights = {}
    local water_models = {}
    local function find_leaf( pos, id )
        if id >= 0 then -- node
            local node = src_map.nodes[ id + 1 ]
            local plane = src_map.planes[ node.plane + 1]
            local d = plane.normal:Dot( pos ) - plane.dist
            return find_leaf( pos, d > 0 and node.front or node.back )
        end
        return src_map.leafs[ -(id+1)+1 ] -- leaf
    end

    local function find_cluster( pos )
        local leaf = find_leaf( pos, src_map.models[1].head )
        return leaf and leaf.cluster or -1
    end

    for _,v in ipairs(entities) do
        --if v.model then print(v.classname .. " : " .. v.model) end
        if v.classname == "func_water" then
            local idx = string.match(tostring(v.model),"(%d+)")
            if idx then
                idx = tonumber(idx)+1
                local model = src_map.models[idx]
                local brushes = GrabBrushes(model)
                for _, b in ipairs(brushes) do
                    print("func_water contents: " .. b.contents)
                end
                water_models[idx-1] = {
                    contents = brushes[1].contents
                }
            end
        end
        if v.classname == "info_null" then continue end
        if v.classname == "func_group" then continue end
        if v.classname == "light" then
            if v.light == nil then
                --print("INVALID LIGHT")
                continue
            else
                v.light = v.light:match("%d+")
            end
            --print(tostring(v.light) .. " : " .. tostring(Vector(v.origin)) .. " : " .. tostring(v._color))
            local v_intensity = v._color and Vector(v._color) or Vector(1,1,1)
            local v_origin = v.origin
            local _style = v.style and tonumber(v.style) or 0
            world_lights[#world_lights+1] = {
                intensity = (tonumber(v.light) * 0.5) * v_intensity,
                origin = v_origin,
                cluster = find_cluster( v_origin ),
                style = _style,
                normal = Vector(0,0,-1),
                mode = gmod.EMIT_POINT,
                --mode = gmod.EMIT_QUAKELIGHT,
            }
        end
        v.angles = v.angles or v.angle
        local x = ConvertEntity(v)
        if x then
            x.origin = x.origin or v.origin
            x.angles = x.angles or v.angles
            x.classname = x.classname or v.classname
            x.targetname = x.targetname or v.targetname
            x.spawnflags = x.spawnflags or v.spawnflags
            x.q2_model = x.q2_model or v.model --hack
            x.q2_target = x.q2_target or v.target
            if x.classname == "func_water_analog" then 
                x.model = v.model
                x.angles = "0.000 0.000 0.000" 
            end

            for k,v in pairs(v) do
                if k == "classname" then continue end
                if not x["q2_" .. k] then x["q2_" .. k] = v end
            end
            
            local t = "\n{"
            for k, v in pairs(x) do 
                t = t .. ("\n\"%s\" \"%s\""):format(tostring(k), tostring(v))
            end
            t = t .. "\n}"
            entity_data = entity_data .. t

            --print(t)
        end
    end

    local lump_data = {}
    local uint8 = binwrite.uint8
    local uint16 = binwrite.uint16
    local uint32 = binwrite.uint32
    local int8 = binwrite.int8
    local int16 = binwrite.int16
    local int32 = binwrite.int32
    local point3f = binwrite.point3f
    local float32 = binwrite.float32
    local array_of = binwrite.array_of
    local nullstr = binwrite.nullstr
    local raw = binwrite.raw

    -- write entities
    coroutine.yield("Writing Entities")
    lump_data[LUMP_ENTITIES] = entity_data

    world_lights[#world_lights+1] = {
        origin = Vector(0,0,0),
        intensity = Vector(1,1,1),
        normal = Vector(0,0,-1),
        cluster = 0,
        mode = gmod.EMIT_SKYLIGHT,
        style = 0,
    }

    --error("")

    coroutine.yield("Writing World Lights")
    binwrite.begin()
    for _,v in ipairs(world_lights) do
        point3f(v.origin)
        point3f(v.intensity)
        point3f(v.normal)
        int32(v.cluster)
        int32(v.mode)
        int32(v.style)

        float32(0) --stopdot
        float32(0) --stopdot2
        float32(0) --exponent
        float32(500) --radius
        float32(0) --constant_attn
        float32(1) --linear_attn
        float32(0) --quadratic_attn
        int32(0) --flags
        int32(0) --texinfo
        int32(0) --owner
    end
    lump_data[LUMP_WORLDLIGHTS] = binwrite.finish()

    -- generate vertex normals
    coroutine.yield("Generating Normals")
    local normal_dict = {}
    local normal_indices = {}
    local function insert_normal(nrm)
        for k,v in ipairs(normal_dict) do
            if v:Dot(nrm) > 0.999 then return k end
        end
        normal_dict[#normal_dict+1] = nrm
        return #normal_dict
    end

    for _,f in ipairs( src_map.faces ) do
        local nrm = src_map.planes[ f.plane+1 ].normal
        if f.side == 1 then nrm = nrm * -1 end

        local idx = insert_normal(nrm)
        normal_indices[#normal_indices+1] = idx
    end

    -- generate face 'on_node' values
    local face_onnode = {}
    for _,n in ipairs( src_map.nodes ) do

        for i=n.first_face, n.first_face + n.num_faces - 1 do
            face_onnode[i+1] = true
        end

    end

    -- write lump data

    -- write vertnormals
    coroutine.yield("Writing Vertex Normals")
    binwrite.begin()
    for k,v in ipairs( normal_dict ) do point3f(v) end
    lump_data[LUMP_VERTNORMALS] = binwrite.finish()

    -- write vertnormalindices
    coroutine.yield("Writing Vertex Normal Indices")
    binwrite.begin()
    for k,f in ipairs( src_map.faces ) do

        local idx = normal_indices[k]
        assert(idx ~= nil)
        for j=1, f.num_edges do uint16( idx-1 ) end

    end
    lump_data[LUMP_VERTNORMALINDICES] = binwrite.finish()

    -- write planes
    coroutine.yield("Writing Planes")
    binwrite.begin()
    local portal_hack_plane_id = 0
    for _,p in ipairs( src_map.planes ) do

        point3f(p.normal)
        float32(p.dist * QUAKE2_SCALE)
        uint32(p.type)
        portal_hack_plane_id = portal_hack_plane_id + 1

    end

    -- Area portals in Source use a surface plane to determine if the portal
    -- is even allowed to open, it checks the player's camera distance against
    -- the signed plane.

    -- The problem here is that Quake 2 doesn't have portal planes.
    -- So to trick Source, we write out a dummy plane with a zero vector and
    -- send that to the areaportal so the distance check is always 0

    -- I discovered this accidentally when I was indexing out of bounds
    -- on the areaportal plane number (-1), the areaportals would only
    -- work sporadically, and weren't event consistent across map loads

    -- (we have to write two because each odd plane is the reverse)
    for i=1, 2 do

        point3f(zero_vector)
        float32(0)
        uint32(2)

    end
    lump_data[LUMP_PLANES] = binwrite.finish()

    -- write vertexes
    coroutine.yield("Writing Vertices")
    binwrite.begin()
    for _,v in ipairs( src_map.verts ) do point3f(v * QUAKE2_SCALE) end
    lump_data[LUMP_VERTEXES] = binwrite.finish()

    -- write edges
    coroutine.yield("Writing Edges")
    binwrite.begin()
    for _,v in ipairs( src_map.edges ) do array_of(uint16, v, 2) end
    lump_data[LUMP_EDGES] = binwrite.finish()

    -- write surfedges
    coroutine.yield("Writing Surface Edges")
    binwrite.begin()
    array_of(uint32, src_map.faceedges, #src_map.faceedges)
    lump_data[LUMP_SURFEDGES] = binwrite.finish()

    -- write nodes
    coroutine.yield("Writing Nodes")
    binwrite.begin()
    for _,v in ipairs( src_map.nodes ) do

        int32(v.plane)
        int32(v.front)
        int32(v.back)
        int16(math.floor(v.bbox_min.x * QUAKE2_SCALE))
        int16(math.floor(v.bbox_min.y * QUAKE2_SCALE))
        int16(math.floor(v.bbox_min.z * QUAKE2_SCALE))
        int16(math.ceil(v.bbox_max.x * QUAKE2_SCALE))
        int16(math.ceil(v.bbox_max.y * QUAKE2_SCALE))
        int16(math.ceil(v.bbox_max.z * QUAKE2_SCALE))
        uint16(v.first_face)
        uint16(v.num_faces)
        int16(v.area)
        int16(0) -- pad

    end
    lump_data[LUMP_NODES] = binwrite.finish()

	local tex = function(face, v)

        local ti = src_map.texinfo[face.tex_info+1]
		local ua = ti.u_axis
		local va = ti.v_axis
		local uo = ti.u_offset
		local vo = ti.v_offset
		return (v:Dot(ua) + uo), (v:Dot(va) + vo)

	end

    local emit_primitives = {}
    local emit_verts = {}
    local emit_indices = {}

    -- write faces
    coroutine.yield("Writing Faces")
    binwrite.begin()
    local min,max = math.min,math.max
    local mask = quake2.SURF_SKY
    for k,v in ipairs( src_map.faces ) do

        local ti = src_map.texinfo[v.tex_info+1]
        local minu, minv = 9999,9999
        local maxu, maxv = -9999,-9999

        for j=v.first_edge+1, v.first_edge+v.num_edges do
            local e = src_map.faceedges[j]
            local edge = e > 0 and src_map.edges[e+1][1] or src_map.edges[-e+1][2]
            local v0 = src_map.verts[edge+1]
            local tu, tv = tex(v, v0)
            minu, maxu = min(minu, tu), max(maxu, tu)
            minv, maxv = min(minv, tv), max(maxv, tv)
        end

        local lminu = math.floor(minu / 16)
        local lminv = math.floor(minv / 16)
        local lw = math.ceil(maxu / 16) - math.floor(minu / 16)
        local lh = math.ceil(maxv / 16) - math.floor(minv / 16)

        lw = math.min(lw, 16)
        lh = math.min(lh, 16)

        -- zero-pixel lightmap for sky
        if bit.band(ti.flags, mask) ~= 0 then
            lw = 0
            lh = 0
        end

        -- emit triangulated primitive for face
        local prim_id = nil

        -- emit primitives maybe to fix projected textures?
        if false then 
            prim_id = #emit_primitives

            local prim = {
                first_index = #emit_indices,
                first_vert = #emit_verts,
            }

            local num_indices, num_verts = 
            triangulateFace(v, emit_indices, emit_verts)

            prim.num_indices = num_indices
            prim.num_verts = num_verts
            
            emit_primitives[#emit_primitives+1] = prim
        end

        uint16(v.plane_side == 0 and v.plane or v.plane+1)
        uint8(v.plane_side)
        uint8(face_onnode[k] and 1 or 0)
        int32(v.first_edge)
        int16(v.num_edges)
        int16(v.tex_info) -- (0 for now for testing purposes)
        int16(-1) -- dispinfo (none)
        int16(-1) -- surfaceFogVolume (none)
        array_of(uint8, v.light_styles, 4)
        int32( (v.light_offset / 3) * 4 )
        float32(0) -- area
        int32(lminu) int32(lminv) -- lightmaptextureminsinluxels
        int32(lw) int32(lh) -- lightmaptexturesizeinluxels
        int32(0) -- origFace
        uint16(prim_id and 1 or 0) -- numPrims
        uint16(prim_id and prim_id or 0) -- firstPrimID
        uint32(0) -- smoothingGroups

    end
    lump_data[LUMP_FACES] = binwrite.finish()

    -- write primitive verts
    coroutine.yield("Writing PrimVerts")
    binwrite.begin()
    for _,v in ipairs( emit_verts ) do point3f(v * QUAKE2_SCALE) end
    lump_data[LUMP_PRIMVERTS] = binwrite.finish()

    -- write primitive indices
    coroutine.yield("Writing PrimIndices")
    binwrite.begin()
    array_of(uint16, emit_indices, #emit_indices)
    lump_data[LUMP_PRIMINDICES] = binwrite.finish()

    -- write primtives
    coroutine.yield("Writing Primitives")
    binwrite.begin()
    for _,v in ipairs( emit_primitives ) do
        uint8(0)
        uint8(0)
        uint16(v.first_index)
        uint16(v.num_indices)
        uint16(v.first_vert)
        uint16(v.num_verts)
    end
    lump_data[LUMP_PRIMITIVES] = binwrite.finish()

    -- write faceids (THIS MIGHT NOT BE NEEDED)
    coroutine.yield("Writing FaceIDs")
    binwrite.begin()
    for _,v in ipairs( src_map.faces ) do uint16(0) end
    lump_data[LUMP_FACEIDS] = binwrite.finish()

    -- write leafs
    coroutine.yield("Writing Leafs")
    binwrite.begin()
    for k,v in ipairs( src_map.leafs ) do

        if v.model ~= 1 then v.cluster = -1 end

        uint32(remapContents(v.contents))
        int16(v.cluster)

        -- area:9 flags:7
        local area = v.area
        local flags = 1
        local areaflags = bit.bor(bit.lshift(flags, 9), area)

        uint16(areaflags)
        int16(math.floor(v.bbox_min.x * QUAKE2_SCALE))
        int16(math.floor(v.bbox_min.y * QUAKE2_SCALE))
        int16(math.floor(v.bbox_min.z * QUAKE2_SCALE))
        int16(math.ceil(v.bbox_max.x * QUAKE2_SCALE))
        int16(math.ceil(v.bbox_max.y * QUAKE2_SCALE))
        int16(math.ceil(v.bbox_max.z * QUAKE2_SCALE))
        uint16(v.first_leaf_face)
        uint16(v.num_leaf_faces)
        uint16(v.first_leaf_brush)
        uint16(v.num_leaf_brushes)
        int16(-1) -- leafWaterDataID
        int16(0) -- pad

    end
    lump_data[LUMP_LEAFS] = binwrite.finish()

    -- write leafbrushes
    coroutine.yield("Writing Leaf Brushes")
    binwrite.begin()
    array_of(uint16, src_map.leafbrushes, #src_map.leafbrushes)
    lump_data[LUMP_LEAFBRUSHES] = binwrite.finish()

    -- write leaffaces
    coroutine.yield("Writing Leaf Faces")
    binwrite.begin()
    array_of(uint16, src_map.leaffaces, #src_map.leaffaces)
    lump_data[LUMP_LEAFFACES] = binwrite.finish()

    -- write models
    coroutine.yield("Writing Models")
    binwrite.begin()
    for k,v in ipairs( src_map.models ) do

        --print("WM[" .. k .. "]: " .. tostring(v.bbox_min) .. " " .. tostring(v.bbox_max))

        local min, max = Vector(), Vector()
        for i=1, 3 do
            min[i] = v.bbox_min[i] * QUAKE2_SCALE
            max[i] = v.bbox_max[i] * QUAKE2_SCALE
            if min[i] < -16382 then 
                min[i] = -16382
                print("MODEL[" .. k .. "] Bounding min[" .. i .. "] too large, clamping...")
            end
            if max[i] > 16382 then 
                max[i] = 16382
                print("MODEL[" .. k .. "] Bounding max[" .. i .. "] too large, clamping...")
            end
        end

        local head = v.head
        if head < 0 then head = -head end -- don't know why this happens vOv

        point3f(min)
        point3f(max)
        point3f(v.origin * QUAKE2_SCALE)
        int32(head)
        int32(v.first_face)
        int32(v.num_faces)

    end
    lump_data[LUMP_MODELS] = binwrite.finish()

    local __texinfo_waterlist = {}
    local __texinfo_lavalist = {}

    -- write brushes
    coroutine.yield("Writing Brushes")
    binwrite.begin()
    local _watermask = quake2.CONTENTS_WATER + quake2.CONTENTS_SLIME
    local _lavamask = quake2.CONTENTS_LAVA
    for _,v in ipairs( src_map.brushes ) do

        uint32(v.first_brushside)
        uint32(v.num_brushsides)
        uint32(remapContents(v.contents))

        if bit.band(v.contents, _watermask) ~= 0 then
            for i=v.first_brushside, v.first_brushside+v.num_brushsides-1 do
                local side = src_map.brushsides[i+1]
                __texinfo_waterlist[side.texinfo+1] = 1
            end
        end

        if bit.band(v.contents, _lavamask) ~= 0 then
            for i=v.first_brushside, v.first_brushside+v.num_brushsides-1 do
                local side = src_map.brushsides[i+1]
                __texinfo_lavalist[side.texinfo+1] = 1
            end
        end

    end
    lump_data[LUMP_BRUSHES] = binwrite.finish()

    -- write brushsides
    coroutine.yield("Writing Brush Sides")
    binwrite.begin()
    for _,v in ipairs( src_map.brushsides ) do

        uint16(v.plane)
        int16(v.texinfo)
        int16(0) -- dispinfo = 0
        int16(0) -- bevel = 0

    end
    lump_data[LUMP_BRUSHSIDES] = binwrite.finish()

    -- write occlusion
    lump_data[LUMP_OCCLUSION] = string.rep("\x00", 12)

    -- write mapflags
    lump_data[LUMP_MAP_FLAGS] = "\x00\x00\x00\x00"

    -- write macrotex
    lump_data[LUMP_FACE_MACRO_TEXTURE_INFO] = string.rep("\xFF\xFF", #src_map.faces)

    -- write mindisttowater
    lump_data[LUMP_LEAFMINDISTTOWATER] = string.rep("\x00\x00", #src_map.leafs)

    -- write physdisp
    lump_data[LUMP_PHYSDISP] = "\x00\x00\x00\x00"

    -- write texinfo
    coroutine.yield("Writing Texture Info")
    binwrite.begin()

    -- these are the only surface flags in common between quake2 and source
    local flagmask = bit.bor(quake2.SURF_SKY, quake2.SURF_TRANS33) --quake2.SURF_NODRAW

    local __texdata_emitted_frame ={}
    local __texdata_idx = {}
    local __texdata_table = {}
    local __texdata_num = 0

    for k,t in ipairs( src_map.texinfo ) do

        local stretch_u = 1
        local stretch_v = 1
        local info = quake2.WAL_Info( "textures/" .. t.name .. ".wal" )

        if info ~= nil then
            stretch_u = util.NextPowerOfTwo(info.width) / info.width
            stretch_v = util.NextPowerOfTwo(info.height) / info.height
        end

        -- emit as lightmap vecs as well
        point3f( QUAKE2_TEX_SCALE * t.u_axis * stretch_u )
        float32( t.u_offset * stretch_u )
        point3f( QUAKE2_TEX_SCALE * t.v_axis * stretch_v )
        float32( t.v_offset * stretch_v )

        point3f( (QUAKE2_TEX_SCALE * t.u_axis) / 16 )
        float32( (t.u_offset ) / 16 )
        point3f( (QUAKE2_TEX_SCALE * t.v_axis) / 16 )
        float32( (t.v_offset ) / 16 )

        local masked = bit.band(t.flags, flagmask)

        local is_water = __texinfo_waterlist[k]
        local is_lava = __texinfo_lavalist[k]
        local is_translucent33 = bit.band(t.flags, quake2.SURF_TRANS33) ~= 0
        local is_translucent66 = bit.band(t.flags, quake2.SURF_TRANS66) ~= 0
        local is_surf_warp = bit.band(t.flags, quake2.SURF_WARP) ~= 0

        local mat_name = t.name
        local mat_flags = 0
        local mat_frames = {t.name}
        if t.next > 0 then 

            mat_frames = {}
            local m = t
            for i=1, 1000 do
                if not m then break end
                if table.HasValue(mat_frames, m.name) then break end
                mat_frames[#mat_frames+1] = m.name
                if m ~= t then __texdata_emitted_frame[m.name] = true end
                m = m.next > 0 and src_map.texinfo[m.next+1] or nil
            end

        end

        if is_water then mat_flags = bit.bor(mat_flags, 1) end
        if is_lava then mat_flags = bit.bor(mat_flags, 2) end
        if is_translucent33 then mat_flags = bit.bor(mat_flags, 4) end
        if is_translucent66 then mat_flags = bit.bor(mat_flags, 8) end
        if is_surf_warp then mat_flags = bit.bor(mat_flags, 16) end

        mat_name = mat_name .. mat_flags

        if not __texdata_idx[mat_name] and not __texdata_emitted_frame[t.name] then
            __texdata_idx[mat_name] = __texdata_num
            __texdata_table[#__texdata_table+1] = { 
                name = string.lower(t.name),
                mat_name = string.lower(mat_name),
                mat_flags = mat_flags,
                mat_frames = mat_frames,
                mat_width = util.NextPowerOfTwo(info.width),
                mat_height = util.NextPowerOfTwo(info.height),
                idx = __texdata_num,
                is_surf_warp = is_surf_warp, 
                is_water = is_water,
                is_lava = is_lava,
                is_translucent33 = is_translucent33,
                is_translucent66 = is_translucent66,
            }
            __texdata_num = __texdata_num + 1
        end

        local index = __texdata_idx[mat_name]

        uint32( masked )
        uint32( index or 0 ) --texdata to 0

        --print(t.name)

    end
    lump_data[LUMP_TEXINFO] = binwrite.finish()

    -- write texdata
    coroutine.yield("Writing Texture Data")
    binwrite.begin()
    local reflectivity = Vector(1,1,1)
    for _,v in ipairs(__texdata_table) do
        local info = quake2.WAL_Info( "textures/" .. v.name .. ".wal" )
        point3f(reflectivity)
        int32( v.idx ) -- string table
        if dev_textures then
            for i=1, 4 do int32( 128 ) end
        else
            int32( info.width )
            int32( info.height )
            int32( info.width )
            int32( info.height )
        end
    end
    lump_data[LUMP_TEXDATA] = binwrite.finish()

    -- write texdatastring
    coroutine.yield("Writing Texture String Table")
    binwrite.begin()
    local texdata_offsets = {}
    for _,v in ipairs(__texdata_table) do
        texdata_offsets[#texdata_offsets+1] = binwrite.tell()
        --if dev_textures then
            --nullstr( "DEV/DEV_MEASUREGENERIC01B" )
        --else
            nullstr( "QUAKE2/" .. string.upper( v.mat_name ) )
        --end
    end
    lump_data[LUMP_TEXDATA_STRING_DATA] = binwrite.finish()

    -- write texdatatable
    binwrite.begin()
    array_of(uint32, texdata_offsets, #texdata_offsets)
    lump_data[LUMP_TEXDATA_STRING_TABLE] = binwrite.finish()

    -- write areas
    coroutine.yield("Writing Areas")
    binwrite.begin()
    for _,v in ipairs( src_map.areas ) do
        uint32( v.num_areaportals )
        uint32( v.first_areaportal )
    end
    lump_data[LUMP_AREAS] = binwrite.finish()

    -- write areaportals
    coroutine.yield("Writing Areaportals")
    binwrite.begin()
    for _,v in ipairs( src_map.areaportals ) do
        uint16( v.portalnum )
        uint16( v.otherarea )
        uint16(0)
        uint16(0)
        int32(portal_hack_plane_id)
    end
    lump_data[LUMP_AREAPORTALS] = binwrite.finish()

    coroutine.yield("Writing Lightmaps")
    local strsub = string.sub
    local lm_exp = string.char(lightmap_exponent)
    local lm = src_map.lightmaps
    local pixels = {}
    for i=1, #lm, 3 do
        pixels[#pixels+1] = strsub(lm, i, i+2) .. lm_exp
    end
    lump_data[LUMP_LIGHTING] = table.concat(pixels)

    -- write pakfile
    coroutine.yield("Writing Skybox")
    local pak = PakFile()

    if skyname ~= nil then
    -- write the skybox
    local skyfiles = quake2.PAK_List("env/" .. skyname .. "*.pcx")
    for _,f in ipairs(skyfiles) do
        local name = f:gsub("%.pcx$", "")
        local target = name:gsub("^env/", "")
        local suffix = target:match("%w%w$")
        target = "q2sky_" .. target:gsub("_%w%w$", suffix)
        print("SKYBOX TEXTURE: " .. name .. " -> " .. target)
        if not no_textures then 
            local vtf = ConvertPCX(f, {
                resample = true,
                mipmaps = false,
                clamp_s = true,
                clamp_t = true,
                nolod = true,
                srgb = false,
                format = gmod.IMAGE_FORMAT_BGR888,
            })
            pak:AddData(vtf, "materials/skybox/" .. target .. ".vtf")
        else
            defer_texture_info[#defer_texture_info+1] = {
                type = "skybox",
                pcx = f,
                target = target,
            }
        end
        pak:AddData([[
"UnLitGeneric"
{
    "$basetexture" "skybox/]] .. target .. [["
    "$ignorez" "1"
    "$nofog" "1"
    "$nomip" "1"
    "$basetexturetransform" "center 0 0 scale 1 1 rotate 0 translate 0 0"
}]], "materials/skybox/" .. target .. ".vmt")
    end
    end

    coroutine.yield("Writing Textures")
    --if true then error("EARLY OUT") end

    local fh = file.Open("materials/dev/dev_measuregeneric01b.vtf", "rb", "GAME")
    local dev_texture_vtf = fh:Read()
    fh:Close()
    local emitted_vtf = {}
    for _,v in ipairs(__texdata_table) do
        if emitted_vtf[v.name] then continue end
        if not no_textures then
            --local vtf = dev_texture_vtf
            vtf = ConvertWALChain( v.mat_frames )
            if vtf then
                pak:AddData(vtf, "materials/quake2/" .. v.name .. ".vtf")
            end
        else
            -- *** What is this? ***
            -- When compiling a map with no textures we run into
            -- an issue where the surface loader doesn't know how
            -- big the textures are. so we generate a few dummy textures
            -- of the appropriate size and slap them in the 
            -- $basetexture parameter so surfaces get a size to work with.
            -- Then, when the clientside Lua kicks in, replace these
            -- with the actual textures generated by the client.
            local repr_key = v.mat_width .. "_" .. v.mat_height
            if not repr_textures[repr_key] then
                local tex = util.AllocTex( v.mat_width, v.mat_height )
                util.PaintTex(tex, v.mat_width, v.mat_height, function(x,y)
                    local k = (x+y) % 16 >= 8
                    if k then return 0xFFD1569E end
                    return 0xFF282828
                end)

                local target = "quake2/repr" .. repr_key
                local vtf = VTF_Write( tex, v.mat_width, v.mat_height, {
                    resample = true, 
                    mips = true,
                    format = gmod.IMAGE_FORMAT_BGR888,
                } )
                repr_textures[repr_key] = target
                pak:AddData(vtf, "materials/" .. target .. ".vtf")
            end
            defer_texture_info[#defer_texture_info+1] = {
                type = "wal_chain",
                frames = v.mat_frames,
                target = v.name,
            }
        end
        emitted_vtf[v.name] = true
    end

    coroutine.yield("Writing Materials")
    for _,v in ipairs(__texdata_table) do
        if emitted_vtf[v.name] then

            local texture = "quake2/" .. v.name
            local material = "materials/quake2/" .. v.mat_name .. ".vmt"
            local repr_key = v.mat_width .. "_" .. v.mat_height
            local repr_map = repr_textures[repr_key] or ""
            local animated = #v.mat_frames > 1

            if no_textures then texture = repr_map end
            if no_textures and not v.is_surf_warp then 
                defer_texture_info[#defer_texture_info+1] = {
                    type = "tex_set",
                    texture = v.name,
                    material = v.mat_name,
                }
            end

            if v.is_surf_warp then
                defer_texture_info[#defer_texture_info+1] = {
                    type = "surf_warp",
                    texture = v.name,
                    material = v.mat_name,
                }
            end

            -- TODO: Material builder
            if v.is_water and (v.is_translucent33 or v.is_translucent66) then

                print("WRITE WATER FOR: " .. v.mat_name)

                pak:AddData([[
"UnLitGeneric"
{
	"$basetexture" "]] .. texture .. [["
    "$translucent" 1
    "$alpha" ]] .. (v.is_translucent33 and 0.33 or 0.66) .. [[
	"$surfaceprop" "water"
}]], material)
            
            elseif v.is_water then

                pak:AddData([[
"UnLitGeneric"
{
	"$basetexture" "]] .. texture .. [["
	"$surfaceprop" "water"
}]], material)

            elseif v.is_lava then

                pak:AddData([[
"UnLitGeneric"
{
	"$basetexture" "]] .. texture .. [["
	"$surfaceprop" "water"
}]], material)

            elseif v.is_translucent33 or v.is_translucent66 then

                pak:AddData([[
UnLitGeneric
{
    "$basetexture" "]] .. texture .. [["
    "$translucent" 1
    "$surfaceprop" "no_decal"
    "$alpha" ]] .. (v.is_translucent33 and 0.33 or 0.66) .. [[
}
]], material)

            elseif animated then

                pak:AddData([[
LightmappedGeneric
{
    "$basetexture" "]] .. texture .. [["
    "$surfaceprop" "no_decal"
    "$numframes" "]] .. #v.mat_frames .. [["

	Proxies
	{
        BrushAnimate
        {
            resultVar   $frame
        }
    }
}
]], material)

            else

                pak:AddData([[
LightmappedGeneric
{
    "$basetexture" "]] .. texture .. [["
    "$surfaceprop" "no_decal"
}
]], material)

            end
        end
    end


    binwrite.begin()
    pak:WriteToBuf()
    lump_data[LUMP_PAKFILE] = binwrite.finish()

--GMOD doesn't seem to use ambient lighting?
if false then

    coroutine.yield("Writing Ambient Lighting")
    binwrite.begin()

    -- one sample for testing
    for i=1, 6 do --cube
        uint8(100) --r
        uint8(100)   --g
        uint8(0)   --b
        uint8(0xF8)   --exponent
    end
    uint8(127) --x
    uint8(127) --y
    uint8(127) --z
    uint8(0) --pad

    lump_data[LUMP_LEAF_AMBIENT_LIGHTING] = binwrite.finish()

    binwrite.begin()
    -- for testing, have all leafs use the same sample
    for k,leaf in ipairs( src_map.leafs ) do
        uint16(1)
        uint16(0)
    end
    lump_data[LUMP_LEAF_AMBIENT_INDEX] = binwrite.finish()

end

    lump_data[LUMP_VISIBILITY] = src_map.visdata

    if #defer_texture_info > 0 then
        local str = util.TableToJSON(defer_texture_info)
        binwrite.begin()
        binwrite.raw("XDTI")
        binwrite.uint32(0) -- version
        binwrite.uint32(0) -- flags eventually?
        binwrite.uint32(#str) -- json_length
        binwrite.charstr(str)
        lump_data[LUMP_XZIPPAKFILE] = binwrite.finish()
    end

    -- PHYSICS

    --vphys.G_REPORT.failed_brush = nil

    local brush_idx_lookup = {}
	for k, v in ipairs( src_map.brushes ) do
        brush_idx_lookup[v] = k
	end

    local function BrushesToLedges(brushes, contents_mask, calc_surface_plane)

        contents_mask = contents_mask or 1
        local ledges = {}
        local num_pass_brushes = 0
        for k, b in ipairs(brushes) do
            
            local idx = brush_idx_lookup[b]
            assert(idx ~= nil)
            if bit.band(b.contents, contents_mask) == 0 then continue end

            if k % 50 == 0 then
                coroutine.yield("Convert Brushes To Physics: " .. k .. " / " .. #brushes)
            end
            num_pass_brushes = num_pass_brushes + 1

            local surface_plane = nil
            local best_surface_plane = -1
            local planes = {}
            for i=b.first_brushside, b.first_brushside + b.num_brushsides-1 do
                local side = src_map.brushsides[i+1]
                local plane = src_map.planes[side.plane+1]
                planes[#planes+1] = setmetatable(plane, plane_meta)
                if calc_surface_plane then
                    if plane.normal.z > best_surface_plane then
                        best_surface_plane = plane.normal.z
                        surface_plane = plane
                    end
                end
            end

            vphys.G_REPORT.brush_idx = idx

            local ledge = vphys.CompactLedgeFromConvexPlanes(planes, QUAKE2_SCALE)
            if ledge == nil then continue end

            ledge:SetMaterialIndex(1)
            ledge:SetClientData(idx-1)
            ledge.surface_plane = surface_plane
            ledge.contents = b.contents
            ledges[#ledges+1] = ledge

            --print("Generated: " .. #ledges .. "/" .. #brushes .. " ledges")

        end

        --print("Generated: " .. #ledges .. "/" .. num_pass_brushes .. " ledges")
        return ledges

    end

    -- Generate Ledges
    coroutine.yield("Convert Brushes To Physics")
    local brushes = GrabBrushes(src_map.models[1])
    local brush_ledges = BrushesToLedges( brushes, quake2.CONTENTS_SOLID )
    local water_ledges = BrushesToLedges( brushes, bit.bor(quake2.CONTENTS_WATER, quake2.CONTENTS_SLIME, quake2.CONTENTS_LAVA), true )

    print("WATER LEDGES: " .. #water_ledges)

    -- Generate Surfaces
    coroutine.yield("Build VPhysics Surface")

    s = SysTime()
    local surf = ivp.SurfaceBuilder_Ledge_Soup()
    for _, ledge in ipairs(brush_ledges) do surf:AddLedge(ledge) end
    local compiled_surface = surf:Compile()
    print( "Surface Gen Took: " .. (SysTime() - s) * 1000 .. "ms" )

    local water_surfaces = {}
    for _, ledge in ipairs(water_ledges) do
        local water_surf = ivp.SurfaceBuilder_Ledge_Soup()
        water_surf:AddLedge(ledge)
        assert(ledge.surface_plane ~= nil)
        assert(ledge.contents ~= nil)
        water_surfaces[#water_surfaces+1] = { water_surf:Compile(), ledge.surface_plane, ledge.contents }
    end

    local model_surfaces = {}
    for i=2, #src_map.models do
        coroutine.yield("Build BModel VPhysics Surface : " .. i .. " / " .. #src_map.models)
        local model_brushes = GrabBrushes(src_map.models[i])
        local model_ledges = BrushesToLedges( model_brushes, 0xFFFFFFFF )

        local model_surf = ivp.SurfaceBuilder_Ledge_Soup()
        for _, ledge in ipairs(model_ledges) do model_surf:AddLedge(ledge) end
        local compiled_surface = model_surf:Compile()
        model_surfaces[#model_surfaces+1] = compiled_surface
    end


    -- write
    coroutine.yield("Writing VPhysics")
    local br_stream = binwrite.stream_adapter()
    binwrite.begin()

    local _keydata = [[
staticsolid {
    "index" "0"
    "contents" "1"
}
]]

for i=1, #water_surfaces do

    local surf_contents = water_surfaces[i][3]
    local surf_plane = water_surfaces[i][2]
    local surf_plane_str = ("%0.5f %0.5f %0.5f %0.5f"):format(
        surf_plane.normal.x,
        surf_plane.normal.y,
        surf_plane.normal.z,
        surf_plane.dist * QUAKE2_SCALE)

    _keydata = _keydata .. [[
fluid {
    "index" "]] .. i .. [["
    "surfaceprop" "water"
    "damping" "0.010000"
    "contents" "]] .. surf_contents .. [["
    "surfaceplane" "]] .. surf_plane_str .. [[ "
    "currentvelocity" "0.000000 0.000000 0.000000 "
}            
]]

end

_keydata = _keydata .. [[
virtualterrain {}
materialtable {
    "default" "1"
    "default_silent" "2"
    "dirt" "3"
    "concrete" "4"
}]]

    print("KEYDATA SIZE: " .. #_keydata)

    local water_surface_size = 0
    for _, surf in ipairs(water_surfaces) do
        water_surface_size = water_surface_size + surf[1].size
    end

    print("WATER SURFACE SIZE: " .. water_surface_size)

    int32(0)
    int32(compiled_surface.size + water_surface_size + 32 + #water_surfaces * 32)
    int32(#_keydata)
    int32(1 + #water_surfaces)


    int32( compiled_surface.size + 28 ) --4
    raw("VPHY") --4
    int16(0x100) --2
    int16(0) --2 (8)
    uint32( compiled_surface.size ) -- 4 (12)
    point3f( zero_vector ) --12 (24)
    uint32(0) -- 4 (28)
    compiled_surface:Write(br_stream)

    for _, surf in ipairs(water_surfaces) do
        int32( surf[1].size + 28 ) --4
        raw("VPHY") --4
        int16(0x100) --2
        int16(0) --2 (8)
        uint32( surf[1].size ) -- 4 (12)
        point3f( zero_vector ) --12 (24)
        uint32(0) -- 4 (28)
        surf[1]:Write(br_stream)
    end

    raw(_keydata)

    for i=1, #model_surfaces do

        local water = water_models[i]
        local kd = [[
solid {
    "index" "0"
    "mass" "1"
    "material" "default"
}
]]


        if water ~= nil then
            kd = [[
solid {
    "index" "0"
    "mass" "1"
    "surfaceprop" "water"
}
]]
        end

        int32(i)
        int32(model_surfaces[i].size + 32)
        int32(#kd)
        int32(1)

        int32( model_surfaces[i].size + 28 ) --4
        raw("VPHY") --4
        int16(0x100) --2
        int16(0) --2 (8)
        uint32( model_surfaces[i].size ) -- 4 (12)
        point3f( zero_vector ) --12 (24)
        uint32(0) -- 4 (28)
        model_surfaces[i]:Write(br_stream)
        raw(kd)

    end

    int32(0)
    int32(0)
    int32(0)
    int32(0)

    lump_data[LUMP_PHYSCOLLIDE] = binwrite.finish()

    coroutine.yield("Writing BSP")
    binwrite.begin()
    raw("VBSP\x14\x00\x00\x00")
    
    local offset = 8 + 64 * (4+4+4+4)-- + 4
    for i=0, 63 do
        if skip_convert[i] then
            uint32(offset)
            uint32(0)
            uint32(versions[i] or 0)
            uint32(0)
            offset = offset + length
            continue
        end

        local _input = lump_data[i]
        local version = versions[i] or 0
        local length = _input and #_input or 0
    
        --print( (BSP.LumpNames[i+1] or "") .. " : " .. offset .. " -> " .. length )
    
        uint32(offset)
        uint32(length)
        uint32(version)
        uint32(0)

        offset = offset + length
    end
    
    print("Writing BSP Lumps")
    for i=0, 63 do
        if skip_convert[i] then continue end
        local _input = lump_data[i]
        if _input then
            MsgC(Color(80,255,80), BSP.LumpNames[i+1] .. " ")
            binwrite.raw( _input )

            if cvar_transcode_dump_output:GetBool() then
                file.CreateDir("quake2/transcode_dump")
                local dbg = OpenLump( i, true )
                dbg:Write( _input )
                dbg:Close()
            end

        else
            MsgC(Color(255,80,80), (BSP.LumpNames[i+1] or "<none>") .. " ")
        end
    end

    return binwrite.finish()

end