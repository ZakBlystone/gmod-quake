module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Spawner"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then
        self.use = self.SpawnerUse

        --[[
        vec3_t	fact2spawnpoint1 = {-1504,512,72};
        if (!Q_stricmp(level.mapname, "fact2")
            && VectorCompare(self->s.origin, fact2spawnpoint1) )
        {
            VectorSet (forward, 0, 0, 1);
            VectorMA (self->s.origin, -8, forward, self->s.origin);
        }
        ]]

        if self.speed ~= 0 then
            G_SetMoveDir(self.q2_angles, self.movedir)
            self.movedir = self.speed * self.movedir
        end
    end

end

function ENT:SpawnerUse(other, activator)

    local classname = self.target
    --local ent = ents.Create(classname)
    print("SPAWNER [" .. tostring(self.targetname) .. "] WANTS TO MAKE: " .. tostring(classname))

    -- special case for now to unblock progression
    if classname == "key_pass" then
        local ent = ents.Create( "q2_base_item" )
        ent:SetKeyValue("q2_item", "key_pass")
        ent:SetKeyValue("origin", tostring( self:GetPos() ))
        ent:Spawn()
        ent:Activate()
    end

    --[[
	ent = G_Spawn();
	ent->classname = self->target;
	VectorCopy(self->s.origin, ent->s.origin);
	VectorCopy(self->s.angles, ent->s.angles);
	ED_CallSpawn(ent);
	gi.unlinkentity(ent);
	KillBox(ent);
	gi.linkentity(ent);

	if (self->speed)
	{
		VectorCopy(self->movedir, ent->velocity);
	}
    ]]

end