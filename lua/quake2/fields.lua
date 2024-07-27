module("quake2", package.seeall)

if CLIENT then return end

F_INT = 0
F_FLOAT = 1
F_LSTRING = 2
F_GSTRING = 3
F_VECTOR = 4
F_ANGLEHACK = 5
F_EDICT = 6
F_ITEM = 7
F_CLIENT = 8
F_FUNCTION = 9
F_MMOVE = 10
F_ANGLES = 11
F_IGNORE = 12

FFL_SPAWNTEMP = 1
FFL_NOSPAWN = 2

fields = {
    {"classname", "classname", F_LSTRING},
    {"model", "model", F_LSTRING},
    {"spawnflags", "spawnflags", F_INT},
    {"speed", "speed", F_FLOAT},
    {"accel", "accel", F_FLOAT},
    {"decel", "decel", F_FLOAT},
    {"target", "target", F_LSTRING},
    {"targetname", "targetname", F_LSTRING},
    {"pathtarget", "pathtarget", F_LSTRING},
    {"deathtarget", "deathtarget", F_LSTRING},
    {"killtarget", "killtarget", F_LSTRING},
    {"combattarget", "combattarget", F_LSTRING},
    {"message", "message", F_LSTRING},
    {"team", "team", F_LSTRING},
    {"wait", "wait", F_FLOAT},
    {"delay", "delay", F_FLOAT},
    {"random", "random", F_FLOAT},
    {"move_origin", "move_origin", F_VECTOR},
    {"move_angles", "move_angles", F_ANGLES},
    {"style", "style", F_INT},
    {"count", "count", F_INT},
    {"health", "health", F_INT},
    {"sounds", "sounds", F_INT},
    {"light", nil, F_IGNORE},
    {"dmg", "dmg", F_INT},
    {"mass", "mass", F_INT},
    {"volume", "volume", F_FLOAT},
    {"attenuation", "attenuation", F_FLOAT},
    {"map", "map", F_LSTRING},
    {"origin", "s.origin", F_VECTOR},
    {"angles", "s.angles", F_VECTOR},
    {"angle", "s.angles", F_VECTOR}, --F_ANGLEHACK}, -- fixed up in transcode
    {"goalentity", "goalentity", F_EDICT, FFL_NOSPAWN},
    {"movetarget", "movetarget", F_EDICT, FFL_NOSPAWN},
    {"enemy", "enemy", F_EDICT, FFL_NOSPAWN},
    {"oldenemy", "oldenemy", F_EDICT, FFL_NOSPAWN},
    {"activator", "activator", F_EDICT, FFL_NOSPAWN},
    {"groundentity", "groundentity", F_EDICT, FFL_NOSPAWN},
    {"teamchain", "teamchain", F_EDICT, FFL_NOSPAWN},
    {"teammaster", "teammaster", F_EDICT, FFL_NOSPAWN},
    {"owner", "owner", F_EDICT, FFL_NOSPAWN},
    {"mynoise", "mynoise", F_EDICT, FFL_NOSPAWN},
    {"mynoise2", "mynoise2", F_EDICT, FFL_NOSPAWN},
    {"target_ent", "target_ent", F_EDICT, FFL_NOSPAWN},
    {"chain", "chain", F_EDICT, FFL_NOSPAWN},
    {"prethink", "prethink", F_FUNCTION, FFL_NOSPAWN},
    {"think", "think", F_FUNCTION, FFL_NOSPAWN},
    {"blocked", "blocked", F_FUNCTION, FFL_NOSPAWN},
    {"touch", "touch", F_FUNCTION, FFL_NOSPAWN},
    {"use", "use", F_FUNCTION, FFL_NOSPAWN},
    {"pain", "pain", F_FUNCTION, FFL_NOSPAWN},
    {"die", "die", F_FUNCTION, FFL_NOSPAWN},
    {"stand", "info.stand", F_FUNCTION, FFL_NOSPAWN},
    {"idle", "info.idle", F_FUNCTION, FFL_NOSPAWN},
    {"search", "info.search", F_FUNCTION, FFL_NOSPAWN},
    {"walk", "info.walk", F_FUNCTION, FFL_NOSPAWN},
    {"run", "info.run", F_FUNCTION, FFL_NOSPAWN},
    {"dodge", "info.dodge", F_FUNCTION, FFL_NOSPAWN},
    {"attack", "info.attack", F_FUNCTION, FFL_NOSPAWN},
    {"melee", "info.melee", F_FUNCTION, FFL_NOSPAWN},
    {"sight", "info.sight", F_FUNCTION, FFL_NOSPAWN},
    {"check_attack", "info.check_attack", F_FUNCTION, FFL_NOSPAWN},
    {"currentmove", "info.currentmove", F_MMOVE, FFL_NOSPAWN},
    {"endfunc", "moveinfo.endfunc", F_FUNCTION, FFL_NOSPAWN},
    {"lip", "lip", F_INT, FFL_SPAWNTEMP},
    {"distance", "distance", F_INT, FFL_SPAWNTEMP},
    {"height", "height", F_INT, FFL_SPAWNTEMP},
    {"noise", "noise", F_LSTRING, FFL_SPAWNTEMP},
    {"pausetime", "pausetime", F_FLOAT, FFL_SPAWNTEMP},
    {"item", "item", F_LSTRING, FFL_SPAWNTEMP},
    {"item", "item", F_ITEM, FFL_NOSPAWN},
    {"gravity", "gravity", F_LSTRING, FFL_SPAWNTEMP},
    {"sky", "sky", F_LSTRING, FFL_SPAWNTEMP},
    {"skyrotate", "skyrotate", F_FLOAT, FFL_SPAWNTEMP},
    {"skyaxis", "skyaxis", F_VECTOR, FFL_SPAWNTEMP},
    {"minyaw", "minyaw", F_FLOAT, FFL_SPAWNTEMP},
    {"maxyaw", "maxyaw", F_FLOAT, FFL_SPAWNTEMP},
    {"minpitch", "minpitch", F_FLOAT, FFL_SPAWNTEMP},
    {"maxpitch", "maxpitch", F_FLOAT, FFL_SPAWNTEMP},
    {"nextmap", "nextmap", F_LSTRING, FFL_SPAWNTEMP},
    {"debugstr", "debugstr", F_LSTRING, FFL_SPAWNTEMP}, -- field for debugging

