
--[[
    This file translates mod-identifiers into better formats.

    For example:
    "@base"     -->    "@base"
    "/items"   -->   "/items"
    "items"  -->  "/items"  (or "@items", if it's a builtin mod)


    It doesn't do any downloading or dependency stuff.
]]
local mod_identifiers = {}



local LOCAL_PREFIX = "/" -- prefix for local mods
local BUILTIN_PREFIX = "@" -- prefix for builtin mods



local LOCAL_MOD_PATH = constants.LOCAL_MOD_PATH
local BUILTIN_MOD_PATH = constants.BUILTIN_MOD_PATH



local function get_path_builtin(modname)
    local pth = BUILTIN_MOD_PATH .. modname
    local info = love.filesystem.getInfo(pth, "directory")
    if info then
        return pth
    end
end

local function get_path_local(modname)
    local pth = LOCAL_MOD_PATH .. modname
    local info = love.filesystem.getInfo(pth, "directory")
    if info then
        return pth
    end
end




function mod_identifiers.get_mod_name(mod_iden)
    local iden = mod_identifiers.parse_mod_identifier(mod_iden)
    if not iden then
        return nil
    end
    return iden:sub(2)
end




function mod_identifiers.parse_mod_identifier(mod_iden)
    --[[
        takes a mod identifier, and returns a prefixed identifier,
        (example: "/mod_name" or "@mod_name")

        mod_idens are case-insensitive. This will return the lowercased version.
    ]]
    mod_iden = mod_iden:lower()
    local start_char = mod_iden:sub(1,1)

    if start_char == LOCAL_PREFIX or start_char == BUILTIN_PREFIX then
        return mod_iden
    end

    -- Lets do some last ditch efforts to resolve this.
    if get_path_local(mod_iden) then
        return LOCAL_PREFIX .. mod_iden
    end
    if get_path_builtin(mod_iden) then
        return BUILTIN_PREFIX .. mod_iden
    end

    return nil -- invalid mod identifier!
end




function mod_identifiers.get_path(mod_iden)
    --[[
        returns path, and whether it's a local path. (always true until workshop mods, modding.2)
        nil, err on failure.
    ]]
    local iden = mod_identifiers.parse_mod_identifier(mod_iden)
    if not iden then
        return nil, "Couldn't parse mod identifier: " .. tostring(mod_iden)
    end

    -- first, check in %appdata%, then, check in builtin.
    local foldername = iden:sub(2)
    local pth = get_path_local(foldername) or get_path_builtin(foldername)
    if not pth then
        return nil, "Mod not found: " .. iden
    end
    return pth, true
end




return mod_identifiers
