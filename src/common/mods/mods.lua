

local rpath = tools.path(...)


local ModStruct = require(rpath .. ".ModStruct.ModStruct")
local mod_identifiers = require(rpath .. ".mod_identifiers")
local mod_config = require(rpath .. ".mod_config")
local workshop = require(rpath .. ".workshop")
local mod_settings = require(rpath .. ".mod_settings")


local mods = {}







function mods.get_shallow_dependencies(mod_iden)
    -- resolves mod dependencies using `umg_mod.json`
    local config = assert(mods.get_mod_config(mod_iden))
    if config.uses then
        local arr = tools.Array(config.uses)
        if not arr:find(mod_iden) then
            arr:add(mod_iden)
        end
        local mapped = arr:map(mod_identifiers.parse_mod_identifier)
        if #mapped ~= #arr then
            -- then one (or more) of the mod_idens was invalid.
            -- (since the size of arrays are different, nils aren't added)
            return nil, "One or more mod identifiers was invalid"
        end
        return mapped
    else
        return tools.Array({mod_iden})
    end
end



mods.get_mod_config = mod_config.get_mod_config


local MODNAME_PATTERN = "^[%w_%.]+$"

local function get_modname(iden, config)
    --[[
        modname (namespace) is the folder name, unless umg_mod.json has a "modname".
        Workshop folders are named by item id, so workshop mods should set "modname".
        Duplicate modnames are rejected by the ModLoader.
        returns nil, err if the modname is taken by a builtin mod.
    ]]
    local modname = config.modname
    if modname == nil then
        modname = iden:sub(2)
    elseif type(modname) ~= "string" or not modname:match(MODNAME_PATTERN) then
        log.warn("Invalid modname in umg_mod.json, using folder name instead: ", iden)
        modname = iden:sub(2)
    end
    if mod_identifiers.is_user_mod(iden) and love.filesystem.getInfo(constants.BUILTIN_MOD_PATH .. modname, "directory") then
        -- (the ModLoader resolves duplicate modnames by mod_iden, which doesn't favour builtins)
        log.error("modname is taken by a builtin mod, not loading: ", iden, modname)
        return nil, "modname is taken by a builtin mod: " .. modname
    end
    return modname
end


function mods.get_basic_mod_info(mod_iden)
    mod_iden = mod_identifiers.parse_mod_identifier(mod_iden)
    local path = mod_iden and mod_identifiers.get_path(mod_iden)
    return {
        modname = path and get_modname(mod_iden, mod_config.get_mod_config_from_path(path)),
        path = path
    }
end



local function read_user_mod(entry, path)
    -- fills in metadata/state of a user-mod entry from its umg_mod.json
    local config, err = mod_config.get_mod_config_from_path(path)
    local modname, modname_err = get_modname(entry.iden, config)
    entry.path = path
    entry.modname = modname
    entry.name = type(config.name) == "string" and config.name or modname or entry.iden:sub(2)
    entry.description = type(config.description) == "string" and config.description or ""
    local preview = path .. "/preview.png"
    entry.previewImagePath = love.filesystem.getInfo(preview, "file") and preview or nil
    entry.error = err or modname_err
    entry.state = entry.error and "broken" or "ready"
    return entry
end


function mods.get_user_mods()
    --[[
        returns a list of all user mods (local + workshop), sorted by name:
        {
            iden = "/folder" | "#<workshopId>",
            source = "local" | "workshop",
            workshopId = "<id>" | nil,
            modname = string | nil,  -- (nil unless state == "ready")
            path = string | nil,  -- (love.filesystem path, nil unless the folder is readable)
            name = string,
            description = string,
            previewImagePath = string | nil,  -- (love.filesystem path)
            state = "ready" | "downloading" | "broken",
            error = string | nil
        }
        Builtin mods are never listed.
        Workshop items are as of the last `workshop.scan()`.
        If a workshop item has the same modname as a local mod
        (ie. a modder's dev copy + their subscription), the local mod wins,
        and the workshop item isn't listed.
    ]]
    local result = {}
    local localModnames = {}

    local LOCAL_MOD_PATH = constants.LOCAL_MOD_PATH
    for _, folder in ipairs(love.filesystem.getDirectoryItems(LOCAL_MOD_PATH)) do
        local c = folder:sub(1, 1)
        local path = LOCAL_MOD_PATH .. folder
        if c ~= "_" and c ~= "." and love.filesystem.getInfo(path, "directory") then
            local entry = read_user_mod({iden = "/" .. folder:lower(), source = "local"}, path) -- (idens are lowercase, see parse_mod_identifier)
            table.insert(result, entry)
            if entry.modname then
                localModnames[entry.modname] = true
            end
        end
    end

    for id, state in pairs(workshop.getItemStates()) do
        local entry = {
            iden = "#" .. id,
            source = "workshop",
            workshopId = id,
            name = "Workshop item " .. id,
            description = "",
            state = state
        }
        if state == "ready" then
            read_user_mod(entry, constants.WORKSHOP_MOD_PATH .. id)
        elseif state == "broken" then
            entry.error = "Couldn't mount workshop item"
        end
        if not localModnames[entry.modname] then
            table.insert(result, entry)
        end
    end

    table.sort(result, function(a, b)
        local na, nb = a.name:lower(), b.name:lower()
        if na ~= nb then
            return na < nb
        end
        return a.iden < b.iden
    end)
    return result
end


mods.is_user_mod = mod_identifiers.is_user_mod


--[[
    User mod load errors are tagged with the mod_iden, so the crash screen
    (which only gets a string from the server thread) can offer to disable the mod.
]]
function mods.format_load_error(mod_iden, modname, err)
    return ("Mod %s failed to load [%s]:\n%s"):format(modname, mod_iden, tostring(err))
end

function mods.parse_load_error(msg)
    -- returns the mod_iden of the user mod that failed to load, or nil
    return msg:match("failed to load %[(.-)%]:")
end


mods.isEnabled = mod_settings.isEnabled
mods.setEnabled = mod_settings.setEnabled

mods.ModStruct = ModStruct


return mods
