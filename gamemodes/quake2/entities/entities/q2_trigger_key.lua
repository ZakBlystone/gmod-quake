module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Trigger Key"
ENT.DebugColor = Color(255,100,100)

cvar_has_keys = CreateConVar("q2_has_keys", "0", FCVAR_CHEAT, "Players have all keys")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        self.item = item_find_by_class( spawn_temp.item )
        self.use = self.KeyUse

    end

end

function ENT:KeyUse(other, activator)

    if not IsValid(activator) then return end
    if not activator.client then return end
    if self.item == nil then return end

    local index = self.item.index
    local client = activator.client

    if client.pers.inventory[index] == 0 and not cvar_has_keys:GetBool() then
        if level.time < self.touch_debounce_time then return end
        self.touch_debounce_time = level.time + 5
        gi.centerprintf(activator, "You need the %s", self.item.pickup_name)
        activator:EmitSound("quake2/misc/keytry.wav")
        return
    end

    activator:EmitSound("quake2/misc/keyuse.wav")

    local session = session_get()
    if session.coop ~= 0 then

        if self.item.classname == "key_power_cube" then

            local cube = 0
            local cube_bit = 0
            for i = 0, 7 do
                cube = i
                cube_bit = bit.lshift(1, i)
                if bit.band(client.pers.power_cubes, cube_bit) ~= 0 then
                    break
                end
            end

            local not_cube_bit = bit.bnot(cube_bit)
            for _,ply in ipairs(level.players) do
                if bit.band(ply.client.pers.power_cubes, cube_bit) ~= 0 then
                    ply.client.pers.inventory[index] = ply.client.pers.inventory[index] - 1
                    ply.client.pers.power_cubes = bit.band(ply.client.pers.power_cubes, not_cube_bit)
                end
            end

        else

            for _,ply in ipairs(level.players) do
                ply.client.pers.inventory[index] = 0
            end

        end

    else

        client.pers.inventory[index] = client.pers.inventory[index] - 1

    end

    G_UseTargets( self, activator )
    self.use = nil

end