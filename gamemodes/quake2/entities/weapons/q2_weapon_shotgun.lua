module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_shotg/tris.md2"
SWEP.QWorldModel = "models/weapons/g_shotg/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {8, 9}
SWEP.PauseFrames = {22, 28, 34}
SWEP.ActivateLast = 7
SWEP.FireLast = 18
SWEP.IdleLast = 36
SWEP.DeactivateLast = 39
SWEP.PrintName = "Shotgun"
SWEP.ItemIndex = item_find("Shotgun").index
SWEP.AmmoIndex = item_find("Shells").index

-- activate, fire, idle, deactivate
SWEP.HideVMTris = {
    {
        first = 77,
        last = 138,
    }
}
SWEP.SequenceInfo = {
    sequence = "shotgun",
}
SWEP.HoldType = "shotgun"
SWEP.WM_Translate = Vector(12,-2,12)

function SWEP:FireWeapon()

    if self:GetCFrame() == 9 then
        self:AdvanceFrame()
        return
    end

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    local damage = 4
    local kick = 8
    
    owner:EmitSound( "quake2/weapons/shotgf1b.wav", 75, 100, self:GetShootVolume() )

    timer.Simple(.1, function()
        owner:EmitSound( "quake2/weapons/shotgr1b.wav", 75, 100, self:GetShootVolume() )
    end)

    local forward = ang:Forward()
    local right = ang:Right()

    local offset = Vector(24, 8, self:GetViewHeight() - 4)
    local start, fwd = util.p_project_source(owner, offset, forward, right)

    if self:HasQuad() then 
        damage = damage * 4
        kick = kick * 4
    end

    self:AdvanceFrame()

    owner:SetAnimation( PLAYER_ATTACK1 )
    if session.deathmatch ~= 0 then
        self:FireShotgun( start, fwd, damage, kick, 500, 500, DEFAULT_DEATHMATCH_SHOTGUN_COUNT, MOD_SHOTGUN )
    else
        self:FireShotgun( start, fwd, damage, kick, 500, 500, DEFAULT_SHOTGUN_COUNT, MOD_SHOTGUN )
    end

    self:ConsumeAmmo(1)

    PlayerNoise(owner, start, PNOISE_WEAPON)

end