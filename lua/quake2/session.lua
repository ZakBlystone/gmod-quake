module("quake2", package.seeall)

local default_session = {
    skill = SKILL_HARDPLUS,--SKILL_HARDPLUS,
    deathmatch = 0,
    coop = 0,
    singleplayer = 0,
    dmflags = 0,
    coop_pickup_weapons = 0,
    disable_computer = false,
    serverflags = 0x0,
    spawnpoint = nil,
    helpmessage1 = nil,
    helpmessage2 = nil,
    map_states = {},
}

current_session = current_session or table.Copy(default_session)

function session_get()

    return current_session

end

function session_reset()

    file.Delete("quake2/session.txt", "DATA")

    current_session = table.Copy(default_session)

end

local function convert_pers_for_save(t, k)
    if k == "weapon" or k == "lastweapon" then
        t[k] = t[k] and t[k].index or -1
    end
end

local function convert_pers_from_save(t, k)
    if k == "weapon" or k == "lastweapon" then
        if t[k] ~= -1 then
            t[k] = item_get_by_index(t[k])
        end
    end
end

function session_save_mapstate()

    local session = session_get()
    local binary = savegame_to_binary(SAVEF_LEVELSTATE)
    local compress = util.Compress(binary)
    local base64 = util.Base64Encode(compress)
    session.map_states[level.real_mapname] = base64

end

function session_load_mapstate()

    local session = session_get()
    local map_state = session.map_states[level.real_mapname]
    if map_state then
        local decode = util.Base64Decode(map_state)
        local decompress = util.Decompress(decode)
        loadgame_from_binary(decompress)
    end

end

function session_write_str(write_persist)

    if CLIENT then return end

    local session = session_get()

    if write_persist then
        session.pers = {}

        for _, ply in ipairs(level.players) do
            local steam = util.SteamIDFrom64( ply:SteamID64() )
            ply.client.pers.health = ply:Health()
            ply.client.pers.max_health = ply:GetMaxHealth()
            local t = table.Copy(ply.client.pers)
            for k,v in pairs(t) do convert_pers_for_save(t, k) end
            session.pers[steam] = t
        end
    else
        session.pers = nil
    end

    session.helpmessage1 = level.helpmessage1
    session.helpmessage2 = level.helpmessage2

    local str = util.TableToJSON(current_session, true)

    session.pers = nil

    return str

end

function session_write(write_persist)

    if CLIENT then return end

    local str = session_write_str( write_persist )
    local f = file.Open("quake2/session.txt", "w", "DATA")
    assert(f)

    f:Write( str )
    f:Close()

end

function session_read_str( str )

    local session = session_get()
    local loaded = util.JSONToTable( str )

    print("***loaded session data")

    for k,v in pairs(loaded) do
        session[k] = loaded[k]
    end
    session.pers = loaded.pers

    for _,v in pairs(session.pers or {}) do
        for k in pairs(v) do convert_pers_from_save(v, k) end
    end

    level.helpmessage1 = session.helpmessage1 or ""
    level.helpmessage2 = session.helpmessage2 or ""

    if game.MaxPlayers() > 1 then
        MsgC(Color(0,255,255), "Enable CO-OP\n")
        session.coop = 1
        session.coop_pickup_weapons = 1
    end

end

function session_read()

    if CLIENT then return end

    local f = file.Open("quake2/session.txt", "r", "DATA")
    if f == nil then print("no session to load") return end

    session_read_str( f:Read() )

    f:Close()

end

concommand.Add("q2_session_write", function()
    session_write(true)
end)

concommand.Add("q2_session_read", function()
    session_read()
end)

concommand.Add("q2_session_reset", function()
    session_reset()
end)