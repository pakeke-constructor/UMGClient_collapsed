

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


function mods.get_basic_mod_info(mod_iden)
    mod_iden = mod_identifiers.parse_mod_identifier(mod_iden)
    local path, is_local = mod_identifiers.get_path(mod_iden)
    local modname = mod_identifiers.get_mod_name(mod_iden)
    return {
        modname = modname,
        path = path,
        is_local = is_local
    }
end


mods.ModStruct = ModStruct


return mods
