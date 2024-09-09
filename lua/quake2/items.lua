module("quake2", package.seeall)

HEALTH_IGNORE_MAX = 1
HEALTH_TIMED = 2

local jacket_armor_index = nil
local combat_armor_index = nil
local body_armor_index = nil
local power_shield_index = nil
local power_screen_index = nil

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

function item_do_respawn( ent )

    if ent.team and ent.team ~= "" then

        local master = ent.teammaster
        local count = 0
        local ent = master
        while ent do
            count = count + 1
            ent = ent.chain
        end

        local choice = math.random(1, count)
        ent = master
        count = 0
        while ent do
            count = count + 1
            if count == choice then break end
            ent = ent.chain
        end

    end

	ent:ClearFlagSV( SVF_NOCLIENT )
	ent:SetSolid( SOLID_BBOX )
	ent:SetSolidFlags( FSOLID_TRIGGER )
	ent:PostEvent( EV_ITEM_RESPAWN )

end

local function SetRespawn( ent, delay )

	ent:SetFlag( FL_RESPAWN )
	ent:SetFlagSV( SVF_NOCLIENT )
	ent:SetSolid( SOLID_NONE )
	ent:SetSolidFlags( FSOLID_NOT_SOLID )
	ent.nextthink = level.time + delay
	ent.think = item_do_respawn

end

local function Pickup_Powerup( ent, other )

	local client = other.client
	local session = session_get()
	local quantity = client.pers.inventory[ent.item.index]

	if (session.skill == SKILL_MEDIUM and quantity >= 2) or (session.skill >= SKILL_HARD and quantity >= 1) then
		return false
	end

	if session.coop ~= 0 and bit.band(ent.item.flags, IT_STAY_COOP) ~= 0 and quantity > 0 then
		return false
	end

	client.pers.inventory[ent.item.index] = client.pers.inventory[ent.item.index] + 1

	if bit.band(ent.spawnflags, DROPPED_ITEM) == 0 and session.deathmatch ~= 0 then
		SetRespawn(ent, ent.item.quantity)
	end

	return true

end

local function Pickup_Adrenaline( ent, other )

	if session_get().deathmatch == 0 then
		other:SetMaxHealth( other:GetMaxHealth() + 1 )
	end

	if other:Health() < other:GetMaxHealth() then
		other:SetHealth( other:GetMaxHealth() )
	end

	if bit.band(ent.spawnflags, DROPPED_ITEM) == 0 and session_get().deathmatch ~= 0 then
		SetRespawn(ent, ent.item.quantity)
	end

	return true

end

local function Pickup_AncientHead( ent, other )

	other:SetMaxHealth( other:GetMaxHealth() + 2 )

	if bit.band(ent.spawnflags, DROPPED_ITEM) == 0 and session_get().deathmatch ~= 0 then
		SetRespawn(ent, ent.item.quantity)
	end

	return true

end

local function Pickup_Bandolier( ent, other )

	local client = other.client
	local inventory = client.pers.inventory

	if client.pers.max_bullets < 250 then
		client.pers.max_bullets = 250
	end

	if client.pers.max_shells < 150 then
		client.pers.max_shells = 150
	end

	if client.pers.max_cells < 250 then
		client.pers.max_cells = 250
	end

	if client.pers.max_slugs < 75 then
		client.pers.max_slugs = 75
	end

	local item = item_find("Bullets")
	inventory[item.index] = math.min(inventory[item.index] + item.quantity, client.pers.max_bullets)

	local item = item_find("Shells")
	inventory[item.index] = math.min(inventory[item.index] + item.quantity, client.pers.max_shells)

	if bit.band(ent.spawnflags, DROPPED_ITEM) == 0 and session_get().deathmatch ~= 0 then
		SetRespawn(ent, ent.item.quantity)
	end

	return true

end

