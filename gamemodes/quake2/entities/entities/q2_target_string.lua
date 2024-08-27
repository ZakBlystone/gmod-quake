module("quake2", package.seeall)

AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_point" )

ENT.Base = "q2_base_point"
ENT.PrintName = "String"

function ENT:Initialize()

    BaseClass.Initialize(self)

    if self.LoadingSave then return end

    if SERVER then

        if self.message == nil then self.message = "" end
        self.use = self.StringUse

    end

end

function ENT:StringUse(other, activator)

    MsgC(Color(255,0,0), "String use: '" .. tostring(self.message) .. "'\n")

    local l = string.len(self.message)
    local ent = self.teammaster
    while ent do
        if ent.count == 0 then ent = ent.teamchain continue end
        local n = ent.count
        if n > l then
            ent:SetFrame(12)
            ent = ent.teamchain
            continue
        end

        local c = self.message[n]
        if c >= '0' and c <= '9' then
            ent:SetFrame(c - '0')
        elseif c == '-' then
            ent:SetFrame(10)
        elseif c == ':' then
            ent:SetFrame(11)
        else
            ent:SetFrame(12)
        end

        ent = ent.teamchain
    end

end