-- additional fields for serialization (plain-data edict blocks)
    {"q2_angles", "q2_angles", F_ANGLES, FFL_NOSPAWN},
    {"flags", "flags", F_INT, FFL_NOSPAWN},
    {"svflags", "svflags", F_INT, FFL_NOSPAWN},
    {"timestamp", "timestamp", F_FLOAT, FFL_NOSPAWN},
    {"movedir", "movedir", F_VECTOR, FFL_NOSPAWN},
    {"pos1", "pos1", F_VECTOR, FFL_NOSPAWN},
    {"pos2", "pos2", F_VECTOR, FFL_NOSPAWN},
    {"velocity", "velocity", F_VECTOR, FFL_NOSPAWN},
    {"avelocity", "avelocity", F_VECTOR, FFL_NOSPAWN},
    {"yaw_speed", "yaw_speed", F_FLOAT, FFL_NOSPAWN},
    {"ideal_yaw", "ideal_yaw", F_FLOAT, FFL_NOSPAWN},
    {"touch_debounce_time", "touch_debounce_time", F_FLOAT, FFL_NOSPAWN},
    {"deadflag", "deadflag", F_INT, FFL_NOSPAWN},
    {"show_hostile", "show_hostile", F_FLOAT, FFL_NOSPAWN},
    {"powerarmor_time", "powerarmor_time", F_FLOAT, FFL_NOSPAWN},
    {"takedamage", "takedamage", F_INT, FFL_NOSPAWN},
    {"noise_index", "noise_index", F_INT, FFL_NOSPAWN},
    {"noise_index2", "noise_index2", F_INT, FFL_NOSPAWN},
    {"volume", "volume", F_FLOAT, FFL_NOSPAWN},
    {"attenuation", "attenuation", F_FLOAT, FFL_NOSPAWN},
    {"last_sound_time", "last_sound_time", F_FLOAT, FFL_NOSPAWN},

