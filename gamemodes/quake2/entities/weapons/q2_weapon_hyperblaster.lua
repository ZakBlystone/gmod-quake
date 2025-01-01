module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_hyperb/tris.md2"
SWEP.QWorldModel = "models/weapons/g_hyperb/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {6,7,8,9,10,11}
SWEP.PauseFrames = {}
SWEP.ActivateLast = 5
SWEP.FireLast = 20
SWEP.IdleLast = 49
SWEP.DeactivateLast = 53
SWEP.PrintName = "HyperBlaster"
SWEP.ItemIndex = item_find("HyperBlaster").index
SWEP.AmmoIndex = item_find("Cells").index
SWEP.ViewOffset = Vector(8,3,1)

-- activate, fire, idle, deactivate
SWEP.HideVMTris = {
    {
        first = 65,
        last = 124,
    }
}
SWEP.SequenceInfo = {
    sequence = "hyperblaster",
}
SWEP.WM_Translate = Vector(15,-2,12)
SWEP.HoldType = "shotgun"

function SWEP:FireWeapon()

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    local forward = ang:Forward()
    local right = ang:Right()
    local damage = 20
    local kick = 250

    if self:HasQuad() then 
        damage = damage * 4 
    end

    if not owner:KeyDown(IN_ATTACK) then
        self:AdvanceFrame()
    else
        if self:GetAmmo() <= 0 then
            if level.time >= self.pain_debounce_time then
                owner:EmitSound( "quake2/weapons/noammo.wav" )
                self.pain_debounce_time = level.time + 1
            end
    
            self:NoAmmoWeaponChange()
            return
        else

            local rot = (self:GetCFrame() - 5) * 2 * math.pi / 6
            local offset = Vector(-4 * math.sin(rot), 0, 4 * math.cos(rot))
            local effect = 0
            if self:GetCFrame() == 6 or self:GetCFrame() == 9 then
                effect = EF_HYPERBLASTER
            end

            local offset = Vector(24, 8, self:GetViewHeight() - 8)
            local start, fwd = util.p_project_source(owner, offset, forward, right)

            owner:SetAnimation( PLAYER_ATTACK1 )
            weapon_fire_blaster(owner, start, fwd, damage, 1000, effect, true)

            gi.WriteByte(svc_muzzleflash)
            gi.WriteShort(self:EntIndex())
            gi.WriteByte(MZ_HYPERBLASTER + (self:IsSilenced() and MZ_SILENCED or 0))
            gi.multicast(self:GetPos(), MULTICAST_PVS)
            
            PlayerNoise(owner, start, PNOISE_WEAPON)

            self:ConsumeAmmo(1)

        end

        if self:GetCFrame() == 11 and self:GetAmmo() == 0 then
            owner:EmitSound( "quake2/weapons/hyprbd1a.wav", 75, 100, self:GetShootVolume() )
            -- TODO: Stop looping sound
        end

        if self:GetCFrame() == 11 and self:GetAmmo() > 0 then
            self:SetCFrame( 5 )
            --print("HB LOOP")
        end

        self:AdvanceFrame()

        --print("CFRAME: " .. self:GetCFrame())

    end

end