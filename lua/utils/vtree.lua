AddCSLuaFile()

module("vtree", package.seeall)

local meta = {}
meta.__index = meta
meta.__tostring = function(self)

    return self:str()

end

function meta:str(depth)

    local indent = string.rep("\t", depth or 0)
    local str = ""
    if self.key then str = str .. indent .. (self.key or "") .. "\n" end
    str = str .. indent .. "{\n"
    for _,v in ipairs(self.params) do
        str = str .. indent .. ("\t%s\t%s\n"):format(v.key, v.value)
    end
    for _,v in ipairs(self.nodes) do
        str = str .. v:str((depth or 0)+1) .. "\n"
    end
    str = str .. indent .. "}"

    return str

end

function meta:node(...)

    local entry = vtree.node(...)
    entry.up = self
    entry.root = self.root or self
    self.nodes[#self.nodes+1] = entry
    return entry

end

function meta:param(key, value, ...)

    value = tostring(value)
    if #value == 0 then return self end
    if select("#", ...) ~= 0 then value = value:format(...) end
    if value:find("[/\\%s]") then value = ("\"%s\""):format(value:gsub("\\","/")) end

    self.params[key] = self.params[key] or #self.params+1
    self.params[self.params[key]] = {key = key, value = value}
    return self

end

function node(key)

    local entry = setmetatable({
        key = key,
        params = {},
        nodes = {},
    }, meta)

    return entry

end

if SERVER then

    --[[local mtl = node("VertexLitGeneric")
    :param("$basetexture", "sometext.vtf")
    :param("$alpha", "1")
    :param("$vertexcolor", 1)
    :node("Proxies")
        :node("BrushAnimate")
            :param("resultVar", "$frame")
            .up
        :node("OtherProxy")
            :param("hello", "world")
        :node()
            :param("a", "b")
            :param("b", "c")
            :param("texture", "folder/%s", "file")
            .root

    print(mtl)]]

end