local function Pickup_Pack( ent, other )

	local client = other.client
	local inventory = client.pers.inventory

	if client.pers.max_bullets < 300 then
		client.pers.max_bullets = 300
	end

	if client.pers.max_shells < 200 then
		client.pers.max_shells = 200
	end

	if client.pers.max_rockets < 100 then
		client.pers.max_rockets = 100
	end

	if client.pers.max_grenades < 100 then
		client.pers.max_grenades = 100
	end

	if client.pers.max_cells < 300 then
		client.pers.max_cells = 300
	end

	if client.pers.max_slugs < 100 then
		client.pers.max_slugs = 100
	end

	local item = item_find("Bullets")
	inventory[item.index] = math.min(inventory[item.index] + item.quantity, client.pers.max_bullets)

	local item = item_find("Shells")
	inventory[item.index] = math.min(inventory[item.index] + item.quantity, client.pers.max_shells)

	local item = item_find("Cells")
	inventory[item.index] = math.min(inventory[item.index] + item.quantity, client.pers.max_cells)

	local item = item_find("Grenades")
	inventory[item.index] = math.min(inventory[item.index] + item.quantity, client.pers.max_grenades)

	local item = item_find("Rockets")
	inventory[item.index] = math.min(inventory[item.index] + item.quantity, client.pers.max_rockets)

	local item = item_find("Slugs")
	inventory[item.index] = math.min(inventory[item.index] + item.quantity, client.pers.max_slugs)

	if bit.band(ent.spawnflags, DROPPED_ITEM) == 0 and session_get().deathmatch ~= 0 then
		SetRespawn(ent, ent.item.quantity)
	end

	return true

end

local quad_drop_timeout_hack = nil
local function Use_Quad( ent, item )

	local timeout = 0
	if not IsValid(ent) or item == nil then return end

	ent.client.pers.inventory[item.index] = ent.client.pers.inventory[item.index] - 1
	ValidateSelectedItem(ent)

	if quad_drop_timeout_hack then
		timeout = quad_drop_timeout_hack
		quad_drop_timeout_hack = 0
	else
		timeout = 300
	end

	if ent.client.quad_framenum > level.framenum then
		ent.client.quad_framenum = ent.client.quad_framenum + timeout
	else
		ent.client.quad_framenum = level.framenum + timeout
	end
	ent:EmitSound("quake2/items/damage.wav", 75, 100, 1, CHAN_ITEM)

end

local function Use_Breather( ent, item )

	if not IsValid(ent) or item == nil then return end

	ent.client.pers.inventory[item.index] = ent.client.pers.inventory[item.index] - 1
	ValidateSelectedItem(ent)

	if ent.client.breather_framenum > level.framenum then
		ent.client.breather_framenum = ent.client.breather_framenum + 300
	else
		ent.client.breather_framenum = level.framenum + 300
	end

end

local function Use_Envirosuit( ent, item )

	if not IsValid(ent) or item == nil then return end

	ent.client.pers.inventory[item.index] = ent.client.pers.inventory[item.index] - 1
	ValidateSelectedItem(ent)

	if ent.client.enviro_framenum > level.framenum then
		ent.client.enviro_framenum = ent.client.enviro_framenum + 300
	else
		ent.client.enviro_framenum = level.framenum + 300
	end

end

local function Use_Invulnerability( ent, item )

	if not IsValid(ent) or item == nil then return end

	ent.client.pers.inventory[item.index] = ent.client.pers.inventory[item.index] - 1
	ValidateSelectedItem(ent)

	if ent.client.invincible_framenum > level.framenum then
		ent.client.invincible_framenum = ent.client.invincible_framenum + 300
	else
		ent.client.invincible_framenum = level.framenum + 300
	end
	ent:EmitSound("quake2/items/protect.wav", 75, 100, 1, CHAN_ITEM)

end

