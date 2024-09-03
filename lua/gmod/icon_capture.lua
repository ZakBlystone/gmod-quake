module("gmod", package.seeall)

if SERVER then return end

local render_mtx = Matrix()
local icon_capture_rt = GetRenderTarget("icon_capture_rt", 128, 128)

local function CaptureIcon(modelname, skin_num)

    local model = quake2.MD2_Load(modelname)
    if model == nil then return end

    local mins = Vector(model.frames[1].mins)
    local maxs = Vector(model.frames[1].maxs)
    local size = (maxs - mins)
    local center = (mins + maxs) / 2
    local width = 256
    local height = 256

    local angles = Angle(0,180,0)
    if size.y + 10 < size.x then angles.y = angles.y - 90 end

    angles:RotateAroundAxis(Vector(0,1,0), -30)
    render_mtx:SetAngles(angles)
    util.TransformAABB(mins, maxs, render_mtx)

    size = (maxs - mins)
    center = (mins + maxs) / 2
    center.x = center.x - size.x / 2

    local pad = 8
    local fov = 15
    local pos = Vector(-200,0,0)

    local t = 1 / math.tan( fov * 0.5 * (math.pi / 180) )
    pos.x = -math.max(t * size.y * 0.5, t * size.z * 0.5)

    cam.Start2D()

    surface.SetDrawColor(67,83,116)
    surface.DrawRect(0,0,width,height)

    cam.Start3D(pos, Angle(0,0,0), fov, pad, pad, width-pad*2, height-pad*2, 0.01, 1000)
    render.ClearDepth()
    render.SuppressEngineLighting(true)
    model:Draw(center*-1, angles, skin_num, 0, 0, 0)
    render.SuppressEngineLighting(false)
    cam.End3D()

    local data = render.Capture({
        format = "png",
        x = 0,
        y = 0,
        w = width,
        h = height,
    })

    cam.End2D()

    return data

end

function RenderAndMountAllIcons(callback, in_hook)

    if not in_hook then
        hook.Add("PreRender", "q2_icon_capture", function()
            RenderAndMountAllIcons(callback, true)
        end)
        return
    end

    hook.Remove("PreRender", "q2_icon_capture")

    local s = SysTime()
    local mount = {}
    for _,it in ipairs(quake2.item_table) do
        if not it.world_model then continue end
        local data = CaptureIcon(it.world_model)
        local filename = "materials/entities/q2_" .. it.classname .. ".png"
        if data ~= nil then mount[filename] = GMA_StringFile(data) end
        if it.classname == "ammo_grenades" then
            filename = "materials/entities/q2_weapon_grenade.png"
            if data ~= nil then mount[filename] = GMA_StringFile(data) end
        end
    end

    local all_ents = scripted_ents.GetList()
    local spawnable = scripted_ents.GetSpawnable()
    for _,ent in ipairs(spawnable) do
        local mdl = ent.Model
        local mdl_skin = ent.Skin_Num or 0
        if mdl == nil then mdl = (all_ents[ent.Base] or {t={}}).t.Model end
        if mdl == nil then continue end
        local data = CaptureIcon(mdl, mdl_skin)
        local filename = "materials/entities/" .. ent.ClassName .. ".png"
        if data ~= nil then mount[filename] = GMA_StringFile(data) end
    end

    mount["gamemodes/quake2/q2_mounted_entity_icons.txt"] = GMA_StringFile("OK")
    GMA_Write("quake2_entity_icons", mount, true)
    print("Icon capture took: " .. (SysTime() - s) * 1000)

    if callback then callback(true) end

end