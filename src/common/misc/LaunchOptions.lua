
--[[

This is an object that keeps track of launch options.

When we want to start hosting a server, we create one of these objects.
Comes with a few helpful methods.

(similar to mod_struct.)

]]


local mod_identifiers = require("src.common.mods.mod_identifiers")



local LaunchOptions = tools.Class()


local ONLINE_MODES = constants.ONLINE_MODES


local KEYS = {"modlist", "onlineMode"}

function LaunchOptions:init(args)
    --[[
        {
            onlineMode = ENUM,
            modlist = {...}

            -- Everything else is situational / optional fields:
            raw_port = 8945,
        }
    ]]
    tools.assertKeys(args, KEYS)
    tools.injectKeys(self, args)

    if not constants.ONLINE_MODES[self.onlineMode] then 
        error("Invalid online mode: " .. tostring(self.onlineMode))
    end
    if self.onlineMode == ONLINE_MODES.raw then
        assert(rawget(self,"port"), "Wasn't given port")
    end

    for i, mod_iden in ipairs(self.modlist) do
        self.modlist[i] = assert(mod_identifiers.parse_mod_identifier(mod_iden), "invalid mod identifier: " .. tostring(mod_iden))
    end
end




function LaunchOptions:serialize()
    local meta = getmetatable(self)
    setmetatable(self, nil) -- dont serialize metatable
    local data = json.encode(self)
    setmetatable(self, meta)
    return data
end




function LaunchOptions.deserialize(data)
    local ok, tabl = pcall(json.decode, data)
    local self
    if ok then
        ok, self = pcall(LaunchOptions, tabl)
        if ok then
            return self
        else
            local er1 = self
            return nil, er1
        end
    end
    local er = tabl
    return nil, er
end



return LaunchOptions

