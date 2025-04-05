module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

local cvar_debug_weapon_anims = nil
cvar_weapon_drawhands = nil

if CLIENT then
	cvar_debug_weapon_anims = CreateConVar(
		"q2_debug_weapon_anims", "0", FCVAR_ARCHIVE)

	cvar_weapon_drawhands = CreateConVar(
		"q2_cl_weapon_drawhands", "1", FCVAR_ARCHIVE)

	cvars.AddChangeCallback("q2_cl_weapon_drawhands", function()
		for _,v in ipairs(LocalPlayer():GetWeapons()) do
			if v.SetupQ2Assets then
				v:SetupQ2Assets(true)
			end
		end
	end, "cb_q2_cl_weapon_drawhands")
end

SWEP.PrintName = "Q2 Base Weapon"
SWEP.Slot = 0

--"models/weapons/mmod/c_pistol.mdl"
SWEP.ViewModel = "models/weapons/c_quake2.mdl"
SWEP.WorldModel	= "models/weapons/w_pistol.mdl"
SWEP.ViewModelFOV = 70 --54

SWEP.UseHands = true
SWEP.HoldType = "pistol"

util.PrecacheModel( SWEP.ViewModel )
util.PrecacheModel( SWEP.WorldModel )

SWEP.Primary.Delay = 1
SWEP.Primary.ClipSize = 1000
SWEP.Primary.DefaultClip = 0
SWEP.Primary.Ammo = "none"
SWEP.Primary.Sound = Sound( "weapons/357/357_fire2.wav" )
SWEP.Primary.Empty = Sound( "weapons/pistol/pistol_empty.wav" )
SWEP.Primary.Automatic = true

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Ammo	= "none"
SWEP.Secondary.Sound = Sound( "weapons/shotgun/shotgun_fire7.wav" )
SWEP.Secondary.Empty = Sound( "weapons/pistol/pistol_empty.wav" )
SWEP.Secondary.Automatic = false

SWEP.Spawnable = false
SWEP.Model = "models/weapons/v_shotg/tris.md2"
SWEP.QWorldModel = "models/weapons/g_shotg/tris.md2"
SWEP.IsQuake2 = true
SWEP.IsWeaponEntity = true

SWEP.FireFrames = {}
SWEP.PauseFrames = nil
SWEP.ActivateLast = 0
SWEP.FireLast = 0
SWEP.IdleLast = 0
SWEP.DeactivateLast = 0
SWEP.AmmoIndex = 0

SWEP.ViewOffset = Vector(4,1,1)
SWEP.SequenceInfo = {
    sequence = "idle",
}

SWEP.WM_Scale = Vector(0.7,0.7,0.7)
SWEP.WM_Translate = Vector(10,-3,15)
SWEP.WM_Rotate = Angle(180,180,0)

local _bor = bit.bor
local _band = bit.band
local _bnot = bit.bnot

local WEV_DEPLOY = 1

local LERPMODE_EXTRAPOLATE = 1
local LERPMODE_BONEBLEND = 2
local LERPMODE_HOLD = 3

function SWEP:SetupDataTables()

	self:NetworkVar( "Int", 0, "Frame" )
	self:NetworkVar( "Int", 1, "Event" )
	self:NetworkVar( "Int", 2, "FX" )
	self:NetworkVar( "Int", 3, "RFX" )

	if CLIENT then
		self:NetworkVarNotify( "Event", self.OnClientEvent )
	end

end

function SWEP:HasFlagFX( flag )
    return _band(self:GetFX(), flag) ~= 0
end

function SWEP:ClearFlagFX( flag )
    self:SetFX( _band( self:GetFX(), _bnot(flag) ) )
end

function SWEP:SetFlagFX( flag )
    self:SetFX( _bor( self:GetFX(), flag ) )
end

function SWEP:HasFlagRFX( flag )
    return _band(self:GetRFX(), flag) ~= 0
end

function SWEP:ClearFlagRFX( flag )
    self:SetRFX( _band( self:GetRFX(), _bnot(flag) ) )
