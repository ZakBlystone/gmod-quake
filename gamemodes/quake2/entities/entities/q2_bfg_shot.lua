module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "BFG Shot"
ENT.Model = "sprites/s_bfg1.sp2"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
    
        local aimdir = self.aimdir or Vector(0,0,1)

        self:SetAngles( aimdir:Angle() )
        self.movetype = MOVETYPE_FLYMISSILE
        self.clipmask = MASK_SHOT
        self:SetFlagFX(EF_BFG)
        self:SetFlagFX(EF_ANIM_ALLFAST)

        self.nextthink = level.time + level.frametime
        self.think = self.BFGThink
        self.touch = self.BFGTouch

        self:SetSolid(SOLID_BBOX)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionBounds(Vector(-1,-1,-1), Vector(1,1,1))
        self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
        self._is_bfg = true

    end

end

function ENT:CollisionFilter(other)

    if other._is_bfg then return false end
    return true

end

function ENT:BFGExplode()

    local origin = self:GetPos()
    local owner = self:GetOwner()

    if self:GetFrame() == 0 then

        for _,v in ipairs(ents.FindInSphere(origin, self.dmg_radius or 0)) do
            if v == self then continue end
            if v.takedamage == DAMAGE_NO then continue end
            if not v.mass then continue end -- check if quake2 relevant
            if v == owner then continue end
            if not CanDamage(v, self) then continue end
            if not CanDamage(v, owner) then continue end
            local min, max = v:WorldSpaceAABB()
            local point = (min + max) * 0.5
            local dir = point - origin
            local dist = dir:Length()
            local points = math.floor(self.radius_dmg * (1 - math.sqrt(dist / self.dmg_radius)))
            if v == owner then points = points * 0.5 end

            gi.WriteByte(svc_temp_entity)
			gi.WriteByte(TE_BFG_EXPLOSION)
			gi.WritePosition(origin)
			gi.multicast(origin, MULTICAST_PHS)
            T_Damage(v, self, owner, self.velocity, origin, vec3_origin, points, 0, DAMAGE_ENERGY, MOD_BFG_EFFECT)
        end

    end

    self.nextthink = level.time + level.frametime
    self:SetFrame(self:GetFrame() + 1)

    if self:GetFrame() >= 5 then
        self.think = self.Remove
    end

end

function ENT:BFGThink()

    local dmg = 10
    local owner = self:GetOwner()
    local origin = self:GetPos()

    for _,v in ipairs(ents.FindInSphere(origin, 256)) do
        if v == self then continue end
        if v == owner then continue end
        if v.takedamage == DAMAGE_NO then continue end
        if not v.mass then continue end -- check if quake2 relevant
        if not HasFlagSV(v, SVF_MONSTER) and not v.client and v._is_explobox then
            continue
        end

        --print(v)

        local min, max = v:WorldSpaceAABB()
        local point = (min + max) * 0.5
        local dir = point - origin
        dir:Normalize()

        local ignore = self
        local start = Vector(origin)
        local endpos = start + dir * 2048
        local tr = nil

        for j=1, 1000 do

            tr = gi.trace(start, nil, nil, endpos, ignore,
                bit.bor(CONTENTS_SOLID, CONTENTS_MONSTER, CONTENTS_DEADMONSTER) )

            if not IsValid(tr.ent) then break end

            if tr.ent.takedamage ~= DAMAGE_NO and not HasFlag(tr.ent, FL_IMMUNE_LASER) and tr.ent ~= owner then
                T_Damage(tr.ent, self, owner, dir, tr.endpos, vec3_origin, dmg, 1, DAMAGE_ENERGY, MOD_BFG_LASER)
            end

            if not HasFlagSV(tr.ent, SVF_MONSTER) and not tr.ent.client then
                gi.WriteByte(svc_temp_entity)
                gi.WriteByte(TE_LASER_SPARKS)
                gi.WriteByte(4)
                gi.WritePosition(tr.endpos)
                gi.WriteDir(tr.plane.normal)
                gi.WriteByte(self:GetSkinNum())
                gi.multicast(tr.endpos, MULTICAST_PVS)
                break
            end

            ignore = tr.ent
            start:Set(tr.endpos)

        end

        if tr then
            gi.WriteByte(svc_temp_entity)
            gi.WriteByte(TE_BFG_LASER)
            gi.WritePosition(origin)
            gi.WritePosition(tr.endpos)
            gi.multicast(origin, MULTICAST_PHS)
        end

    end

    self.nextthink = level.time + level.frametime

end

function ENT:BFGTouch(other, tr)

    if other == self:GetOwner() then return end
    if other:GetClass() == self:GetClass() then return end

    if other.takedamage ~= DAMAGE_NO then

        if tr and tr.plane then

            T_Damage(other, self, self:GetOwner(), self.velocity, self:GetPos(), tr.plane.normal, 200, 0, 0, MOD_BFG_BLAST)

        else

            T_Damage(other, self, self:GetOwner(), self.velocity, self:GetPos(), Vector(0,0,0), 200, 0, 0, MOD_BFG_BLAST)

        end

    end

    self:EmitSound( "quake2/weapons/bfg__x1b.wav" )

    T_RadiusDamage(self, self:GetOwner(), 200, other, 100, MOD_BFG_BLAST)

    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_BFG_BIGEXPLOSION)
    gi.WritePosition( self:GetPos() )
    gi.multicast( self:GetPos(), MULTICAST_PHS )


    gi.WriteByte(svc_temp_entity)
    gi.WriteByte(TE_BFG_EXPLOSION)
    gi.WritePosition( self:GetPos() )
    gi.multicast( self:GetPos(), MULTICAST_PHS )

    self:ClearFlagFX(EF_ANIM_ALLFAST)
    self:SetFrame(0)

    self.nextthink = level.time + level.frametime
    self.think = self.BFGExplode
    self.enemy = other
    self:SetPos( self:GetPos() - self.velocity * level.frametime )
    self.velocity:Mul(0)

end

function ENT:Draw()

    BaseClass.Draw(self)

    -- TODO: HACK to change the model on impact

    if not self:HasFlagFX(EF_ANIM_ALLFAST) then

        if not self._changed_model then
            self._changed_model = true
            self.md2 = quake2.SP2_Load("sprites/s_bfg3.sp2")
        end

    end

end