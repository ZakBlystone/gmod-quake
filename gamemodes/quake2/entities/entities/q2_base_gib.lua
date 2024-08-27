module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.PrintName = "Gib"
ENT.Skin_Num = 0
ENT.Animated = false

local GibModels = {
    "models/objects/gibs/sm_meat/tris.md2",
    "models/objects/gibs/sm_metal/tris.md2",
    "models/objects/gibs/chest/tris.md2",
    "models/objects/gibs/gear/tris.md2",
    "models/objects/gibs/head2/tris.md2",
    "models/objects/gibs/bone/tris.md2",
    "models/objects/gibs/skull/tris.md2",
}

function LookupGibIndex( model )

    for k,v in ipairs(GibModels) do
        if v == string.lower(model) then return k-1 end
    end
    ErrorNoHalt("Unable to find gib index for '" .. model .. "'")
    return 0

end

function VelocityForDamage( damage, v )

    v.x = 100 * util.crandom()
    v.y = 100 * util.crandom()
    v.z = 200 + 100 * util.crandom()

    if damage < 50 then
        v:Mul(0.7)
    else
        v:Mul(1.2)
    end

end

function ClipGibVelocity( vel )

    local x,y,z = vel:Unpack()

    x = math.Clamp(x, -300, 300)
    y = math.Clamp(y, -300, 300)
    z = math.Clamp(z, 200, 500)

    vel:SetUnpacked(x,y,z)

end

function ThrowGib( self, gibname, damage, type )

    if not IsValid(self) or not gibname then return end

    local gib = ents.Create("q2_base_gib")
    if not IsValid(gib) then return end

    local vd = Vector()
    local mins, maxs = self:GetCollisionBounds()
    local size = maxs - mins
    local org = Vector(self:GetPos())
    local vscale = 1
    org.x = org.x + size.x * util.crandom() / 2
    org.y = org.y + size.y * util.crandom() / 2
    org.z = org.z + size.z * util.crandom() / 2

    gib:SetPos( org )
    gib:SetGibIndex( LookupGibIndex(gibname) )
    gib:Spawn()

    if type == GIB_ORGANIC then
        gib.movetype = MOVETYPE_TOSS
        gib.touch = gib.GibTouch
        vscale = 0.5
    else
        gib.movetype = MOVETYPE_BOUNCE
        vscale = 1.0
    end

    VelocityForDamage(damage, vd)
    vd:Add( self.velocity * vscale )

    gib.velocity = vd
    ClipGibVelocity(gib.velocity)

    gib.avelocity = VectorRand(0, 600)

    gib.think = gib.Remove
    gib.nextthink = level.time + 10 + math.random() * 10


end

function ENT:SetupDataTables()

    BaseClass.SetupDataTables(self)

    self:NetworkVar( "Int", 3, "GibIndex" )

end

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:SetHealth(250)

    if SERVER then
        self.movetype = MOVETYPE_TOSS
        self:SetFlagFX( EF_GIB )
        self:SetFlag( FL_NO_KNOCKBACK )
        self.takedamage = DAMAGE_NO
        self.die = self.GibDie
        self.clipmask = MASK_SOLID_BRUSHONLY

        self:SetSolid(SOLID_NONE)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionBounds(Vector(-4,-4,-4), Vector(4,4,4))
        self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	else
        self.md2 = quake2.MD2_Load(GibModels[ self:GetGibIndex() + 1 ])
        self:SetModelScale(0.001)
    end

end

function ENT:GibDie()

end

function ENT:GibTouch(other, tr)

    self.touch = nil

    if true then return end
    self:DoSound("quake2/misc/fhit3.wav")

    if tr then

        if self:GetGibIndex() == 0 then
            self:SetFrame(self:GetFrame() + 1)
            self.think = self.GibThink
            self.nextthink = level.time + level.frametime

            self:SetAngles( tr.plane.normal:Angle():Right():Angle() )
            print(tr.plane.normal:Angle():Right():Angle() )
        end

    end

end

function ENT:GibThink()

    self:SetFrame(self:GetFrame() + 1)
    self.nextthink = level.time + level.frametime

    if self:GetFrame() == 10 then
        self.think = self.Remove
        self.nextthink = level.time + 8 + math.random() * 10
    end

end

function ENT:Think()

    BaseClass.Think(self)

    if CLIENT then

        if self.__lcurtime == CurTime() then return end
        local pos = self:GetPos()
        self.__lcurtime = CurTime()
        self.__lastpos = self.__lastpos or pos
        if self.__lastpos:DistToSqr(pos) > 1 then
            CL_DiminishingTrail(self.__lastpos, pos, self, EF_GIB)
        end
        self.__lastpos = self:GetPos()

    end

end