module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Button"
ENT.Author = "Zak"
ENT.Sound_Press = Sound("quake2/switches/butn2.wav")
ENT.DebugColor = Color(0,255,0)
ENT.Interpolated = false
ENT.PhysVirtual = true

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        -- Don't change anything if loading from savegame
        if self.LoadingSave then return end

        G_SetMoveDir(self.q2_angles, self.movedir)
        self.angles:Mul(0)
        self.movetype = MOVETYPE_STOP
        self:SetSolid(SOLID_VPHYSICS)

        if self.speed == 0 then self.speed = 40 end
        if self.accel == 0 then self.accel = self.speed end
        if self.decel == 0 then self.decel = self.speed end
        if self.wait == 0 then self.wait = 3 end
        if spawn_temp.lip == 0 then spawn_temp.lip = 4 end

        self:SetFlagFX(EF_ANIM01)

        self.pos1 = self:QGetPos()
        local mx, my, mz = self.movedir:Unpack()
        local abs_movedir = Vector(
            math.abs(mx),
            math.abs(my),
            math.abs(mz)
        )

        local dist = abs_movedir.x * self.size.x +
                     abs_movedir.y * self.size.y +
                     abs_movedir.z * self.size.z - spawn_temp.lip

        self.pos2 = self.pos1 + self.movedir * dist
        self.use = self.ButtonUse
        self:SetFlagFX(EF_ANIM01)

        if self.health ~= 0 then
            self.die = self.ButtonKilled
            self.takedamage = DAMAGE_YES
            self.max_health = self.health
            self:SetHealth(self.max_health) --TODO: unify this so it is automatic
        elseif self.targetname == nil then
            self.touch = self.TouchButton
        end

        self.moveinfo.state = STATE_BOTTOM

        self.speed = self.speed * QUAKE2_SCALE

        self.moveinfo.speed = self.speed
        self.moveinfo.accel = self.accel
        self.moveinfo.decel = self.decel
        self.moveinfo.wait = self.wait

        self.moveinfo.start_origin:Set(self.pos1)
        self.moveinfo.start_angles:Set(self.angles)
        self.moveinfo.end_origin:Set(self.pos2)
        self.moveinfo.end_angles:Set(self.angles)

    end

end

function ENT:ButtonKilled(attacker, dmg)

    self.activator = attacker
    self.health = self.max_health
    self.takedamage = DAMAGE_NO
    self:SetHealth(self.health) 
    self:ButtonFire()

end

function ENT:TouchButton( entity )

    if not IsValid(entity) then return end
    if not entity.client then return end
    if (entity.health or 0) <= 0 then return end

    self.activator = entity
    self:ButtonFire()

end

function ENT:ButtonUse(other, activator)

    self.activator = activator
    self:ButtonFire()

end

function ENT:ButtonDone()

    self.moveinfo.state = STATE_BOTTOM
    self:ClearFlagFX(EF_ANIM23)
    self:SetFlagFX(EF_ANIM01)

end

function ENT:ButtonReturn()

    self.moveinfo.state = STATE_DOWN

    phys_move_calc(self, self.moveinfo.start_origin, self.ButtonDone)

    self:SetFrame(0)

    if self.health ~= 0 then

        self.takedamage = DAMAGE_YES

    end

end

function ENT:ButtonWait()

    self.moveinfo.state = STATE_TOP

    self:ClearFlagFX(EF_ANIM01)
    self:SetFlagFX(EF_ANIM23)

    self:SetFrame(1)

    G_UseTargets( self, self.activator )

    if self.moveinfo.wait >= 0 then
        self.nextthink = level.time + self.moveinfo.wait
        self.think = self.ButtonReturn
    end

end

function ENT:ButtonFire()

    if self.moveinfo.state == STATE_UP or self.moveinfo.state == STATE_TOP then
        return
    end

    self.moveinfo.state = STATE_UP
    self:DoSound( self.Sound_Press )

    phys_move_calc(self, self.moveinfo.end_origin, self.ButtonWait)

end