local function Use_Silencer( ent, item )

	if not IsValid(ent) or item == nil then return end

	ent.client.pers.inventory[item.index] = ent.client.pers.inventory[item.index] - 1
	ValidateSelectedItem(ent)
	ent.client.silencer_shots = ent.client.silencer_shots + 30

end

local function Pickup_Key( ent, other )

	local client = other.client

	if session_get().coop ~= 0 then

		if ent.item.classname == "key_power_cube" then

			local cubes = client.pers.power_cubes
			local sf = bit.rshift(bit.band(ent.spawnflags, 0x0000FF00), 8)
			if bit.band(cubes, sf) ~= 0 then return false end

			client.pers.inventory[ent.item.index] = client.pers.inventory[ent.item.index] + 1
			client.pers.power_cubes = bit.bor(client.pers.power_cubes, sf)

		else

			if client.pers.inventory[ent.item.index] ~= 0 then return false end
			client.pers.inventory[ent.item.index] = 1

		end

		return true

	end

	client.pers.inventory[ent.item.index] = client.pers.inventory[ent.item.index] + 1
	return true

end

local function Add_Ammo( ent, item, count )

	local client = ent.client
	local max = 0

	if item.tag == AMMO_BULLETS then
		max = client.pers.max_bullets
	elseif item.tag == AMMO_SHELLS then
		max = client.pers.max_shells
	elseif item.tag == AMMO_ROCKETS then
		max = client.pers.max_rockets
	elseif item.tag == AMMO_GRENADES then
		max = client.pers.max_grenades
	elseif item.tag == AMMO_CELLS then
		max = client.pers.max_cells
	elseif item.tag == AMMO_SLUGS then
		max = client.pers.max_slugs
	else
		return false
	end

	local index = item.index

	if client.pers.inventory[index] == max then return false end
	client.pers.inventory[index] = math.min(client.pers.inventory[index] + count, max)
	return true

end

local function Pickup_Ammo( ent, other )

	local client = other.client
	local weapon = bit.band( ent.item.flags, IT_WEAPON ) ~= 0
	local count = 0

	if weapon and bit.band(session_get().dmflags, DF_INFINITE_AMMO) ~= 0 then
		count = 1000
	elseif ent.count ~= 0 then
		count = ent.count
	else
		count = ent.item.quantity
	end

	local oldcount = client.pers.inventory[ent.item.index]

	if not Add_Ammo(other, ent.item, count) then
		return false
	end

	if ent.item.classname == "ammo_grenades" then
		other:Give( "q2_weapon_grenade" )
	end

	if weapon and oldcount == 0 then
		if client.pers.weapon ~= ent.item and 
		( session_get().deathmatch == 0 or client.pers.weapon == item_find("blaster") ) then
			client.newweapon = ent.item
		end
	end

	if bit.band(ent.spawnflags, DROPPED_ITEM + DROPPED_PLAYER_ITEM) == 0 and session_get().deathmatch ~= 0 then
		SetRespawn(ent, 30)
	end

	return true

end

local function Pickup_Weapon( ent, other )

	local client = other.client
	local index = ent.item.index
	local session = session_get()

	if bit.band(session.dmflags, DF_WEAPONS_STAY) ~= 0 or session.coop ~= 0 then

		if client.pers.inventory[index] ~= 0 then

			if bit.band(ent.spawnflags, DROPPED_ITEM + DROPPED_PLAYER_ITEM) == 0 and 
			(session.coop_pickup_weapons == 0 or ent:HasFlag(FL_COOP_TAKEN) ) then

				return false

			end

		end

	end

	client.pers.inventory[index] = client.pers.inventory[index] + 1

	if bit.band(ent.spawnflags, DROPPED_ITEM) == 0 then

		local ammo = item_find(ent.item.ammo or "")

		if ammo ~= nil then
			if bit.band(session.dmflags, DF_INFINITE_AMMO) ~= 0 then
				Add_Ammo(other, ammo, 1000)
			else
				Add_Ammo(other, ammo, ammo.quantity)
			end

			if bit.band(ent.spawnflags, DROPPED_PLAYER_ITEM) == 0 then

				if session.deathmatch ~= 0 then

					if bit.band(session.dmflags, DF_WEAPONS_STAY) ~= 0 then

						ent:SetFlag(FL_RESPAWN)

					else

						SetRespawn(ent, 30)

					end

				end

				if session.coop ~= 0 then

					ent:SetFlag(FL_RESPAWN)
					ent:SetFlag(FL_COOP_TAKEN)

				end

			end
		end

	end

	if client.pers.weapon ~= ent.item and client.pers.inventory[index] == 1 and 
	(session.deathmatch == 0 or client.pers.weapon == item_find("Blaster")) then
		client.newweapon = ent.item
	end

	local weap_class = "q2_" .. ent.item.classname
	other:Give( weap_class )

	return true

