module("quake2", package.seeall)

if CLIENT then return end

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