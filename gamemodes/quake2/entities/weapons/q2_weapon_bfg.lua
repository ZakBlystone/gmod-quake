module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_bfg/tris.md2"
SWEP.QWorldModel = "models/weapons/g_bfg/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {9, 17}
SWEP.PauseFrames = {39, 45, 50, 55}
SWEP.ActivateLast = 8
SWEP.FireLast = 32
SWEP.IdleLast = 55
SWEP.DeactivateLast = 58
SWEP.PrintName = "BFG"
SWEP.ItemIndex = item_find("BFG10K").index
SWEP.AmmoIndex = item_find("Cells").index

-- activate, fire, idle, deactivate
SWEP.HideVMTris = {
    {
        first = 29,
        last = 102,
    }
}
SWEP.SequenceInfo = {
    sequence = "bfg",
}
SWEP.HoldType = "shotgun"

function SWEP:FireWeapon()

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    local forward = ang:Forward()
    local right = ang:Right()
    local damage = 500

    local offset = Vector(8, 8, self:GetViewHeight() - 8)
    local start, fwd = util.p_project_source(owner, offset, forward, right)

    if self:GetCFrame() == 9 then
        --owner:EmitSound( "quake2/weapons/bfg__f1y.wav" )
        owner:EmitSound( "quake2/weapons/bfg__f1y.wav", 75, 100, self:GetShootVolume() )
        gi.WriteByte(svc_muzzleflash);
		gi.WriteShort(self:EntIndex());
		gi.WriteByte(MZ_BFG + (self:IsSilenced() and MZ_SILENCED or 0))
		gi.multicast(self:GetPos(), MULTICAST_PVS);

        self:AdvanceFrame()
        PlayerNoise(owner, start, PNOISE_WEAPON)
        return
    end
    
    if owner.client.pers.inventory[owner.client.ammo_index] < 50 then
        self:AdvanceFrame()
        return
    end

    if self:HasQuad() then 
        damage = damage * 4
    end

    owner.client.kick_origin = forward * -2
	owner.client.v_dmg_pitch = -40;
	owner.client.v_dmg_roll = math.random() * 8;
	owner.client.v_dmg_time = level.time + DAMAGE_TIME;

    owner:SetAnimation( PLAYER_ATTACK1 )
    weapon_fire_bfg(owner, start, fwd, damage, 400, 1000)

    self:AdvanceFrame()
    self:ConsumeAmmo(50)

    PlayerNoise(owner, start, PNOISE_WEAPON)

    self:AdvanceFrame()

end