end

function SWEP:SetFlagRFX( flag )
    self:SetRFX( _bor( self:GetRFX(), flag ) )
end

function SWEP:QGetPos() return self:GetPos() end
function SWEP:QGetAngles() return self:GetAngles() end

function SWEP:SetupQ2Assets(force_recache)

	local hide_tris = nil
	if cvar_weapon_drawhands:GetBool() then
		hide_tris = self.HideVMTris
		self.UseHands = true
	else
		self.UseHands = false
	end

	self.md2 = MD2_Load(self.Model, 1.0, hide_tris, nil, force_recache)
	if self.QWorldModel then
		self.wmd2 = MD2_Load(self.QWorldModel, 1.0)
	end

end

function SWEP:Initialize()

	self:SetHoldType( self.HoldType )

	if CLIENT then
		self.old_frame = 0
		self.new_frame = 0
		local b,e = pcall(self.SetupQ2Assets, self)
		if not b then
			hook.Add("Quake2ContentMounted", self, self.SetupQ2Assets)
		end
	else
		self.weaponstate = WEAPON_ACTIVATING
		self.nextthink = level.frametime
		self.movetype = MOVETYPE_NONE
		self.pain_debounce_time = 0

		level_entity_added(self)
	end

end

function SWEP:OnRemove()

	if SERVER then
		level_entity_removed(self)
	end

end

function SWEP:Equip( newowner )

	if SERVER then
		if IsValid(newowner) then
			if newowner.client.pers.inventory[self.ItemIndex] == 0 then
				newowner.client.pers.inventory[self.ItemIndex] = self.OverrideGiveQty or 1
			end
			if newowner.client.pers.inventory[self.AmmoIndex] == 0 then
				newowner.client.pers.inventory[self.AmmoIndex] = 10
			end
		end
	end

end

function SWEP:Deploy()

	if SERVER then
		local owner = self:GetOwner()
		if IsValid(owner) then
			owner.client.newweapon = item_get_by_index(self.ItemIndex)
			self:ChangeWeapon()
			--print("DEPLOY: " .. tostring(self))
			self.weaponstate = WEAPON_ACTIVATING
			self:SetFrame( 0 )
			self:SetEvent( WEV_DEPLOY )
			timer.Simple(0, function() if IsValid(self) then self:SetEvent( 0 ) end end )
		end
		--self.weaponstate = WEAPON_ACTIVATING
		--self:SetFrame( 0 )
	end

	if self.SequenceInfo then
		local vm = self:GetOwner():GetViewModel()
		if not self.SequenceInfo.idx then
			self.SequenceInfo.idx = vm:LookupSequence(self.SequenceInfo.sequence)
		end
		vm:SendViewModelMatchingSequence(self.SequenceInfo.idx)
	end

end

function SWEP:Holster( weapon )

	if SERVER then
		local owner = self:GetOwner()
		if IsValid(owner) and owner.client then
			owner.client.ammo_index = 0
		end

		--[[print("WANT TO HOLSTER : " .. tostring(self) .. " FOR " .. tostring(weapon))
		if owner.client.newweapon == nil then
			if weapon ~= nil and weapon.ItemIndex ~= nil then
				owner.client.newweapon = item_get_by_index(weapon.ItemIndex)
				return false
			end
		end
		self.weaponstate = WEAPON_DROPPING
		self:SetFrame(self.IdleLast + 1)]]
		return true
	end
	return true

end

function SWEP:PrimaryAttack()

    self.wants_fire_next_frame = true
    if true then return end

end

function SWEP:SecondaryAttack()

	if true then return end

end

function SWEP:DrawHUD()

end

function SWEP:Think()

end

local function HasInventory(ply, itemindex)

	if IsValid(ply) and ply.client then
		return ply.client.pers.inventory[itemindex] > 0
	end
	return false

end

