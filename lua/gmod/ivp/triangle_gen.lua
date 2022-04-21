module("ivp", package.seeall)

local meta = {}
meta.__index = meta

function meta:Init( tetra, surf )
    self.tetra = tetra
    self.surf = surf
    return self
end

function meta:CalcLineRepresentation()

end

function meta:CalcTriangleRepresentation()

end

function P_Sur_2D( tetra, surf )

    return setmetatable({}, meta):Init( tetra, surf )

end