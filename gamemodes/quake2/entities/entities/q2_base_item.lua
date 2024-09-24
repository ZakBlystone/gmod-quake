module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Item"
ENT.Model = "models/items/healing/stimpack/tris.md2"
ENT.StartHealth = 0
ENT.GibHealth = -80
ENT.IsItem = true

ITEM_TRIGGER_SPAWN = 0x00000001
ITEM_NO_TOUCH = 0x00000002
DROPPED_ITEM = 0x00010000
DROPPED_PLAYER_ITEM = 0x00020000
ITEM_TARGETS_USED = 0x00040000

function ENT:SetupDataTables()

    BaseClass.SetupDataTables(self)

    self:NetworkVar( "Int", 5, "ItemIndex" )

end

function ENT:SVInitializeItem()

    local item = self.item
    if item == nil then print("NO ITEM TO INIT") return end

    --print("INITIALIZE ITEM: " .. tostring(item.classname))

    if item.classname ~= "key_power_cube" then
    
        self.spawnflags = 0

    else

        if session_get().coop ~= 0 then
            self.spawnflags = bit.bor(bit.lshift(1, 8 + level.power_cubes), self.spawnflags)
            level.power_cubes = level.power_cubes + 1
        end

    end

    self:SetItemIndex( item.index )
    self:SetTrigger(true)
    --self:SetSolidFlags(bit.bor(FSOLID_NOT_SOLID, FSOLID_TRIGGER))
    self:SetSolidFlags(bit.bor(FSOLID_CUSTOMRAYTEST, FSOLID_CUSTOMBOXTEST, FSOLID_TRIGGER))
    self:SetFlagFX( item.world_model_flags )

    self.movetype = MOVETYPE_NONE

    if not self.SpawnedByPlayer then
        self.think = self.DropItemToFloor
        self.nextthink = level.time + 3 * level.frametime
    else
        self.movetype = MOVETYPE_NONE
        self.touch = self.TouchItem
    end
    self.count = item.count or self.count
    self.style = item.style or self.style

end

function ENT:Initialize()

    BaseClass.Initialize(self)

    -- we're making items slightly smaller here to fix epsilon issues
    self:InitBox(Vector(-15,-15,-15), Vector(15,15,15), MOVETYPE_TOSS)
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)

    if SERVER then
        if self.item == nil then
            local item = item_find_by_class(spawn_temp.item)
            if item == nil then item = item_find_by_class("item_ancient_head") end
            
            self.item = item
        end
        self:SVInitializeItem()
    else
        local item = item_get_by_index( self:GetItemIndex() )
        self.item = item
        if item ~= nil and item.world_model ~= nil then
            self.md2 = quake2.MD2_Load( item.world_model )
        end
    end

end

function ENT:TestCollision( start, delta, isbox, extents, mask )

    return false

end

local cube_test_dirs = {
    Vector(1,0,0),
    Vector(-1,0,0),
    Vector(0,1,0),
    Vector(0,-1,0),
}

function ENT:DropItemToFloor()

    --TODO: Handle this properly for items: g_items.c : 1387
    self:QDropToFloor()

    self:QSetPos(self.origin)

    self.movetype = MOVETYPE_TOSS
    self.touch = self.TouchItem

    if self.team and self.team ~= "" then

        self.flags = bit.band(self.flags, bit.bnot(FL_TEAMSLAVE))
        self.chain = self.teamchain
        self.teamchain = nil

        self:SetFlagSV( SVF_NOCLIENT )
        self:SetSolid( SOLID_NONE )

        if self == self.teammaster then
            self.nextthink = level.time + level.frametime
            self.think = item_do_respawn
        end

    end

    if bit.band(self.spawnflags, ITEM_NO_TOUCH) ~= 0 then

        self.touch = nil
        self:ClearFlagFX( EF_ROTATE )
        self:ClearFlagRFX( RF_GLOW )

    end

    if bit.band(self.spawnflags, ITEM_TRIGGER_SPAWN) ~= 0 then

        self:SetFlagSV( SVF_NOCLIENT )
        self:SetSolid( SOLID_NONE )
        self.use = self.UseItem

    end

    if self.item.classname == "key_power_cube" then

        -- bump powercubes 4-units away from sockets if one side is open air.
        local open_dir = nil
        for i=1, #cube_test_dirs do
            local tr = gi.trace(self.origin, self.mins, self.maxs, 
                self.origin + cube_test_dirs[i] * (8 * QUAKE2_SCALE))

            if tr.fraction < 1.0 then continue end
            if not open_dir then open_dir = i else open_dir = nil break end
        end
        if open_dir then
            self.origin:Add(cube_test_dirs[open_dir] * 4)
            self:QSetPos(self.origin)
        end

    end

end

--TODO: Temporary
function ENT:Touch( ent )

    --if self.touch then self.touch(self, ent, {}) end

end


function ENT:TouchItem(other, tr)

    if not other.client then return end
    if other:Health() < 1 then return end
    if not self.item.pickup then return end

    local session = session_get()
    local taken = self.item.pickup(self, other)

    if taken then

        other.client.bonus_alpha = 0.25
        other.client.ps.stats[STAT_PICKUP_ICON] = gi.imageindex( self.item.icon )
        other.client.ps.stats[STAT_PICKUP_STRING] = CS_ITEMS + self:GetItemIndex()
        other.client.pickup_msg_time = level.time + 3.0

        if self.item.use ~= nil then
            local item = self:GetItemIndex()
            
            other.client.pers.selected_item = item
            other.client.ps.stats[STAT_SELECTED_ITEM] = item
        end

        if self.item.pickup_sound then

            other:EmitSound( self.item.pickup_sound, 75, 100, 1, CHAN_ITEM )

        end

        --TODO: instant activation for deathmatch
    end

    if bit.band(self.spawnflags, ITEM_TARGETS_USED) == 0 then
        G_UseTargets(self, other, other)
        self.spawnflags = bit.bor(self.spawnflags, ITEM_TARGETS_USED)
    end

    if not taken then return end

    if not (session.coop ~= 0 and bit.band(self.item.flags, IT_STAY_COOP) ~= 0) or ( bit.band(self.spawnflags, DROPPED_ITEM + DROPPED_PLAYER_ITEM) ~= 0 ) then

        if self:HasFlag(FL_RESPAWN) then
            self:ClearFlag(FL_RESPAWN)
        else
            self:Remove()
        end

    end

    if self.SpawnedByPlayer then
        self:Remove()
    end

end

function ENT:UseItem(other, activator)

    self:ClearFlagSV( SVF_NOCLIENT )
    self.use = nil

    if bit.band(self.spawnflags, ITEM_NO_TOUCH) ~= 0 then

        self:SetSolid(SOLID_BBOX)
        self.touch = nil

    else

        self:SetSolid(SOLID_BBOX)
        self:SetSolidFlags(FSOLID_TRIGGER)
        self.touch = self.TouchItem

    end

end

function ENT:CurrentFrame() return self.frame end