function SWEP:NoAmmoWeaponChange()

	--print("NOAMMO WEAPON CHANGE")

	local owner = self:GetOwner()
	if HasInventory(owner, item_find("slugs").index ) and HasInventory(owner, item_find("railgun").index ) then
		owner.client.newweapon = item_find("railgun")
		return
	end

	if HasInventory(owner, item_find("cells").index ) and HasInventory(owner, item_find("hyperblaster").index ) then
		owner.client.newweapon = item_find("hyperblaster")
		return
	end

	if HasInventory(owner, item_find("bullets").index ) and HasInventory(owner, item_find("chaingun").index ) then
		owner.client.newweapon = item_find("chaingun")
		return
	end

	if HasInventory(owner, item_find("bullets").index ) and HasInventory(owner, item_find("machinegun").index ) then
		owner.client.newweapon = item_find("machinegun")
		return
	end

	if HasInventory(owner, item_find("shells").index ) and HasInventory(owner, item_find("super shotgun").index ) then
		owner.client.newweapon = item_find("super shotgun")
		return
	end

	if HasInventory(owner, item_find("shells").index ) and HasInventory(owner, item_find("shotgun").index ) then
		owner.client.newweapon = item_find("shotgun")
		return
	end

	owner.client.newweapon = item_find("blaster")

end

function SWEP:ChangeWeapon()

	local owner = self:GetOwner()

	owner.client.pers.lastweapon = owner.client.pers.weapon
	owner.client.pers.weapon = owner.client.newweapon
	owner.client.newweapon = nil
	owner.client.machinegun_shots = 0

	if owner.client.pers.weapon ~= nil then
		local it = owner.client.pers.weapon
		local weap_class = "q2_" .. it.classname
		if weap_class == "q2_ammo_grenades" then
			weap_class = "q2_weapon_grenade"
		end
		local swep = owner:GetWeapon(weap_class)

		if swep ~= nil and swep.ItemIndex then
			--print("SWITCH WEAPON TO: " .. weap_class)
			--owner:SetActiveWeapon( swep )
			owner:SelectWeapon(weap_class)
			swep.weaponstate = WEAPON_ACTIVATING
			owner.client.ammo_index = swep.AmmoIndex
		else
			owner.client.ammo_index = 0
		end
	end

end

function SWEP:GetAmmo()

	local owner = self:GetOwner()
	if IsValid(owner) and owner.client and self.AmmoIndex ~= 0 then
		return owner.client.pers.inventory[self.AmmoIndex]
	end
	return math.huge

end

function SWEP:ConsumeAmmo( count )

	local owner = self:GetOwner()
	if IsValid(owner) and owner.client then
		local current = owner.client.pers.inventory[self.AmmoIndex]
		local adjusted = math.max(current - count, 0)
		local taken = current - adjusted
		owner.client.pers.inventory[self.AmmoIndex] = adjusted
		return taken
	end
	return 0

end

function SWEP:CanFire()

	local owner = self:GetOwner()
	return self:GetAmmo() >= owner.client.pers.weapon.quantity

end

function SWEP:GetViewHeight()

	return self:GetOwner():GetCurrentViewOffset().z

end

function SWEP:FireWeapon()

end

function SWEP:FireShotgun(start, aimdir, damage, kick, hspread, vspread, count, mod)

	weapon_fire_shotgun(self:GetOwner(), start, aimdir, damage, kick, hspread, vspread, count, mod)

end

function SWEP:FireLead(start, aimdir, damage, kick, te_impact, hspread, vspread, mod)

	weapon_fire_lead(self:GetOwner(), start, aimdir, damage, kick, te_impact, hspread, vspread, mod)

end

function SWEP:FireBullet(start, aimdir, damage, kick, hspread, vspread, mod)

	weapon_fire_lead(self:GetOwner(), start, aimdir, damage, kick, TE_GUNSHOT, hspread, vspread, mod)

end

function SWEP:FireRocket(start, dir, damage, speed, damage_radius, radius_damage)

	weapon_fire_rocket(self:GetOwner(), start, dir, damage, speed, damage_radius, radius_damage)

end