-- moveinfo
    {"state", "moveinfo.state", F_INT, FFL_NOSPAWN},
    {"start_origin", "moveinfo.start_origin", F_VECTOR, FFL_NOSPAWN},
    {"end_origin", "moveinfo.end_origin", F_VECTOR, FFL_NOSPAWN},
    {"start_angles", "moveinfo.start_angles", F_VECTOR, FFL_NOSPAWN},
    {"end_angles", "moveinfo.end_angles", F_VECTOR, FFL_NOSPAWN},
    {"accel", "moveinfo.accel", F_FLOAT, FFL_NOSPAWN},
    {"speed", "moveinfo.speed", F_FLOAT, FFL_NOSPAWN},
    {"decel", "moveinfo.decel", F_FLOAT, FFL_NOSPAWN},
    {"dir", "moveinfo.dir", F_VECTOR, FFL_NOSPAWN},
    {"distance", "moveinfo.distance", F_FLOAT, FFL_NOSPAWN},
    {"wait", "moveinfo.wait", F_FLOAT, FFL_NOSPAWN},
    {"current_speed", "moveinfo.current_speed", F_FLOAT, FFL_NOSPAWN},
    {"move_speed", "moveinfo.move_speed", F_FLOAT, FFL_NOSPAWN},
    {"next_speed", "moveinfo.next_speed", F_FLOAT, FFL_NOSPAWN},
    {"remaining_distance", "moveinfo.remaining_distance", F_FLOAT, FFL_NOSPAWN},
    {"decel_distance", "moveinfo.decel_distance", F_FLOAT, FFL_NOSPAWN},

-- monsterinfo
    {"ai_flags", "info.ai_flags", F_INT, FFL_NOSPAWN},
    {"next_frame", "info.next_frame", F_INT, FFL_NOSPAWN},
    {"scale", "info.scale", F_FLOAT, FFL_NOSPAWN},
    {"pause_time", "info.pause_time", F_FLOAT, FFL_NOSPAWN},
    {"attack_finished", "info.attack_finished", F_FLOAT, FFL_NOSPAWN},
    {"saved_goal", "info.saved_goal", F_VECTOR, FFL_NOSPAWN},
    {"search_time", "info.search_time", F_FLOAT, FFL_NOSPAWN},
    {"trail_time", "info.trail_time", F_FLOAT, FFL_NOSPAWN},
    {"last_sighting", "info.last_sighting", F_VECTOR, FFL_NOSPAWN},
    {"attack_state", "info.attack_state", F_INT, FFL_NOSPAWN},
    {"lefty", "info.lefty", F_INT, FFL_NOSPAWN},
    {"idle_time", "info.idle_time", F_FLOAT, FFL_NOSPAWN},
    {"link_count", "info.link_count", F_INT, FFL_NOSPAWN},
    {"power_armor_type", "info.power_armor_type", F_INT, FFL_NOSPAWN},
    {"power_armor_power", "info.power_armor_power", F_INT, FFL_NOSPAWN},
}

local default_spawn_temp = {
    lip = 0,
    distance = 0,
    height = 0,
    noise = nil,
    pausetime = 0,
    item = nil,
    gravity = 1,
    sky = nil,
    skyrotate = 0,
    skyaxis = Vector(0,0,0),
    minyaw = 0,
    maxyaw = 0,
    minpitch = 0,
    maxpitch = 0,
    nextmap = nil
}

spawn_temp = nil
ent_spawn_temp = {}

local field_lookup = {}
for _,v in ipairs(fields) do
    if bit.band(v[4] or 0, FFL_NOSPAWN) ~= 0 then continue end
    field_lookup[v[1]] = v 
end

hook.Add("OnEntityCreated", "q2_field_init_entity", function(ent)

    ent_spawn_temp[ent] = {}

    --print("INIT SPAWN TEMP")
    for k,v in pairs(default_spawn_temp) do
        if isvector(v) then v = Vector(v) end
        ent_spawn_temp[ent][k] = v
    end

end)

