module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_brush" )

ENT.Base = "q2_base_brush"
ENT.PrintName = "Quake 2 Button"
ENT.Author = "Zak"
ENT.Sound_Press = Sound("quake2/switches/butn2.wav")

function ENT:Touch( entity )

    if self.debounce_touch and self.debounce_touch > level.time then return end

    self:DoSound( self.Sound_Press )

    local targets = ents.FindByName(self.target)
    for _,v in ipairs(targets) do

        if v.QUse then v:QUse() end
        if v:GetClass() == "func_door" then
            v:Fire("Open")
        end

    end

    -- temporary
    self.debounce_touch = level.time + 1

end