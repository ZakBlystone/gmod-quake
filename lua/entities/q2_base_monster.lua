
AddCSLuaFile()

DEFINE_BASECLASS( "q2_base_model" )

ENT.Base = "q2_base_model"
ENT.Skin_Num = 0

function ENT:Initialize()

    BaseClass.Initialize(self)

    self:NextThink( CurTime() + self:FrameTime() )

    if CLIENT then

        print("CLIENT INIT")
        self:InitFrames()

    end

end

function ENT:Think()

    if CLIENT then return end

    local f = self:GetFrame() + 1
    if f > 11 then f = 0 end
    --if f == 2 then self:DoSound(self.Sound_Attack) end
    --if f == 6 then self:DoSound(self.Sound_Cock) end
    self:SetFrame( f )
    --self:SetFrame(1)
    self:NextThink( CurTime() + self:FrameTime() )
    return true

end

function ENT:InitFrames()

    --[[print("INIT FRAMES")
    self.StandingFrames = {}
    local frame_index = {}
    for k,v in pairs(self.Frames) do
        local x = k:match("stand(%d+)")
        if x then
            frame_index[#frame_index+1] = {tonumber(x), k}
        end
    end
    table.sort(frame_index, function(a,b) return a[1] < b[1] end)

    for _, idx in ipairs(frame_index) do
        self.StandingFrames[#self.StandingFrames+1] = self.Frames[ idx[2] ]
    end]]

end

if false then

    function ENT:CurrentFrame()

        --[[if self.StandingFrames == nil then return 0 end
        if #self.StandingFrames > 0 then
            local f = (CurTime() + math.abs(self:GetPos().x) ) * 12
            f = math.fmod(f, #self.StandingFrames-1)
            local frac = math.fmod(f, 1)
            local frame = (self.StandingFrames[math.floor(f)+1] or 0) + frac
            return frame
        end]]
        return self:GetFrame()
    end

end

function ENT:CurrentSkin() 
    local current_skin = self.Skin_Num
    if self:Health() < self.StartHealth / 2 then
        current_skin = current_skin + 1
    end
    return current_skin
end

print("RELOAD MONSTER")