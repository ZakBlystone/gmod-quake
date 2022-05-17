module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_trigger_multiple" )

ENT.Base = "q2_trigger_multiple"
ENT.PrintName = "Trigger Once"

function ENT:Initialize()

    self.wait = -1

    --TODO: spawn fixup on SP_trigger_once

    BaseClass.Initialize(self)

end