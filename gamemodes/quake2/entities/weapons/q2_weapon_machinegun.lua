module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_machn/tris.md2"
SWEP.QWorldModel = "models/weapons/g_machn/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {4, 5}
SWEP.PauseFrames = {23, 45}
SWEP.ActivateLast = 3
SWEP.FireLast = 5
SWEP.IdleLast = 45
SWEP.DeactivateLast = 49
SWEP.PrintName = "Machinegun"
SWEP.ItemIndex = item_find("Machinegun").index
SWEP.AmmoIndex = item_find("Bullets").index

-- activate, fire, idle, deactivate
SWEP.HideVMTris = {
    {
        first = 30,
        last = 205,
    }
}
SWEP.SequenceInfo = {
    sequence = "machinegun",
}
SWEP.WM_Translate = Vector(6,-2,12)
SWEP.HoldType = "shotgun"

function SWEP:FireWeapon()

    if level.framenum % level.rate_mult ~= 0 then return end

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    local damage = 8
    local kick = 2

    if self:HasQuad() then 
        damage = damage * 4
        kick = kick * 4
    end

    if not owner:KeyDown(IN_ATTACK) then
        owner.client.machinegun_shots = 0
        --self:SetFrame( self:GetFrame() + 1 )
        self:AdvanceFrame()
        return
    end

    if self:GetCFrame() == 5 then
        self:SetCFrame(4)
    else
        self:SetCFrame(5)
    end

    if self:GetAmmo() < 1 then
        self:SetCFrame(6)

        if level.time >= self.pain_debounce_time then
            owner:EmitSound( "quake2/weapons/noammo.wav" )
            self.pain_debounce_time = level.time + 1
        end

        self:NoAmmoWeaponChange()
        return
    end

    owner:EmitSound( "quake2/weapons/machgf" .. math.random(1,4) .. "b.wav", 75, 100, self:GetShootVolume() )

    -- TODO: Recoil

    local forward = ang:Forward()
    local right = ang:Right()

    local offset = Vector(24, 8, self:GetViewHeight() - 4)
    local start, fwd = util.p_project_source(owner, offset, forward, right)

    owner:SetAnimation( PLAYER_ATTACK1 )
    self:FireBullet( start, fwd, damage, kick, 300, 500, MOD_MACHINEGUN )

    self:ConsumeAmmo(1)

    PlayerNoise(owner, start, PNOISE_WEAPON)

end