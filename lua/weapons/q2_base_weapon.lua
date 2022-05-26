module("quake2", package.seeall)

WEAPON_READY = 0
WEAPON_ACTIVATING = 1
WEAPON_DROPPING = 2
WEAPON_FIRING = 3

if SERVER then
	AddCSLuaFile()
end

SWEP.PrintName = "Q2 Base Weapon"
SWEP.Slot = 0

SWEP.ViewModel = "models/weapons/c_pistol.mdl"
SWEP.WorldModel	= "models/weapons/w_pistol.mdl"
SWEP.ViewModelFOV = 54

SWEP.UseHands = true
SWEP.HoldType = "fist"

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

SWEP.Category = "Quake 2"
SWEP.Spawnable = false
SWEP.Model = "models/weapons/v_shotg/tris.md2"
SWEP.IsQuake2 = true

SWEP.FireFrames = {}
SWEP.PauseFrames = nil
SWEP.ActivateLast = 0
SWEP.FireLast = 0
SWEP.IdleLast = 0
SWEP.DeactivateLast = 0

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
	end

end

function SWEP:Deploy()

	if SERVER then
		self.weaponstate = WEAPON_ACTIVATING
		self:SetFrame( 0 )
	end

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

function SWEP:CanFire()

	return true

end

function SWEP:GetViewHeight()

	return self:GetOwner():GetCurrentViewOffset().z

end

function SWEP:FireWeapon()

end

function SWEP:FireShotgun(start, aimdir, damage, kick, hspread, vspread, count, mod)

	for i=1, count do
		self:FireLead(start, aimdir, damage, kick, TE_SHOTGUN, hspread, vspread, mod)
	end

end

function SWEP:FireLead(start, aimdir, damage, kick, te_impact, hspread, vspread, mod)

	local content_mask = bit.bor(MASK_SHOT, MASK_WATER)
	local water = false
	local water_start = start

	local tr = g_trace(self:GetPos(), nil, nil, start, self, MASK_SHOT)

	if true then --tr.fraction >= 1.0

		local ang = aimdir:Angle()
		local forward = ang:Forward()
		local right = ang:Right()
		local up = ang:Up()

		local r = util.crandom() * hspread
		local u = util.crandom() * vspread
		local endpos = start + forward * 8192
		endpos = endpos + r * right
		endpos = endpos + u * up

		if bit.band(util.PointContents(start), MASK_WATER) ~= 0 then
			water = true
			content_mask = bit.band(content_mask, bit.bnot(MASK_WATER))
		end

		tr = g_trace(start, nil, nil, endpos, self, content_mask)

		if bit.band(tr.contents, MASK_WATER) ~= 0 then

			local color = 0
			water_start = tr.endpos

			if start ~= tr.endpos then

				if bit.band(tr.contents, CONTENTS_WATER) ~= 0 then

					--TODO:
					--tr.surface->name == "*brwater"
					--SPLASH_BROWN_WATER
					color = SPLASH_BLUE_WATER

				elseif bit.band(tr.contents, CONTENTS_SLIME) ~= 0 then

					color = SPLASH_SLIME

				elseif bit.band(tr.contents, CONTENTS_AUX) ~= 0 then

					color = SPLASH_LAVA

				else

					color = SPLASH_UNKNOWN

				end

				if color ~= SPLASH_UNKNOWN then

					--TODO: send splash effect

				end

				--TODO: change bullet's course when it enters water

			end

			tr = g_trace(water_start, nil, nil, endpos, self, MASK_SHOT)

		end

	end

	-- TODO: Placeholder
    self:FireBullets({
        Src = start,
        Attacker = self:GetOwner(),
        Damage = damage,
        Force = kick,
        Dir = (tr.endpos - start):GetNormalized(),
        Spread = Vector(0,0),
        IgnoreEntity = self:GetOwner(),
        Tracer = 0,
    })

	--TODO: Bubble trail : g_weapon.c : 306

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

		--if not fired then
			self:SetFrame( self:GetFrame() + 1 )
		--end

		if self:GetFrame() == self.FireLast + 2 then
			self.weaponstate = WEAPON_READY
		end

	end

end

function SWEP:QPostThink() end
function SWEP:QPostFrame() end

function SWEP:FrameInterp()

    local dt = RealTime() - level.sync_time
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

local hide_swep_hack = 40

function SWEP:CalcViewModelView( vm, oldPos, oldAng, pos, ang )

	pos = pos - ang:Forward() * hide_swep_hack
	return pos, ang

end

function SWEP:PostDrawViewModel( vm, weapon, ply )

	local viewPos = vm:GetPos() --EyePos()
	local viewAng = vm:GetAngles() --EyeAngles()

	viewAng:RotateAroundAxis(viewAng:Right(), 4)

	viewPos = viewPos + viewAng:Forward() * hide_swep_hack + viewAng:Forward() * 14 + viewAng:Right() * 2 + viewAng:Up() * -4

	self.md2:Draw( 
		viewPos, 
		viewAng, 
		0,
		self.old_frame, --old
		self.new_frame, --new
		self:FrameInterp() --interp
	)

end