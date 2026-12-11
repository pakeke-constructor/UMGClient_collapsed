

--[[

mod_struct

mod_struct's are objects that contain information about the current mod setup.
(It's basically a list of mods.)


]]


local tsort = require("libs.nm_topo_sort.topo_sort")


local mod_struct = {}
local mt = {__index = mod_struct}

local mods, mod_identifiers



local function assert_modules_loaded()
    -- avoid circular require loop
    mods = mods or require("src.common.mods.mods")
    mod_identifiers = mod_identifiers or require("src.common.mods.mod_identifiers")
end



function mod_struct:get_modlist()
    return self.modlist
end


local add_dependencies_to_graph_tc = tc.assert("string", "table", "table")
--[[
    finds mod dependencies, and adds them to the dependency graph.
    (The graph is eventually topologically sorted)
]]
local function add_dependencies_to_graph(mod_iden, seen_deps, graph)
    add_dependencies_to_graph_tc(mod_iden, seen_deps, graph)
    if seen_deps[mod_iden] then
        return
    end
    seen_deps[mod_iden] = true
    local depend_mods = mods.get_shallow_dependencies(mod_iden)
    if (not depend_mods) or (#depend_mods <= 1) then
        -- No dependencies, therefore, add an unconnected node.
        graph:add(mod_iden)
        return
    end

    for _, dep_iden in ipairs(depend_mods) do
        -- add dependencies to graph
        if mod_iden ~= dep_iden then
            graph:add(mod_iden, dep_iden)
        end
        add_dependencies_to_graph(dep_iden, seen_deps, graph)
    end
end



function mod_struct:get_topo_sorted_dependencies()
    --[[
        returns modlist, topologically sorted
    ]]
    assert_modules_loaded()
    local modlist = self:get_modlist()
    local graph = tsort.new()

    local seen_deps = {} -- ensure we don't do duplicates

    for _, mod_iden in ipairs(modlist) do
        add_dependencies_to_graph(mod_iden, seen_deps, graph)
    end

    local tabl, _, cycle = graph:sort()
    if not tabl then
        -- (cycle is in dependency -> dependent order; reverse it to read as "x uses y")
        table.reverse(cycle)
        error("Circular mod dependency: " .. table.concat(cycle, " uses "), 0)
    end
    table.reverse(tabl)
    return tabl
end



local function new_mod_struct(modlist)
    assert_modules_loaded()

    if type(modlist) ~= "table" then
        error("mod_struct ctor requires a list of mods!")
    end

    for i, mod_iden in ipairs(modlist) do
        -- parse mod identifiers
        local iden = mod_identifiers.parse_mod_identifier(mod_iden)
        if not iden then
            return nil, "invalid mod identifier: " .. tostring(mod_iden)
        end
        modlist[i] = iden
    end

    return setmetatable({
        modlist = modlist
    }, mt)
end





return new_mod_struct
