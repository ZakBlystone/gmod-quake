module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Secret"

SPLASH_UNKNOWN = 0
SPLASH_SPARKS = 1
SPLASH_BLUE_WATER = 2
SPLASH_BROWN_WATER = 3
SPLASH_SLIME = 4
SPLASH_LAVA = 5
SPLASH_BLOOD = 6

ENT.SparkSounds = {
    Sound("quake2/world/spark5.wav"),
    Sound("quake2/world/spark6.wav"),
    Sound("quake2/world/spark7.wav"),
}

function ENT:Initialize()

    BaseClass.Initialize(self)

    if SERVER then
        self.use = self.SplashUse
        G_SetMoveDir( self:GetAngles(), self.movedir )

        if self.count == 0 then self.count = 32 end
    end

end

function ENT:SplashUse(other, activator)

    local effectdata = EffectData()
    effectdata:SetEntity(self)
    effectdata:SetStart( self:GetPos() )
    effectdata:SetFlags(5)
    effectdata:SetOrigin( self:GetPos() )
    effectdata:SetNormal( self.movedir )
    effectdata:SetAngles( self:GetAngles() )
    effectdata:SetScale(2)
    effectdata:SetMagnitude(2)
    util.Effect( "ManhackSparks", effectdata )

    if self.sounds == SPLASH_SPARKS then
        self:EmitSound( self.SparkSounds[ math.random(1,#self.SparkSounds) ] )
    end

end