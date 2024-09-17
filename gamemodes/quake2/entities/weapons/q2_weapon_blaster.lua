module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_blast/tris.md2"
SWEP.QWorldModel = "models/weapons/g_blast/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {5}
SWEP.PauseFrames = {19, 32}
SWEP.ActivateLast = 4
SWEP.FireLast = 8
SWEP.IdleLast = 52
SWEP.DeactivateLast = 55
SWEP.PrintName = "Blaster"
SWEP.ItemIndex = item_find("Blaster").index
-- activate, fire, idle, deactivate
SWEP.HideVMTris = {
    {
        first = 25,
        last = 122,
    }
}
SWEP.SequenceInfo = {
    sequence = "blaster",
}

SWEP.WM_Translate = Vector(15,-2,12)

function SWEP:FireWeapon()

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    
    owner:EmitSound( "quake2/weapons/blastf1a.wav", 75, 100, self:GetShootVolume() )

    local forward = ang:Forward()
    local right = ang:Right()

    local offset = Vector(24, 8, self:GetViewHeight() - 4)
    local start, fwd = util.p_project_source(owner, offset, forward, right)

    local damage = session.deathmatch ~= 0 and 15 or 10
    if self:HasQuad() then 
        damage = damage * 4 
    end
    weapon_fire_blaster(owner, start, fwd, damage, 1000, 0, false)

    owner:SetAnimation( PLAYER_ATTACK1 )
    self:AdvanceFrame()

    PlayerNoise(owner, start, PNOISE_WEAPON)

end