end

local function MegaHealth_think( ent )

	local owner = ent:GetOwner()
	if not IsValid(owner) then return end

	if owner:Health() > owner:GetMaxHealth() then
		ent.nextthink = level.time + 1
		owner:SetHealth( owner:Health() - 1 )
		return
	end

	if bit.band(ent.spawnflags, DROPPED_ITEM) == 0 and session_get().deathmatch ~= 0 then
		SetRespawn(ent, 20)
	else
		ent:Remove()
	end

end

local function Pickup_Health( ent, other )

	if bit.band(ent.style, HEALTH_IGNORE_MAX) == 0 then
		if other:Health() >= other:GetMaxHealth() then
			return false
		end
	end

	other:SetHealth( other:Health() + ent.count )

	if bit.band(ent.style, HEALTH_IGNORE_MAX) == 0 then
		if other:Health() >= other:GetMaxHealth() then
			other:SetHealth( other:GetMaxHealth() )
		end
	end

	if bit.band(ent.style, HEALTH_TIMED) ~= 0 then
		ent.think = MegaHealth_think
		ent.nextthink = level.time + 5
		ent:SetOwner( other )
		ent:SetFlag( FL_RESPAWN )
		ent:SetFlagSV( SVF_NOCLIENT )
		ent:SetSolid( SOLID_NONE )
		ent:SetSolidFlags( FSOLID_NOT_SOLID )
	else
		if bit.band(ent.spawnflags, DROPPED_ITEM) == 0 and session_get().deathmatch ~= 0 then
			SetRespawn(ent, 30)
		end
	end

	if ent.count == 2 then

		other:EmitSound( "quake2/items/s_health.wav", 75, 100, 1, CHAN_ITEM )

	elseif ent.count == 10 then

		other:EmitSound( "quake2/items/n_health.wav", 75, 100, 1, CHAN_ITEM )

	elseif ent.count == 25 then

		other:EmitSound( "quake2/items/l_health.wav", 75, 100, 1, CHAN_ITEM )

	else

		other:EmitSound( "quake2/items/m_health.wav", 75, 100, 1, CHAN_ITEM )

	end

	return true

end

