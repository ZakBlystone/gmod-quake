module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Button"
ENT.Author = "Zak"
ENT.Sound_Press = Sound("quake2/switches/butn2.wav")

function ENT:Initialize()

    BaseClass.Initialize(self)

    self.touch = self.TouchButton

end

function ENT:TouchButton( entity )

    if self.debounce_touch and self.debounce_touch > level.time then return end

    self:DoSound( self.Sound_Press )

    G_UseTargets( self, entity )

    -- TODO: temporary
    self.debounce_touch = level.time + 1

end