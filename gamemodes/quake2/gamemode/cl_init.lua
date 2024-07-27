include("shared.lua")

DEFINE_BASECLASS("gamemode_sandbox")

function GM:PlayerBindPress(ply, bind, pressed, code)

    if BaseClass.PlayerBindPress(self, ply, bind, pressed, code) then
        return true
    end

end