local function Pickup_Armor( ent, other )

	local newinfo = ent.item.info
	local oldinfo = nil
	local old_armor_index = ArmorIndex(other)
	local client = other.client

	if ent.item.tag == ARMOR_SHARD then
		if old_armor_index == 0 then
			client.pers.inventory[jacket_armor_index] = 2
		else
			client.pers.inventory[old_armor_index] = client.pers.inventory[old_armor_index] + 2
		end
	elseif old_armor_index == 0 then
		client.pers.inventory[ent.item.index] = newinfo.base_count
	else
		if old_armor_index == jacket_armor_index then
			oldinfo = jacketarmor_info
		elseif old_armor_index == combat_armor_index then
			oldinfo = combatarmor_info
		else
			oldinfo = bodyarmor_info
		end

		local newcount = 0
		if newinfo.normal_protection > oldinfo.normal_protection then
			local salvage = oldinfo.normal_protection / newinfo.normal_protection
			local salvage_count = math.floor( salvage * client.pers.inventory[old_armor_index] )
			newcount = math.min(newinfo.base_count + salvage_count, newinfo.max_count)

			client.pers.inventory[old_armor_index] = 0
			client.pers.inventory[ent.item.index] = newcount
		else
			local salvage = newinfo.normal_protection / oldinfo.normal_protection
			local salvage_count = math.floor( salvage * newinfo.base_count )
			newcount = math.min(client.pers.inventory[old_armor_index] + salvage_count, oldinfo.max_count)

			if client.pers.inventory[old_armor_index] >= newcount then return false end
			client.pers.inventory[old_armor_index] = newcount
		end
	end

	if bit.band(ent.spawnflags, DROPPED_ITEM) == 0 and session_get().deathmatch ~= 0 then
		SetRespawn(ent, 20)
	end

	return true

end

local function Use_PowerArmor( ent, item )

	if bit.band(ent.flags, FL_POWER_ARMOR) ~= 0 then
		ent.flags = bit.band(ent.flags, bit.bnot(FL_POWER_ARMOR))
		ent:EmitSound("quake2/misc/power2.wav", 75, 100, 1, CHAN_AUTO)
	else
		local cells_index = item_find("Cells").index
		if ent.client.pers.inventory[cells_index] == 0 then
			gi.cprintf(ent, PRINT_HIGH, "No cells for power armor.\n")
			return
		end

		ent.flags = bit.bor(ent.flags, FL_POWER_ARMOR)
		ent:EmitSound("quake2/misc/power1.wav", 75, 100, 1, CHAN_AUTO)
	end

end

local function Pickup_PowerArmor( ent, other )

	local quantity = other.client.pers.inventory[ ent.item.index ]
	other.client.pers.inventory[ ent.item.index ] = quantity + 1

	if session_get().deathmatch ~= 0 then
		SetRespawn(ent, ent.item.quantity)

		if quantity == 0 then
			ent.item.use(other, ent.item)
		end
	end

	return true

end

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
		Pickup_Weapon,
		Use_Weapon,
		nil,
		Weapon_Blaster,
		"misc/w_pkup.wav",
		"models/weapons/g_blast/tris.md2", EF_ROTATE,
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
		bit.bor(IT_WEAPON, IT_AMMO),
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
		nil,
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
		nil,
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
		nil,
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
		nil,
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

	if t.pickup_sound then
		t.pickup_sound = "quake2/" .. t.pickup_sound
	end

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
        if string.lower(v.pickup_name) == string.lower(pickup_name) then return v end
    end
    return nil

end

function item_get_by_index( index )

    return item_table[index]

end

local drop_angles = Angle()
function item_drop( ent, item )

	local dropped = ents.Create( "q2_base_item" )
	dropped:SetKeyValue("q2_item", item.classname)
	dropped:SetKeyValue("spawnflags", DROPPED_ITEM)
	dropped:SetPos(ent:GetPos())

	-- TODO: MOVETYPE_TOSS
	-- drop_temp_touch ( g_items.c 1327 )
	-- drop_make_touchable

	if math.random() > 0.5 then
		drop_angles:SetUnpacked(0, math.random() * 45, 0)
	else
		drop_angles:SetUnpacked(0, -math.random() * 45, 0)
	end

	dropped:SetAngles(drop_angles)
	dropped:Spawn()
	dropped:Activate()
	dropped:SetFlagRFX(RF_GLOW)
	dropped.owner = ent
	dropped.velocity = drop_angles:Forward()
	dropped.velocity:Mul(100)
	dropped.velocity.z = 300

end

local health = item_find_by_class("item_health")
health.count = 10

local health_small = item_find_by_class("item_health_small")
health_small.count = 2
health_small.style = HEALTH_IGNORE_MAX

local health_large = item_find_by_class("item_health_large")
health_large.count = 25

