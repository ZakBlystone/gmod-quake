module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_chain/tris.md2"
SWEP.QWorldModel = "models/weapons/g_chain/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.FireFrames = {5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21}
SWEP.PauseFrames = {38, 43, 51, 61}
SWEP.ActivateLast = 4
SWEP.FireLast = 31
SWEP.IdleLast = 61
SWEP.DeactivateLast = 64
SWEP.PrintName = "Chaingun"
SWEP.ItemIndex = item_find("Chaingun").index
SWEP.AmmoIndex = item_find("Bullets").index
SWEP.HoldType = "crossbow"
SWEP.WM_Translate = Vector(22,-1,12)

-- activate, fire, idle, deactivate

function SWEP:FireWeapon()

    local session = session_get()
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()
    local damage = 8
    local kick = 2
    local frame = self:GetCFrame()

    if not IsValid(owner) then return end

    if frame == 5 then
        owner:EmitSound( "quake2/weapons/chngnu1a.wav", 75, 100, self:GetShootVolume() )
    end

    if frame == 14 and not owner:KeyDown(IN_ATTACK) then
        self:SetCFrame(32)
        -- TODO: Stop loop sound
        return
    elseif frame == 21 and owner:KeyDown(IN_ATTACK) and self:GetAmmo() > 0 then
        self:SetCFrame(15)
    else
        --frame = frame + 1
        --self:SetCFrame(frame)
        self:AdvanceFrame()
        frame = self:GetCFrame()
    end

    if frame == 22 then
        -- TODO: Stop loop sound
        owner:EmitSound( "quake2/weapons/chngnd1a.wav", 75, 100, self:GetShootVolume() )
    else
        -- TODO: Loop "weapons/chngnl1a.wav"
    end

    if frame <= 9 then
        shots = 1
    elseif frame <= 14 then
        if owner:KeyDown(IN_ATTACK) then
            shots = 2
        else
            shots = 1
        end
    else
        shots = 3
    end

    if self:GetAmmo() < shots then
        shots = self:GetAmmo()
    end

    if shots <= 0 then
        if level.time >= self.pain_debounce_time then
            owner:EmitSound( "quake2/weapons/noammo.wav" )
            self.pain_debounce_time = level.time + 1
        end

        self:NoAmmoWeaponChange()
        return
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

    if self:HasQuad() then 
        damage = damage * 4
        kick = kick * 4
    end

    local forward = ang:Forward()
    local right = ang:Right()

    owner:SetAnimation( PLAYER_ATTACK1 )
    for i=1, shots do
    
        local offset = Vector(0, 7 + math.Rand(-4,4), math.Rand(-4,4) + self:GetViewHeight() - 8)
        local start, fwd = util.p_project_source(owner, offset, forward, right)
    
        self:FireBullet( start, fwd, damage, kick, DEFAULT_BULLET_HSPREAD, DEFAULT_BULLET_VSPREAD, MOD_CHAINGUN )

        if i == 1 then 
            PlayerNoise(owner, start, PNOISE_WEAPON)
            gi.WriteByte(svc_muzzleflash)
            gi.WriteShort(self:EntIndex())
            gi.WriteByte((MZ_CHAINGUN1 + shots - 1) + (self:IsSilenced() and MZ_SILENCED or 0))
            gi.multicast(self:GetPos(), MULTICAST_PVS);
        end

    end

    -- TODO: Recoil


    self:ConsumeAmmo(shots)

end