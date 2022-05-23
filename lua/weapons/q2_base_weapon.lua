if SERVER then
	AddCSLuaFile()
end

SWEP.PrintName				= "Q2 Base Weapon"
SWEP.Slot					= 0

SWEP.ViewModel				= "models/weapons/c_pistol.mdl"
SWEP.WorldModel				= "models/weapons/w_pistol.mdl"
SWEP.ViewModelFOV 			= 54

SWEP.UseHands		= true

SWEP.HoldType				= "fist"

util.PrecacheModel( SWEP.ViewModel )
util.PrecacheModel( SWEP.WorldModel )

SWEP.Primary.Delay			= 1
SWEP.Primary.ClipSize		= 1000
SWEP.Primary.DefaultClip	= 0
SWEP.Primary.Ammo			= "none"
SWEP.Primary.Sound			= Sound( "weapons/357/357_fire2.wav" )
SWEP.Primary.Empty			= Sound( "weapons/pistol/pistol_empty.wav" )
SWEP.Primary.Automatic		= true

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Ammo		= "none"
SWEP.Secondary.Sound			= Sound( "weapons/shotgun/shotgun_fire7.wav" )
SWEP.Secondary.Empty			= Sound( "weapons/pistol/pistol_empty.wav" )
SWEP.Secondary.Automatic		= false

SWEP.Spawnable				= true
SWEP.PassOffDistance = 250
SWEP.PassOffWait = 5
SWEP.Model = "models/weapons/v_blast/tris.md2"

function SWEP:Initialize()

	self:SetWeaponHoldType( self.HoldType )

	if CLIENT then
		self.md2 = quake2.MD2_Load(self.Model)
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

local hide_swep_hack = 40

function SWEP:CalcViewModelView( vm, oldPos, oldAng, pos, ang )

	pos = pos - ang:Forward() * hide_swep_hack
	return pos, ang

end

function SWEP:PostDrawViewModel( vm, weapon, ply )

	local viewPos = vm:GetPos() --EyePos()
	local viewAng = vm:GetAngles() --EyeAngles()

	viewAng:RotateAroundAxis(viewAng:Right(), 4)

	viewPos = viewPos + viewAng:Forward() * hide_swep_hack + viewAng:Forward() * 18 + viewAng:Right() * 2 + viewAng:Up() * -4

	self.md2:Draw( 
		viewPos, 
		viewAng, 
		0,
		4, --old
		4, --new
		0 --interp
	)

end