local function fix_malformed_float_str(x)

    local decimal_points = 0
    for x in string.gmatch(x, "%.") do decimal_points = decimal_points + 1 end
    if decimal_points > 1 then
        local first = string.find(x, "%.")
        local second = string.find(x, "%.", first+1)
        local str = string.sub(x, 1, second-1)
        MsgC(Color(255,100,100), "Fixed float value (too many decimals): '" .. x .. "' -> '" .. str .. "'\n")
        return str
    end

    return x

end

function field_parse(key, value, ent)

    if not ent.__fields_initialized then
        --print("INIT FIELDS FOR ENTITY: " .. ent:GetClass())
        ent:InitFields()
    end

    local field = field_lookup[key]
    if field == nil then 
        print(key .. " is not a valid field") 
        return 
    end

    local flags = field[4] or 0
    if bit.band(flags, FFL_NOSPAWN) ~= 0 then 
        print(key .. " is not a spawn field")
        return
    end
    if bit.band(flags, FFL_SPAWNTEMP) ~= 0 then
        ent = spawn_temp
    end

    local base = ent[key]
    if field[2] == "s.origin" then
        base = Vector()
    elseif field[2] == "s.angles" then
        base = Angle()
    end

    local ftype = field[3]
    if ftype == F_LSTRING then
        ent[key] = value
    elseif ftype == F_VECTOR then
        if base == nil then print("Add vector: " .. key .. " to fields") return end
        local x,y,z = value:match( "([%+%-]?%d*%.?%d+) ([%+%-]?%d*%.?%d+) ([%+%-]?%d*%.?%d+)" )
        if x and y and z then
            base:SetUnpacked(x,y,z)
        else
            print("FAILED TO PARSE: " .. key .. " = " .. value)
        end
    elseif ftype == F_INT then
        ent[key] = math.floor(tonumber(value))
    elseif ftype == F_FLOAT then
        value = fix_malformed_float_str(value)
        ent[key] = tonumber(value)
    elseif ftype == F_ANGLEHACK then
        if base == nil then print("Add angles: " .. key .. " to fields") return end
        print("AHack " .. tostring(value))
        base:SetUnpacked(0, tonumber(value), 0)
    end

    if field[2] == "s.origin" then ent:SetPos(base) end
    if field[2] == "s.angles" then ent:SetAngles(base) end

end

local str_null = "\xFF"
local ent_meta = FindMetaTable("Entity")

local function save_function(ent_table, func, var_name)

    if not func then return nil end
    for k,v in pairs(ent_table) do
        if k == var_name then continue end
        if v == func then return "entity." .. k end
    end
    for k,v in pairs(ent_meta) do
        if v == func then return "entity." .. k end
    end
    for k,v in pairs(quake2) do
        if v == func then return "quake2." .. k end 
    end

    print(ent_table.ClassName .. " : unable to find function assigned to " .. tostring(var_name))

end

local function save_move(ent_table, move)

    if not move then return nil end
    for k,v in pairs(ent_table) do
        if v == move then return k end
    end

end

local function load_function(ent_table, func)

    if func == str_null then return nil end
    local mode, name = (func or ""):match("([%w_]+)%.([%w_]+)")
    if mode == "entity" then
        for k,v in pairs(ent_table) do
            if k == name then return v end
        end
        for k,v in pairs(ent_meta) do
            if k == name then return v end
        end
    elseif mode == "quake2" then
        return quake2[name]
    else
        error("Malformed func str '" .. tostring(func) .. "'")
    end
    ErrorNoHalt("Could not find function: " .. tostring(name) .. " [" .. tostring(mode) .. "]\n")

end

local function load_move(ent_table, move)

    if move == str_null then return nil end
    return ent_table[move]

end

local save_field_blacklist = {
    ["s.origin"] = true,
    ["s.angles"] = true,
    ["health"] = true,
    ["classname"] = true,
}

local type_defaults = {
    [F_INT] = 0,
    [F_FLOAT] = 0,
    [F_LSTRING] = str_null,
    [F_GSTRING] = str_null,
    [F_VECTOR] = Vector(0,0,0),
    [F_ANGLEHACK] = 0,
    [F_EDICT] = nil,
    [F_ITEM] = nil,
    [F_CLIENT] = nil,
    [F_FUNCTION] = str_null,
    [F_MMOVE] = str_null,
    [F_ANGLES] = Angle(0,0,0),
}

