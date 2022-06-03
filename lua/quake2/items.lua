module("quake2", package.seeall)

local jacketarmor_info = {
    base_count = 25, 
    max_count = 50, 
    normal_protection = .30, 
    energy_protection = .00, 
    armor = ARMOR_JACKET,
}
local combatarmor_info = {
    base_count = 50, 
    max_count = 100, 
    normal_protection = .60, 
    energy_protection = .30, 
    armor = ARMOR_COMBAT,
}
local bodyarmor_info = {
    base_count = 100, 
    max_count = 200, 
    normal_protection = .80, 
    energy_protection = .60, 
    armor = ARMOR_BODY,
}

item_table = {
    /* QUAKED item_armor_body (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_armor_body",
		Pickup_Armor,
		nil,
		nil,
		nil,
		"misc/ar1_pkup.wav",
		"models/items/armor/body/tris.md2", EF_ROTATE,
		nil,
		"i_bodyarmor",
		"Body Armor",
		3,
		0,
		nil,
		IT_ARMOR,
		0,
		bodyarmor_info,
		ARMOR_BODY,
		""
	},

	/* QUAKED item_armor_combat (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_armor_combat",
		Pickup_Armor,
		nil,
		nil,
		nil,
		"misc/ar1_pkup.wav",
		"models/items/armor/combat/tris.md2", EF_ROTATE,
		nil,
		"i_combatarmor",
		"Combat Armor",
		3,
		0,
		nil,
		IT_ARMOR,
		0,
		combatarmor_info,
		ARMOR_COMBAT,
		""
	},

	/* QUAKED item_armor_jacket (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_armor_jacket",
		Pickup_Armor,
		nil,
		nil,
		nil,
		"misc/ar1_pkup.wav",
		"models/items/armor/jacket/tris.md2", EF_ROTATE,
		nil,
		"i_jacketarmor",
		"Jacket Armor",
		3,
		0,
		nil,
		IT_ARMOR,
		0,
		jacketarmor_info,
		ARMOR_JACKET,
		""
	},

	/* QUAKED item_armor_shard (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_armor_shard",
		Pickup_Armor,
		nil,
		nil,
		nil,
		"misc/ar2_pkup.wav",
		"models/items/armor/shard/tris.md2", EF_ROTATE,
		nil,
		"i_jacketarmor",
		"Armor Shard",
		3,
		0,
		nil,
		IT_ARMOR,
		0,
		nil,
		ARMOR_SHARD,
		""
	},

	/* QUAKED item_power_screen (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_power_screen",
		Pickup_PowerArmor,
		Use_PowerArmor,
		Drop_PowerArmor,
		nil,
		"misc/ar3_pkup.wav",
		"models/items/armor/screen/tris.md2", EF_ROTATE,
		nil,
		"i_powerscreen",
		"Power Screen",
		0,
		60,
		nil,
		IT_ARMOR,
		0,
		nil,
		0,
		""
	},

	/* QUAKED item_power_shield (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_power_shield",
		Pickup_PowerArmor,
		Use_PowerArmor,
		Drop_PowerArmor,
		nil,
		"misc/ar3_pkup.wav",
		"models/items/armor/shield/tris.md2", EF_ROTATE,
		nil,
		"i_powershield",
		"Power Shield",
		0,
		60,
		nil,
		IT_ARMOR,
		0,
		nil,
		0,
		"misc/power2.wav misc/power1.wav"
	},

	/* weapon_blaster (.3 .3 1) (-16 -16 -16) (16 16 16)
	   always owned, never in the world */
	{
		"weapon_blaster",
		nil,
		Use_Weapon,
		nil,
		Weapon_Blaster,
		"misc/w_pkup.wav",
		nil, 0,
		"models/weapons/v_blast/tris.md2",
		"w_blaster",
		"Blaster",
		0,
		0,
		nil,
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_BLASTER,
		nil,
		0,
		"weapons/blastf1a.wav misc/lasfly.wav"
	},

	/* QUAKED weapon_shotgun (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"weapon_shotgun",
		Pickup_Weapon,
		Use_Weapon,
		Drop_Weapon,
		Weapon_Shotgun,
		"misc/w_pkup.wav",
		"models/weapons/g_shotg/tris.md2", EF_ROTATE,
		"models/weapons/v_shotg/tris.md2",
		"w_shotgun",
		"Shotgun",
		0,
		1,
		"Shells",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_SHOTGUN,
		nil,
		0,
		"weapons/shotgf1b.wav weapons/shotgr1b.wav"
	},

	/* QUAKED weapon_supershotgun (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"weapon_supershotgun",
		Pickup_Weapon,
		Use_Weapon,
		Drop_Weapon,
		Weapon_SuperShotgun,
		"misc/w_pkup.wav",
		"models/weapons/g_shotg2/tris.md2", EF_ROTATE,
		"models/weapons/v_shotg2/tris.md2",
		"w_sshotgun",
		"Super Shotgun",
		0,
		2,
		"Shells",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_SUPERSHOTGUN,
		nil,
		0,
		"weapons/sshotf1b.wav"
	},

	/* QUAKED weapon_machinegun (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"weapon_machinegun",
		Pickup_Weapon,
		Use_Weapon,
		Drop_Weapon,
		Weapon_Machinegun,
		"misc/w_pkup.wav",
		"models/weapons/g_machn/tris.md2", EF_ROTATE,
		"models/weapons/v_machn/tris.md2",
		"w_machinegun",
		"Machinegun",
		0,
		1,
		"Bullets",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_MACHINEGUN,
		nil,
		0,
		"weapons/machgf1b.wav weapons/machgf2b.wav weapons/machgf3b.wav weapons/machgf4b.wav weapons/machgf5b.wav"
	},

	/* QUAKED weapon_chaingun (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"weapon_chaingun",
		Pickup_Weapon,
		Use_Weapon,
		Drop_Weapon,
		Weapon_Chaingun,
		"misc/w_pkup.wav",
		"models/weapons/g_chain/tris.md2", EF_ROTATE,
		"models/weapons/v_chain/tris.md2",
		"w_chaingun",
		"Chaingun",
		0,
		1,
		"Bullets",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_CHAINGUN,
		nil,
		0,
		"weapons/chngnu1a.wav weapons/chngnl1a.wav weapons/machgf3b.wav` weapons/chngnd1a.wav"
	},

	/* QUAKED ammo_grenades (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"ammo_grenades",
		Pickup_Ammo,
		Use_Weapon,
		Drop_Ammo,
		Weapon_Grenade,
		"misc/am_pkup.wav",
		"models/items/ammo/grenades/medium/tris.md2", 0,
		"models/weapons/v_handgr/tris.md2",
		"a_grenades",
		"Grenades",
		3,
		5,
		"grenades",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_GRENADES,
		nil,
		AMMO_GRENADES,
		"weapons/hgrent1a.wav weapons/hgrena1b.wav weapons/hgrenc1b.wav weapons/hgrenb1a.wav weapons/hgrenb2a.wav "
	},

	/* QUAKED weapon_grenadelauncher (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"weapon_grenadelauncher",
		Pickup_Weapon,
		Use_Weapon,
		Drop_Weapon,
		Weapon_GrenadeLauncher,
		"misc/w_pkup.wav",
		"models/weapons/g_launch/tris.md2", EF_ROTATE,
		"models/weapons/v_launch/tris.md2",
		"w_glauncher",
		"Grenade Launcher",
		0,
		1,
		"Grenades",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_GRENADELAUNCHER,
		nil,
		0,
		"models/objects/grenade/tris.md2 weapons/grenlf1a.wav weapons/grenlr1b.wav weapons/grenlb1b.wav"
	},

	/* QUAKED weapon_rocketlauncher (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"weapon_rocketlauncher",
		Pickup_Weapon,
		Use_Weapon,
		Drop_Weapon,
		Weapon_RocketLauncher,
		"misc/w_pkup.wav",
		"models/weapons/g_rocket/tris.md2", EF_ROTATE,
		"models/weapons/v_rocket/tris.md2",
		"w_rlauncher",
		"Rocket Launcher",
		0,
		1,
		"Rockets",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_ROCKETLAUNCHER,
		nil,
		0,
		"models/objects/rocket/tris.md2 weapons/rockfly.wav weapons/rocklf1a.wav weapons/rocklr1b.wav models/objects/debris2/tris.md2"
	},

	/* QUAKED weapon_hyperblaster (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"weapon_hyperblaster",
		Pickup_Weapon,
		Use_Weapon,
		Drop_Weapon,
		Weapon_HyperBlaster,
		"misc/w_pkup.wav",
		"models/weapons/g_hyperb/tris.md2", EF_ROTATE,
		"models/weapons/v_hyperb/tris.md2",
		"w_hyperblaster",
		"HyperBlaster",
		0,
		1,
		"Cells",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_HYPERBLASTER,
		nil,
		0,
		"weapons/hyprbu1a.wav weapons/hyprbl1a.wav weapons/hyprbf1a.wav weapons/hyprbd1a.wav misc/lasfly.wav"
	},

	/* QUAKED weapon_railgun (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"weapon_railgun",
		Pickup_Weapon,
		Use_Weapon,
		Drop_Weapon,
		Weapon_Railgun,
		"misc/w_pkup.wav",
		"models/weapons/g_rail/tris.md2", EF_ROTATE,
		"models/weapons/v_rail/tris.md2",
		"w_railgun",
		"Railgun",
		0,
		1,
		"Slugs",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_RAILGUN,
		nil,
		0,
		"weapons/rg_hum.wav"
	},

	/* QUAKED weapon_bfg (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"weapon_bfg",
		Pickup_Weapon,
		Use_Weapon,
		Drop_Weapon,
		Weapon_BFG,
		"misc/w_pkup.wav",
		"models/weapons/g_bfg/tris.md2", EF_ROTATE,
		"models/weapons/v_bfg/tris.md2",
		"w_bfg",
		"BFG10K",
		0,
		50,
		"Cells",
		bit.bor(IT_WEAPON, IT_STAY_COOP),
		WEAP_BFG,
		nil,
		0,
		"sprites/s_bfg1.sp2 sprites/s_bfg2.sp2 sprites/s_bfg3.sp2 weapons/bfg__f1y.wav weapons/bfg__l1a.wav weapons/bfg__x1b.wav weapons/bfg_hum.wav"
	},

	/* QUAKED ammo_shells (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"ammo_shells",
		Pickup_Ammo,
		nil,
		Drop_Ammo,
		nil,
		"misc/am_pkup.wav",
		"models/items/ammo/shells/medium/tris.md2", 0,
		nil,
		"a_shells",
		"Shells",
		3,
		10,
		nil,
		IT_AMMO,
		0,
		nil,
		AMMO_SHELLS,
		""
	},

	/* QUAKED ammo_bullets (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"ammo_bullets",
		Pickup_Ammo,
		nil,
		Drop_Ammo,
		nil,
		"misc/am_pkup.wav",
		"models/items/ammo/bullets/medium/tris.md2", 0,
		nil,
		"a_bullets",
		"Bullets",
		3,
		50,
		nil,
		IT_AMMO,
		0,
		nil,
		AMMO_BULLETS,
		""
	},

	/* QUAKED ammo_cells (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"ammo_cells",
		Pickup_Ammo,
		nil,
		Drop_Ammo,
		nil,
		"misc/am_pkup.wav",
		"models/items/ammo/cells/medium/tris.md2", 0,
		nil,
		"a_cells",
		"Cells",
		3,
		50,
		nil,
		IT_AMMO,
		0,
		nil,
		AMMO_CELLS,
		""
	},

	/* QUAKED ammo_rockets (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"ammo_rockets",
		Pickup_Ammo,
		nil,
		Drop_Ammo,
		nil,
		"misc/am_pkup.wav",
		"models/items/ammo/rockets/medium/tris.md2", 0,
		nil,
		"a_rockets",
		"Rockets",
		3,
		5,
		nil,
		IT_AMMO,
		0,
		nil,
		AMMO_ROCKETS,
		""
	},

	/* QUAKED ammo_slugs (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"ammo_slugs",
		Pickup_Ammo,
		nil,
		Drop_Ammo,
		nil,
		"misc/am_pkup.wav",
		"models/items/ammo/slugs/medium/tris.md2", 0,
		nil,
		"a_slugs",
		"Slugs",
		3,
		10,
		nil,
		IT_AMMO,
		0,
		nil,
		AMMO_SLUGS,
		""
	},

	/* QUAKED item_quad (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_quad",
		Pickup_Powerup,
		Use_Quad,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/quaddama/tris.md2", EF_ROTATE,
		nil,
		"p_quad",
		"Quad Damage",
		2,
		60,
		nil,
		bit.bor(IT_POWERUP, IT_INSTANT_USE),
		0,
		nil,
		0,
		"items/damage.wav items/damage2.wav items/damage3.wav"
	},

	/* QUAKED item_invulnerability (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_invulnerability",
		Pickup_Powerup,
		Use_Invulnerability,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/invulner/tris.md2", EF_ROTATE,
		nil,
		"p_invulnerability",
		"Invulnerability",
		2,
		300,
		nil,
		bit.bor(IT_POWERUP, IT_INSTANT_USE),
		0,
		nil,
		0,
		"items/protect.wav items/protect2.wav items/protect4.wav"
	},

	/* QUAKED item_silencer (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_silencer",
		Pickup_Powerup,
		Use_Silencer,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/silencer/tris.md2", EF_ROTATE,
		nil,
		"p_silencer",
		"Silencer",
		2,
		60,
		nil,
		bit.bor(IT_POWERUP, IT_INSTANT_USE),
		0,
		nil,
		0,
		""
	},

	/* QUAKED item_breather (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_breather",
		Pickup_Powerup,
		Use_Breather,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/breather/tris.md2", EF_ROTATE,
		nil,
		"p_rebreather",
		"Rebreather",
		2,
		60,
		nil,
		bit.bor(IT_STAY_COOP, IT_POWERUP, IT_INSTANT_USE),
		0,
		nil,
		0,
		"items/airout.wav"
	},

	/* QUAKED item_enviro (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_enviro",
		Pickup_Powerup,
		Use_Envirosuit,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/enviro/tris.md2", EF_ROTATE,
		nil,
		"p_envirosuit",
		"Environment Suit",
		2,
		60,
		nil,
		bit.bor(IT_STAY_COOP, IT_POWERUP, IT_INSTANT_USE),
		0,
		nil,
		0,
		"items/airout.wav"
	},

	/* QUAKED item_ancient_head (.3 .3 1) (-16 -16 -16) (16 16 16)
	   Special item that gives +2 to maximum health */
	{
		"item_ancient_head",
		Pickup_AncientHead,
		nil,
		nil,
		nil,
		"items/pkup.wav",
		"models/items/c_head/tris.md2", EF_ROTATE,
		nil,
		"i_fixme",
		"Ancient Head",
		2,
		60,
		nil,
		0,
		0,
		nil,
		0,
		""
	},

	/* QUAKED item_adrenaline (.3 .3 1) (-16 -16 -16) (16 16 16)
	   gives +1 to maximum health */
	{
		"item_adrenaline",
		Pickup_Adrenaline,
		nil,
		nil,
		nil,
		"items/pkup.wav",
		"models/items/adrenal/tris.md2", EF_ROTATE,
		nil,
		"p_adrenaline",
		"Adrenaline",
		2,
		60,
		nil,
		0,
		0,
		nil,
		0,
		""
	},

	/* QUAKED item_bandolier (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_bandolier",
		Pickup_Bandolier,
		nil,
		nil,
		nil,
		"items/pkup.wav",
		"models/items/band/tris.md2", EF_ROTATE,
		nil,
		"p_bandolier",
		"Bandolier",
		2,
		60,
		nil,
		0,
		0,
		nil,
		0,
		""
	},

	/* QUAKED item_pack (.3 .3 1) (-16 -16 -16) (16 16 16) */
	{
		"item_pack",
		Pickup_Pack,
		nil,
		nil,
		nil,
		"items/pkup.wav",
		"models/items/pack/tris.md2", EF_ROTATE,
		nil,
		"i_pack",
		"Ammo Pack",
		2,
		180,
		nil,
		0,
		0,
		nil,
		0,
		""
	},

	/* QUAKED key_data_cd (0 .5 .8) (-16 -16 -16) (16 16 16)
	   key for computer centers */
	{
		"key_data_cd",
		Pickup_Key,
		nil,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/keys/data_cd/tris.md2", EF_ROTATE,
		nil,
		"k_datacd",
		"Data CD",
		2,
		0,
		nil,
		bit.bor(IT_STAY_COOP, IT_KEY),
		0,
		nil,
		0,
		""
	},

	/* QUAKED key_power_cube (0 .5 .8) (-16 -16 -16) (16 16 16) TRIGGER_SPAWN NO_TOUCH
	   warehouse circuits */
	{
		"key_power_cube",
		Pickup_Key,
		nil,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/keys/power/tris.md2", EF_ROTATE,
		nil,
		"k_powercube",
		"Power Cube",
		2,
		0,
		nil,
		bit.bor(IT_STAY_COOP, IT_KEY),
		0,
		nil,
		0,
		""
	},

	/* QUAKED key_pyramid (0 .5 .8) (-16 -16 -16) (16 16 16)
	   key for the entrance of jail3 */
	{
		"key_pyramid",
		Pickup_Key,
		nil,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/keys/pyramid/tris.md2", EF_ROTATE,
		nil,
		"k_pyramid",
		"Pyramid Key",
		2,
		0,
		nil,
		bit.bor(IT_STAY_COOP, IT_KEY),
		0,
		nil,
		0,
		""
	},

	/* QUAKED key_data_spinner (0 .5 .8) (-16 -16 -16) (16 16 16)
	   key for the city computer */
	{
		"key_data_spinner",
		Pickup_Key,
		nil,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/keys/spinner/tris.md2", EF_ROTATE,
		nil,
		"k_dataspin",
		"Data Spinner",
		2,
		0,
		nil,
		bit.bor(IT_STAY_COOP, IT_KEY),
		0,
		nil,
		0,
		""
	},

	/* QUAKED key_pass (0 .5 .8) (-16 -16 -16) (16 16 16)
	   security pass for the security level */
	{
		"key_pass",
		Pickup_Key,
		nil,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/keys/pass/tris.md2", EF_ROTATE,
		nil,
		"k_security",
		"Security Pass",
		2,
		0,
		nil,
		bit.bor(IT_STAY_COOP, IT_KEY),
		0,
		nil,
		0,
		""
	},

	/* QUAKED key_blue_key (0 .5 .8) (-16 -16 -16) (16 16 16)
	   normal door key - blue */
	{
		"key_blue_key",
		Pickup_Key,
		nil,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/keys/key/tris.md2", EF_ROTATE,
		nil,
		"k_bluekey",
		"Blue Key",
		2,
		0,
		nil,
		bit.bor(IT_STAY_COOP, IT_KEY),
		0,
		nil,
		0,
		""
	},

	/* QUAKED key_red_key (0 .5 .8) (-16 -16 -16) (16 16 16)
	   normal door key - red */
	{
		"key_red_key",
		Pickup_Key,
		nil,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/keys/red_key/tris.md2", EF_ROTATE,
		nil,
		"k_redkey",
		"Red Key",
		2,
		0,
		nil,
		bit.bor(IT_STAY_COOP, IT_KEY),
		0,
		nil,
		0,
		""
	},

	/* QUAKED key_commander_head (0 .5 .8) (-16 -16 -16) (16 16 16)
	   tank commander's head */
	{
		"key_commander_head",
		Pickup_Key,
		nil,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/monsters/commandr/head/tris.md2", EF_GIB,
		nil,
		"k_comhead",
		"Commander's Head",
		2,
		0,
		nil,
		bit.bor(IT_STAY_COOP, IT_KEY),
		0,
		nil,
		0,
		""
	},

	/* QUAKED key_airstrike_target (0 .5 .8) (-16 -16 -16) (16 16 16) */
	{
		"key_airstrike_target",
		Pickup_Key,
		nil,
		Drop_General,
		nil,
		"items/pkup.wav",
		"models/items/keys/target/tris.md2", EF_ROTATE,
		nil,
		"i_airstrike",
		"Airstrike Marker",
		2,
		0,
		nil,
		bit.bor(IT_STAY_COOP, IT_KEY),
		0,
		nil,
		0,
		""
	},

	{
		"item_health",
		Pickup_Health,
		nil,
		nil,
		nil,
		"items/pkup.wav",
		"models/items/healing/medium/tris.md2", 0,
		nil,
		"i_health",
		"Health",
		3,
		10,
		nil,
		0,
		0,
		nil,
		0,
		"items/s_health.wav items/n_health.wav items/l_health.wav items/m_health.wav"
	},

	{
		"item_health_small",
		Pickup_Health,
		nil,
		nil,
		nil,
		"items/pkup.wav",
		"models/items/healing/stimpack/tris.md2", 0,
		nil,
		"i_health",
		"Health",
		3,
		2,
		nil,
		0,
		0,
		nil,
		0,
		"items/s_health.wav items/n_health.wav items/l_health.wav items/m_health.wav"
	},

	{
		"item_health_large",
		Pickup_Health,
		nil,
		nil,
		nil,
		"items/pkup.wav",
		"models/items/healing/large/tris.md2", 0,
		nil,
		"i_health",
		"Health",
		3,
		25,
		nil,
		0,
		0,
		nil,
		0,
		"items/s_health.wav items/n_health.wav items/l_health.wav items/m_health.wav"
	},

	{
		"item_health_mega",
		Pickup_Health,
		nil,
		nil,
		nil,
		"items/pkup.wav",
		"models/items/mega_h/tris.md2", 0,
		nil,
		"i_health",
		"Health",
		3,
		100,
		nil,
		0,
		0,
		nil,
		0,
		"items/s_health.wav items/n_health.wav items/l_health.wav items/m_health.wav"
	},
}

