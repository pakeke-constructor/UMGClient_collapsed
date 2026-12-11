

local mod_config = {}


local rpath = tools.path(...)

local mod_identifiers = require(rpath .. ".mod_identifiers")






local function parse_mod_idens(t, unknown)
    local new = {}
    for i, mod_iden in ipairs(t) do
        local iden = type(mod_iden) == "string" and mod_identifiers.parse_mod_identifier(mod_iden)
        if iden and mod_identifiers.get_path(iden) then
            table.insert(new, iden)
        else
            table.insert(unknown, tostring(mod_iden))
        end
    end
    return new
end




local SEP = constants.FILE_SEP
local MOD_TYPES = constants.MOD_TYPES
local DEFAULT_MOD_TYPE = constants.DEFAULT_MOD_TYPE



local function check_mod_type(config, pth)
    -- Checking .type:
    if not config.type then
        config.type = DEFAULT_MOD_TYPE
    else
        config.type = tostring(config.type):lower()
        if not MOD_TYPES[config.type] then
            log.warn("Bad mod type in config.json: ", pth)
            config.type = DEFAULT_MOD_TYPE
        end
    end
end



local function assert_table(x)
    if type(x) == "table" then
        return x
    end
    return {}
end



local function update_uses(config)
    -- checking that `uses` contains everything from `needs`:
    -- returns an error string if any of the mods don't exist.
    local uses_hash = {--[[ [mod_iden] -> true ]]}
    local unknown = {}

    config.uses = parse_mod_idens(assert_table(config.uses), unknown)
    config.needs = parse_mod_idens(assert_table(config.needs), unknown)

    for _, m_iden in ipairs(config.uses) do
        uses_hash[m_iden] = true
    end

    -- everything from `needs`, add it to `uses`:
    for _, m_iden in ipairs(config.needs) do
        if not uses_hash[m_iden] then
            table.insert(config.uses, m_iden)
        end
    end

    if #unknown > 0 then
        return "Unknown mods in uses/needs: " .. table.concat(unknown, ", ")
    end
end






function mod_config.get_mod_config_from_path(pth)
    --[[
        always returns a config table.
        if umg_mod.json is missing/invalid, also returns an error string.
    ]]
    local json_pth = pth .. SEP .. constants.MOD_CONFIG_FILE
    local contents = love.filesystem.read(json_pth)
    if not contents then
        log.error("Missing config json:", json_pth)
        return {type = MOD_TYPES.unknown, uses = {}}, "Missing " .. constants.MOD_CONFIG_FILE
    end

    local succ, config = pcall(json.json5_decode, contents)
    if succ and type(config) == "table" then
        check_mod_type(config, pth)
        local err = update_uses(config)
        if err then
            log.warn(err, json_pth)
        end
        return config, err
    else
        log.error("Error loading config json data:", json_pth)
        return {type = MOD_TYPES.unknown, uses = {}}, "Invalid " .. constants.MOD_CONFIG_FILE .. ": " .. tostring(config):gsub("^.-:%d+: ", "")
    end
end





function mod_config.get_mod_config(mod_iden)
    local pth, err = mod_identifiers.get_path(mod_iden)
    if not pth then
        return nil, err
    end
    return mod_config.get_mod_config_from_path(pth)
end



return mod_config