function SWEP:HasQuad()

	local ent = self:GetOwner()
	if IsValid(ent) and ent.client then
		return (ent.client.quad_framenum - level.framenum) > 0
	end

end

function SWEP:IsSilenced()

	return self._shot_is_silenced == true

end

function SWEP:GetShootVolume()

	return self:IsSilenced() and 0.2 or 1

end

function SWEP:AdvanceFrame()

	self:SetFrame( self:GetFrame() + 1 )

end

function SWEP:SetCFrame(frame)

	self:SetFrame( frame * level.rate_mult )

end

function SWEP:GetCFrame()

	return self:GetFrame() / level.rate_mult

end

function SWEP:QThink()

	if SERVER then

		local has_quad = self:HasQuad()
		if has_quad then
			self:SetFlagFX(EF_COLOR_SHELL)
			self:SetFlagRFX(RF_SHELL_BLUE)
		else
			self:ClearFlagFX(EF_COLOR_SHELL)
			self:ClearFlagRFX(RF_SHELL_BLUE)
		end

	end

	self.nextthink = level.frametime

	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	if owner:GetActiveWeapon() ~= self then return end

	local is_attack_down = self.wants_fire_next_frame or owner:KeyDown(IN_ATTACK)
	self.wants_fire_next_frame = false

	if self.weaponstate == WEAPON_DROPPING then
		if self:GetCFrame() == self.DeactivateLast then
			self:ChangeWeapon()
			return
		end

		self:AdvanceFrame()
		return
	end

	if self.weaponstate == WEAPON_ACTIVATING then
		if self:GetCFrame() == self.ActivateLast then
			self.weaponstate = WEAPON_READY
			self:SetCFrame( self.FireLast + 1 ) --FRAME_IDLE_FIRST
			return
		end

		self:AdvanceFrame()
		return
	end

	if owner.client.newweapon ~= nil and self.weaponstate ~= WEAPON_FIRING then
		
		--print("WEAPON CHANGE REQUESTED")
		self.weaponstate = WEAPON_DROPPING
		self:SetCFrame(self.IdleLast + 1)

		return

	end

	if self.weaponstate == WEAPON_READY then

		if is_attack_down then

			if self:CanFire() then

				self:SetCFrame( self.ActivateLast + 1 ) --FRAME_FIRE_FIRST
				self.weaponstate = WEAPON_FIRING
				--#define FRAME_IDLE_FIRST (FRAME_FIRE_LAST + 1)
				--#define FRAME_DEACTIVATE_FIRST (FRAME_IDLE_LAST + 1)

			else

				if level.time >= (self.debounce_time or 0) then

					owner:EmitSound("quake2/weapons/noammo.wav")

					self.debounce_time = level.time + 1

				end

				self:NoAmmoWeaponChange()

			end

		else

			if self:GetCFrame() == self.IdleLast then
				self:SetCFrame( self.FireLast + 1 )
				return
			end

			if self.PauseFrames ~= nil then
				for i=1, #self.PauseFrames do
					if self:GetCFrame() == self.PauseFrames[i] then
						local k = math.random(0,15)
						if k ~= 0 then
							return
						end
					end
				end
			end

			self:AdvanceFrame()
			return
		end
	end

	if self.weaponstate == WEAPON_FIRING then

		local fired = false
		for i=1, #self.FireFrames do
			if self:GetCFrame() == self.FireFrames[i] then
				if self:HasQuad() then
					owner:EmitSound("quake2/items/damage3.wav", 75, 100, 1, CHAN_ITEM)
				end
				self._shot_is_silenced = owner.client.silencer_shots > 0
				self:FireWeapon()
				fired = true
				break
			end
		end

		if not fired then
			self:AdvanceFrame()
		end

		if self:GetCFrame() == self.FireLast + 2 then
			self.weaponstate = WEAPON_READY
		end

	end

end

function SWEP:QPostThink() end
function SWEP:QPostFrame() end

