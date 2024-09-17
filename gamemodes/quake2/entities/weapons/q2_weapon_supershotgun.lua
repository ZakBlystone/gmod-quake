module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_shotg2/tris.md2"
SWEP.QWorldModel = "models/weapons/g_shotg2/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {7}
SWEP.PauseFrames = {29, 42, 57}
SWEP.ActivateLast = 6
SWEP.FireLast = 17
SWEP.IdleLast = 57
SWEP.DeactivateLast = 61
SWEP.PrintName = "Super Shotgun"
SWEP.ItemIndex = item_find("Super Shotgun").index
SWEP.AmmoIndex = item_find("Shells").index
SWEP.ViewOffset = Vector(6,0,1)

-- activate, fire, idle, deactivate
SWEP.HideVMTris = {
    {
        first = 189,
        last = 248,
    },
    {
        first = 133,
        last = 168,
    }
}
SWEP.SequenceInfo = {
    sequence = "supershotgun",
}
SWEP.HoldType = "shotgun"

function SWEP:FireWeapon()

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    local damage = 6
    local kick = 12
    
    owner:EmitSound( "quake2/weapons/sshotf1b.wav", 75, 100, self:GetShootVolume() )

    local forward = ang:Forward()
    local right = ang:Right()
    local offset = Vector(0, 8, self:GetViewHeight() - 8)
    local start, fwd = util.p_project_source(owner, offset, forward, right)


    self:AdvanceFrame()

    if self:HasQuad() then 
        damage = damage * 4
        kick = kick * 4
    end

    owner:SetAnimation( PLAYER_ATTACK1 )
    fwd:Rotate( Angle(0,-5,0) )
    self:FireShotgun( start, fwd, damage, kick, 500, 500, DEFAULT_SSHOTGUN_COUNT / 2, MOD_SSHOTGUN )
    fwd:Rotate( Angle(0,10,0) )
    self:FireShotgun( start, fwd, damage, kick, 500, 500, DEFAULT_SSHOTGUN_COUNT / 2, MOD_SSHOTGUN )

    self:ConsumeAmmo(2)

    PlayerNoise(owner, start, PNOISE_WEAPON)

end