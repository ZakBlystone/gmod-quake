module("ivp", package.seeall)

local meta = {}
meta.__index = meta

function meta:Init()
    self.points = {}
    self.hash = {}
    return self
end

function meta:AddPoint(point)
    self.points[#self.points+1] = point
    self.hash[util.hash_vec(point.v)] = #self.points
end

function meta:PointToIndex(point)
    return self.hash[util.hash_vec(point.v)] or -1
end

function meta:FindPoint(p)
    local idx = self:PointToIndex(p)
    if idx ~= -1 then return self.points[idx], idx end
    return nil
end

function meta:Len()
    return #self.points
end

function PointHash()

    return setmetatable({}, meta):Init()

end