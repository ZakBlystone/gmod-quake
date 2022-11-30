module("ivp", package.seeall)

local meta = {}
meta.__index = meta

local function qhash(p)
    local x,y,z = p:Unpack()
    return string.format("%0.6f_%0.6f_%0.6f", x,y,z)
end

function meta:Init(compare)
    self.compare = compare
    self.points = {}
    self.hash = {}
    return self
end

function meta:AddPoint(point)
    self.points[#self.points+1] = point
    self.hash[util.hash_vec(point.v)] = #self.points
end

function meta:PointToIndex(point)
    --[[for k, p in ipairs(self.points) do
        if self.compare(p, point) then return k end
    end]]
    return self.hash[util.hash_vec(point.v)] or -1
    --return -1
end

function meta:RemovePoint(p)
    local idx = self:PointToIndex(p)
    if idx ~= -1 then table.remove(self.points, idx) end
end

function meta:FindPoint(p)
    local idx = self:PointToIndex(p)
    if idx ~= -1 then return self.points[idx], idx end
    return nil
end

function meta:Len()
    return #self.points
end

function PointHash(compare)

    return setmetatable({}, meta):Init(compare)

end