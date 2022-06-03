module("quake2", package.seeall)

local tab = {
	[ "$pp_colour_addr" ] = 0,
	[ "$pp_colour_addg" ] = 0,
	[ "$pp_colour_addb" ] = 0,
	[ "$pp_colour_brightness" ] = 0,
	[ "$pp_colour_contrast" ] = 1,
	[ "$pp_colour_colour" ] = 1,
	[ "$pp_colour_mulr" ] = 0,
	[ "$pp_colour_mulg" ] = 0,
	[ "$pp_colour_mulb" ] = 0,
}

-- brightness = 0.1
-- contrast = 1.1

hook.Add("RenderScreenspaceEffects", "q2_color_modify", function()

    --if not level.is_quake2 then return end

	local ps = playerstate_get()

	local blend_r = ps.blend[1]
	local blend_g = ps.blend[2]
	local blend_b = ps.blend[3]
	local blend_a = ps.blend[4]

	--DrawColorModify( tab )

	surface.SetDrawColor(blend_r*255,blend_g*255,blend_b*255,blend_a*255)
	surface.DrawRect(-1,-1,ScrW(),ScrH())

end)