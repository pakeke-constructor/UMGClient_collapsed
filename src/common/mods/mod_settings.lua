--[[
    Persists which user mods are disabled, in the save dir.
    Stores disabled (not enabled) mods, so new mods are ON by default.
    Unknown idens are kept, since an unsubscribed mod may come back.
]]
local mod_settings = {}


local FILENAME = "mod_settings.json"

local disabled -- [iden] -> true  (loaded lazily)


local function load()
    if disabled then
        return disabled
    end
    disabled = {}
    local data = love.filesystem.read(FILENAME)
    local ok, saved = pcall(json.decode, data or "")
    if ok and type(saved) == "table" and type(saved.disabled) == "table" then
        for iden, v in pairs(saved.disabled) do
            if type(iden) == "string" and v == true then
                disabled[iden] = true
            end
        end
    end
    return disabled
end


function mod_settings.isEnabled(iden)
    return not load()[iden]
end


function mod_settings.setEnabled(iden, enabled)
    assert(type(iden) == "string" and type(enabled) == "boolean")
    load()[iden] = (not enabled) or nil
    love.filesystem.write(FILENAME, json.encode({disabled = disabled}))
end


return mod_settings