function SWEP:FrameInterp()

	local fn = (level.frame % level.rate_mult)
    local dt = CurTime() - (level.sync_time - fn * level.client_frametime)
    dt = dt / (level.client_frametime)
    dt = math.Clamp(dt / level.rate_mult, 0, 1)
	return dt

end

function SWEP:RemapFrame(f)

	--if f >= 40 then f = f + 50 end
	--return 1 --f / 150

	if not gmod.Q2_CONTENT_MOUNTED then return 0 end

	local vm = self:GetOwner():GetViewModel()
	if not IsValid(vm) then

		return 0 
	end

	local seq = vm:GetSequence()
	local duration = 10 * (vm:SequenceDuration(seq) or 1)

	return f / duration

end

function SWEP:BeginFrame()

    --PrintTable( self:GetNetworkVars() )

	if not gmod.Q2_CONTENT_MOUNTED then return end
	if self:GetOwner() ~= LocalPlayer() then return end

	local fn = (level.frame % level.rate_mult)
	if fn ~= 0 then return end

	self.old_frame = (self.new_frame or 0)
	self.new_frame = math.floor(self:GetCFrame())
	self.lerp_mode = LERPMODE_HOLD

	if self.SequenceInfo.sequence == "idle" then return end

	local delta = self.new_frame - self.old_frame
	if delta ~= 0 then

		if delta == 1 then

			self.lerp_mode = LERPMODE_EXTRAPOLATE

		else
			
			self.lerp_mode = LERPMODE_BONEBLEND
			self.bone_blends = self.bone_blends or {}

			local vm = self:GetOwner():GetViewModel()
			if IsValid(vm) then

				local interp = self:FrameInterp()
				local lerped = Lerp(interp, self.old_frame, self.new_frame)
				vm:SetCycle(self:RemapFrame(self.old_frame))
				vm:SetupBones()
				for i=0, vm:GetBoneCount() - 1 do
					local m0 = vm:GetBoneMatrix( i ) or Matrix()
					m0:Invert()
					self.bone_blends[i] = m0
				end
				vm:SetCycle(self:RemapFrame(self.new_frame))
				vm:SetupBones()
				for i=0, vm:GetBoneCount() - 1 do
					local m1 = vm:GetBoneMatrix( i ) or Matrix()
					self.bone_blends[i]:Mul(m1)
				end

			else

				print("Failed to get VM for " .. tostring(self))

			end

		end

	end

end

function SWEP:OnClientEvent( name, old, new )

	if new == WEV_DEPLOY then
		self.old_frame = 0
		self.new_frame = 0
		--print("Deploy Event")
	end

end

function SWEP:CalcViewBob( pos, ang )

	-- implement custom view-bob code here
	-- return the modified angle to take effect

end

function SWEP:CalcViewModelView( vm, oldPos, oldAng, pos, ang )

	if CLIENT then
		local extrap = 0
		local vm = self:GetOwner():GetViewModel()
		local interp = self:FrameInterp()

		if self.lerp_mode == LERPMODE_EXTRAPOLATE then
			extrap = interp
		end

		local cycle = self:RemapFrame(self.old_frame + extrap)
		vm:SetCycle(cycle)
		--print("CYCLE: " .. tostring(cycle))
	end
	
	local offset = self.ViewOffset

	local bobPos, bobAng = self:CalcViewBob(oldPos, oldAng)
	if bobPos and bobAng then
		pos = bobPos
		ang = bobAng
	end

	pos = pos + ang:Forward() * offset.x + ang:Right() * offset.y + ang:Up() * offset.z
	--pos = pos + ang:Forward() * 4 + ang:Right() * 1 + ang:Up() * 1
	--pos = pos + ang:Forward() * 14 + ang:Right() * 2 + ang:Up() * -1.5

	--pos = pos + ang:Forward() * 50
	--ang:RotateAroundAxis(ang:Up(), 110)

	return pos, ang

end

