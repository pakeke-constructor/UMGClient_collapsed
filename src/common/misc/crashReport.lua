--[[
Text version of LOVR's error screen (message, stack, source, variables), so agents see what the human would debug with.
Used wherever agents read errors: stdout (conf.lua), sandbox.log, game_lua/srv() answers, server-thread crashes.

crashReport(msg, level?, co?): level counts like debug.traceback (1 = the caller). Needs the live stack, so call it from
an xpcall handler or love.errorhandler: xpcall(fn, crashReport) reports from the function that errored.
co = report a coroutine's stack instead (level 0 = its top), eg a script that errored or is stuck.
]]
local MAX_STR, MAX_KEYS, CONTEXT = 120, 8, 4
local MAX_SCAN = 200 -- keys of a table read for its preview: a huge table (eg a big array) would stall the error handler
local MAX_DETAILED = 8 -- frames that get source + variables. The rest are only listed under Stack

local seen ---@type table<table, true> tables already printed in this report: printed once, then `(seen above)` (eg `g` in every frame)

--- Numbers first, in order (arrays read 1, 2, 3), then the rest alphabetically
local function byKey(a, b)
    local na, nb = type(a) == "number", type(b) == "number"
    if na ~= nb then return na end
    if na then return a < b end
    return tostring(a) < tostring(b)
end

---@param v any
---@param nested boolean?
---@return string
local function fmt(v, nested)
    local t = type(v)
    if t == "string" then
        if #v > MAX_STR then v = v:sub(1, MAX_STR) .. "..." end
        return ("'%s'"):format((v:gsub("\n", "\\n")))
    elseif t ~= "table" then
        return t == "function" and "function" or tostring(v)
    end
    local mt = getmetatable(v)
    if mt and mt.isEntity then -- (see Entity.lua)
        return ("<ent %s #%s (%d,%d)>"):format(v.type, tostring(v.id), v.x or 0, v.y or 0)
    end
    local prefix = mt and type(mt.__name) == "string" and mt.__name or "" -- objects.Class instances
    if nested then return prefix .. "{..}" end
    if seen[v] then return prefix .. "(seen above)" end
    seen[v] = true
    local data, fns, n = {}, {}, 0 -- keys. data first: module tables are mostly functions
    for k, x in pairs(v) do
        n = n + 1
        if n <= MAX_SCAN then
            local list = type(x) == "function" and fns or data
            list[#list + 1] = k
        end
    end
    table.sort(data, byKey)
    table.sort(fns, byKey)
    for _, list in ipairs({data, fns}) do
        for i, k in ipairs(list) do list[i] = tostring(k) .. "=" .. fmt(v[k], true) end
    end
    local parts = data
    for i = 1, MAX_KEYS - #parts do parts[#parts + 1] = fns[i] end
    for i = #parts, MAX_KEYS + 1, -1 do parts[i] = nil end
    if n > MAX_KEYS then parts[#parts + 1] = ("...(%d keys)"):format(n) end
    return prefix .. "{" .. table.concat(parts, " ") .. "}"
end

--- (an error inside an error handler would lose the whole report, eg a __tostring that errors)
---@param v any
local function safeFmt(v)
    local ok, s = pcall(fmt, v)
    return ok and s or "<?>"
end

--- Names C functions like the LOVR screen does: love.graphics.draw, Image:getWidth
---@param fn function
---@return string?
local function cName(fn)
    for mod, t in pairs(love) do
        if type(t) == "table" then
            for name, f in pairs(t) do if f == fn then return ("love.%s.%s"):format(mod, name) end end
        end
    end
    for obj, methods in pairs(debug.getregistry()) do
        if type(obj) == "string" and obj:match("^%u") and type(methods) == "table" then
            for name, f in pairs(methods) do if f == fn then return obj .. ":" .. name end end
        end
    end
end

---@param path string
---@return string[]
local function readLines(path)
    local s, lines = love.filesystem.read(path) or "", {}
    if s:sub(-1) ~= "\n" then s = s .. "\n" end
    for line in s:gmatch("([^\r\n]*)\r?\n") do lines[#lines + 1] = line end
    return lines
end

---@param msg any
---@param level integer
---@param co thread?
---@return string
local function report(msg, level, co)
    msg, seen = tostring(msg), {}
    -- already a report (eg rethrown: a failed sandbox script, a server-thread crash): our stack under it would just be noise
    if msg:find("\n\nStack:\n", 1, true) then return msg end
    local first = co and level or level + 1 -- (+1: skip this function)

    local frames = {}
    for l = first, first + 50 do
        local f ---@type debuginfo? (inline, not a helper: a helper would shift the stack levels)
        if co then f = debug.getinfo(co, l, "Snlf") else f = debug.getinfo(l, "Snlf") end
        if not f or f.name == "xpcall" then break end -- (xpcall = our caller's harness)
        if not f.short_src:match('^%[love "') then -- love's run loop + error plumbing (boot.lua, callbacks.lua)
            f.level = l
            f.where = f.currentline > 0 and f.short_src .. ":" .. f.currentline or f.short_src
            f.label = (f.what == "C" and cName(f.func)) or f.name or (f.what == "main" and "main chunk") or "<anonymous>"
            frames[#frames + 1] = f
        end
    end
    while frames[1] and frames[1].what == "C" do table.remove(frames, 1) end -- eg error(): the message already says it
    while frames[#frames] and frames[#frames].what == "C" do table.remove(frames) end

    local out, detailed = { msg, "", "Stack:" }, 0
    for _, f in ipairs(frames) do out[#out + 1] = "  " .. f.label .. "  " .. f.where end
    for _, f in ipairs(frames) do
        if f.what ~= "C" and detailed < MAX_DETAILED then
            detailed = detailed + 1
            out[#out + 1] = ""
            out[#out + 1] = ("[%s] %s"):format(f.label, f.where)
            local path = f.source:match("^@(.+)")
            if path and f.currentline > 0 then
                local lines = readLines(path)
                for i = math.max(1, f.currentline - CONTEXT), math.min(#lines, f.currentline + CONTEXT) do
                    out[#out + 1] = ("%s%5d  %s"):format(i == f.currentline and ">" or " ", i, lines[i])
                end
            end
            for j = 1, 200 do
                local name, v
                if co then name, v = debug.getlocal(co, f.level, j) else name, v = debug.getlocal(f.level, j) end
                if not name then break end
                if name:sub(1, 1) ~= "(" then out[#out + 1] = "  local " .. name .. " = " .. safeFmt(v) end
            end
            for j = 1, 200 do
                local name, v = debug.getupvalue(f.func, j)
                if not name then break end
                out[#out + 1] = "  upvalue " .. name .. " = " .. safeFmt(v)
            end
        end
    end
    return table.concat(out, "\n")
end

---@param msg any
---@param level integer?
---@param co thread?
---@return string
return function(msg, level, co)
    level = level or 1
    -- pcall: we run inside error handlers, so a bug in here would lose the real error. Falls back to a plain traceback
    local ok, out = pcall(report, msg, co and level or level + 2, co) -- (+2: pcall + this function)
    if ok then return out end
    local tb = co and debug.traceback(co, "", level) or debug.traceback("", level + 1)
    return tostring(msg) .. "\n(crashReport failed: " .. tostring(out) .. ")" .. tb
end
