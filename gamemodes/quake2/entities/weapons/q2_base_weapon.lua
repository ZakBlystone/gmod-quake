module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.PrintName = "Q2 Base Weapon"
SWEP.Slot = 0

SWEP.ViewModel = "models/quake2/hitbox_monster.mdl"
SWEP.WorldModel	= "models/weapons/w_pistol.mdl"
SWEP.ViewModelFOV = 54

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
SWEP.IsQuake2 = true
SWEP.IsWeaponEntity = true

SWEP.FireFrames = {}
SWEP.PauseFrames = nil
SWEP.ActivateLast = 0
SWEP.FireLast = 0
SWEP.IdleLast = 0
SWEP.DeactivateLast = 0
SWEP.AmmoIndex = 0

function SWEP:SetupDataTables()

	self:NetworkVar( "Int", 0, "Frame" )
	self:NetworkVar( "Int", 1, "Event" )

end

function SWEP:Initialize()

	self:SetWeaponHoldType( self.HoldType )

	if CLIENT then
		self.md2 = quake2.MD2_Load(self.Model)
		self.old_frame = 0
		self.new_frame = 0
	else
		self.weaponstate = WEAPON_ACTIVATING
		self.nextthink = level.frametime
		self.movetype = MOVETYPE_NONE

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
			owner.client.ammo_index = self.AmmoIndex
		end
		self.weaponstate = WEAPON_ACTIVATING
		self:SetFrame( 0 )
	end

end

function SWEP:Holster()

	if SERVER then
		local owner = self:GetOwner()
		if IsValid(owner) and owner.client then
			owner.client.ammo_index = 0
		end
	end
	return true

end

function SWEP:PrimaryAttack()

    if true then return end

end

function SWEP:SecondaryAttack()

	if true then return end

end

function SWEP:DrawHUD()

end

function SWEP:Think()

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
	if IsValid(owner) and owner.client and self.AmmoIndex ~= 0 then
		return owner.client.pers.inventory[self.AmmoIndex] > 0
	end
	return true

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

    local ent = ents.Create("q2_rocket")
    ent:SetOwner(self:GetOwner())
    ent.delay = 2.5
    ent.aimdir = dir
	ent.movedir = dir
	ent.velocity = speed * dir
	ent.radius_dmg = radius_damage
	ent.dmg_radius = damage_radius
	ent.dmg = damage
    ent:SetPos(start)
    ent:Spawn()

end

function SWEP:QThink()

	self.nextthink = level.frametime

	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	if owner:GetActiveWeapon() ~= self then return end

	if self.weaponstate == WEAPON_DROPPING then

	end

	if self.weaponstate == WEAPON_ACTIVATING then
		if self:GetFrame() == self.ActivateLast then
			self.weaponstate = WEAPON_READY
			self:SetFrame( self.FireLast + 1 ) --FRAME_IDLE_FIRST
			return
		end

		self:SetFrame( self:GetFrame() + 1 ) 
		return
	end

	--if ((ent->client->newweapon) && (ent->client->weaponstate != WEAPON_FIRING))

	if self.weaponstate == WEAPON_READY then

		if owner:KeyDown(IN_ATTACK) then

			if self:CanFire() then

				self:SetFrame( self.ActivateLast + 1 ) --FRAME_FIRE_FIRST
				self.weaponstate = WEAPON_FIRING
				--#define FRAME_IDLE_FIRST (FRAME_FIRE_LAST + 1)
				--#define FRAME_DEACTIVATE_FIRST (FRAME_IDLE_LAST + 1)

			else

				if level.time >= (self.debounce_time or 0) then

					owner:EmitSound("quake2/weapons/noammo.wav")

					self.debounce_time = level.time + 1

				end

			end

		else

			if self:GetFrame() == self.IdleLast then
				self:SetFrame( self.FireLast + 1 )
				return
			end

			if self.PauseFrames ~= nil then
				for i=1, #self.PauseFrames do
					if self:GetFrame() == self.PauseFrames[i] then
						local k = math.random(0,15)
						if k ~= 0 then
							return
						end
					end
				end
			end

			self:SetFrame( self:GetFrame() + 1 )
			return
		end
	end

	if self.weaponstate == WEAPON_FIRING then

		local fired = false
		for i=1, #self.FireFrames do
			if self:GetFrame() == self.FireFrames[i] then
				-- Quad Sound
				self:FireWeapon()
				fired = true
				break
			end
		end

		if not fired then
			self:SetFrame( self:GetFrame() + 1 )
		end

		if self:GetFrame() == self.FireLast + 2 then
			self.weaponstate = WEAPON_READY
		end

	end

end

function SWEP:QPostThink() end
function SWEP:QPostFrame() end

function SWEP:FrameInterp()

    local dt = CurTime() - level.sync_time
    dt = dt / self:FrameTime()
    dt = math.min(dt, 1)
    return dt

end

function SWEP:FrameTime()
    return 0.1
end

function SWEP:BeginFrame()

    --PrintTable( self:GetNetworkVars() )

	self.old_frame = (self.new_frame or 0)
	self.new_frame = self:GetFrame()

end

local hide_swep_hack = 0

function SWEP:CalcViewModelView( vm, oldPos, oldAng, pos, ang )

	pos = pos - ang:Forward() * hide_swep_hack
	return pos, ang

end

function SWEP:PostDrawViewModel( vm, weapon, ply )

	local viewPos = vm:GetPos() --EyePos()
	local viewAng = vm:GetAngles() --EyeAngles()

	viewAng:RotateAroundAxis(viewAng:Right(), 4)

	viewPos = viewPos + viewAng:Forward() * hide_swep_hack + viewAng:Forward() * 14 + viewAng:Right() * 2 + viewAng:Up() * -1.5

	self.md2:Draw( 
		viewPos, 
		viewAng, 
		0,
		self.old_frame, --old
		self.new_frame, --new
		self:FrameInterp() --interp
	)

end