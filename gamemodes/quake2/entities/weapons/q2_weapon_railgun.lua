module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_rail/tris.md2"
SWEP.QWorldModel = "models/weapons/g_rail/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {4}
SWEP.PauseFrames = {56}
SWEP.ActivateLast = 3
SWEP.FireLast = 18
SWEP.IdleLast = 56
SWEP.DeactivateLast = 61
SWEP.PrintName = "Railgun"
SWEP.ItemIndex = item_find("Railgun").index
SWEP.AmmoIndex = item_find("Slugs").index

SWEP.ViewOffset = Vector(0,1,1)
-- activate, fire, idle, deactivate
SWEP.WM_Translate = Vector(11,-3,11)

SWEP.HoldType = "shotgun"

function SWEP:FireWeapon()

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    local damage = 150
    local kick = 250

    local forward = ang:Forward()
    local right = ang:Right()

    local offset = Vector(8, 8, self:GetViewHeight() - 8)
    local start, fwd = util.p_project_source(owner, offset, forward, right)

    if self:HasQuad() then 
        damage = damage * 4
        kick = kick * 4
    end

    PlayerNoise(owner, start, PNOISE_WEAPON)

    owner:SetAnimation( PLAYER_ATTACK1 )
    weapon_fire_rail(owner, start, fwd, damage, kick)

    gi.WriteByte(svc_muzzleflash)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(MZ_RAILGUN + (self:IsSilenced() and MZ_SILENCED or 0)) -- TODO: is_silenced
    gi.multicast(self:GetPos(), MULTICAST_PVS)

    self:ConsumeAmmo(1)
    self:AdvanceFrame()

end