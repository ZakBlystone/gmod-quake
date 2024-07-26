module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "Trigger Elevator"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then
        self.think = self.ElevatorInit
        self.nextthink = level.time + level.frametime
    end

end

function ENT:ElevatorInit()

    if self.target == nil then print("trigger_elevator has no target") end
    self.movetarget = G_PickTarget(self.target)

    if not IsValid(self.movetarget) then
        print("trigger_elevator unable to find target: " .. self.target)
        return
    end

    if self.movetarget:GetClass() ~= "q2_func_train" then
        print("trigger_elevator target is not a train")
        return
    end

    self.use = self.ElevatorUse

end

function ENT:ElevatorUse(other, activator)

    if not IsValid(other) or not IsValid(self.movetarget) then return end
    if self.movetarget.nextthink ~= 0 then return end
    if other.pathtarget == nil then
        print("trigger_elevator used with no path target")
        return 
    end

    local target = G_PickTarget(other.pathtarget)
    if not IsValid(target) then
        print("trigger_elevator with bad path target: " .. other.pathtarget)
    end

    self.movetarget.target_ent = target
    func_train_resume(self.movetarget)


end