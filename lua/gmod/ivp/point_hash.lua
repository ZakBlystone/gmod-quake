module("ivp", package.seeall)

local meta = {}
meta.__index = meta

function meta:Init()
    self.points = {}
    return self
end

function meta:AddPoint(point)
    self.points[#self.points+1] = point
end

local temp = Vector()
function meta:PointToIndex(point)
    for k, p in ipairs(self.points) do
        temp:Set(p)
        temp:Sub(point)
        if temp:LengthSqr() < 0.0001 then return k end
    end
    return -1
end

function meta:RemovePoint(p)
    local idx = self:PointToIndex(p)
    if idx ~= -1 then table.remove(self.points, idx) end
end

function meta:FindPoint(p)
    local idx = self:PointToIndex(p)
    if idx ~= -1 then return self.points[idx] end
    return nil
end

function meta:Len()
    return #self.points
end

function PointHash()

    return setmetatable({}, meta):Init()

end