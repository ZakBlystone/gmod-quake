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
FFL_TIMEFIX = 4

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
    {"move_angles", "move_angles", F_VECTOR},
    {"style", "style", F_INT},
    {"count", "count", F_INT},
    {"health", "health", F_INT},
    {"max_health", "max_health", F_INT},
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
    {"realmap", "realmap", F_LSTRING, FFL_SPAWNTEMP}, -- real map name (unkeyed)

-- additional fields for serialization (plain-data edict blocks)
    {"q2_angles", "q2_angles", F_ANGLES, FFL_NOSPAWN},
    {"flags", "flags", F_INT, FFL_NOSPAWN},
    {"svflags", "svflags", F_INT, FFL_NOSPAWN},
    {"clipmask", "clipmask", F_INT, FFL_NOSPAWN},
    {"timestamp", "timestamp", F_FLOAT, FFL_NOSPAWN},
    {"movedir", "movedir", F_VECTOR, FFL_NOSPAWN},
    {"pos1", "pos1", F_VECTOR, FFL_NOSPAWN},
    {"pos2", "pos2", F_VECTOR, FFL_NOSPAWN},
    {"velocity", "velocity", F_VECTOR, FFL_NOSPAWN},
    {"avelocity", "avelocity", F_VECTOR, FFL_NOSPAWN},
    {"yaw_speed", "yaw_speed", F_FLOAT, FFL_NOSPAWN},
    {"ideal_yaw", "ideal_yaw", F_FLOAT, FFL_NOSPAWN},
    {"nextthink", "nextthink", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
    {"touch_debounce_time", "touch_debounce_time", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
    {"pain_debounce_time", "pain_debounce_time", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
    {"damage_debounce_time", "damage_debounce_time", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
    {"fly_sound_debounce_time", "fly_sound_debounce_time", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
    {"last_move_time", "last_move_time", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
    {"deadflag", "deadflag", F_INT, FFL_NOSPAWN},
    {"show_hostile", "show_hostile", F_FLOAT, FFL_NOSPAWN},
    {"powerarmor_time", "powerarmor_time", F_FLOAT, FFL_NOSPAWN},
    {"viewheight", "viewheight", F_INT, FFL_NOSPAWN},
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
    {"pause_time", "info.pause_time", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
    {"attack_finished", "info.attack_finished", F_FLOAT, FFL_NOSPAWN},
    {"saved_goal", "info.saved_goal", F_VECTOR, FFL_NOSPAWN},
    {"search_time", "info.search_time", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
    {"trail_time", "info.trail_time", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
    {"last_sighting", "info.last_sighting", F_VECTOR, FFL_NOSPAWN},
    {"attack_state", "info.attack_state", F_INT, FFL_NOSPAWN},
    {"lefty", "info.lefty", F_INT, FFL_NOSPAWN},
    {"idle_time", "info.idle_time", F_FLOAT, FFL_NOSPAWN + FFL_TIMEFIX},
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
        --print(key .. " is not a valid field") 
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