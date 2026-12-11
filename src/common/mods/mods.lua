

local rpath = tools.path(...)


local ModStruct = require(rpath .. ".ModStruct.ModStruct")
local mod_identifiers = require(rpath .. ".mod_identifiers")
local mod_config = require(rpath .. ".mod_config")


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

local function get_modname(iden, path)
    --[[
        modname (namespace) is the folder name, unless umg_mod.json has a "modname".
        Workshop folders are named by item id, so workshop mods should set "modname".
        Duplicate modnames are rejected by the ModLoader.
    ]]
    local modname = mod_config.get_mod_config_from_path(path).modname
    if modname == nil then
        return iden:sub(2)
    end
    if type(modname) ~= "string" or not modname:match(MODNAME_PATTERN) then
        log.warn("Invalid modname in umg_mod.json, using folder name instead: ", path)
        return iden:sub(2)
    end
    if modname ~= iden:sub(2) and love.filesystem.getInfo(constants.BUILTIN_MOD_PATH .. modname, "directory") then
        -- (the ModLoader resolves duplicate modnames by mod_iden, which doesn't favour builtins)
        log.error("modname is taken by a builtin mod, not loading: ", path, modname)
        return nil
    end
    return modname
end


function mods.get_basic_mod_info(mod_iden)
    mod_iden = mod_identifiers.parse_mod_identifier(mod_iden)
    local path = mod_iden and mod_identifiers.get_path(mod_iden)
    return {
        modname = path and get_modname(mod_iden, path),
        path = path
    }
end


mods.ModStruct = ModStruct


return mods
