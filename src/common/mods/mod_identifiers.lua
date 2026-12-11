

--[[
    This file translates mod-identifiers into better formats.

    For example:
    "@base"     -->    "@base"
    "/items"   -->   "/items"
    "#123456"  -->  "#123456"  (steam workshop item)
    "items"  -->  "@items"  (or "/items", if it's not a builtin mod)


    It doesn't do any downloading or dependency stuff.
]]
local mod_identifiers = {}



local LOCAL_PREFIX = "/" -- prefix for local mods
local BUILTIN_PREFIX = "@" -- prefix for builtin mods
local WORKSHOP_PREFIX = "#" -- prefix for steam workshop mods (see workshop.lua)



local LOCAL_MOD_PATH = constants.LOCAL_MOD_PATH
local BUILTIN_MOD_PATH = constants.BUILTIN_MOD_PATH
local WORKSHOP_MOD_PATH = constants.WORKSHOP_MOD_PATH

local PREFIX_TO_PATH = {
    [LOCAL_PREFIX] = LOCAL_MOD_PATH,
    [BUILTIN_PREFIX] = BUILTIN_MOD_PATH,
    [WORKSHOP_PREFIX] = WORKSHOP_MOD_PATH,
}



local function get_dir(pth)
    if love.filesystem.getInfo(pth, "directory") then
        return pth
    end
end




function mod_identifiers.parse_mod_identifier(mod_iden)
    --[[
        takes a mod identifier, and returns a prefixed identifier,
        (example: "/mod_name" or "@mod_name" or "#123456")

        mod_idens are case-insensitive. This will return the lowercased version.
    ]]
    mod_iden = mod_iden:lower()
    local start_char = mod_iden:sub(1,1)

    if start_char == LOCAL_PREFIX or start_char == BUILTIN_PREFIX or start_char == WORKSHOP_PREFIX then
        return mod_iden
    end

    -- Lets do some last ditch efforts to resolve this.
    -- (builtins first: a local folder can't shadow a builtin mod)
    if get_dir(BUILTIN_MOD_PATH .. mod_iden) then
        return BUILTIN_PREFIX .. mod_iden
    end
    if get_dir(LOCAL_MOD_PATH .. mod_iden) then
        return LOCAL_PREFIX .. mod_iden
    end

    return nil -- invalid mod identifier!
end




function mod_identifiers.is_user_mod(mod_iden)
    -- true for local and workshop mods, false for builtin (or invalid) ones
    local iden = mod_identifiers.parse_mod_identifier(mod_iden)
    return iden ~= nil and iden:sub(1, 1) ~= BUILTIN_PREFIX
end




function mod_identifiers.get_path(mod_iden)
    --[[
        returns the (love.filesystem) path of the mod.
        nil, err on failure.
    ]]
    local iden = mod_identifiers.parse_mod_identifier(mod_iden)
    if not iden then
        return nil, "Couldn't parse mod identifier: " .. tostring(mod_iden)
    end

    local pth = get_dir(PREFIX_TO_PATH[iden:sub(1,1)] .. iden:sub(2))
    if not pth then
        return nil, "Mod not found: " .. iden
    end
    return pth
end




return mod_identifiers
