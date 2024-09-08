module("gmod", package.seeall)

if SERVER then return end

local render_mtx = Matrix()
local function CaptureIcon(soft, modelname, skin_num)

    local model = quake2.MD2_Load(modelname)
    if model == nil then return end

    skin_num = (skin_num or 0) + 1

    local pcx = quake2.PCX_Load( model.skins[skin_num] .. ".pcx" )
    local mins = Vector(model.frames[1].mins)
    local maxs = Vector(model.frames[1].maxs)
    local size = (maxs - mins)
    local center = (mins + maxs) / 2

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
    pos.x = pos.x - 100

    local mtl = SMTL_PCX( pcx )
    local geo = NewGeoBuffer():StoreMD2( model )

    soft:SetMaterial(1, mtl)
    soft:ClearColor(67,83,116,255)
    soft:ClearDepth()
    soft:SetupPerspective(0.1, 1000, fov)
    soft:SetupCamera( pos, Angle(0,0,0) )
    soft:SetupModel( center*-1, angles )
    soft:DrawModel( geo )

    return PNG_Write( soft.pix, soft.width, soft.height )

end

local all_icons = {
    ["q2_monster_soldier_ss"] = "models/monsters/soldier/tris.md2:4",
    ["q2_item_bandolier"] = "models/items/band/tris.md2:0",
    ["q2_ammo_bullets"] = "models/items/ammo/bullets/medium/tris.md2:0",
    ["q2_weapon_machinegun"] = "models/weapons/g_machn/tris.md2:0",
    ["q2_ammo_rockets"] = "models/items/ammo/rockets/medium/tris.md2:0",
    ["q2_monster_floater"] = "models/monsters/float/tris.md2:0",
    ["q2_monster_flyer"] = "models/monsters/flyer/tris.md2:0",
    ["q2_key_red_key"] = "models/items/keys/red_key/tris.md2:0",
    ["q2_monster_chick"] = "models/monsters/bitch/tris.md2:0",
    ["q2_item_invulnerability"] = "models/items/invulner/tris.md2:0",
    ["q2_key_power_cube"] = "models/items/keys/power/tris.md2:0",
    ["q2_misc_insane"] = "models/monsters/insane/tris.md2:0",
    ["q2_item_power_shield"] = "models/items/armor/shield/tris.md2:0",
    ["q2_weapon_grenade"] = "models/items/ammo/grenades/medium/tris.md2:0",
    ["q2_item_health"] = "models/items/healing/medium/tris.md2:0",
    ["q2_item_breather"] = "models/items/breather/tris.md2:0",
    ["q2_monster_infantry"] = "models/monsters/infantry/tris.md2:0",
    ["q2_monster_jorg"] = "models/monsters/boss3/jorg/tris.md2:0",
    ["q2_monster_mutant"] = "models/monsters/mutant/tris.md2:0",
    ["q2_item_armor_shard"] = "models/items/armor/shard/tris.md2:0",
    ["q2_monster_hover"] = "models/monsters/hover/tris.md2:0",
    ["q2_monster_tank"] = "models/monsters/tank/tris.md2:0",
    ["q2_monster_berserk"] = "models/monsters/berserk/tris.md2:0",
    ["q2_key_blue_key"] = "models/items/keys/key/tris.md2:0",
    ["q2_ammo_shells"] = "models/items/ammo/shells/medium/tris.md2:0",
    ["q2_key_data_cd"] = "models/items/keys/data_cd/tris.md2:0",
    ["q2_key_pass"] = "models/items/keys/pass/tris.md2:0",
    ["q2_item_armor_jacket"] = "models/items/armor/jacket/tris.md2:0",
    ["q2_item_quad"] = "models/items/quaddama/tris.md2:0",
    ["q2_weapon_rocketlauncher"] = "models/weapons/g_rocket/tris.md2:0",
    ["q2_monster_supertank"] = "models/monsters/boss1/tris.md2:0",
    ["q2_item_health_small"] = "models/items/healing/stimpack/tris.md2:0",
    ["q2_weapon_hyperblaster"] = "models/weapons/g_hyperb/tris.md2:0",
    ["q2_monster_makron"] = "models/monsters/boss3/rider/tris.md2:0",
    ["q2_item_power_screen"] = "models/items/armor/screen/tris.md2:0",
    ["q2_item_armor_body"] = "models/items/armor/body/tris.md2:0",
    ["q2_item_health_large"] = "models/items/healing/large/tris.md2:0",
    ["q2_monster_parasite"] = "models/monsters/parasite/tris.md2:0",
    ["q2_item_ancient_head"] = "models/items/c_head/tris.md2:0",
    ["q2_key_airstrike_target"] = "models/items/keys/target/tris.md2:0",
    ["q2_monster_gladiator"] = "models/monsters/gladiatr/tris.md2:0",
    ["q2_monster_soldier"] = "models/monsters/soldier/tris.md2:2",
    ["q2_monster_soldier_light"] = "models/monsters/soldier/tris.md2:0",
    ["q2_monster_tank_commander"] = "models/monsters/tank/tris.md2:2",
    ["q2_monster_boss2"] = "models/monsters/boss2/tris.md2:0",
    ["q2_monster_brain"] = "models/monsters/brain/tris.md2:0",
    ["q2_item_silencer"] = "models/items/silencer/tris.md2:0",
    ["q2_ammo_slugs"] = "models/items/ammo/slugs/medium/tris.md2:0",
    ["q2_monster_flipper"] = "models/monsters/flipper/tris.md2:0",
    ["q2_item_enviro"] = "models/items/enviro/tris.md2:0",
    ["q2_weapon_chaingun"] = "models/weapons/g_chain/tris.md2:0",
    ["q2_weapon_supershotgun"] = "models/weapons/g_shotg2/tris.md2:0",
    ["q2_weapon_bfg"] = "models/weapons/g_bfg/tris.md2:0",
    ["q2_item_health_mega"] = "models/items/mega_h/tris.md2:0",
    ["q2_item_pack"] = "models/items/pack/tris.md2:0",
    ["q2_weapon_blaster"] = "models/weapons/g_blast/tris.md2:0",
    ["q2_weapon_grenadelauncher"] = "models/weapons/g_launch/tris.md2:0",
    ["q2_ammo_grenades"] = "models/items/ammo/grenades/medium/tris.md2:0",
    ["q2_ammo_cells"] = "models/items/ammo/cells/medium/tris.md2:0",
    ["q2_weapon_railgun"] = "models/weapons/g_rail/tris.md2:0",
    ["q2_key_commander_head"] = "models/monsters/commandr/head/tris.md2:0",
    ["q2_weapon_shotgun"] = "models/weapons/g_shotg/tris.md2:0",
    ["q2_key_data_spinner"] = "models/items/keys/spinner/tris.md2:0",
    ["q2_item_armor_combat"] = "models/items/armor/combat/tris.md2:0",
    ["q2_monster_gunner"] = "models/monsters/gunner/tris.md2:0",
    ["q2_key_pyramid"] = "models/items/keys/pyramid/tris.md2:0",
    ["q2_item_adrenaline"] = "models/items/adrenal/tris.md2:0",
    ["q2_monster_boss3_stand"] = "models/monsters/boss3/rider/tris.md2:0",
    ["q2_monster_medic"] = "models/monsters/medic/tris.md2:0",
}

function RenderAndMountAllIcons()

    local s = SysTime()
    local mount = {}
    local soft = NewSoftwareRenderer( 256, 256 )
    local prefix = "materials/entities/"
    for k,v in pairs(all_icons) do
        local md2, skin_num = v:match("^([^:]*):(.*)$")
        local filename = prefix .. k .. ".png"
        local data = CaptureIcon(soft, md2, tonumber(skin_num))
        if data ~= nil then mount[filename] = GMA_StringFile(data) end
    end

    mount["gamemodes/quake2/q2_mounted_entity_icons.txt"] = GMA_StringFile("OK")
    GMA_Write("quake2_entity_icons", mount, true)
    print("Icon capture took: " .. (SysTime() - s) * 1000)

end