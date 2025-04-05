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

--[[
function GM:CalcView(ply, origin, angles, fov, znear, zfar)

    local view = {
        origin = origin,
        angles = angles,
        fov = fov,
        znear = znear,
        zfar = zfar,
    }

    return view

end

function GM:CalcViewModelView(wep, vm, oldPos, oldAng, pos, ang)

    if wep.CalcViewModelView then
        pos, ang = wep:CalcViewModelView(vm, oldPos, oldAng, pos, ang)
    end

    return pos, ang

end
]]