local save_writers = {
    [F_INT] = binwrite.int32,
    [F_FLOAT] = binwrite.float32,
    [F_LSTRING] = binwrite.nullstr,
    [F_GSTRING] = binwrite.nullstr,
    [F_VECTOR] = binwrite.vector3f,
    [F_ANGLEHACK] = binwrite.float32,
    [F_EDICT] = binwrite.int32,
    [F_ITEM] = function(it) return binwrite.nullstr(it and it.classname or str_null) end,
    [F_CLIENT] = nil,
    [F_FUNCTION] = binwrite.nullstr,
    [F_MMOVE] = binwrite.nullstr,
    [F_ANGLES] = binwrite.angle3f,
}

local load_readers = {
    [F_INT] = binread.int32,
    [F_FLOAT] = binread.float32,
    [F_LSTRING] = binread.nullstr,
    [F_GSTRING] = binread.nullstr,
    [F_VECTOR] = binread.vector3f,
    [F_ANGLEHACK] = binread.float32,
    [F_EDICT] = binread.int32,
    [F_ITEM] = function()
        local str = binread.nullstr()
        if str ~= str_null then return item_find_by_class(str) end
    end,
    [F_CLIENT] = nil,
    [F_FUNCTION] = binread.nullstr,
    [F_MMOVE] = binread.nullstr,
    [F_ANGLES] = binread.angle3f,
}

local save_handlers = {
    [F_FUNCTION] = save_function,
    [F_MMOVE] = save_move,
}

local load_handlers = {
    [F_FUNCTION] = load_function,
    [F_MMOVE] = load_move,
    [F_INT] = function(ent_table, v) return tonumber(v) end,
}

local function safe_ent_index(ent)
    if ent == nil or not IsValid(ent) then return 0 end
    return ent:EntIndex()
end

