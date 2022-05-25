module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Worldspawn"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        engine.LightStyle(0, "m")
        engine.LightStyle(1, "mmnmmommommnonmmonqnmmo")
        engine.LightStyle(2, "abcdefghijklmnopqrstuvwxyzyxwvutsrqponmlkjihgfedcba")
        engine.LightStyle(3, "mmmmmaaaaammmmmaaaaaabcdefgabcdefg")
        engine.LightStyle(4, "mamamamamama")
        engine.LightStyle(5, "jklmnopqrstuvwxyzyxwvutsrqponmlkj")
        engine.LightStyle(6, "nmonqnmomnmomomno")
        engine.LightStyle(7, "mmmaaaabcdefgmmmmaaaammmaamm")
        engine.LightStyle(8, "mmmaaammmaaammmabcdefaaaammmmabcdefmmmaaaa")
        engine.LightStyle(9, "aaaaaaaazzzzzzzz")
        engine.LightStyle(10, "mmamammmmammamamaaamammma")
        engine.LightStyle(11, "abcdefghijklmnopqrrqponmlkjihgfedcba")
        engine.LightStyle(63, "a")
    end

end