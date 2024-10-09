module("quake2", package.seeall)

SAVE_SLOT_CHECKPOINT = 1
SAVE_SLOT_FIRSTUSER = 2
NUM_SAVE_SLOTS = 12

if CLIENT then return end

file.CreateDir("quake2/saves")

SAVEGAME_VERSION = 3

SAVEF_DEFAULT = 0
SAVEF_PLAYERS = 1
SAVEF_PLAYERPERSIST = 2
SAVEF_PLAYERTRANSFORMS = 4
SAVEF_LEVELSTATE = 8
SAVEF_SESSION = 16

SAVEMASK_REQUIRES_PLAYERS = bit.bor(SAVEF_PLAYERPERSIST, SAVEF_PLAYERTRANSFORMS)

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

    print(ent_table.ClassName .. 
        " : unable to find function assigned to " .. tostring(var_name))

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
    ErrorNoHalt("Could not find function: " .. 
        tostring(name) .. " [" .. tostring(mode) .. "]\n")

end

local function load_move(ent_table, move)

    if move == str_null then return nil end
    return ent_table[move]

end

-- build a hash of all custom entities
-- need to use file.Find for this because entities haven't loaded yet
local classname_hash = {}
local files = file.Find("gamemodes/quake2/entities/entities/*.lua", "GAME")
for _,v in ipairs(files) do

    local classname = string.match(v, "^(q2_[^%.]*)")
    assert(classname)

    local hash = tonumber(util.CRC(classname))
    if classname_hash[hash] then 
        error("ENTITYNAME HASH COLLISION: " .. 
            classname .. " <-> " .. classname_hash[hash]) 
    end
    classname_hash[hash] = classname
    classname_hash[classname] = hash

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
    [F_EDICT] = binwrite.int16,
    [F_ITEM] = function(it) 
        return binwrite.nullstr(it and it.classname or str_null) 
    end,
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
    [F_EDICT] = binread.int16,
    [F_ITEM] = function()
        local str = binread.nullstr()
        if str ~= str_null then 
            return item_find_by_class(str) 
        end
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

    local ent_table = ent:GetTable()
    local bv = bitvector.new(#fields)
    for pass = 1, 2 do
        for _,v in ipairs(fields) do
            local name = v[1]
            local path = v[2] or name
            local dtype = v[3]
            if save_field_blacklist[path] or dtype == F_IGNORE then continue end
            if bit.band(v[4] or 0, FFL_SPAWNTEMP) ~= 0 then continue end

            local data = ent_table
            local p = {}
            for x in path:gmatch("[%w_]+") do p[#p+1] = x end
            for i=1, #p-1 do data = data[p[i]] or {} end
            data = data[p[#p]]

            local handler = save_handlers[dtype]
            if handler then data = handler(ent_table, data, name) end
            if dtype == F_EDICT then 
                data = edict_index[safe_ent_index(data)] or 0 
            end
            if bit.band(v[4] or 0, FFL_TIMEFIX) ~= 0 then
                data = data or 0
                data = data ~= 0 and (data - level.time) or 0
            end

            --print("WRITE: " .. path .. " -> " .. tostring(data))

            local writable = (data ~= nil and data ~= type_defaults[dtype])
            if pass == 1 then
                bv:WriteBit(writable)
            elseif writable then
                save_writers[dtype](data or type_defaults[dtype])
            end
        end
        if pass == 1 then bv:WriteToBuf() end
    end

    local mins, maxs = ent:GetCollisionBounds()

    binwrite.vector3f(mins)
    binwrite.vector3f(maxs)
    binwrite.vector3f(ent:QGetPos())
    binwrite.vector3f(ent.angles)
    binwrite.uint16(ent.frame)
    binwrite.uint16(ent:GetSkinNum())
    binwrite.uint32(ent:GetFX())
    binwrite.uint32(ent:GetRFX())
    binwrite.uint8(ent.event)
    binwrite.int16(ent:Health())
    binwrite.vector3f(ent.rawmins or Vector(0,0,0))
    binwrite.vector3f(ent.rawmaxs or Vector(0,0,0))
    binwrite.uint32(ent:GetSolidFlags())
    binwrite.uint8(ent:GetSolid())
    binwrite.uint8(ent:GetCollisionGroup())
    binwrite.uint8(ent.movetype)
    binwrite.uint8(ent.deadflag)

end

function load_entity_table(ent, tbl, edict_index)

    local ent_table = ent:GetTable()
    local bv = bitvector.new(#fields)
    bv:ReadFromBuf()
    for _,v in ipairs(fields) do
        local name = v[1]
        local path = v[2] or name
        local dtype = v[3]
        if save_field_blacklist[path] or dtype == F_IGNORE then continue end
        if bit.band(v[4] or 0, FFL_SPAWNTEMP) ~= 0 then continue end
        if bv:ReadBit() == false then continue end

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
        if dtype == F_EDICT then 
            src_data = edict_index[src_data] 
        end
        if bit.band(v[4] or 0, FFL_TIMEFIX) ~= 0 then
            src_data = src_data ~= 0 and (src_data + level.time) or 0
        end

        --print("READ: " .. path .. " -> " .. tostring(src_data))

        if src_data then 
            dst_data[name] = src_data
        else
            dst_data[name] = nil
        end
    end

    local realmins = binread.vector3f()
    local realmaxs = binread.vector3f()
    local origin = binread.vector3f()
    local angles = binread.vector3f()
    local frame = binread.uint16()
    local skinnum = binread.uint16()
    local fx = binread.uint32()
    local rfx = binread.uint32()
    local event = binread.uint8()
    local health = binread.int16()
    local mins = binread.vector3f()
    local maxs = binread.vector3f()
    local solidflags = binread.uint32()
    local solid = binread.uint8()
    local collisiongroup = binread.uint8()
    local movetype = binread.uint8()
    local deadflag = binread.uint8()

    -- never rotate triggers
    -- (TODO: figure out why it's happening, not savegame related)
    if ent:GetClass() == "q2_trigger_multiple" or 
       ent:GetClass() == "q2_trigger_once" then
        angles:SetUnpacked(0,0,0)
    end

    ent.origin = origin
    ent.deadflag = deadflag
    ent:QSetPos( origin )
    ent.frame = frame
    ent:SetSkinNum( skinnum )

    ent.angles = angles
    ent.rawmins = mins
    ent.rawmaxs = maxs
    ent.movetype = movetype

    ent:Spawn()
    ent:Activate()
    ent:SetFX( fx )
    ent:SetRFX( rfx )
    ent.event = event
    ent:SetHealth( health )
    ent:QSetAngles( Angle(angles.x, angles.y, angles.z) )

    if not (maxs - mins):IsZero() then
        ent:InitBox( mins, maxs, movetype )
    else
        ent:SetCollisionBounds( realmins, realmaxs )
    end

    ent:SetCollisionGroup( collisiongroup )
    ent:SetSolid(solid)
    ent:SetSolidFlags(solidflags)


end

local function should_serialize_entity(ent)

    if not IsValid(ent) then return false end
    if ent:GetClass() == "q2_base_entity" then return false end
    if not ent.IsQuake2 or ent.IsWeaponEntity then return false end
    if ent.IsLight and ent.style < 32 then return false end
    return true

end

function savegame_to_binary(flags, save_single_entity)

    flags = flags or SAVEF_DEFAULT

    if bit.band(flags, SAVEMASK_REQUIRES_PLAYERS) ~= 0 then
        flags = bit.bor(flags, SAVEF_PLAYERS)
    end

    -- choose what entities to save (concrete quake2 entities)
    local ents_to_save = {}
    for _,v in ipairs(level.entities) do
        if save_single_entity and v ~= save_single_entity then continue end
        if not should_serialize_entity(v) then continue end
        assert(classname_hash[v:GetClass()])
        ents_to_save[#ents_to_save+1] = v
    end

    -- TODO: perhaps truncate these to 255 chars JUST TO BE SURE!
    local map_name = level.real_mapname
    local level_name = level.level_name
    if level_name == nil or level_name == game.GetMap() then
        level_name = map_name -- force to map_name if map doesn't have title
    end

    binwrite.begin()
    binwrite.uint32(SAVEGAME_VERSION)
    binwrite.uint32(flags)
    binwrite.uint32(os.time())
    binwrite.uint8(#map_name)
    binwrite.charstr(map_name)
    binwrite.uint8(#level_name)
    binwrite.charstr(level_name)
    binwrite.uint32(#ents_to_save)

    -- build edict index for all saved entities (including players)
    local edict_index = {}
    for k,v in ipairs(ents_to_save) do
        edict_index[safe_ent_index(v)] = k
    end
    for _, ply in ipairs(level.players) do
        local hash = bit.band(util.CRC(ply:SteamID()), 0x7FFFFFFF)
        edict_index[ply:EntIndex()] = -hash
    end

    -- if saving a single entity, fill edict table with level entities
    if save_single_entity then
        for _,v in ipairs(level.entities) do
            edict_index[safe_ent_index(v)] = v:EntIndex()
        end
    end

    -- write classnames
    for _,v in ipairs(ents_to_save) do
        binwrite.uint32(classname_hash[v:GetClass()])
    end

    -- write entities
    for _,v in ipairs(ents_to_save) do
        save_entity_table(v, edict_index)
    end

    -- write level timers
    if not save_single_entity then
        binwrite.uint32(#level.timers)
        for _,v in ipairs(level.timers) do
            binwrite.nullstr(v.ent.message or str_null)
            binwrite.nullstr(v.ent.target or str_null)
            binwrite.nullstr(v.ent.killtarget or str_null)
            binwrite.int32(edict_index[safe_ent_index(v.activator)] or 0)
            binwrite.float32(v.time - level.time)
            binwrite.int32(v.idx)
        end
    else
        binwrite.uint32(0xFFFFFFFF)
    end

    -- write level states
    if bit.band(flags, SAVEF_LEVELSTATE) ~= 0 then
        binwrite.uint32(level.total_secrets)
        binwrite.uint32(level.found_secrets)
        binwrite.uint32(level.total_goals)
        binwrite.uint32(level.found_goals)
        binwrite.uint32(level.total_monsters)
        binwrite.uint32(level.killed_monsters)
        binwrite.uint32(level.helpchanged)
        binwrite.nullstr(level.helpmessage1)
        binwrite.nullstr(level.helpmessage2)
    end

    -- write players
    if bit.band(flags, SAVEF_PLAYERS) ~= 0 then
        print("Save players: " .. #level.players)
        binwrite.uint32(#level.players)
        for _, ply in ipairs(level.players) do
            binwrite.int32(edict_index[ply:EntIndex()])

            -- write player transforms
            if bit.band(flags, SAVEF_PLAYERTRANSFORMS) ~= 0 then
                print("Save player transforms: " .. tostring(ply))
                binwrite.vector3f(ply:GetPos())
                binwrite.angle3f(ply:GetAngles())
                binwrite.angle3f(ply:EyeAngles())
            end

            -- write player persistent data
            if bit.band(flags, SAVEF_PLAYERPERSIST) ~= 0 then
                print("Save player persist: " .. tostring(ply))
                local pers = ply.client.pers
                binwrite.int32(ply:Health())
                binwrite.int32(pers.health)
                binwrite.int32(pers.max_health)
                binwrite.int32(pers.selected_item)
                binwrite.int32(pers.max_bullets)
                binwrite.int32(pers.max_shells)
                binwrite.int32(pers.max_rockets)
                binwrite.int32(pers.max_grenades)
                binwrite.int32(pers.max_cells)
                binwrite.int32(pers.max_slugs)

                binwrite.int32(pers.weapon and pers.weapon.index or -1)
                binwrite.int32(pers.lastweapon and pers.lastweapon.index or -1)

                binwrite.int32(pers.power_cubes)
                binwrite.int32(pers.score)
                binwrite.int32(pers.game_helpchanged)
                binwrite.int32(pers.helpchanged)
                binwrite.int32(pers.spectator and 1 or 0)

                for i=1, 256 do
                    binwrite.int32(pers.inventory[i])
                end
            end
        end
    end

    -- write session data
    if bit.band(flags, SAVEF_SESSION) ~= 0 then
        local str = session_write_str(true)
        binwrite.nullstr(str)
    end

    return binwrite.finish()

end

function loadgame_from_binary(bin)

    binread.begin_str(bin)
    local version = binread.uint32()

    -- check save data version
    if version ~= SAVEGAME_VERSION then
        binread.finish()
        ErrorNoHalt("Savegame version doesn't match " .. 
            version .. " != " .. SAVEGAME_VERSION .. "\n")
        return
    end

    local flags = binread.uint32()
    local time = binread.uint32()

    -- check to ensure save is for current map
    local mapname = binread.charstr(binread.uint8())
    if mapname ~= level.real_mapname then
        binread.finish()
        ErrorNoHalt("Savegame map doesn't match " .. 
            mapname .. " != " .. level.real_mapname .. "\n")
        return
    end

    local levelname = binread.charstr(binread.uint8())

    local num = binread.uint32()
    local entities = {}
    local edict_index = {}

    if num == 1 then
        -- if loading a single entity, link level entities into index
        -- leave level entities in-tact
        for _,v in ipairs(level.entities) do
            edict_index[v:EntIndex()] = v
        end
    else
        -- if loading entire level, delete all level entities that
        -- might get serialized over
        for _,v in ipairs(level.entities) do
            if not should_serialize_entity(v) then continue end
            v:Remove()
        end
    end

    -- create entities, adding each one to the edict index
    for i=1, num do
        local ent = ents.Create(classname_hash[binread.uint32()])
        ent:InitFields()
        ent.LoadingSave = true
        edict_index[i] = ent
        entities[#entities+1] = ent
    end

    -- add players to edict index
    for _, ply in ipairs(level.players) do
        local hash = bit.band(util.CRC(ply:SteamID()), 0x7FFFFFFF)
        edict_index[-hash] = ply
    end

    -- read entities
    for k,v in ipairs(entities) do

        local ent = edict_index[k]
        load_entity_table(ent, v, edict_index)

    end

    -- read timers
    local num_timers = binread.uint32()
    if num_timers ~= 0xFFFFFFFF then

        level.timers = {}
        print("load " .. num_timers .. " timers")
        for i=1, num_timers do
            local message = binread.nullstr()
            local target = binread.nullstr()
            local killtarget = binread.nullstr()
            if message == str_null then message = nil end
            if target == str_null then target = nil end
            if killtarget == str_null then killtarget = nil end
            level.timers[#level.timers+1] = {
                ent = {
                    message = message,
                    target = target,
                    killtarget = killtarget,
                },
                activator = edict_index[binread.int32()],
                time = level.time + binread.float32(),
                idx = binread.int32(),
            }
        end

    end

    -- read level states
    if bit.band(flags, SAVEF_LEVELSTATE) ~= 0 then
        level.total_secrets = binread.uint32()
        level.found_secrets = binread.uint32()
        level.total_goals = binread.uint32()
        level.found_goals = binread.uint32()
        level.total_monsters = binread.uint32()
        level.killed_monsters = binread.uint32()
        level.helpchanged = binread.uint32()
        level.helpmessage1 = binread.nullstr()
        level.helpmessage2 = binread.nullstr()
    end

    -- read players
    if bit.band(flags, SAVEF_PLAYERS) ~= 0 then
        local num = binread.uint32()
        print("Load players: " .. num)
        for i=1, num do
            local plyid = binread.int32()
            local ply = edict_index[plyid]

            local pos, angles, eyeangles
            if IsValid(ply) then
            else
                ErrorNoHalt("PLAYER NOT FOUND!\n")
            end

            -- read player transforms
            if bit.band(flags, SAVEF_PLAYERTRANSFORMS) ~= 0 then
                print("Load player transforms: " .. tostring(ply))
                pos = binread.vector3f()
                angles = binread.angle3f()
                eyeangles = binread.angle3f()
            end

            -- read player persistent data
            if bit.band(flags, SAVEF_PLAYERPERSIST) ~= 0 then
                print("Load player persist: " .. tostring(ply))
                local pers = IsValid(ply) and table.Copy(ply.client.pers) or { inventory = {} }
                if IsValid(ply) then ply.loaded_health = binread.int32() else binread.int32() end
                pers.health = binread.int32()
                pers.max_health = binread.int32()
                pers.selected_item = binread.int32()
                pers.max_bullets = binread.int32()
                pers.max_shells = binread.int32()
                pers.max_rockets = binread.int32()
                pers.max_grenades = binread.int32()
                pers.max_cells = binread.int32()
                pers.max_slugs = binread.int32()

                local weapon = binread.int32()
                local lastweapon = binread.int32()

                if weapon ~= -1 then
                pers.weapon = item_get_by_index(weapon)
                end

                if lastweapon ~= -1 then
                pers.lastweapon = item_get_by_index(lastweapon)
                end

                pers.power_cubes = binread.int32()
                pers.score = binread.int32()
                pers.game_helpchanged = binread.int32()
                pers.helpchanged = binread.int32()
                pers.spectator = (binread.int32() ~= 0)

                for i=1, 256 do
                    pers.inventory[i] = binread.int32()
                end

                if IsValid(ply) then ply.loaded_pers = pers end
            end

            if IsValid(ply) then
                ply.loaded_from_save = true
                ply:Spawn()
                if pos then ply:SetPos(pos) end
                if angles then ply:SetAngles(angles) end
                if eyeangles then ply:SetEyeAngles(eyeangles) end
            end
        end

        for _,ply in ipairs(level.players) do
            if not ply.loaded_from_save then
                ply:Spawn()
            end
            ply.loaded_from_save = nil
        end
    end

    -- read session data
    if bit.band(flags, SAVEF_SESSION) ~= 0 then
        local str = binread.nullstr()
        session_read_str(str)
    end

    binread.finish()

    return {
        entities = entities,
        flags = flags,
    }

end

local function get_slot_path(slot)

    return "quake2/saves/q2_sav" .. slot .. ".dat"

end

local function update_saveinfo(slot)

    local info = savegame_slot_getinfo(slot)
    if info then
        local d0 = os.date("*t", os.time())
        local d1 = os.date("*t", info.time)

        local name = tostring(info.levelname or info.mapname)
        local date = ""
        if d0.day ~= d1.day then
            if d0.year ~= d1.year then
                date = os.date("%d/%m/%Y - %I:%M:%S%p", info.time)
            else
                date = os.date("%d/%m - %I:%M:%S%p", info.time)
            end
        else
            date = os.date("%I:%M:%S%p", info.time)
        end
        if slot == SAVE_SLOT_CHECKPOINT then
            name = "Entering " .. name
        end
        SetGlobal2String("q2_sav" .. slot, name .. " [" .. date .. "]")
    else
        SetGlobal2String("q2_sav" .. slot, "")
    end

end

function savegame_slot_getinfo(slot)

    assert(type(slot) == "number" and slot >= 1 and slot <= NUM_SAVE_SLOTS)

    local handle = file.Open(get_slot_path(slot), "rb", "DATA")
    if not handle then return nil end

    local ver = handle:ReadULong()
    if ver ~= SAVEGAME_VERSION then return nil end

    local out = {
        flags = handle:ReadULong(),
        time = handle:ReadULong(),
        mapname = handle:Read( handle:ReadByte() ),
        levelname = handle:Read( handle:ReadByte() ),
    }

    handle:Close()
    return out

end

function savegame_slot_exists(slot)

    assert(type(slot) == "number" and slot >= 1 and slot <= NUM_SAVE_SLOTS)

    local handle = file.Open(get_slot_path(slot), "rb", "DATA")
    if not handle then return false end

    local ver = handle:ReadULong()
    if ver ~= SAVEGAME_VERSION then return false end

    handle:Close()
    return true

end

function savegame_load_slot(slot)

    assert(type(slot) == "number" and slot >= 1 and slot <= NUM_SAVE_SLOTS)

    local handle = file.Open(get_slot_path(slot), "rb", "DATA")
    if not handle then return nil end

    local ret = loadgame_from_binary( handle:Read() )

    handle:Close()
    return ret

end

function savegame_save_slot(slot, add_flags)

    assert(type(slot) == "number" and slot >= 1 and slot <= NUM_SAVE_SLOTS)

    local flags = bit.bor(
        SAVEF_PLAYERPERSIST, 
        SAVEF_LEVELSTATE, 
        SAVEF_SESSION, 
        add_flags or 0)

    local data = savegame_to_binary(flags)

    file.Write("quake2/saves/q2_sav" .. slot .. ".dat", data)

    update_saveinfo(slot)

end

for i=1, NUM_SAVE_SLOTS do update_saveinfo(i) end

--[[local held_ent = nil
concommand.Add("q2_save_ent", function(p,c,a)

    local ent = p:GetEyeTrace().Entity
    if not IsValid(ent) then return end

    held_ent = savegame_to_binary(SAVEF_DEFAULT, ent)

end)

concommand.Add("q2_load_ent", function(p,c,a)

    if held_ent == nil then return end

    local tr = p:GetEyeTrace()

    local spawned = loadgame_from_binary(held_ent)
    for _,v in ipairs(spawned) do
        local mins, maxs = v:GetCollisionBounds()
        v:QSetPos((tr.HitPos - mins) + Vector(0,0,16))
        v:QDropToFloor()
    end

end)

concommand.Add("q2_remove_all_ents", function(p,c,a)

    for _,v in ipairs(level.entities) do

        if not IsValid(v) then continue end
        if v:GetClass() == "q2_base_entity" then continue end
        if not v.IsQuake2 or v.IsWeaponEntity then continue end
        v:Remove()

    end

end)

concommand.Add("q2_checkpoint", function(p,c,a)

    print("Saved checkpoint")
    level.save_checkpoint = savegame_to_binary(
        bit.bor(SAVEF_PLAYERPERSIST, 
            SAVEF_PLAYERTRANSFORMS, 
            SAVEF_LEVELSTATE)
    )

    file.Write("q2_checkpoint.dat", level.save_checkpoint)

end)]]