function save_entity_table(ent, edict_index)

    binwrite.begin()
    binwrite.nullstr(ent:GetClass())

    local ent_table = ent:GetTable()
    for _,v in ipairs(fields) do
        local name = v[1]
        local path = v[2] or name
        local dtype = v[3]
        if save_field_blacklist[path] or dtype == F_IGNORE then continue end
        if v[4] and bit.band(v[4], FFL_SPAWNTEMP) ~= 0 then continue end

        local data = ent_table
        local p = {}
        for x in path:gmatch("[%w_]+") do p[#p+1] = x end
        for i=1, #p-1 do data = data[p[i]] or {} end
        data = data[p[#p]]

        local handler = save_handlers[dtype]
        if handler then data = handler(ent_table, data, name) end
        if dtype == F_EDICT then data = edict_index[safe_ent_index(data)] or 0 end

        --print("WRITE: " .. path .. " -> " .. tostring(data))

        save_writers[dtype](data or type_defaults[dtype])
    end

    if ent.nextthink ~= 0 then
        binwrite.float32(ent.nextthink - level.time)
    else
        binwrite.float32(0)
    end

    local mins, maxs = ent:GetCollisionBounds()

    binwrite.vector3f(mins)
    binwrite.vector3f(maxs)
    binwrite.vector3f(ent:QGetPos())
    binwrite.angle3f(ent:GetAngles())
    binwrite.int32(ent:GetFrame())
    binwrite.int32(ent:GetSkinNum())
    binwrite.uint32(ent:GetFX())
    binwrite.uint32(ent:GetRFX())
    binwrite.uint32(ent:GetEvent())
    binwrite.int32(ent:Health())
    binwrite.uint32(ent:GetCollisionGroup())
    binwrite.vector3f(ent.rawmins or Vector(0,0,0))
    binwrite.vector3f(ent.rawmaxs or Vector(0,0,0))
    binwrite.uint32(ent:GetSolidFlags())
    binwrite.uint8(ent:GetSolid())
    binwrite.uint8(ent.movetype)
    binwrite.uint8(ent.deadflag)

    local output = binwrite.finish()
    return output

end

function load_entity_table(ent, tbl, edict_index)

    binread.begin_str(tbl)
    local classname = binread.nullstr()

    local ent_table = ent:GetTable()
    for _,v in ipairs(fields) do
        local name = v[1]
        local path = v[2] or name
        local dtype = v[3]
        if save_field_blacklist[path] or dtype == F_IGNORE then continue end
        if v[4] and bit.band(v[4], FFL_SPAWNTEMP) ~= 0 then continue end

        local src_data = load_readers[dtype]() --tbl[path]
        local dst_data = ent

        if dtype == F_LSTRING or dtype == F_GSTRING then
            if src_data == str_null then src_data = nil end
        end

        local p = {}
        for x in path:gmatch("[%w_]+") do p[#p+1] = x end
        for i=1, #p-1 do dst_data = dst_data[p[i]] or {} end

        local handler = load_handlers[dtype]
        if handler then src_data = handler(ent_table, src_data) end
        if dtype == F_EDICT then src_data = edict_index[src_data] end

        --print("READ: " .. path .. " -> " .. tostring(src_data))

        if src_data then 
            dst_data[name] = src_data
        else
            dst_data[name] = nil
        end
    end

    ent.nextthink = binread.float32()
    if ent.nextthink ~= 0 then ent.nextthink = ent.nextthink + level.time end

    local realmins = binread.vector3f()
    local realmaxs = binread.vector3f()
    local origin = binread.vector3f()
    local angles = binread.angle3f()
    local frame = binread.int32()
    local skinnum = binread.int32()
    local fx = binread.uint32()
    local rfx = binread.uint32()
    local event = binread.uint32()
    local health = binread.int32()
    local collisiongroup = binread.uint32()
    local mins = binread.vector3f()
    local maxs = binread.vector3f()
    local solidflags = binread.uint32()
    local solid = binread.uint8()
    local movetype = binread.uint8()
    local deadflag = binread.uint8()

    ent.origin = origin
    ent.deadflag = deadflag
    --ent:SetCollisionBounds(realmins, realmaxs)
    ent:QSetPos( origin )
    ent:SetAngles( angles )
    ent:SetFrame( frame )
    ent:SetSkinNum( skinnum )
    ent:SetFX( fx )
    ent:SetRFX( rfx )
    ent:SetEvent( event )
    ent:SetHealth( health )
    ent:SetCollisionGroup( collisiongroup )
    ent:SetSolid(solid)
    ent:SetSolidFlags(solidflags)

    --print(tostring(origin))
    --print(tostring(angles))

    ent.angles = Vector(angles.pitch, angles.yaw, angles.roll)
    ent.rawmins = mins
    ent.rawmaxs = maxs
    ent.movetype = movetype

    binread.finish()

    return {
        realmins = realmins,
        realmaxs = realmaxs,
    }

end

local function should_serialize_entity(ent)

    if not IsValid(ent) then return false end
    if ent:GetClass() == "q2_base_entity" then return false end
    if not ent.IsQuake2 or ent.IsWeaponEntity then return false end
    return true

end

local held_ent = nil
concommand.Add("q2_save_ent", function(p,c,a)

    local edict_index = {}
    for k,v in ipairs(level.entities) do
        edict_index[safe_ent_index(v)] = k
    end

    local ent = p:GetEyeTrace().Entity
    if not IsValid(ent) then return end

    local tbl = save_entity_table(ent, edict_index)
    print(#tbl .. " bytes.")

    held_ent = tbl

end)

concommand.Add("q2_load_ent", function(p,c,a)

    if held_ent == nil then return end

    local edict_index = {}
    for k,v in ipairs(level.entities) do
        edict_index[k] = v
    end

    binread.begin_str(held_ent)
    local classname = binread.nullstr()
    binread.finish()

    local ent = ents.Create(classname)
    ent:InitFields()
    ent.LoadingSave = true

    local res = load_entity_table(ent, held_ent, edict_index)

    ent:Spawn()
    ent:Activate()

    if not (ent.rawmaxs - ent.rawmins):IsZero() then
        ent:InitBox( ent.rawmins, ent.rawmaxs, ent.movetype )
    else
        ent:SetCollisionBounds( res.realmins, res.realmaxs )
    end

end)

local save_slots = {}
concommand.Add("q2_saveslot", function(p,c,a)

    local t0 = SysTime()
    local ents_to_save = {}
    for _,v in ipairs(level.entities) do
        if not should_serialize_entity(v) then continue end
        ents_to_save[#ents_to_save+1] = v
    end

    local edict_index = {}
    for k,v in ipairs(ents_to_save) do
        edict_index[safe_ent_index(v)] = k
    end
    for _, ply in ipairs(level.players) do
        local hash = bit.band(util.CRC(ply:SteamID()), 0x7FFFFFFF)
        edict_index[ply:EntIndex()] = -hash
    end

    local ent_list = {}
    local total_bytes = 0
    for _,v in ipairs(ents_to_save) do
        --print(tostring(v) .. " -> " .. tostring(v.PrintName))
        local tbl = save_entity_table(v, edict_index)
        --file.Write("tmp_ent_table.dat", tbl)
        ent_list[#ent_list+1] = tbl
        total_bytes = total_bytes + #tbl
    end

    binwrite.begin()
    binwrite.uint32(#level.timers)
    print("save " .. #level.timers .. " timers")
    for _,v in ipairs(level.timers) do
        binwrite.int32(edict_index[safe_ent_index(v.ent)] or 0)
        binwrite.int32(edict_index[safe_ent_index(v.activator)] or 0)
        binwrite.float32(v.time - level.time)
        binwrite.int32(v.idx)
    end
    local timers = binwrite.finish()
    ent_list._timers = timers

    local slot = tonumber(a[1])
    save_slots[slot] = ent_list

    print("Save took " .. (SysTime() - t0) * 1000 .. "ms (" .. bit.rshift(total_bytes,10) .. "kb)")

end)

concommand.Add("q2_loadslot", function(p,c,a)

    local slot = save_slots[tonumber(a[1])]
    if not slot then print("Unknown slot: " .. tostring(slot)) return end

    local t0 = SysTime()
    for _,v in ipairs(level.entities) do
        if not should_serialize_entity(v) then continue end
        v:Remove()
    end

    local total_bytes = 0
    local edict_index = {}

    for _, ply in ipairs(level.players) do
        local hash = bit.band(util.CRC(ply:SteamID()), 0x7FFFFFFF)
        edict_index[-hash] = ply
    end

    for k,v in ipairs(slot) do

        binread.begin_str(v)
        local classname = binread.nullstr()
        binread.finish()

        local ent = ents.Create(classname)
        ent:InitFields()
        ent.LoadingSave = true
        edict_index[k] = ent
        total_bytes = total_bytes + #v

    end

    print("Loaded: " .. bit.rshift(total_bytes,10) .. "kb")

    for k,v in ipairs(slot) do

        local ent = edict_index[k]
        local res = load_entity_table(ent, v, edict_index)

        ent:Spawn()
        ent:Activate()
    
        if not (ent.rawmaxs - ent.rawmins):IsZero() then
            ent:InitBox( ent.rawmins, ent.rawmaxs, ent.movetype )
        else
            ent:SetCollisionBounds( res.realmins, res.realmaxs )
        end
    end

    level.timers = {}
    binread.begin_str(slot._timers)
    local num = binread.uint32()
    print("load " .. num .. " timers")
    for i=1, num do
        level.timers[#level.timers+1] = {
            ent = edict_index[binread.int32()],
            activator = edict_index[binread.int32()],
            time = level.time + binread.float32(),
            idx = binread.int32(),
        }
    end
    binread.finish()

    PrintTable(level.timers)

    print("Load took " .. (SysTime() - t0) * 1000 .. "ms")

end)

concommand.Add("q2_remove_all_ents", function(p,c,a)

    for _,v in ipairs(level.entities) do
        if not IsValid(v) then continue end
        if v:GetClass() == "q2_base_entity" then continue end
        if not v.IsQuake2 or v.IsWeaponEntity then continue end
        v:Remove()
    end

end)