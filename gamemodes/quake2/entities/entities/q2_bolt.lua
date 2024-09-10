module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Grenade"
ENT.Model = "models/objects/laser/tris.md2"
ENT.SoundFly = Sound("quake2/misc/lasfly.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then

        self.remove_after = 4
        self.force_solid = true

        if self.LoadingSave then return end

        local delay = 2.5
        local aimdir = self.aimdir or Vector(0,0,1)
        local speed = self.speed == 0 and 100 or self.speed

        self:QSetAngles( aimdir:Angle() )
        self.angles = Vector(aimdir:Angle():Unpack())

        self.velocity = aimdir * speed
        self.movetype = MOVETYPE_FLYMISSILE
        self.clipmask = MASK_SHOT
        if self.effect ~= nil then self:SetFlagFX(self.effect) end

        self.nextthink = level.time + 0.5
        self.think = self.ReLoop
        self.touch = self.BoltTouch

        self:SetSolid(SOLID_NONE)
        --self:SetSolid(SOLID_BBOX)
        --self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionBounds(Vector(0,0,0), Vector(0,0,0))
        self:DoSound( self.SoundFly )

    end

end

function ENT:PostInitFields()

    if CLIENT then return end

    local aimdir = self.aimdir or Vector(0,0,1)
    local speed = self.speed == 0 and 100 or self.speed

    self:QSetAngles( aimdir:Angle() )
    self.angles = Vector(aimdir:Angle():Unpack())

end

function ENT:ReLoop()

    self.nextthink = level.time + 0.5
    self:DoSound( self.SoundFly )

    self.remove_after = self.remove_after - 1
    if self.remove_after == 0 then self:Remove() end

end

function ENT:BoltTouch(other, tr)

    if IsValid(self:GetOwner()) and self:GetOwner().client then
        PlayerNoise( self:GetOwner(), self:GetPos(), PNOISE_IMPACT )
    end

    if IsValid(other) and (other.takedamage ~= 0 or true) and tr ~= nil then

        local point = self:GetPos()
        local dir = (tr.endpos - tr.start)
        dir:Normalize()
        --[[self:FireBullets({
            Src = tr.start,
            Attacker = self:GetOwner(),
            Damage = self.dmg or 10,
            Force = self.dmg * 1,
            Num = 1,
            Dir = dir,
            Spread = Vector(0,0,0),
            IgnoreEntity = self,
            HullSize = 1,
        })]]

        local mod = MOD_BLASTER
        if bit.band(self.spawnflags, 1) ~= 0 then
            mod = MOD_HYPERBLASTER
        end

        if tr then
            T_Damage(other, self, self:GetOwner(), self.velocity, point, tr.plane.normal, self.dmg, 1, DAMAGE_ENERGY, mod)
        else
            T_Damage(other, self, self:GetOwner(), self.velocity, point, Vector(0,0,0), self.dmg, 1, DAMAGE_ENERGY, mod)
        end

        --[[if other.client then
            other:EmitSound(Sound("HL2Player.BurnPain"))
        end]]

        --[[local trx = gi.trace(point, Vector(-1,-1,-1), Vector(1,1,1), point + dir * 32, self, MASK_SHOT)
        if trx.ent == other then

            print("DAMAGE: " .. self.dmg)

            local d = DamageInfo()
            d:SetDamage( self.dmg or 10 )
            d:SetDamageType( DMG_BULLET )
            d:SetAttacker( self:GetOwner() or self )
            d:SetInflictor( self )
            d:SetDamageForce( self:GetAngles():Forward() * self.dmg )
            d:SetReportedPosition( trx.endpos )
            d:SetDamagePosition( trx.endpos )
            print(trx.endpos)

            trx.ent:EmitSound(Sound("HL2Player.BurnPain"))

            trx.ent:DispatchTraceAttack(d, trx)

            if math.random() > 0.8 then
                --other:Ignite(0.25, 1)
            end

        end]]

    else

        local pos = self:GetPos()
        gi.WriteByte(svc_temp_entity);
        gi.WriteByte(TE_BLASTER);
        gi.WritePosition(pos);

        if not tr then
            gi.WriteDir(vec3_origin);
        else
            gi.WriteDir(tr.plane.normal);
        end

        gi.multicast(self:GetPos(), MULTICAST_PVS);

    end

    self:StopSound( self.SoundFly )
    self:Remove()

end

function ENT:Explode()

end

function ENT:OnRemove()

    BaseClass.OnRemove(self)

    if CLIENT then

        --CL_ParticleEffect(self:GetPos(), Vector(0,0,0), 0xe0, 10)

    else

        --self:DoSound( Sound( "quake2/weapons/lashit.wav" ) )

    end

end

function ENT:Think()

    BaseClass.Think(self)

    if CLIENT then

        --[[self.emitter = self.emitter or ParticleEmitter(self:GetPos())
        self.emitter:SetPos( self:GetPos() )

        local part = self.emitter:Add( "effects/spark", self:GetPos() ) 
        if part then
            part:SetDieTime( 0.5 )
    
            part:SetStartAlpha( 255 )
            part:SetEndAlpha( 0 )
            part:SetColor( 255, 180, 0 )
    
            part:SetStartSize( 2 )
            part:SetEndSize( 0 )
            part:SetRoll( math.random() * 360 )
    
            part:SetGravity( Vector( 0, 0, -150 ) )
            part:SetVelocity( VectorRand() * 35 )
        end]]

        if self.__lcurtime == CurTime() then return end
        self.__lcurtime = CurTime()
        self.__lastpos = self.__lastpos or self:GetPos()
        CL_BlasterTrail(self.__lastpos, self:GetPos())
        self.__lastpos = self:GetPos()

        --[[local dlight = DynamicLight( self:EntIndex(), true )
        if ( dlight ) then
            dlight.pos = self:GetPos()
            dlight.r = 255
            dlight.g = 200
            dlight.b = 0
            dlight.brightness = 2
            dlight.Decay = 1000
            dlight.Size = 256
            dlight.DieTime = CurTime() + 0.1
        end]]

    end

end