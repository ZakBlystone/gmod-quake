module("gmod", package.seeall)

local function GetEntityTable(entities)

    local current = nil
    local lines = string.Explode("\n", entities)
    local entities = {}
    for _,v in ipairs(lines) do
        if v[1] == "{" then current = {}
        elseif v[1] == "}" then 
            entities[#entities+1] = current
            current = nil
        else
            local k,v = v:match([[%"([^%"]+)%"%s+%"([^%"]+)%"]])
            if k and v then current[k] = v end
        end
    end
    return entities

end

local function GetEntityClasses(entities)

    local classes = {}
    local counts = {}
    local mask = quake2.SPAWNFLAG_NOT_EASY + quake2.SPAWNFLAG_NOT_MEDIUM + quake2.SPAWNFLAG_NOT_HARD
    for _,v in ipairs(entities) do
        -- skip things that don't spawn in campaign
        if bit.band(tonumber(v.spawnflags or 0), mask) == mask then continue end
        if not counts[v.classname] then
            counts[v.classname] = 1
            classes[#classes+1] = v.classname
        else
            counts[v.classname] = counts[v.classname] + 1
        end
    end

    return classes, counts

end

local function GatherEntityFirsts(substr, docounts)

    substr = substr or ""
    local chrono = {
        "maps/base1.bsp",
        "maps/base2.bsp",
        "maps/base3.bsp",
        "maps/train.bsp",
        "maps/bunk1.bsp",
        "maps/ware1.bsp",
        "maps/ware2.bsp",
        "maps/jail1.bsp",
        "maps/jail2.bsp",
        "maps/jail3.bsp",
        "maps/jail4.bsp",
        "maps/jail5.bsp",
        "maps/security.bsp",
        "maps/mintro.bsp",
        "maps/mine1.bsp",
        "maps/mine2.bsp",
        "maps/mine3.bsp",
        "maps/mine4.bsp",
        "maps/fact1.bsp",
        "maps/fact2.bsp",
        "maps/fact3.bsp",
        "maps/power1.bsp",
        "maps/power2.bsp",
        "maps/cool1.bsp",
        "maps/waste1.bsp",
        "maps/waste2.bsp",
        "maps/waste3.bsp",
        "maps/biggun.bsp",
        "maps/hangar1.bsp",
        "maps/space.bsp",
        "maps/lab.bsp",
        "maps/hangar2.bsp",
        "maps/command.bsp",
        "maps/strike.bsp",
        "maps/city1.bsp",
        "maps/city2.bsp",
        "maps/city3.bsp",
        "maps/boss1.bsp",
        "maps/boss2.bsp",
    }

    local BSPLump = Struct({ UINT32.offset, UINT32.length })
    local BSPHeader = Struct({ UINT32.magic, UINT32.version, BSPLump.lump[19] })
    local hash = {}
    for _, path in ipairs(chrono) do
        local stream, base, size = quake2.PAK_Open(path)
        local bsp = BSPHeader.read(stream)
        local lseek = function(x, size)
            stream:Seek(base + bsp.lump[x+1].offset)
            return bsp.lump[x+1].length / (size or 1)
        end
        local _entities = stream:Read( lseek(LUMP_ENTITIES) )
        local entities = GetEntityTable(_entities)
        local classes, counts = GetEntityClasses(entities)
        MsgC(Color(180,200,255), path .. ":\n")
        for _, cl in ipairs(classes) do
            if not string.find(cl, substr) then continue end
            if not docounts then
                if not hash[cl] then
                    local converter = EntityClassGetConverter(cl)
                    if converter ~= nil then
                        MsgC(Color(232,145,235), " -" .. cl .. " ")
                        MsgC(Color(145,235,190), " > " .. tostring(converter) .. "\n")
                    else
                        MsgC(Color(255,0,0), " -" .. cl .. "\n")
                    end
                    hash[cl] = true
                end
            else
                hash[cl] = counts[cl]
            end
        end
        if docounts then
            for k,v in pairs(hash) do
                MsgC(Color(232,145,235), " -" .. k .. " x" .. v .. "\n")
            end
            hash = {}
        end
    end

end

if CLIENT then

    concommand.Add("q2_print_firsts", function(p,c,a)
        GatherEntityFirsts(a[1] or "")
    end)

    concommand.Add("q2_print_counts", function(p,c,a)
        GatherEntityFirsts(a[1] or "", true)
    end)

end