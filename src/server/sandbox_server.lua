local inspect = require("libs.nm_inspect.inspect")
--[[
Server half of the agent sandbox (see src/client/sandbox.lua).
Runs the lua chunks sent by sandbox.srv(code) on the server thread, and sends back the formatted result.
Chunks run REPL-style (an expression returns its value), in the server env of lootplot.singleplayer
(so `lp`, `umg`, `server`... all work), falling back to the engine's globals (eg `serverSession`).
]]

local sandboxServer = {}

local env ---@type table?

local function getEnv()
    if not env then
        local modEnv = serverSession.modLoader.modEnvs["lootplot.singleplayer"]
        env = setmetatable({}, {__index = function(_, k)
            local v = modEnv[k]
            if v == nil then v = rawget(_G, k) end
            return v
        end})
    end
    return env
end

---@param ... any
local function format(n, ...)
    if n == 0 then return "(no value)" end
    local parts = {}
    for i = 1, n do
        local v = select(i, ...)
        local mt = type(v) == "table" and getmetatable(v)
        parts[i] = (type(v) ~= "table" or (mt and mt.__tostring)) and tostring(v) or inspect(v, {depth = 2})
    end
    return "=> " .. table.concat(parts, "\t")
end

---@param code string
---@return string
local function run(code)
    local fn = loadstring("return " .. code, "=srv") or loadstring(code, "=srv")
    if not fn then
        local _, err = loadstring(code, "=srv")
        return "ERROR: " .. tostring(err)
    end
    setfenv(fn, getEnv())
    local function pack(...) return select("#", ...), {...} end
    local n, res = pack(xpcall(fn, debug.traceback))
    if not res[1] then
        -- (cut the traceback at xpcall: the frames below are the sandbox's own)
        return "ERROR: " .. tostring(res[2]):gsub("\n%s*%[C%]: in function 'xpcall'.*", "")
    end
    return format(n - 1, unpack(res, 2, n))
end

function sandboxServer.update()
    local msg = channelService.popSandboxLua()
    while msg do
        channelService.sendSandboxResult(msg[1], run(msg[2]))
        msg = channelService.popSandboxLua()
    end
end

return sandboxServer
