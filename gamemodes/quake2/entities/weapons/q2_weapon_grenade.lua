module("quake2", package.seeall)

if SERVER then
	AddCSLuaFile()
end

local GRENADE_TIMER = 3.0
local GRENADE_MINSPEED = 400
local GRENADE_MAXSPEED = 800

SWEP.Category = "Quake 2"
SWEP.Spawnable = true
SWEP.Model = "models/weapons/v_handgr/tris.md2"
SWEP.QWorldModel = "models/items/ammo/grenades/medium/tris.md2"
SWEP.Base = "q2_base_weapon"
SWEP.PrintName = "Grenade"
SWEP.ItemIndex = item_find("Grenades").index
SWEP.AmmoIndex = item_find("Grenades").index
SWEP.ViewOffset = Vector(8,1,1)
SWEP.HoldType = "grenade"
SWEP.OverrideGiveQty = 5

-- activate, fire, idle, deactivate
SWEP.HideVMTris = {
    {
        first = 169,
        last = 406,
    }
}
SWEP.SequenceInfo = {
    sequence = "grenade",
}
SWEP.WM_Translate = Vector(8,-9,-12)
SWEP.WM_Scale = Vector(0.27,0.27,0.27)

function SWEP:QThink()

	if SERVER then

		local has_quad = self:HasQuad()
		if has_quad then
			self:SetFlagFX(EF_COLOR_SHELL)
			self:SetFlagRFX(RF_SHELL_BLUE)
		else
			self:ClearFlagFX(EF_COLOR_SHELL)
			self:ClearFlagRFX(RF_SHELL_BLUE)
		end

	end

	self.nextthink = level.frametime

    local owner = self:GetOwner()
	if not IsValid(owner) then return end
	if owner:GetActiveWeapon() ~= self then return end

    if owner.client.newweapon ~= nil and self.weaponstate == WEAPON_READY then
        self:ChangeWeapon()
        return
	end

    if self.weaponstate == WEAPON_ACTIVATING then
        self.weaponstate = WEAPON_READY
        self:SetCFrame(16)
        return
    end

    if self.weaponstate == WEAPON_READY then

        if owner:KeyDown(IN_ATTACK) then
            if self:GetAmmo() > 0 then
                self:SetCFrame(1)
                self.weaponstate = WEAPON_FIRING
                owner.client.grenade_time = 0
            else
                if level.time >= (self.pain_debounce_time or 0) then
                    owner:EmitSound("quake2/weapons/noammo.wav")
                    self.pain_debounce_time = level.time + 1
                end
                self:NoAmmoWeaponChange()
            end
            return
        end

    
        local frame = self:GetCFrame()
        if frame == 29 or frame == 34 or frame == 39 or frame == 48 then
            if math.random(0,15) ~= 0 then return end
        end

        self:AdvanceFrame()
        if self:GetCFrame() > 48 then
            self:SetCFrame(16)
        end

        return

    end

    if self.weaponstate == WEAPON_FIRING then
        if self:GetCFrame() == 5 then
            owner:EmitSound("quake2/weapons/hgrena1b.wav")
        end

        if self:GetCFrame() == 11 then

            if owner.client.grenade_time == 0 then
                owner.client.grenade_time = level.time + GRENADE_TIMER + 0.2
                -- TODO: start ticking sound
            end

            if not owner.client.grenade_blew_up and 
            level.time >= owner.client.grenade_time then
                -- TODO: stop ticking sound
                self:FireGrenade(true)
                owner.client.grenade_blew_up = true
            end

            if owner:KeyDown(IN_ATTACK) then return end

            if owner.client.grenade_blew_up then
                if level.time >= owner.client.grenade_time then
                    self:SetCFrame(15)
                    owner.client.grenade_blew_up = false
                else
                    return
                end
            end

        end

        if self:GetCFrame() == 12 then
            -- TODO: stop ticking sound
            self:FireGrenade(false)
            owner:SetAnimation( PLAYER_ATTACK1 )
        end

        if self:GetCFrame() == 15 and
        level.time < owner.client.grenade_time then
            return
        end

        self:AdvanceFrame()

        if self:GetCFrame() == 16 then
            owner.client.grenade_time = 0
            self.weaponstate = WEAPON_READY
        end

    end

end

function SWEP:FireGrenade(held)

    local damage = 125
    local radius = damage + 40
    local kick = 2
    local owner = self:GetOwner()
    local ang = owner:EyeAngles()

    if self:HasQuad() then 
        damage = damage * 4
        owner:EmitSound("quake2/items/damage3.wav", 75, 100, 1, CHAN_ITEM)
    end

    local forward = ang:Forward()
    local right = ang:Right()

    local offset = Vector(8, 8, self:GetViewHeight() - 8)
    local start, fwd = util.p_project_source(owner, offset, forward, right)

    local time = owner.client.grenade_time - level.time
    local speed = Lerp(
        (GRENADE_TIMER - time) / GRENADE_TIMER, 
        GRENADE_MINSPEED, 
        GRENADE_MAXSPEED)

    weapon_fire_grenade2(owner, start, fwd, damage, speed, time, radius, held)

    self:ConsumeAmmo(1)

end