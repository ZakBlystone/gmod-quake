module("quake2", package.seeall)

configstrings = {}

MAX_CLIENTS = 256
MAX_EDICTS = 1024
MAX_LIGHTSTYLES = 256
MAX_MODELS = 256
MAX_SOUNDS = 1024
MAX_IMAGES = 256
MAX_ITEMS = 256
MAX_GENERAL = MAX_CLIENTS * 2

CS_NAME = 0
CS_CDTRACK = 1
CS_SKY = 2
CS_SKYAXIS = 3
CS_SKYROTATE = 4
CS_STATUSBAR = 5

CS_AIRACCEL = 29
CS_MAXCLIENTS = 30

CS_MODELS = 32
CS_SOUNDS = CS_MODELS + MAX_MODELS
CS_IMAGES = CS_SOUNDS + MAX_SOUNDS
CS_LIGHTS = CS_IMAGES + MAX_IMAGES
CS_ITEMS = CS_LIGHTS + MAX_LIGHTSTYLES
CS_PLAYERSKINS = CS_ITEMS + MAX_ITEMS
CS_GENERAL = CS_PLAYERSKINS + MAX_CLIENTS
MAX_CONFIGSTRINGS = CS_GENERAL + MAX_GENERAL

--print("MAX_CONFIGSTRINGS: " .. MAX_CONFIGSTRINGS)

for i=0, MAX_CONFIGSTRINGS-1 do
    configstrings[i] = ""
end

function SV_FindIndex(name, start, max, create)

    local i = start
    while i < start + max do
        local cs = configstrings[i] 
        if cs == "" then break end
        if cs == name then return i - start end
        i = i + 1
    end

    if i == start + max then
        error("Index Overflow in config strings")
    end

    if not create then return 0 end

    configstrings[i] = name

    return i - start

end

function SV_ImageIndex(str)

    return SV_FindIndex(str, CS_IMAGES, MAX_IMAGES)

end

function SV_SoundIndex(str)

    return SV_FindIndex(str, CS_SOUNDS, MAX_SOUNDS)

end

local function CreateConfigStrings()

    print("CREATE CONFIG STRINGS")

    -- TODO: This assumes everyone has the exact same list of images
    -- This should be networked eventually
    local files = PAK_List("pics/*.pcx")
    for _, f in ipairs(files) do
        local fmt = f:gsub("pics/([%w_%d]+).pcx","%1")
        --print( SV_ImageIndex(fmt) )
        SV_FindIndex(fmt, CS_IMAGES, MAX_IMAGES, true)
    end

    local files = PAK_List("sound/*.wav")
    for _, f in ipairs(files) do
        local fmt = f:gsub("sound/(.*)","%1")
        SV_FindIndex(fmt, CS_SOUNDS, MAX_SOUNDS, true)
    end

end

if gmod.Q2_CONTENT_MOUNTED then
    CreateConfigStrings()
end

hook.Add("Quake2ContentMounted", "q2_configstrings", function()

    CreateConfigStrings()

end)