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
ENT.StartHealth = 10
ENT.GibHealth = -10

function ENT:CheckGround()

    if self.CanSwim or self.CanFly then return end
    if self.velocity.z > 100 then
        self.groundentity = nil return
    end

end

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:SetHealth( self.StartHealth )

	if CLIENT then
        self.md2 = quake2.MD2_Load(self.Model)
        self:SetModelScale(0.001)
    end
	self:SetModel( "models/quake2/hitbox_monster.mdl" )

end

function ENT:CurrentSkin() return 0 end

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

    --local mins, maxs = self:GetCollisionBounds()
    --render.DrawWireframeBox( self:GetPos(), self:GetAngles(), mins, maxs, Color(255,100,100) )
    self:DrawModel()
    
    local old_frame, new_frame = self.old_frame, self.new_frame
    if not self.Animated then
        old_frame = self:GetFrame()
        new_frame = old_frame
    end

    if self.md2 then

        local ang = self:GetAngles()

        if self:HasFlagFX(EF_ROTATE) then
            ang.y = CurTime() * 100
        end

        self:SetRenderBounds( self.md2.mins, self.md2.maxs )
        self.md2:Draw( 
            self:GetPos(), 
            ang, 
            self:CurrentSkin(),
            old_frame,
            new_frame,
            self:FrameInterp()
        )
    end

end