function SWEP:PreDrawViewModel()

	if self.bone_blends and self.lerp_mode == LERPMODE_BONEBLEND then

		local interp = self:FrameInterp()
		local vm = self:GetOwner():GetViewModel()
		vm:SetupBones()

		local valid = true
		for i=0, vm:GetBoneCount() - 1 do
			local mtx = Matrix(self.bone_blends[i])
			local bmtx = vm:GetBoneMatrix(i)
			assert(mtx ~= nil, "NO BLEND MTX")
			if bmtx then
				mtx:SetTranslation(mtx:GetTranslation() * interp)
				mtx:SetAngles(mtx:GetAngles() * interp)
				vm:SetBoneMatrix(i, bmtx * mtx)
			end
		end

	end

end

local dbg_strs = {
	[LERPMODE_EXTRAPOLATE] = { Color(255,255,100), "CYCLE"},
	[LERPMODE_BONEBLEND] = { Color(255,0,100), "BLEND"},
	[LERPMODE_HOLD] = { Color(0,255,120), "HOLD" },
}

function SWEP:DrawHUD()

	if not cvar_debug_weapon_anims:GetBool() then return end

	local k = dbg_strs[self.lerp_mode]
	if k then
		draw.SimpleText(k[2] .. " " .. self.old_frame .. " -> " .. self.new_frame, 
		"DermaLarge", 
		ScrW() - 100, 
		ScrH() - 100, k[1], TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)

		local interp = self:FrameInterp()
		local ticks = 30
		local str = ("|"):rep(interp * ticks) .. ("-"):rep((1-interp) * ticks)
		draw.SimpleText(str, 
		"BudgetLabel", 
		ScrW() - 100, 
		ScrH() - 90, k[1], TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
	end

end

function SWEP:DrawWorldModel()

	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	local hand_bone = owner:LookupBone("ValveBiped.Bip01_R_Hand")
	if not hand_bone then return end

	local mtx = owner:GetBoneMatrix(hand_bone)
	if not mtx then return end

	if self.wmd2 then

		mtx:Scale( self.WM_Scale )
		mtx:Translate( self.WM_Translate )
		mtx:Rotate( self.WM_Rotate )

		self.wmd2:Draw(
			Vector(0,0,0),
			Angle(0,0,0),
			0,
			0, --old
			0, --new
			0, --interp
			nil, --color
			nil, --shell
			mtx
		)

	end

end

function SWEP:PostDrawViewModel( vm, weapon, ply )

	local viewPos = vm:GetPos() --EyePos()
	local viewAng = vm:GetAngles() --EyeAngles()

	if self:GetEvent() == WEV_DEPLOY then
		self.old_frame = 0
		self.new_frame = 0
		--print("deploying...")
	end

	--viewAng:RotateAroundAxis(viewAng:Right(), 4)

	--viewPos = viewPos + viewAng:Forward() * 14 + viewAng:Right() * 2 + viewAng:Up() * -1.5

	if not self.md2 then return end

	self.md2:Draw( 
		viewPos, 
		viewAng, 
		0,
		self.old_frame, --old
		self.new_frame, --new
		self:FrameInterp() --interp
	)

	if self:HasFlagFX(EF_COLOR_SHELL) then

		local shell_dist = 1
		if self:HasFlagRFX(RF_SHELL_BLUE) then

			self.md2:Draw( 
				viewPos, 
				viewAng, 
				0,
				self.old_frame,
				self.new_frame,
				self:FrameInterp(),
				Color(0,0,255,100),
				shell_dist
			)

		end

		if self:HasFlagRFX(RF_SHELL_GREEN) then

			self.md2:Draw( 
				viewPos, 
				viewAng, 
				0,
				self.old_frame,
				self.new_frame,
				self:FrameInterp(),
				Color(0,255,0,100),
				shell_dist
			)

		end

		if self:HasFlagRFX(RF_SHELL_RED) then

			self.md2:Draw( 
				viewPos, 
				viewAng, 
				0,
				self.old_frame,
				self.new_frame,
				self:FrameInterp(),
				Color(255,0,0,100),
				shell_dist
			)

		end

	end

end