for k,v in ipairs(item_table) do

    local t = {}
    t.classname = v[1]
    t.pickup = v[2]
    t.use = v[3]
    t.drop = v[4]
    t.weaponthink = v[5]
    t.pickup_sound = v[6]
    t.world_model = v[7]
    t.world_model_flags = v[8]
    t.view_model = v[9]
    t.icon = v[10]
    t.pickup_name = v[11]
    t.count_width = v[12]
    t.quantity = v[13]
    t.ammo = v[14]
    t.flags = v[15]
    t.weapmodel = v[16]
    t.info = v[17]
    t.tag = v[18]
    t.precaches = string.Explode(" ", v[19] or "")
    t.index = k
    item_table[k] = t

	configstrings[CS_ITEMS + k] = t.pickup_name

end

function item_find_by_class( classname )

    for _,v in ipairs(item_table) do
        if v.classname == classname then return v end
    end
    return nil

end

function item_find( pickup_name )

    for _,v in ipairs(item_table) do
        if v.pickup_name == pickup_name then return v end
    end
    return nil

end

function item_get_by_index( index )

    return item_table[index]

end

local jacket_armor_index = item_find("Jacket Armor").index
local combat_armor_index = item_find("Combat Armor").index
local body_armor_index = item_find("Body Armor").index
local power_shield_index = item_find("Power Shield").index
local power_screen_index = item_find("Power Screen").index

function PowerArmorType(ent)

    if not IsValid(ent) then return POWER_ARMOR_NONE end
    if not ent.client then return POWER_ARMOR_NONE end
    if not HasFlag(ent, FL_POWER_ARMOR) then return POWER_ARMOR_NONE end
    if ent.client.pers.inventory[power_shield_index] > 0 then return POWER_ARMOR_SHIELD end
    if ent.client.pers.inventory[power_screen_index] > 0 then return POWER_ARMOR_SCREEN end
    return POWER_ARMOR_NONE

end

function ArmorIndex(ent)

	print("BODY ARMOR: " .. tostring(body_armor_index))
	if not IsValid(ent) then return 0 end
    if not ent.client then return 0 end
	if ent.client.pers.inventory[jacket_armor_index] > 0 then return jacket_armor_index end
    if ent.client.pers.inventory[combat_armor_index] > 0 then return combat_armor_index end
	if ent.client.pers.inventory[body_armor_index] > 0 then return body_armor_index end
	return 0

end