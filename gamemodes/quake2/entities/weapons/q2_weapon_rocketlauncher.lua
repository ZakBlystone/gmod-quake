module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_rocket/tris.md2"
SWEP.QWorldModel = "models/weapons/g_rocket/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {5}
SWEP.PauseFrames = {25, 33, 42, 50}
SWEP.ActivateLast = 4
SWEP.FireLast = 12
SWEP.IdleLast = 50
SWEP.DeactivateLast = 54
SWEP.PrintName = "Rocket Launcher"
SWEP.ItemIndex = item_find("Rocket Launcher").index
SWEP.AmmoIndex = item_find("Rockets").index
SWEP.HoldType = "rpg"
SWEP.WM_Translate = Vector(-6,-3,8)
-- activate, fire, idle, deactivate

function SWEP:FireWeapon()

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    local damage = 100 + math.floor(math.random() * 20)
    local radius_damage = 120
    local damage_radius = 120
    local kick = 2

    if self:HasQuad() then 
        damage = damage * 4
        kick = kick * 4
    end

    owner:EmitSound( "quake2/weapons/rocklf1a.wav", 75, 100, self:GetShootVolume() )
    owner:EmitSound( "quake2/weapons/rocklr1b.wav", 75, 100, self:GetShootVolume() )

    local forward = ang:Forward()
    local right = ang:Right()

    local offset = Vector(8, 8, self:GetViewHeight() - 8)
    local start, fwd = util.p_project_source(owner, offset, forward, right)

    PlayerNoise(owner, start, PNOISE_WEAPON)

    owner:SetAnimation( PLAYER_ATTACK1 )
    self:ConsumeAmmo(1)
    self:FireRocket( start, fwd, damage, 650, damage_radius, radius_damage )
    self:AdvanceFrame()

end