module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Worldspawn"
ENT.NeverTransmitEventInDebug = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        if spawn_temp.gravity ~= 1 then
            RunConsoleCommand("sv_gravity", tostring(spawn_temp.gravity))
        else
            RunConsoleCommand("sv_gravity", tostring(800))
        end

        if type(self.message) == "string" and string.len(self.message) > 0 then
            level.level_name = self.message
        else
            level.level_name = game.GetMap()
        end

        if type(spawn_temp.realmap) == "string" then
            level.real_mapname = spawn_temp.realmap
        else
            level.real_mapname = game.GetMap()
        end

        level_update_lightstyle(0, "m")
        level_update_lightstyle(1, "mmnmmommommnonmmonqnmmo")
        level_update_lightstyle(2, "abcdefghijklmnopqrstuvwxyzyxwvutsrqponmlkjihgfedcba")
        level_update_lightstyle(3, "mmmmmaaaaammmmmaaaaaabcdefgabcdefg")
        level_update_lightstyle(4, "mamamamamama")
        level_update_lightstyle(5, "jklmnopqrstuvwxyzyxwvutsrqponmlkj")
        level_update_lightstyle(6, "nmonqnmomnmomomno")
        level_update_lightstyle(7, "mmmaaaabcdefgmmmmaaaammmaamm")
        level_update_lightstyle(8, "mmmaaammmaaammmabcdefaaaammmmabcdefmmmaaaa")
        level_update_lightstyle(9, "aaaaaaaazzzzzzzz")
        level_update_lightstyle(10, "mmamammmmammamamaaamammma")
        level_update_lightstyle(11, "abcdefghijklmnopqrrqponmlkjihgfedcba")
        for i=1, 32 do
            level_update_lightstyle(i, "a")
        end
        for i=32, 63 do
            level_update_lightstyle(i, "m")
        end
        level_update_lightstyle(63, "a")
    end

end