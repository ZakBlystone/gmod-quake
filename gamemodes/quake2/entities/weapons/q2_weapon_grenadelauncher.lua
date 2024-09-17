module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_launch/tris.md2"
SWEP.QWorldModel = "models/weapons/g_launch/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {6}
SWEP.PauseFrames = {34, 51, 59}
SWEP.ActivateLast = 5
SWEP.FireLast = 16
SWEP.IdleLast = 59
SWEP.DeactivateLast = 64
SWEP.PrintName = "Grenade Launcher"
SWEP.ItemIndex = item_find("Grenade Launcher").index
SWEP.AmmoIndex = item_find("Grenades").index
SWEP.ViewOffset = Vector(8,1,1)

-- activate, fire, idle, deactivate
SWEP.HideVMTris = {
    {
        first = 1,
        last = 106,
    },
    {
        first = 191,
        last = 252,
    }
}
SWEP.SequenceInfo = {
    sequence = "grenadelauncher",
}
SWEP.HoldType = "crossbow"
SWEP.WM_Translate = Vector(20,-2,12)

function SWEP:FireWeapon()

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    local damage = 150
    local kick = 250

    local radius = damage + 40

    if self:HasQuad() then 
        damage = damage * 4 
    end

    local forward = ang:Forward()
    local right = ang:Right()

    local offset = Vector(8, 8, self:GetViewHeight() - 8)
    local start, fwd = util.p_project_source(owner, offset, forward, right)

    PlayerNoise(owner, start, PNOISE_WEAPON)

    --weapon_fire_rail(owner, start, fwd, damage, kick)
    weapon_fire_grenade(owner, start, fwd, damage, 600, 2.5, radius)
    owner:SetAnimation( PLAYER_ATTACK1 )

    gi.WriteByte(svc_muzzleflash)
    gi.WriteShort(self:EntIndex())
    gi.WriteByte(MZ_GRENADE + (self:IsSilenced() and MZ_SILENCED or 0))
    gi.multicast(self:GetPos(), MULTICAST_PVS)

    self:ConsumeAmmo(1)
    self:AdvanceFrame()

end