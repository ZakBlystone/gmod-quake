module("quake2", package.seeall)

AddCSLuaFile("cl_init.lua")

resource.AddFile("models/weapons/c_quake2.mdl")
resource.AddFile("models/weapons/c_quake2.vvd")
resource.AddFile("models/weapons/c_quake2.dx80.vtx")
resource.AddFile("models/weapons/c_quake2.dx90.vtx")

include("shared.lua")

DEFINE_BASECLASS("gamemode_sandbox")
BASE_GAMEMODE = baseclass.Get("gamemode_base")

function GM:Initialize()

    BaseClass.Initialize( self )

    if self:IsStartLevel() then
        session_reset()
    else
        session_read()
    end

end

function GM:PlayerSpawn( ply, transition )

    if not self:IsStartLevel() then
        player_manager.SetPlayerClass( ply, "player_quake2" )
    else
        player_manager.SetPlayerClass( ply, "player_sandbox" )
    end

    BASE_GAMEMODE.PlayerSpawn( self, ply, transition )

    ply:SetCustomCollisionCheck( true )

    level_spawn_player( ply, transition )

end

function GM:DoPlayerDeath( ply, attacker, dmg )

    level_kill_player( ply, attacker, dmg )

    return BaseClass.DoPlayerDeath( self, ply, attacker, dmg )

end

function GM:PlayerDeathThink( ply )

    if not level_player_death_think( ply ) then return true end

    return BaseClass.PlayerDeathThink( self, ply )

end

function GM:PlayerSelectSpawn( ply, transition )

    local q2_spawn = level_select_spawn( ply, transition )
    if q2_spawn then return q2_spawn end

    return BaseClass.PlayerSelectSpawn( self, ply, transition )

end

function GM:Think()

    if FrameTime() == 0 then return BaseClass.Think( self ) end

    level_think()

    return BaseClass.Think( self )

end

function GM:Tick()

    --level_think()

    return BaseClass.Tick( self )

end

function GM:ShowHelp( ply )

    level_show_help( ply )

end

function GM:InitPostEntity()

    level_init()
    level_init_time()

    return BaseClass.InitPostEntity( self )

end

function GM:PreCleanupMap()

    level_precleanup()

    --return BaseClass.PreCleanupMap( self )

end

function GM:PostCleanupMap()

    level_postcleanup()

    --return BaseClass.PostCleanupMap( self )

end

function GM:ScalePlayerDamage( ply, hitgroup, dmg )
end

function GM:GetFallDamage( ply, speed )

    return 0

end