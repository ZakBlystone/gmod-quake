module("ivp", package.seeall)

local meta = {}
meta.__index = meta

function meta:Prepare( triangles )

    error("IMPLEMENT Compact_Ledge_Generator:Prepare")

end

function meta:Generate()

    error("IMPLEMENT Compact_Ledge_Generator:Generate")

end

function Compact_Ledge_Generator()

    return setmetatable({}, meta)

end