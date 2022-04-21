module("ivp", package.seeall)

local meta = {}
meta.__index = meta

function meta:Init()
    return self
end

function meta:AddPoint(p)

end

function meta:PointToIndex(p)

end

function meta:RemovePoint(p)

end

function meta:FindPoint(p)

end

function meta:Len()

end

function PointHash()

    return setmetatable({}, meta):Init()

end