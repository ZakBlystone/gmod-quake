module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Item"
ENT.Model = "models/items/healing/stimpack/tris.md2"
ENT.StartHealth = 0
ENT.GibHealth = -80

function ENT:SetupDataTables()

    BaseClass.SetupDataTables(self)

    self:NetworkVar( "Int", 3, "ItemIndex" )

end

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:InitBox(Vector(-15,-15,-15), Vector(15,15,15))
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)

    if SERVER then
        local item = item_find_by_class(spawn_temp.item)
        if item ~= nil then
            self:SetItemIndex( item.index )
        end

        self:SetTrigger(true)
        self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
        self:SetFlagFX( item.world_model_flags )
        self.touch = self.TouchItem
    else
        local item = item_get_by_index( self:GetItemIndex() )
        if item ~= nil and item.world_model ~= nil then
            self.md2 = quake2.MD2_Load( item.world_model )
        end
    end

end

--TODO: Temporary
function ENT:Touch( ent )

    if self.touch then self.touch(self, ent, {}) end

end


function ENT:TouchItem(other, tr)

    G_UseTargets(self, other, other)
    self:Remove()

end

function ENT:CurrentFrame() return self:GetFrame() end