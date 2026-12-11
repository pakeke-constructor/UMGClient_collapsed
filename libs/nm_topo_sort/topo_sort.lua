
local setmetatable = setmetatable
local pairs = pairs
local type = type

local function visit(k, n, m, s, path)
    if m[k] == 0 then
        -- circular: return the cycle, eg {a, b, a}
        local cycle = {k}
        for i=#path, 1, -1 do
            table.insert(cycle, 1, path[i])
            if path[i] == k then break end
        end
        return cycle
    end
    if m[k] == 1 then return end
    m[k] = 0
    path[#path+1] = k
    local f = n[k]
    for i=1, #f do
        local cycle = visit(f[i], n, m, s, path)
        if cycle then return cycle end
    end
    path[#path] = nil
    m[k] = 1
    s[#s+1] = k
end
local tsort = {}
tsort.__index = tsort
function tsort.new()
    return setmetatable({ n = {} }, tsort)
end

function tsort:add(...)
    local p = { ... }
    local c = #p
    if c == 0 then return self end
    if c == 1 then
        p = p[1]
        if type(p) == "table" then
            c = #p
        else
            p = { p }
        end
    end
    local n = self.n
    for i=1, c do
        local f = p[i]
        if n[f] == nil then n[f] = {} end
    end
    for i=2, c, 1 do
        local f = p[i]
        local t = p[i-1]
        local o = n[f]
        o[#o+1] = t
    end
    return self
end

function tsort:sort()
    local n  = self.n
    local s = {}
    local m  = {}
    for k in pairs(n) do
        if m[k] == nil then
            local cycle = visit(k, n, m, s, {})
            if cycle then
                return nil, "There is a circular dependency in the graph. It is not possible to derive a topological sort.", cycle
            end
        end
    end
    return s
end

return tsort

