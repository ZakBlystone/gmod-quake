module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_entity" )

ENT.Base = "q2_base_entity"
ENT.PrintName = "Generic Model"
ENT.Author = "Zak"

ENT.Editable = false
ENT.Spawnable = false
ENT.AdminOnly = false
ENT.RenderGroup = RENDERGROUP_OPAQUE
ENT.Model = "models/deadbods/dude/tris.md2"

local model_powerscreen = "models/items/armor/effect/tris.md2"

function ENT:CheckGround()

    if self.CanSwim or self.CanFly then return end
    if self.velocity.z > 100 then
        self.groundentity = nil return
    end

end

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self:SetHealth( self.StartHealth )
    end

	if CLIENT then

        if self.Model2 ~= nil then
            self.md2_secondary = quake2.MD2_Load(self.Model2)
        end

        if string.find(self.Model, "%.sp2") then
            self.md2 = quake2.SP2_Load(self.Model)
        else
            self.md2 = quake2.MD2_Load(self.Model)
        end
        self.md2_powerscreen = quake2.MD2_Load(model_powerscreen)
        --self:SetModelScale(0.001)
    end
	if not self.UseGeneratedHitboxModel then
        self:SetModel( "models/quake2/q2_hitbox_000.mdl" )
    end

end

function ENT:CurrentSkin() return 0 end

function ENT:QThink()

    BaseClass.QThink(self)

    self:SetSkinNum( self:CurrentSkin() )

end

function ENT:OnTakeDamage(dmg)

    BaseClass.OnTakeDamage(self, dmg)

    --[[if self:Health() <= self.GibHealth then
        local explode = ents.Create("env_explosion")
        explode:SetOwner(self)
        explode:SetPos(self:GetPos())
        explode:Spawn()
        explode:SetKeyValue("iMagnitude", 0)
        explode:Fire("Explode")
        self:Remove()
    end]]

end


if ( SERVER ) then return end

function ENT:Draw()

    BaseClass.Draw(self)

    --local mins, maxs = self:GetCollisionBounds()
    --render.DrawWireframeBox( self:GetPos(), self:GetAngles(), mins, maxs, Color(255,100,100) )
    self:DrawModel()
    
    local old_frame, new_frame = self.old_frame, self.new_frame
    if not self.Animated then
        old_frame = self:GetFrame()
        new_frame = old_frame
    end

    local ang = self:GetAngles()

    if self:HasFlagFX(EF_ROTATE) then
        ang.y = CurTime() * 100
    end

    if self.md2 then

        self:SetRenderBounds( self.md2.mins, self.md2.maxs )
        self.md2:Draw( 
            self:GetPos(), 
            ang, 
            self:GetSkinNum(),
            old_frame,
            new_frame,
            self:FrameInterp()
        )

        local base_color = nil
        if self:HasFlagRFX(RF_GLOW) then
            base_color = Color(255,255,255,127 + math.cos(CurTime() * 7) * 127)
            self.md2:Draw( 
                self:GetPos(), 
                ang, 
                self:GetSkinNum(),
                old_frame,
                new_frame,
                self:FrameInterp(),
                base_color
            )
        end

        self.flashlight_ang = ang
        self.flashlight_old_frame = old_frame
        self.flashlight_new_frame = new_frame
        self.flashlight_func = self.flashlight_func or function()
            self.md2:Draw( 
                self:GetPos(), 
                self.flashlight_ang, 
                self:GetSkinNum(),
                self.flashlight_old_frame,
                self.flashlight_new_frame,
                self:FrameInterp()
            )
        end 

        render.RenderFlashlights( self.flashlight_func )

        if self:HasFlagFX(EF_COLOR_SHELL) then

            if self:HasFlagRFX(RF_SHELL_RED) then

                self.md2:Draw( 
                    self:GetPos(), 
                    ang, 
                    self:GetSkinNum(),
                    old_frame,
                    new_frame,
                    self:FrameInterp(),
                    Color(255,0,0,100),
                    2
                )

            end

            if self:HasFlagRFX(RF_SHELL_GREEN) then

                self.md2:Draw( 
                    self:GetPos(), 
                    ang, 
                    self:GetSkinNum(),
                    old_frame,
                    new_frame,
                    self:FrameInterp(),
                    Color(0,255,0,100),
                    2
                )

            end

        end

        if self:HasFlagFX(EF_POWERSCREEN) then

            self.md2_powerscreen:Draw(
                self:GetPos(), 
                ang, 
                0,
                old_frame,
                new_frame,
                self:GetSkinNum(),
                Color(255,255,255,80)
            )

        end

    end

    if self.md2_secondary then

        self.md2_secondary:Draw( 
            self:GetPos(), 
            ang, 
            self:GetSkinNum(),
            old_frame,
            new_frame,
            self:FrameInterp()
        )

    end

end
