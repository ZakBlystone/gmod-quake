module("quake2", package.seeall)

cvar_contents_probe = CreateConVar("q2_debug_contents_probe", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_hull_trace_probe = CreateConVar("q2_debug_hull_probe", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_locate_ents = CreateConVar("q2_debug_locate_ents", "", FCVAR_ARCHIVE + FCVAR_REPLICATED)

cvar_level_pause = CreateConVar("q2_level_pause", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)
cvar_level_debugpvs = CreateConVar("q2_debug_pvs", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED)

local FRAMETIME = 1/10
local DEBUG_TOOL_HULL_PROBE = 0

local SYNC_ORIGIN = 0x1
local SYNC_OLDORIGIN = 0x2
local SYNC_ANGLES = 0x4
local SYNC_FRAME = 0x8
local SYNC_EVENT = 0x10
local SYNC_FULL = 0x20
local SYNC_NUMBITS = 6

local function compute_tick_rate(n)

    if math.abs(n - math.Round(n)) > 0.1 then
        return math.Truncate(n, 0)
    else
        return math.Round(n)
    end

end

local function calculate_best_tickrate()

    local b = math.huge
    for i=1, level.n_tick_rate do
        local c = math.floor(level.n_tick_rate / i)
        local s = math.abs(level.virtual_tickrate - c)
        if s < b then  b = s  level.tick_every = i  end
    end

end

function level_init_time()


    -- the 'quake2' addon runs a 10hz 'virtual' simulation
    -- this creates an interesting problem because source's default tickrate is 66
    -- if we try to cram 10 ticks into 66, they don't line up evenly.
    -- the first virtual tick won't happen exactly on the 6th engine tick,
    -- it happens on the 6.6th engine tick, or rather, between ticks.

    -- this approach breaks moving brush entities, 
    -- the source engine is not perfectly in sync with the 10hz virtual simulation.

    -- to solve this, we determine a divisible virtual tickrate that fits nicely into
    -- whatever -tick_rate is set to, then we adjust the engine timescale to compensate.

    -- for example: if the engine tickrate is set to 66 ticks,
    -- we can fit 11 virtual ticks comfortably (1 virtual tick every 6 ticks)
    -- each virtual tick occurs on a real engine tick.

    -- then we adjust the server timescale to compensate for the added tick
    -- 10 virtual ticks / 11 compensated ticks, giving us a timescale of 0.909~

    -- finally we compute level.relative_time_correction 
    -- this value represents how much virtual time passes in a second of real-time
    -- we use this to feed correct brush-entity velocity values into the source engine


    -- Virtual tickrate multiplier (experimental)
    level.rate_mult = 1

    -- Actual 'tick_rate' config for the server
    level.n_tick_rate = compute_tick_rate(1 / engine.TickInterval())

    -- Virtual tickrate for quake2 simulation
    level.virtual_tickrate = 10 * level.rate_mult

    -- Virtual tick happens every N engine ticks
    level.tick_every = 10

    -- Determine the best tick-interval which most closely matches 10hz
    calculate_best_tickrate()

    -- Compensated tickrate to sync up with engine tickrate
    -- Or rather, how many virtual ticks happen in a second
    level.comp_tickrate = math.floor(level.n_tick_rate / level.tick_every)

    -- How long a virtual frame is in seconds (server)
    level.frametime = 1 / level.virtual_tickrate

    -- Ratio between synced tickrate and virtual tickrate for velocity correction
    local tickrate = 1 / (engine.TickInterval() * level.tick_every * level.virtual_tickrate)
    level.relative_time_correction = (tickrate)
    
    -- How long a virtual frame is in seconds (client)
    level.client_frametime = 1/level.comp_tickrate

    -- How long a virtual frame is in milliseconds (client)
    level.client_frametime_ms = level.client_frametime * 1000

    -- Timescale compensation from game
    level.game_timescale = (level.virtual_tickrate/(level.n_tick_rate / level.tick_every))

    -- Timescale from convar
    level.host_timescale = GetConVar( "host_timescale" ):GetFloat()

    if SERVER then
        game.SetTimeScale( level.game_timescale )

        local color = Color(30,255,180)
        MsgC(color, "************ Q2 Tick Info: ************\n")
        MsgC(color, " - tick_rate: " .. level.n_tick_rate .. "\n")
        MsgC(color, " - tick_every: " .. level.tick_every .. "\n")
        MsgC(color, " - comp_tickrate: " .. level.comp_tickrate .. "\n")
        MsgC(color, " - virtual_tickrate: " .. level.virtual_tickrate .. "\n")
        MsgC(color, " - frametime: " .. level.frametime .. "\n")
        MsgC(color, " - client_frametime: " .. level.client_frametime .. "\n")
        MsgC(color, " - client_frametime_ms: " .. level.client_frametime_ms .. "\n")
        MsgC(color, " - relative_correction: " .. level.relative_time_correction .. "\n")
        MsgC(color, " - game_timescale: " .. level.game_timescale .. "\n")
        MsgC(color, " - host_timescale: " .. level.host_timescale .. "\n")
        MsgC(color, "***************************************\n")

    end

end

if SERVER then

    resource.AddFile( "models/quake2/hitbox_monster.mdl" )

    util.AddNetworkString("q2_level_sync")
    util.AddNetworkString("q2_level_reset")
    util.AddNetworkString("q2_level_lightstyle")
    util.AddNetworkString("q2_level_debug")
    util.AddNetworkString("q2_level_new_entity")

    local psh_table = {}
    for i=1, 2048 do psh_table[i] = {} end

    level = level or {
        sight_client = nil,
        sight_entity_framenum = 0,
        sound_entity_framenum = 0,
        sound2_entity_framenum = 0,
        sight_entity = nil,
        framenum = 0,
        sound_entity = nil,
        sound2_entity = nil,
        time = 0,
        loop_safe = 0,
        total_secrets = 0,
        found_secrets = 0,
        total_goals = 0,
        found_goals = 0,
        total_monsters = 0,
        killed_monsters = 0,
        current_entity = nil,
        mapname = game.GetMap(),
        intermissiontime = 0,
        exitintermission = false,
        intermission_origin = Vector(),
        intermission_angle = Vector(),
        timers = {},
        pause = false, --pause all level logic
        helpmessage1 = "",
        helpmessage2 = "",
        helpchanged = 0,
        level_name = game.GetMap(),
        noise_table = {},
        entities = {},
        entity_index = {},
        players = {},
        waiting_players = {},
        initial_player_group_ready = false,
        npcs = {},
        power_cubes = 0,
        pushable_table = psh_table,
        edict_data = {},
        real_mapname = game.GetMap(),
    }

    level_init_time()

    local function alloc_waiting_player(userid, name)

        local wp = level.waiting_players
        for _,v in ipairs(wp) do
            if v.userid == userid then return end -- already in waiting table
        end

        wp[#wp+1] = {
            userid = userid,
            name = name,
        }

        return wp[#wp]

    end

    hook.Add("ClientSignOnStateChanged", "q2_player_signon", function(userid, oldstate, newstate)
    
        MsgC(Color(0,255,255), "SIGNON_STATE: " .. tostring(userid) .. " " .. tostring(oldstate) .. " -> " .. tostring(newstate) .. "\n")
        if oldstate == SIGNONSTATE_CHANGELEVEL and newstate == SIGNONSTATE_CONNECTED then

            alloc_waiting_player(userid)
            MsgC(Color(255,0,0), "NEW WAITING CONNECTED-PLAYER: " .. tostring(userid) .. "\n")
    
            if not level.initial_player_group_ready then
                MsgC(Color(255,0,0), "Waiting for " .. #level.waiting_players .. " player(s)\n")
            end

        end

    end)

    gameevent.Listen("player_connect")
    hook.Add("player_connect", "q2_player_connect", function(data)

        alloc_waiting_player(data.userid, data.name)
        MsgC(Color(255,0,0), "NEW WAITING PLAYER: " .. tostring(data.name) .. " : " .. tostring(data.userid) .. "\n")

        if not level.initial_player_group_ready then
            MsgC(Color(255,0,0), "Waiting for " .. #level.waiting_players .. " player(s)\n")
        end

    end)

    gameevent.Listen("player_disconnect")
    hook.Add("player_disconnect", "q2_player_disconnect", function(data)

        local wp = level.waiting_players
        for i=#wp, 1, -1 do
            if wp[i].userid == data.userid then
                MsgC(Color(255,0,0), "DISCONNECT WAITING PLAYER: " .. tostring(data.name) .. " : " .. tostring(data.userid) .. "\n")
                table.remove(wp, i)
            end
        end

        local ply = Player(data.userid)
        if IsValid(ply) then
            level_free_player(ply)
        end

        if not level.initial_player_group_ready then
            MsgC(Color(255,0,0), "Waiting for " .. #level.waiting_players .. " player(s)\n")
        end

    end)

    gameevent.Listen("player_activate")
    hook.Add("player_activate", "q2_player_activate", function(data)

        local wp = level.waiting_players
        for i=#wp, 1, -1 do
            if wp[i].userid == data.userid then
                print("ACTIVATED WAITING PLAYER: " .. tostring(data.name) .. " : " .. tostring(data.userid))
                table.remove(wp, i)
                --level_init_player( Player(data.userid) )
                level_spawn_player( Player(data.userid) )
            end
        end

    end)

    function level_check_players_ready()

        if level.initial_player_group_ready then return true end

        local player_count = player.GetCount()
        if player_count == 0 then return false end

        local wp = level.waiting_players
        if #wp == 0 and #level.players == player_count then
            MsgC(Color(0,255,0), "All players in group have connected, start game!\n")
            level.initial_player_group_ready = true
            level.force_full_sync = true
            return true
        end
        return false

    end

    concommand.Add("q2_level_step", function()
        level.step = true
    end)

    function level_select_spawn( ply, transition )

        local valid_spawns = {}
        local is_first_player = (ply:EntIndex() == 1)
        if is_first_player then print( tostring(ply) .. " IS FIRST!" ) end

        local session = session_get()
        local session_spawn = session.spawnpoint
        if session_spawn then

            print("session spawnpoint is: " .. session_spawn)

            if session.deathmatch == 0 then

                for ent in G_Find("targetname", session_spawn) do
                    if ent.classname == "q2_info_player_start" then
                        return ent
                    end
                end

            end

            if session.coop ~= 0 then

                for ent in G_Find("targetname", session_spawn) do
                    if ent.classname == "q2_info_player_coop" then
                        valid_spawns[#valid_spawns+1] = ent
                    end
                end

            end

            if session.deathmatch ~= 0 then

                for ent in G_Find("targetname", session_spawn) do
                    if ent.classname == "q2_info_player_deathmatch" then
                        valid_spawns[#valid_spawns+1] = ent
                    end
                end

            end

        else

            local spawns = ents.FindByClass("q2_info_player_start")
            local coop_spawns = ents.FindByClass("q2_info_player_coop")
            local dm_spawns = ents.FindByClass("q2_info_player_deathmatch")

            if session.deathmatch == 0 then 
                for _, spot in ipairs(spawns) do
                    if spot.targetname ~= nil then continue end
                    return spot
                end
            end

            if session.coop ~= 0 then
                MsgC(Color(0,255,0), "Add " .. #coop_spawns .. " co-op spawns.\n")
                table.Add(valid_spawns, coop_spawns)
            end

            if session.deathmatch ~= 0 then
                MsgC(Color(0,255,0), "Add " .. #dm_spawns .. " dm spawns.\n")
                table.Add(valid_spawns, dm_spawns)
            end

            for i=#valid_spawns, 1, -1 do
                if valid_spawns[i].targetname ~= nil then
                    table.remove(valid_spawns, i) 
                end
            end

            print("no session spawnpoint")

        end

        if #valid_spawns == 0 then
            local spawns = ents.FindByClass("q2_info_player_start")
            for _, spot in ipairs(spawns) do
                if spot.targetname ~= nil then continue end
                return spot
            end
            if #spawns > 0 then return spawns[#spawns] end
            local spawns = ents.FindByClass("q2_info_player_coop")
            if #spawns > 0 then return spawns[#spawns] end
        end

        MsgC(Color(0,255,255), "Selected from " .. #valid_spawns .. " spawns.\n")
        for i=1, #valid_spawns do
            if GAMEMODE:IsSpawnpointSuitable( ply, valid_spawns[i], false )
            or i == #valid_spawns then
                return valid_spawns[i]
            end
        end

    end

    function level_init()

        print("***LEVEL INIT***")

        local tg = ents.FindByName("ai_temp_goal")
        if not IsValid(tg) then
            tg = ents.Create("q2_base_entity")
            tg:SetPos(Vector(0,0,0))
            tg:Spawn()
            tg:SetFlagSV(SVF_NOCLIENT)
            level.ai_temp_goal = tg
        end
        level.ai_temp_goal = tg
        level.is_quake2 = #ents.FindByClass("q2_worldspawn") > 0

        G_FindTeams()

        session_load_mapstate()

        -- cannot save checkpoint immediately, entities are still setting up
        level.pending_save_ticks = 4

    end

    function level_precleanup()

        --level.time = 0
        --level.framenum = 0
        level.sight_entity_framenum = 0
        level.sound_entity_framenum = 0
        level.sound2_entity_framenum = 0
        level.sight_entity = nil
        level.sound_entity = nil
        level.sound2_entity = nil
        level.current_entity = nil
        level.total_secrets = 0
        level.found_secrets = 0
        level.total_goals = 0
        level.found_goals = 0
        level.total_monsters = 0
        level.killed_monsters = 0
        level.timers = {}
        level.helpchanged = 0
        level.noise_table = {}
        level.players = player.GetAll()
        level.power_cubes = 0
        level.intermissiontime = 0
        level.exitintermission = false

        for _, ply in ipairs(level.players) do
            ply:SetViewOffset(Vector(0,0,64))
            ply:SetViewOffsetDucked(Vector(0,0,28))
            ply.next_burn = 0
            ply.client.trail = {}
            ply.client.quad_framenum = 0
            ply.client.invincible_framenum = 0
            ply.client.breather_framenum = 0
            ply.client.enviro_framenum = 0
            ply.client.silencer_shots = 0
            ply.pain_debounce_time = 0
        end

    end

    function level_postcleanup()

        local tg = ents.FindByName("ai_temp_goal")
        if not IsValid(tg) then
            tg = ents.Create("q2_base_entity")
            tg:SetPos(Vector(0,0,0))
            tg:Spawn()
            tg:SetFlagSV(SVF_NOCLIENT)
            level.ai_temp_goal = tg
        end
        level.ai_temp_goal = tg

        G_FindTeams()

        net.Start("q2_level_reset")
        net.Broadcast()

    end

    local pending_lightstyle_transmit = false
    local lightstyle_cache = {}
    local indent = 0
    local t_idx = 0

    function level_update_lightstyle(style, str)

        if style == nil then pending_lightstyle_transmit = true return end
        if lightstyle_cache[style] ~= str then

            lightstyle_cache[style] = str

            engine.LightStyle(style, str)
            pending_lightstyle_transmit = true

        end

    end

    function level_timer(time, ent, activator)

        --print( string.rep("\t", indent) .. "CREATE TIMER: " .. tostring(t_idx))

        level.timers[#level.timers+1] = {
            ent = ent,
            activator = activator,
            time = time,
            idx = t_idx,
        }

        t_idx = t_idx + 1

    end

    function loop_safe()
        level.loop_safe = level.loop_safe + 1
        if level.loop_safe > 1000 then
            error("INFINITE LOOP DETECTED!")
        end
    end

    function level_run_think(ent)

        local thinktime = ent.nextthink or 0

        if thinktime <= 0 then return true end
        if thinktime > level.time + 0.001 then return true end

        ent.nextthink = 0

        ent:QThink()
        ent:QPostThink()
        return false
    end

    function level_entity_added(ent)

        assert(ent ~= nil, "Null entity added to level")
        assert(level.entity_index[ent] == nil, "Tried to re-add existing entity to level: " .. tostring(ent))

        local idx = ent:EntIndex()
        ent.index = idx
        level.entities[#level.entities+1] = ent
        level.entity_index[ent] = #level.entities

        level.edict_data[idx] = level.edict_data[idx] or {}
        local ed = level.edict_data[idx]
        ed.prev_origin = ed.prev_origin or Vector()
        ed.prev_angles = ed.prev_angles or Vector()
        ed.prev_velocity = ed.prev_velocity or Vector()
        ed.prev_avelocity = ed.prev_avelocity or Vector()
        ed.prev_frame = ed.prev_frame or 0
        ed.player_pvs = 0
        ed.player_sent = 0
        ed.transmit_state = -1

        ed.prev_frame = ent.frame
        ed.prev_origin:Set(ent.origin or ent:QGetPos())
        ed.prev_angles:Set(ent.angles or Vector(ent:QGetAngles():Unpack()))
        ed.prev_velocity:Set(ent.velocity or ent:GetVelocity())
        ed.prev_avelocity:Set(ent.avelocity or Vector(ent:GetLocalAngularVelocity():Unpack()))

        net.Start("q2_level_new_entity")
        net.WriteUInt(idx, 12)
        net.WriteVector(ed.prev_origin)
        net.WriteAngle(Angle(ed.prev_angles:Unpack()))
        net.WriteUInt(ent.frame or 0, 16)
        net.SendPVS(ed.prev_origin)

        --PrintTable(level.entity_index)

    end

    function level_entity_removed(ent)

        if level.running_frame then 
            MsgC(Color(255,100,100), "WARNING: Entity removed during frame: " .. tostring(ent) .. "!\n") 
        end
        assert(ent ~= nil, "Null entity removed from level")

        local idx = level.entity_index[ent]
        if idx == nil then return end

        table.remove(level.entities, idx)
        level.entity_index[ent] = nil

        for i=idx, #level.entities do
            level.entity_index[level.entities[i]] = i
        end

        for i=1, #level.entities do
            assert(level.entity_index[level.entities[i]] == i, "Entity id messup")
        end
        --table.RemoveByValue(level.entities, ent)

    end

    local pusher_skip_movetypes = {
        [MOVETYPE_PUSH] = true,
        [MOVETYPE_STOP] = true,
        [MOVETYPE_NONE] = true,
        [MOVETYPE_NOCLIP] = true,
    }

    local v_no_angle = Vector()
    local function pre_run_entities()

        local num_pushables = 0
        local psh_table = level.pushable_table

        for k, ply in ipairs(level.players) do
            if not ply:Alive() then continue end
            if ply.movetype == MOVETYPE_NOCLIP then continue end
            num_pushables = num_pushables + 1
            local psh = psh_table[num_pushables]
            psh.origin = ply.origin
            psh.angles = v_no_angle
            psh.ent = ply
            psh.mins = ply.mins
            psh.maxs = ply.maxs
            psh.groundentity = ply.groundentity
            psh.clipmask = 0
            psh.IsItem = false
            psh.IsPlayer = true
            psh.svflags = 0
        end

        for k, ent in ipairs(level.entities) do

            local t = ent:GetTable()
            if not t.IsQuake2 or t.Dormant then continue end
            if not pusher_skip_movetypes[t.movetype] then
                num_pushables = num_pushables + 1
                local psh = psh_table[num_pushables]
                psh.origin = t.origin
                psh.angles = t.angles
                psh.ent = ent
                psh.mins = t.mins
                psh.maxs = t.maxs
                psh.groundentity = t.groundentity
                psh.clipmask = t.clipmask
                psh.IsItem = t.IsItem
                psh.IsPlayer = false
                psh.svflags = t.svflags
            end
            level.num_pushables = num_pushables

            local ed = level.edict_data[t.index]
            ed.prev_origin:Set( t.origin or vec3_origin )
            ed.prev_angles:Set( t.angles or vec3_origin )
            ed.prev_velocity:Set( t.velocity or vec3_origin )
            ed.prev_avelocity:Set( t.avelocity or vec3_origin )
            ed.prev_frame = t.frame

            if t.movetype ~= MOVETYPE_NONE and not t.PhysVirtual then
                t.origin:Set(ent:QGetPos())
            end

            if t.QPreFrame then t.QPreFrame(ent) end

        end

    end

    local t_angle = Angle()
    local function post_run_entities()

        for k, ent in ipairs(level.entities) do

            local t = ent:GetTable()
            if not t.IsQuake2 or t.Dormant then continue end
            if t.IsWeaponEntity then continue end

            local ed = level.edict_data[t.index]
            if t.movetype ~= MOVETYPE_NONE then
                if not t.PhysVirtual then
                    if t.origin ~= ed.prev_origin then ent:QSetPos(t.origin) end
                    if t.angles ~= ed.prev_angles then
                        --t_angle:SetUnpacked(t.angles:Unpack())
                        --ent:QSetAngles(t_angle) 
                    end
                end
            end

            if t.QPostFrame then t.QPostFrame(ent) end

            local new_transmit = ent:UpdateTransmitState(ent)
            if new_transmit ~= ed.transmit_state then
                ed.transmit_state = new_transmit
                ent:AddEFlags( EFL_FORCE_CHECK_TRANSMIT )
            end

            ed.player_pvs_prev = ed.player_pvs
            ed.player_pvs = 0
            for i, ply in ipairs(level.players) do

                if ply:TestPVS( ent ) then
                    local pl_bit = bit.lshift(1, i-1)
                    ed.player_pvs = bit.bor(ed.player_pvs, pl_bit)
                end

            end

        end

    end

    cvar_debug_allthink = CreateConVar("q2_debug_thinkall", "1", FCVAR_ARCHIVE)
    cvar_debug_genericthink = CreateConVar("q2_debug_thinkgeneric", "1", FCVAR_ARCHIVE)
    cvar_debug_stepthink = CreateConVar("q2_debug_thinkstep", "1", FCVAR_ARCHIVE)
    cvar_debug_pusherthink = CreateConVar("q2_debug_thinkpusher", "1", FCVAR_ARCHIVE)
    cvar_debug_tossthink = CreateConVar("q2_debug_thinktoss", "1", FCVAR_ARCHIVE)

    local function level_run_entity(ent)

        if not cvar_debug_allthink:GetBool() then return end

        local t = ent:GetTable()

        level.current_entity = ent

        if t.prethink then t.prethink(ent) end

        if t.event ~= EV_NONE then
            t.event = EV_NONE
        end

        if t.movetype == MOVETYPE_PUSH or t.movetype == MOVETYPE_STOP then
            if cvar_debug_pusherthink:GetBool() then phys_pusher(ent) end
        elseif t.movetype == MOVETYPE_BOUNCE or t.movetype == MOVETYPE_FLYMISSILE or t.movetype == MOVETYPE_TOSS then
            if cvar_debug_tossthink:GetBool() then phys_toss(ent) end
        elseif t.movetype == MOVETYPE_STEP then
            if cvar_debug_stepthink:GetBool() then phys_step(ent) end
        else
            if cvar_debug_genericthink:GetBool() then level_run_think(ent) end
        end

    end

    --TODO: need to write this into a file so it is preserved across levels
    local function level_make_persist(ply)

        local blaster = item_find("blaster")

        local t = {
            netname = ply:Nick(),
            hand = 0,
            connected = true,
            health = 100,
            max_health = 100,
            savedFlags = 0,

            selected_item = 0,
            inventory = {},

            max_bullets = 200,
            max_shells = 100,
            max_rockets = 50,
            max_grenades = 50,
            max_cells = 200,
            max_slugs = 50,

            weapon = blaster,
            lastweapon = nil,

            power_cubes = 0,
            score = 0,

            game_helpchanged = 0,
            helpchanged = 0,

            spectator = false,
        }

        for i=1, 256 do t.inventory[i] = 0 end

        return t

    end

    function level_init_player_session(ply)

        local session = session_get()
        if session.pers then
            local steam = util.SteamIDFrom64( ply:SteamID64() )
            ply.client.pers = session.pers[steam] or ply.client.pers
            ply.client.resp.coop_respawn = table.Copy(ply.client.pers)
        end

    end

    function level_init_player(ply, transition)

        --ply:SetHull( Vector(-16,-16,0), Vector(16,16,32) )
        ply:ResetHull()

        local prev_state = nil
        if ply.client then
            prev_state = ply.client.ps
        end

        ply.client = {
            ps = playerstate_make(),
            old_ps = playerstate_make(),
            ping = ply:Ping(),
            pers = level_make_persist(ply),
            resp = {
                coop_respawn = level_make_persist(ply),
                enterframe = 0,
                score = 0,
                cmd_angles = Angle(0,0,0),
                spectator = false,
            },
            --pmove_state_t old_pmove

            showscores = false,
            showinventory = false,
            showhelp = false,
            showhelpicon = false,

            ammo_index = 0,

            buttons = 0,
            oldbuttons = 0,
            latched_buttons = 0,

            weapon_thunk = false,
            newweapon = nil,

            damage_armor = 0,
            damage_parmor = 0,
            damage_blood = 0,
            damage_knockback = 0,
            damage_from = Vector(0,0,0),

            killer_yaw = 0,
            weaponstate = WEAPON_READY,
            kick_angles = Angle(0,0,0),
            kick_origin = Vector(0,0,0),
            v_dmg_roll = 0,
            v_dmg_pitch = 0,
            v_dmg_time = 0,
            fall_time = 0,
            fall_value = 0,
            damage_alpha = 0,
            bonus_alpha = 0,
            damage_blend = Vector(0,0,0),
            v_angle = Angle(0,0,0),
            bobtime = 0,
            oldviewangles = Angle(0,0,0),
            oldvelocity = Vector(0,0,0),

            next_drown_time = 0,
            old_waterlevel = 0,
            breather_sound = 0,

            machinegun_shots = 0,

            anim_end = 0,
            anim_priority = 0,
            anim_duck = false,
            anim_run = false,

            quad_framenum = 0,
            invincible_framenum = 0,
            breather_framenum = 0,
            enviro_framenum = 0,

            grenade_blew_up = false,
            grenade_time = 0,
            silencer_shots = 0,
            weapon_sound = 0,

            pickup_msg_time = 0,
        }

        if prev_state ~= nil then
            playerstate_copyinto(prev_state, ply.client.old_ps) 
        end

        if not table.HasValue(level.players, ply) then
            level.players[#level.players+1] = ply
        end

        level_init_player_session(ply)

    end

    function level_kill_player( ply, attacker, dmg )

        if not ply.client then return end

        local cl = ply.client
        cl.quad_framenum = 0
        cl.invincible_framenum = 0
        cl.breather_framenum = 0
        cl.enviro_framenum = 0
        cl.silencer_shots = 0
        ply.flags = bit.band(ply.flags or 0, bit.bnot(FL_POWER_ARMOR))

    end 

    local cvar_force_coop_respawn = CreateConVar(
        "q2_force_coop_respawn", "0", FCVAR_ARCHIVE)

    function level_player_death_think(ply)

        if session_get().coop == 0 and not cvar_force_coop_respawn:GetBool() then 
            
            if (ply.NextSpawnTime or 0) > CurTime() then return end
            return false
        end
        return true

    end

    function level_load_game(slot)

        local info = savegame_slot_getinfo(slot)
        if info.mapname ~= level.real_mapname then
            file.Write("quake2/load_slot.txt", tostring(slot))
            gmod.sv_execute_map_switch(info.mapname, true)
            return
        end

        local already_spawned = false
        if savegame_slot_exists(slot) then
            for _,v in ipairs(level.players) do
                v:RemoveAllItems()
            end
            local res = savegame_load_slot(slot)
            if res and bit.band(res.flags, SAVEF_PLAYERS) ~= 0 then
                already_spawned = true
            end
        end

        if not already_spawned then
            for _,v in ipairs(level.players) do
                v:Spawn()
            end
        end

        level.force_full_sync = true

    end

    function level_save_game(slot)

        savegame_save_slot(slot, SAVEF_PLAYERTRANSFORMS)

    end

    function level_spawn_player(ply, transition)

        for _, w in ipairs(level.waiting_players) do
            if w.userid == ply:UserID() then print("InitialSpawn must wait for player to activate") return end
        end

        print("SPAWNING PLAYER: " .. tostring(ply))
        if not ply.client then
            level_init_player(ply, transition)
        end

        ply.velocity = ply.velocity or Vector()
        ply.velocity:Mul(0)
        ply.client.oldvelocity:Mul(0)

        if session_get().deathmatch == 1 then
            ply.client.pers = level_make_persist(ply)
        elseif session_get().coop == 1 then
            ply.client.pers = table.Copy(ply.client.resp.coop_respawn)
        end

        if ply.loaded_pers ~= nil then
            ply.client.pers = ply.loaded_pers
            ply.loaded_pers = nil
        end

        ply:SetHealth(ply.loaded_health or ply.client.pers.health)
        ply:SetMaxHealth(ply.client.pers.max_health)

        ply.loaded_health = nil

        ply:Give("q2_weapon_blaster")

        for _, swep in ipairs(weapons.GetList()) do
            if swep.Base == "q2_base_weapon" then
                --print("check q2 weapon: " .. swep.ClassName .. " : " .. tostring(swep.ItemIndex))
                if (ply.client.pers.inventory[swep.ItemIndex] or 0) >= 1 then
                    --print("player has it, give it")
                    ply:Give(swep.ClassName)
                else
                    --print("player does not have it")
                end
                if ply.client.pers.weapon then
                    --print("active weapon is : " .. ply.client.pers.weapon.index)
                    if ply.client.pers.weapon.index == swep.ItemIndex then
                        ply:SelectWeapon(swep.ClassName)
                    end
                end
            end
        end

        ply.client.trail = {}

    end

    local function add_trail(ply)

        local trail = ply.client.trail

        if #trail > 8 then
            table.remove(trail, 1)
        end

        trail[#trail+1] = {
            angle = ply:GetAngles(),
            pos = ply.origin + Vector(0,0,24),
            viewheight = ply.viewheight,
            timestamp = level.time,
        }
        return trail[#trail]

    end

    local function level_run_player(ply)

        --TODO: temporary lava burning
        if not IsValid(ply) then return end
        
        ply.ping = ply:Ping()

        G_TouchTriggers( ply )

        local trail = ply.client.trail
        if #trail == 0 then
            add_trail(ply)
        else
            if not ai_visible(ply, trail[#trail]) then
                add_trail(ply)
            end
        end

        --[[for i=1, #trail-1 do
            debugoverlay.Line(trail[i].pos, trail[i+1].pos, 0.2, Color(80,255,180))
        end]]

    end

    local function level_alloc_noise( ply, type )

        local noise = ents.Create("q2_base_entity")
        noise.spawnflags = type
        noise:SetName("player_noise")
        noise:SetOwner( ply )
        noise:Spawn()
        noise:SetFlagSV(SVF_NOCLIENT)

        level.noise_table[#level.noise_table+1] = noise
        return noise

    end

    local laser_classname = "q2_target_laser"
    local speaker_classname = "q2_target_speaker"
    local function level_sync_send_entity(t, ed, pl_bit, full)

        local sync_bits = 0
        if full then sync_bits = bit.bor(sync_bits, SYNC_FULL) end
        if t.classname == laser_classname then sync_bits = bit.bor(sync_bits, SYNC_OLDORIGIN) end
        if t.origin ~= ed.prev_origin or full then sync_bits = bit.bor(sync_bits, SYNC_ORIGIN) end
        if t.angles ~= ed.prev_angles or full then sync_bits = bit.bor(sync_bits, SYNC_ANGLES) end
        if t.frame ~= ed.prev_frame or full then sync_bits = bit.bor(sync_bits, SYNC_FRAME) end
        if t.event ~= EV_NONE then sync_bits = bit.bor(sync_bits, SYNC_EVENT) end

        local is_new = bit.band(ed.player_sent or 0, pl_bit) == 0
        if is_new then sync_bits = 0xFFFF end
        if sync_bits ~= 0 then
            ed.player_sent = bit.bor(ed.player_sent or 0, pl_bit)
            net.WriteBit(true)
            net.WriteUInt(sync_bits, SYNC_NUMBITS)
            net.WriteUInt(t.index, 12)

            if bit.band(sync_bits, SYNC_ORIGIN) ~= 0 then
                net.WriteVector(t.origin)
                if full or bit.band(sync_bits, SYNC_OLDORIGIN) ~= 0 then 
                    net.WriteVector(ed.prev_origin) 
                end
            end

            if bit.band(sync_bits, SYNC_ANGLES) ~= 0 then
                net.WriteAngle(Angle(t.angles:Unpack()))
                if full then net.WriteAngle(Angle(ed.prev_angles:Unpack())) end
            end

            if bit.band(sync_bits, SYNC_FRAME) ~= 0 then
                net.WriteUInt(t.frame, 16)
                if full then net.WriteUInt(ed.prev_frame, 16)end
            end

            if bit.band(sync_bits, SYNC_EVENT) ~= 0 then
                net.WriteUInt(t.event, 8)
            end
        else
            if t.classname ~= speaker_classname then
                net.WriteBit(true)
                net.WriteUInt(0, SYNC_NUMBITS)
                net.WriteUInt(t.index, 12)
            end
        end

        return sync_bits

    end

    function level_run_frame()

        level.trace_gc_cost = 0
        level.running_frame = true
        if level.profile then FProfiler.start() end

        level.frame_gc = collectgarbage("count")

        --local players = player.GetAll()

        --level.players = players

        if (level.pause or cvar_level_pause:GetBool()) and not level.step then 
            net.Start("q2_level_sync")
            net.WriteUInt( collectgarbage("count") * 1024, 32 )
            net.WriteInt( (collectgarbage("count") - level.frame_gc) * 1024, 32 )
            net.WriteUInt( level.trace_gc_cost, 32 )
            net.WriteUInt( level.framenum, 32 )
            net.Broadcast()
            if level.profile then FProfiler.stop() level.profile = false end
            level.running_frame = false
            return 
        end
        level.step = false

        if level.pending_save_ticks then
            level.pending_save_ticks = level.pending_save_ticks - 1
            if level.pending_save_ticks <= 0 then
                print("***SAVING CHECKPOINT***")
                savegame_save_slot(SAVE_SLOT_CHECKPOINT)
                level.pending_save_ticks = nil

                local slot = file.Read("quake2/load_slot.txt", "DATA")
                if slot then
                    file.Delete("quake2/load_slot.txt", "DATA")
                    slot = tonumber(slot)
                    level_load_game(slot)
                end
            end
        end


        if pending_lightstyle_transmit then
            print("Transmit updated lightstyles")
            net.Start("q2_level_lightstyle")
            net.Broadcast()
            pending_lightstyle_transmit = false
        end

        --print("NUM TIMERS: " .. tostring(#level.timers))

        for i=#level.timers, 1, -1 do
            local t = level.timers[i]
            if t.time <= level.time then
                --print(string.rep("\t", indent) .. "EXEC TIMER[" .. i .. "]: " .. tostring(t.idx))
                --indent = indent + 1
                --t.func()
                G_UseTargets(t.ent, t.activator, true)
                --indent = indent - 1
                table.remove(level.timers,i)
            else
                --print("remain: " .. t.idx .. " " .. t.time - level.time)
            end
        end

        level.loop_safe = 0

        level.framenum = level.framenum + 1
        level.time = level.framenum * level.frametime

        for _,v in ipairs(level.npcs) do
            local off = v:GetViewOffset()
            v.origin = v:GetPos()
            v.absmin, v.absmax = v:WorldSpaceAABB()
            v.mins, v.maxs = v:GetCollisionBounds()
            v.size = v.maxs - v.mins
            v.velocity = v:GetVelocity()
            v.viewheight = off.z / 2
            v.health = v:Health()
            v.takedamage = DAMAGE_YES
            v.groundentity = v:GetGroundEntity()
        end

        for _,v in ipairs(level.players) do
            local off = v:GetViewOffset()
            if v:Crouching() then off = v:GetViewOffsetDucked() end

            if v.client then
                v.client.oldvelocity:Set( v.velocity or Vector() )
                v.client.oldgroundentity = v.groundentity
                v.client.old_waterlevel = v.waterlevel or 0
            end
            v.__old_velocity = v:GetVelocity()
            v.origin = v:GetPos()
            v.absmin, v.absmax = v:WorldSpaceAABB()
            v.mins, v.maxs = v:GetCollisionBounds()
            v.size = v.maxs - v.mins
            v.velocity = v:GetVelocity()
            v.viewheight = off.z
            v.health = v:Health()
            v.takedamage = DAMAGE_YES
            v.groundentity = v:GetGroundEntity()
            v.show_hostile = v.show_hostile or 0
            v.movetype = MOVETYPE_WALK
            if v:GetMoveType() == _G.MOVETYPE_NOCLIP then
                v.movetype = MOVETYPE_NOCLIP
            end

            v.deadflag = DEAD_NO
            v.mass = 200
            v.flags = v.flags or 0
            v.air_finished = v.air_finished or 0
            v.waterlevel = v:WaterLevel()
            v.pain_debounce_time = v.pain_debounce_time or 0
            v.dmg = v.dmg or 0
            if not IsValid(v.mynoise) then 
                v.mynoise = level_alloc_noise(v, PLAYER_NOISE_SELF) 
            end

            if not IsValid(v.mynoise2) then 
                v.mynoise2 = level_alloc_noise(v, PLAYER_NOISE_IMPACT) 
            end
            v.next_health_tick = v.next_health_tick or 0
            if v.next_health_tick <= level.time then
                if v:Health() > v:GetMaxHealth() then
                    v:SetHealth(v:Health() - 1)
                end
                v.next_health_tick = level.time + 1
            end
            --v.client.ps.stats[STAT_HEALTH_ICON] = gi.imageindex("i_health")
            --v.client.ps.stats[STAT_HEALTH] = v:Health()
            --v.client.ps.stats[STAT_PICKUP_ICON] = 0
            --v.client.ps.stats[STAT_PICKUP_STRING] = CS_ITEMS + 2

            level_run_player(v)
        end

        ai_set_sight_client()

        local perfbyclass = nil
        if level.perf then
            perfbyclass = {}
            level.perf = false
        end

        pre_run_entities()
        for _,v in ipairs(level.entities) do
            if not v.IsQuake2 or v.Dormant then continue end
            if HasFlagSV(v, SVF_MONSTER) then ai_debug_update(v) end

            local pre_gc, post_gc
            local pre_time, post_time
            if perfbyclass then pre_gc = collectgarbage("count") end
            if perfbyclass then pre_time = SysTime() end
            level_run_entity(v)
            if perfbyclass then 
                post_time = SysTime()
                post_gc = collectgarbage("count")
                local cname, t = v:GetClass(), nil
                perfbyclass[cname] = perfbyclass[cname] or {num = 0, gc = 0, time = 0} 
                t = perfbyclass[cname]
                t.num = t.num + 1
                t.gc = t.gc + (post_gc - pre_gc)
                t.time = t.time + (post_time - pre_time) * 1000
            end
        end
        post_run_entities()

        if perfbyclass then
            local sorted = {}
            for k,v in pairs(perfbyclass) do
                sorted[#sorted+1] = {
                    classname = k,
                    num = v.num,
                    gckb = v.gc*1024,
                    time = v.time,
                }
            end
            table.sort(sorted, function(a,b) return a.gckb > b.gckb end)
            for k,v in ipairs(sorted) do
                MsgC(Color(255,180,100), ("-- %i. %s x %i : %0.1fb [%0.1fb]\n"):format(k, v.classname, v.num, v.gckb, v.gckb / v.num))
            end
            table.sort(sorted, function(a,b) return a.time > b.time end)
            for k,v in ipairs(sorted) do
                MsgC(Color(100,180,255), ("-- %i. %s x %i : %0.3fms [%0.3fms]\n"):format(k, v.classname, v.num, v.time, v.time / v.num))
            end
        end

        for _,v in ipairs(level.players) do
            if v.velocity ~= v.__old_velocity then
                v:SetVelocity(v.velocity - v.__old_velocity)
                print("Player Pushed: ", tostring(v.velocity))
            end

            ClientEndServerFrame(v)
        end

        local band = bit.band
        local k = #level.players
        for i=1, k do
            net.Start("q2_message")
            net.WriteUInt(svc_playerinfo, 8)
            local ply = level.players[i]
            playerstate_write(ply.client.old_ps, ply.client.ps)
            playerstate_copyinto(ply.client.ps, ply.client.old_ps)
            net.Send(ply)


            net.Start("q2_level_sync")
            net.WriteUInt( collectgarbage("count") * 1024, 32 )
            net.WriteInt( (collectgarbage("count") - level.frame_gc) * 1024, 32 )
            net.WriteUInt( level.trace_gc_cost * 1024, 32 )
            net.WriteUInt( level.framenum, 32 )

            local pl_bit = bit.lshift(1, i-1)
            for _,v in ipairs(level.entities) do
                local t = v:GetTable()
                if not t.IsQuake2 or t.Dormant then continue end
                local ed = level.edict_data[t.index]
                if ed.transmit_state == TRANSMIT_NEVER then continue end
                if t.UseSourceAnalog then continue end -- Source handles these
                if band(ed.player_pvs, pl_bit) ~= 0 or ed.transmit_state == TRANSMIT_ALWAYS then

                    -- full sync if entity wasn't previously in PVS
                    local full = band(ed.player_pvs, pl_bit) ~= 0 
                    and bit.band(ed.player_pvs_prev, pl_bit) == 0

                    if level.force_full_sync then full = true end

                    if level_sync_send_entity(t, ed, pl_bit, full) ~= 0 then
                        --print("SYNC: " .. tostring(v) .. " : " .. tostring(t.index))
                        if cvar_level_debugpvs:GetBool() then
                            debugoverlay.Cross(t.origin or Vector(), 10, 0.1, Color(0,255,0), true)
                        end
                    else
                        if cvar_level_debugpvs:GetBool() then
                            debugoverlay.Cross(t.origin or Vector(), 10, 0.1, Color(255,255,0), true)
                        end
                    end

                else

                    if cvar_level_debugpvs:GetBool() then
                        debugoverlay.Cross(t.origin or Vector(), 10, 0.1, Color(255,0,0), true)
                    end

                end

                if cvar_level_debugpvs:GetBool() then
                    if t.classname ~= speaker_classname then
                        local only_class = cvar_ent_show_class:GetString()
                        if only_class == "" or only_class == t.classname then
                            debugoverlay.Text(t.origin or Vector(), tostring(t.classname), 0.1, false)
                        end
                    end
                end

            end
            net.WriteBit(false)

            net.Send(ply)
        end

        ai_debug_broadcast()

        if level.profile then FProfiler.stop() level.profile = false end
        level.running_frame = false
        level.force_full_sync = false

    end

    local tick_count = 0
    local ptime = RealTime()
    function level_think()

        if not level_check_players_ready() then return end

        if cvar_hull_trace_probe:GetBool() then

            local ply = Entity(1)
            if IsValid(ply) then
                local tr = util.TraceHull({
                    start = ply:EyePos(),
                    endpos = ply:EyePos() + ply:EyeAngles():Forward() * 256,
                    mins = Vector(-4,-4,-4),
                    maxs = Vector(4,4,4),
                    filter = level.players,
                    mask = 0xFFFFFFFF, --MASK_SOLID,
                    collisiongroup = COLLISION_GROUP_NONE,
                    ignoreworld = false,
                })

                net.Start("q2_level_debug")
                net.WriteUInt(DEBUG_TOOL_HULL_PROBE, 16)
                net.WriteBool(tr.Hit)
                net.WriteVector(tr.HitPos)
                net.WriteUInt(tr.Contents, 32)

                if IsValid(tr.Entity) or tr.Entity == Entity(0) then
                    if IsValid(tr.Entity:GetPhysicsObject()) then
                        net.WriteString("PHYS: " .. tr.Entity:GetModel() .. " : " .. util.ContentsToString(tr.Entity:GetPhysicsObject():GetContents()) .. " : " .. tr.Entity:GetClass())
                    else
                        net.WriteString(tr.Entity:GetModel() .. " : " .. tr.Entity:GetClass())
                    end
                else
                    net.WriteString("")
                end

                net.Broadcast()
            end

        end

        if cvar_locate_ents:GetString() ~= "" then

            for ent in G_Find("classname", cvar_locate_ents:GetString()) do

                debugoverlay.Cross(ent:GetPos(), 10, 0.1, Color(0,255,120), true)

            end

        end

        --if t - ptime > 0.1 then
        if tick_count % level.tick_every == 0 then
            --print(tick_count, RealTime()-ptime)
            ptime = RealTime()
            level_run_frame()
        end

        tick_count = tick_count + 1

        if level.intermissiontime ~= 0 then
            if level.time > level.intermissiontime + 5 then

                for _, ply in ipairs(level.players) do
                    if ply:KeyDown(IN_ATTACK) then
                        level.exitintermission = true
                        level_change_map(level.changemap, true)
                    end
                end

            end
        end

    end

    function level_free_player( ply )

        if IsValid(ply.mynoise) then 
            print("Remove player noise " .. ply:Nick()) 
            ply.mynoise:Remove() 
        end

        if IsValid(ply.mynoise2) then 
            print("Remove player noise2 " .. ply:Nick()) 
            ply.mynoise2:Remove() 
        end

        table.RemoveByValue(level.noise_table, ply.mynoise)
        table.RemoveByValue(level.noise_table, ply.mynoise2)
        table.RemoveByValue(level.players, ply)

    end

    hook.Add("OnEntityCreated", "q2_level_addnpc", function(ent)
        if IsValid(ent) and ent:IsNPC() and not ent.IsQuake2 then
            level.npcs[#level.npcs+1] = ent
        end
    end)

    hook.Add("EntityRemoved", "q2_level_removenpc", function( ent )
        if IsValid(ent) and ent:IsNPC() and not ent.IsQuake2 then
            table.RemoveByValue(level.npcs, ent)
        end
    end)

    function level_show_help( ply )

        ply.client.showinventory = false
        ply.client.showscores = false

        if ply.client.showhelp then
            ply.client.showhelp = false
            return true
        end

        ply.client.showhelp = true
        ply.client.pers.helpchanged = 0
        HelpComputerMessage(ply)
        gi.unicast(ply, false)
        return true

    end

    function level_begin_intermission(target)
        print("MOVING TO INTERMISSION")
        if not IsValid(target) then return end

        if level.intermissiontime ~= 0 then return end
        -- TODO autosaved

        for _, ply in ipairs(level.players) do
            if not ply:Alive() then ply:Spawn() end
        end

        level.intermissiontime = level.time
        level.changemap = target.map

        assert(level.changemap)

        if string.find(level.changemap, "*") then
            for _, ply in ipairs(level.players) do
                for i=1, MAX_ITEMS do
                    local it = item_get_by_index(i)
                    if not it then continue end
                    if bit.band(it.flags, IT_KEY) ~= 0 then
                        ply.client.pers.inventory[i] = 0
                    end
                end
            end
        else
            if session_get().deathmatch == 0 then
                level.exitintermission = true
            end
        end

        local ent = G_Find(nil, "classname", "q2_info_player_intermission")
        if ent == nil then 
            ent = G_Find(nil, "classname", "q2_info_player_start")
            if ent == nil then ent = G_Find(nil, "classname", "q2_info_player_deathmatch") end
        else
            --[[local i = math.random(0,3)
            for k=0, i do
                ent = G_Find(ent, "classname", "info_player_intermission")
                if ent == nil then
                    ent = G_Find(ent, "classname", "info_player_intermission")
                end
            end]]
        end

        assert(ent ~= nil)
    
        level.intermission_origin:Set(ent.origin)
        level.intermission_angle:Set(ent.angles)

        if level.mapname == "fact1" then
            level.intermission_origin:SetUnpacked(1037, 1100, 222)
        end

        -- TODO handle this properly
        for _, ply in ipairs(level.players) do
            local ang = level.intermission_angle
            ply:SetMoveType(MOVETYPE_NONE)
            ply:SetPos(level.intermission_origin)
            ply:SetViewOffset(Vector(0,0,0))
            ply:SetViewOffsetDucked(Vector(0,0,0))
            ply:SetEyeAngles( Angle(ang.x, ang.y, ang.z) )
            ply:StripWeapons()
            ply:StripAmmo()
        end

        -- TODO send intermission message for scoreboard
    end

    local test_strings = {
        "base2$base1",
        "base3$base2b",
        "base3$base2a",
        "base1$base2",
        "eou1_.cin+*bunk1$start",
        "base2$base3b",
        "train$base3c",
        "base3$train",
        "ware1",
        "ware2",
        "bunk1$ware1",
        "eou2_.cin+*jail1",
        "bunk1$ware2",
        "jail2$jail1",
        "jail3$jail2b",
        "jail1$jail2",
        "jail4$jail3b",
        "jail4$jail3",
        "security$jail3",
        "jail5$jail3",
        "jail2$jail3b",
        "jail3$jail4a",
        "jail3$jail4b",
        "jail3$jail5",
        "eou3_.cin+*mintro$start",
        "jail3$security",
        "mine1$mintro",
        "mine2$mine1",
        "mintro$end",
        "mine3$mine2c",
        "mine3$mine2a",
        "mine3$mine2b",
        "mine1$mine2",
        "eou4_.cin+*fact1$start",
        "mine4$mine3d",
        "mine2$mine3c",
        "mine4$mine3",
        "mine2$mine3b",
        "mine2$mine3a",
        "mine3$mine4",
        "fact3",
        "fact2",
        "eou5_.cin+*power1$pstart",
        "fact1$fact1_2",
        "fact1$fact_sec",
        "power2$power1",
        "cool1$power2a",
        "eou6_.cin+*biggun$bstart",
        "cool1$cool1b",
        "waste1$power2a",
        "waste1$power2",
        "power1$power1a",
        "power2$cool1a",
        "power2$cool1",
        "waste3$waste1",
        "power2$waste1",
        "waste2$waste1",
        "waste3$waste2",
        "waste1$waste2",
        "waste1$waste3",
        "waste2$waste3",
        "eou7_.cin+*hangar1$unitstart",
        "space$hangar1",
        "lab$lstart",
        "hangar2$hangar1",
        "hangar1$space",
        "hangar1$space",
        "hangar1$lab",
        "hangar1$hangar2",
        "command$entrance",
        "hangar2$command",
        "strike$enter",
        "eou8_.cin+*city1$unitstart",
        "command$exit",
        "city2$city2NL",
        "city2$city2NH",
        "city3$city3NH",
        "city3$city3NL",
        "city1$city1XL",
        "city1$city1XH",
        "city2$city2XH",
        "city2$city2XL",
        "*boss1$bosstart",
        "boss2$start",
        "base1",
        "end.cin+victory.pcx",
    }

    local did_changelevel = false
    function level_change_map(mapname, is_transition)

        if did_changelevel then return end
        did_changelevel = true

        -- TODO: before changing level, clamp players' health to max

        local cin, map, spawn, t
        cin, map = string.match(mapname, "([%w%._]*)%+([%*%w%._]*)")
        if not cin then map = mapname end
        map = string.gsub(map, "%*", "")
        t, spawn = string.match(map, "([%w%._]*)%$([%w%._]*)")
        if t then map = t end

        print("*** write session spawnpoint: " .. tostring(spawn))
        if is_transition then
            session_get().spawnpoint = spawn
            session_save_mapstate()
        end
        session_write(is_transition)

        print("mapname is : " .. tostring(mapname))
        print("change map to: " .. tostring(map) .. " : " .. tostring(spawn))

        gmod.sv_execute_map_switch(map, true)

    end

else

    level = level or {
        sync_time = 0,
        frame = 0,
        gckb_p = 0,
        gckb = 0,
        lerpfrac = 0,
        time = 0,
        old_playerstate = playerstate_make(),
        playerstate = playerstate_make(),
        layout = nil,
        targetlayout = {},
        targetlayouthash = {},
        edict_data = {},
    }

    local function level_sync_recv_entity()

        local sync_bits = net.ReadUInt(SYNC_NUMBITS)
        local idx = net.ReadUInt(12)
        local ed = level_get_edict_data(idx)
        local full = bit.band(sync_bits, SYNC_FULL) ~= 0

        --print("SYNC: " .. tostring(ents.GetByIndex(idx)) .. " : " .. tostring(idx))

        if bit.band(sync_bits, SYNC_ORIGIN) ~= 0 then
            ed.new_origin:Set(net.ReadVector())
            if full or bit.band(sync_bits, SYNC_OLDORIGIN) ~= 0 then 
                ed.old_origin:Set(net.ReadVector()) 
            end
        end

        if bit.band(sync_bits, SYNC_ANGLES) ~= 0 then
            ed.new_angles:Set(net.ReadAngle())
            if full then ed.old_angles:Set(net.ReadAngle()) end
        end

        if bit.band(sync_bits, SYNC_FRAME) ~= 0 then
            ed.new_frame = net.ReadUInt(16)
            if full then ed.old_frame = net.ReadUInt(16) end
        end

        ed.pvs_active = true

        if bit.band(sync_bits, SYNC_EVENT) ~= 0 then
            ed.event = net.ReadUInt(8)

            if ed.event == EV_OTHER_TELEPORT then
                ed.old_origin:Set( ed.new_origin )
            end
        end

    end

    level_init_time()

    net.Receive("q2_level_reset", function()
        level.targetlayout = {}
        level.targetlayouthash = {}
        CL_InitTempEntities()
        render.RedownloadAllLightmaps()
    end)

    hook.Add("PreRender", "q2_level_prerender", function()

        if not level.servertime then level.time, level.lerpfrac = 0, 0 return end

        local dt = CurTime() - level.sync_time
        dt = dt / level.client_frametime
        dt = math.min(dt, 1)

        level.lerpfrac = dt
        level.time = level.servertime + dt * level.client_frametime_ms
        
    end)

    local hull_probe_debug = {
        pos = Vector(0,0,0),
        contents = 0,
        mins = Vector(-4,-4,-4),
        maxs = Vector(4,4,4),
        model = "",
    }

    hook.Add("PostDrawOpaqueRenderables", "q2_level_contents_probe", function()

        draw_brush_entities()

        if cvar_contents_probe:GetBool() then
            local probe = EyePos() + EyeAngles():Forward() * 64
            local contents = util.PointContents(probe)
            local contents_list = util.GetContentsList(contents)
            if #contents_list == 0 then contents_list[1] = {0, "CONTENTS_NONE"} end

            render.DrawBox(probe, Angle(0,0,0), Vector(-1,-1,-1), Vector(1,1,1), Color(255,100,255))

            cam.Start2D()

            local y = ScrH()/2
            for _,v in ipairs(contents_list) do
                draw.SimpleText(v[2], "DermaLarge", ScrW()/2, y, Color(255,255,255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                y = y + 32
            end

            cam.End2D()
        end

        if cvar_hull_trace_probe:GetBool() then

            local contents_list = util.GetContentsList(hull_probe_debug.contents)
            if #contents_list == 0 then contents_list[1] = {0, "CONTENTS_NONE"} end

            render.DrawBox(hull_probe_debug.pos, 
                Angle(0,0,0), 
                hull_probe_debug.mins, 
                hull_probe_debug.maxs, 
                hull_probe_debug.hit and Color(179,255,0) or Color(255,100,255))

            cam.Start2D()

            draw.SimpleText(hull_probe_debug.model, "DermaLarge", ScrW()/2, ScrH()/3, Color(255,255,255), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

            local y = ScrH()/2
            for _,v in ipairs(contents_list) do
                draw.SimpleText(v[2], "DermaLarge", ScrW()/2, y, Color(255,255,255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                y = y + 32
            end

            cam.End2D()

        end

    end)

    function level_get_edict_data(idx)

        level.edict_data[idx] = level.edict_data[idx] or {
            old_origin = Vector(),
            old_angles = Angle(),
            old_frame = 0,
            new_origin = Vector(),
            new_angles = Angle(),
            new_frame = 0,
            event = 0,
        }

        return level.edict_data[idx]

    end

    net.Receive("q2_level_new_entity", function(len)
    
        local idx = net.ReadUInt(12)
        local ed = level_get_edict_data(idx)

        ed.old_origin = net.ReadVector()
        ed.old_angles = net.ReadAngle()
        ed.new_origin:Set(ed.old_origin)
        ed.new_angles:Set(ed.old_angles)
        ed.frame = net.ReadUInt(16)

    end)

    net.Receive("q2_level_sync", function(len)
        level.sync_time = CurTime()
        level.gckb_p = level.gckb
        level.gckb = net.ReadUInt(32)
        level.gckbf = net.ReadInt(32)
        level.trace_gckb = net.ReadUInt(32)
        level.frame = level.frame + 1
        level.serverframe = net.ReadUInt(32)
        level.servertime = level.serverframe * level.client_frametime_ms
        level.pending_entity_syncs = {}

        --print("SYNC: " .. len)

        local all_entities = ents.GetAll()
        for _,v in ipairs(all_entities) do
            if not v.IsQuake2 then continue end
            if v.IsWeaponEntity then continue end
            local t = v:GetTable()
            local interpolate = v.Interpolated

            local ed = level_get_edict_data(v:EntIndex())
            if interpolate then
                ed.old_angles:Set(ed.new_angles)
                ed.old_origin:Set(ed.new_origin)
                ed.old_frame = ed.new_frame
            end

            ed.pvs_active = false
        end

        for i=1, 2048 do
            if net.ReadBit() == 0 then break end
            level_sync_recv_entity()
        end

        if level.time > level.servertime then
            level.time = level.servertime
        elseif level.time < level.servertime - level.client_frametime_ms then
            level.time = level.servertime - level.client_frametime_ms
        end

        local worldspawn_ed = level_get_edict_data(0)
        worldspawn_ed.new_frame = math.floor(2 * (level.time / 1000))

        for _,v in ipairs(all_entities) do
            if not v.IsQuake2 then continue end
            v:BeginFrame()
            if v._targetname and v._targetname ~= "nil" then
                level.targetlayouthash[v._targetname] = level.targetlayouthash[v._targetname] or {}
                local h = level.targetlayouthash[v._targetname]
                if h[v:EntIndex()] == nil then
                    level.targetlayout[v._targetname] = level.targetlayout[v._targetname] or {}
                    h[v:EntIndex()] = true
                    table.insert(level.targetlayout[v._targetname], v)
                end
            end
        end

        local ps, old_ps = playerstate_get()
        hook.Run("level_begin_frame")

        --print("Receive Sync: " .. level.sync_time)
    end)

    net.Receive("q2_level_lightstyle", function()
        
        render.RedownloadAllLightmaps()
        level.is_quake2 = true --TODO: kinda hacky

    end)

    net.Receive("q2_level_debug", function()

        local tool = net.ReadUInt(16)
        if tool == DEBUG_TOOL_HULL_PROBE then
            hull_probe_debug.hit = net.ReadBool()
            hull_probe_debug.pos = net.ReadVector()
            hull_probe_debug.contents = net.ReadUInt(32)
            hull_probe_debug.model = net.ReadString()
        end

    end)

    --[[hook.Add("HUDPaint", "q2_debug_groundentity", function()

        if true then return end
        local ply = LocalPlayer()
        local cvec = render.GetSurfaceColor(ply:EyePos() + ply:GetAimVector() * 100, ply:EyePos() + ply:GetAimVector() * 10000)

        surface.SetDrawColor(cvec.x * 255, cvec.y * 255, cvec.z * 255, 255)
        surface.DrawRect(0,0,128,128)

        
        local ent = LocalPlayer():GetGroundEntity()
        local v = IsValid(ent) and ent:GetVelocity() or Vector(0,0,0)
        draw.SimpleText( tostring(ent) .. " : " .. tostring(v), "DermaLarge", 0, 500 )

    end)]]

    hook.Add("NotifyShouldTransmit", "q2_handle_transmit", function(ent, should)
    
        --print("TRANSMIT UPDATE: " .. tostring(ent) .. " : " .. tostring(should))
        ent.transmit_state = should

    end)

end
