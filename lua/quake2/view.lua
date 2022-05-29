module("quake2", package.seeall)

local tab = {
	[ "$pp_colour_addr" ] = 0,
	[ "$pp_colour_addg" ] = 0,
	[ "$pp_colour_addb" ] = 0,
	[ "$pp_colour_brightness" ] = 0.1,
	[ "$pp_colour_contrast" ] = 1.2,
	[ "$pp_colour_colour" ] = 1,
	[ "$pp_colour_mulr" ] = 0,
	[ "$pp_colour_mulg" ] = 0,
	[ "$pp_colour_mulb" ] = 0,
}

-- brightness = 0.1
-- contrast = 1.1

hook.Add("RenderScreenspaceEffects", "q2_color_modify", function()

    if not level.is_quake2 then return end

    --DrawColorModify( tab )

end)