local health_mega = item_find_by_class("item_health_mega")
health_mega.count = 100
health_mega.style = bit.bor(HEALTH_IGNORE_MAX, HEALTH_TIMED)


jacket_armor_index = item_find("Jacket Armor").index
combat_armor_index = item_find("Combat Armor").index
body_armor_index = item_find("Body Armor").index
power_shield_index = item_find("Power Shield").index
power_screen_index = item_find("Power Screen").index

item_ammo_shells = item_find_by_class("ammo_shells")
item_ammo_bullets = item_find_by_class("ammo_bullets")
item_ammo_rockets = item_find_by_class("ammo_rockets")
item_ammo_cells = item_find_by_class("ammo_cells")
item_ammo_slugs = item_find_by_class("ammo_slugs")
item_ammo_grenades = item_find_by_class("ammo_grenades")

function PowerArmorType(ent)

    if not IsValid(ent) then return POWER_ARMOR_NONE end
    if not ent.client then return POWER_ARMOR_NONE end
    if not HasFlag(ent, FL_POWER_ARMOR) then return POWER_ARMOR_NONE end
    if ent.client.pers.inventory[power_shield_index] > 0 then return POWER_ARMOR_SHIELD end
    if ent.client.pers.inventory[power_screen_index] > 0 then return POWER_ARMOR_SCREEN end
    return POWER_ARMOR_NONE

end

function ArmorIndex(ent)

	--print("BODY ARMOR: " .. tostring(body_armor_index))
	if not IsValid(ent) then return 0 end
    if not ent.client then return 0 end
	if ent.client.pers.inventory[jacket_armor_index] > 0 then return jacket_armor_index end
    if ent.client.pers.inventory[combat_armor_index] > 0 then return combat_armor_index end
	if ent.client.pers.inventory[body_armor_index] > 0 then return body_armor_index end
	return 0

end

if SERVER then

	concommand.Add("q2_give_powercubes", function(p)
		p.client.pers.inventory[ item_find_by_class("key_power_cube").index ] = 100
		p.client.pers.power_cubes = 0xFFFFFFFF
	end)

	concommand.Add("q2_give_ammo", function(p,c,a)
		Add_Ammo(p, item_ammo_shells, 1000)
		Add_Ammo(p, item_ammo_bullets, 1000)
		Add_Ammo(p, item_ammo_rockets, 1000)
		Add_Ammo(p, item_ammo_cells, 1000)
		Add_Ammo(p, item_ammo_slugs, 1000)
		Add_Ammo(p, item_ammo_grenades, 10000)
	end)

	concommand.Add("q2_give_keys", function(p,c,a)

		for _,v in ipairs(item_table) do
			if bit.band(v.flags, IT_KEY) ~= 0 then
				p.client.pers.inventory[v.index] = 1
			end
		end

	end)

end

for _, item in ipairs(item_table) do

	--if item.classname == "weapon_blaster" then continue end
	scripted_ents.Register({
		Type = "point",
		Category = "Quake 2 Items",
		PrintName = item.pickup_name or item.classname,
		Spawnable = true,
		Initialize = function(self) self:Remove() end,
		SpawnFunction = function(self, ply, tr, ClassName)

			if not tr.Hit then return end

			local pos = tr.HitPos
			local ang = ply:EyeAngles()
			ang.p = 0
			ang.y = ang.y + 180

			local md2 = MD2_Load(item.world_model)
			if md2 then pos:Sub(Vector(0,0,md2.mins.z)) end
			local ent = ents.Create( "q2_base_item" )
			ent:SetKeyValue("q2_item", item.classname)
			ent:SetCreator(ply)
			ent:QSetAngles(ang)
			ent:QSetPos(pos)
			ent.SpawnedByPlayer = true
			ent:Spawn()
			ent:Activate()
			return ent

		end
	}, "q2_" .. item.classname)

end