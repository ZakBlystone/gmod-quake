include("shared.lua")

DEFINE_BASECLASS("gamemode_sandbox")

function GM:PlayerBindPress(ply, bind, pressed, code)

    if quake2.M_MenuIsOpen() then return true end

    if BaseClass.PlayerBindPress(self, ply, bind, pressed, code) then
        return true
    end

end

function GM:HUDDrawPickupHistory()

end