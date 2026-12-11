--[[
Uploads a lootplot mod folder to the Steam Workshop.
Run from a folder containing luasteam.dll, steam_api64.dll and steam_appid.txt (eg. the repo root),
with Steam open and logged in to an account that owns lootplot:

    lovec tools/workshop_uploader <mod_folder> ["change note"] [--dry-run]

--dry-run only validates the mod folder.
]]

local json = require("json")

local USAGE = 'usage: lovec tools/workshop_uploader <mod_folder> ["change note"] [--dry-run]'
local MODNAME_PATTERN = "^[%w_%.]+$" -- (same as src/common/mods/mods.lua)
local ITEM_URL = "https://steamcommunity.com/sharedfiles/filedetails/?id="
local LEGAL_URL = "https://steamcommunity.com/sharedfiles/workshoplegalagreement"
local RESULT_HINTS = {
    [8] = "invalid param (usually: \"Enable ISteamUGC for file transfer\" is off in the app's Steamworks Workshop config, or its changes aren't published yet)",
    [9] = "file not found (check the mod folder and preview.png)",
    [15] = "access denied (does this Steam account own lootplot?)",
    [25] = "limit exceeded (preview.png must be under 1MB)",
}

local function fail(msg)
    error(msg, 0)
end

local function readFile(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local text = f:read("*a")
    f:close()
    return text
end

local function absPath(p)
    p = p:gsub("\\", "/"):gsub("/+$", "")
    if not (p:match("^%a:/") or p:match("^/")) then
        p = love.filesystem.getWorkingDirectory():gsub("\\", "/") .. "/" .. p
    end
    return p
end

local function parseArgs(args)
    local opts = {}
    for _, a in ipairs(args) do
        if a == "--dry-run" then
            opts.dryRun = true
        elseif a:sub(1, 2) == "--" then
            fail("unknown option: " .. a .. "\n" .. USAGE)
        elseif not opts.folder then
            opts.folder = absPath(a)
        elseif not opts.changeNote then
            opts.changeNote = a
        else
            fail("too many arguments\n" .. USAGE)
        end
    end
    if not opts.folder then
        fail(USAGE)
    end
    return opts
end

local function loadMod(folder)
    if (folder .. "/"):find("/builtin_mods/", 1, true) then
        fail("builtin mods can't be uploaded: " .. folder)
    end
    local configPath = folder .. "/umg_mod.json"
    local text = readFile(configPath)
    if not text then
        fail("no umg_mod.json in " .. folder)
    end
    local ok, config = pcall(json.decode, text)
    if not ok or type(config) ~= "table" then
        fail("umg_mod.json doesn't parse: " .. tostring(config))
    end

    if type(config.name) ~= "string" or config.name == "" then
        fail('umg_mod.json needs a "name" (the workshop title)')
    end
    if type(config.modname) ~= "string" or not config.modname:match(MODNAME_PATTERN) then
        fail('umg_mod.json needs a "modname" (letters, digits, _ and . only). Workshop folders are named by item id, so the game uses this as the mod\'s namespace.')
    end
    if config.description ~= nil and type(config.description) ~= "string" then
        fail('"description" in umg_mod.json must be a string')
    end
    if config.workshopId ~= nil and not (type(config.workshopId) == "string" and config.workshopId:match("^%d+$")) then
        fail('"workshopId" in umg_mod.json must be a string of digits (delete it to upload as a new item)')
    end
    if readFile("builtin_mods/" .. config.modname .. "/umg_mod.json") then
        fail("modname is taken by a builtin mod: " .. config.modname)
    end

    return {
        config = config,
        configText = text,
        configPath = configPath,
        preview = readFile(folder .. "/preview.png") and folder .. "/preview.png",
    }
end

local function saveWorkshopId(mod, id)
    -- insert as text, to keep the modder's formatting
    local text, n = mod.configText:gsub("^(%s*{)", '%1\n    "workshopId": "' .. id .. '",', 1)
    assert(n == 1)
    local f = assert(io.open(mod.configPath, "wb"))
    f:write(text)
    f:close()
end

local function steamPath(p)
    if love.system.getOS() == "Windows" then
        return (p:gsub("/", "\\"))
    end
    return p
end

local function wait(start, tick)
    -- start(callback) begins a luasteam call; yields until the callback fires
    local res
    start(function(data, err) res = {data = data, err = err} end)
    while not res do
        if tick then tick() end
        coroutine.yield()
    end
    return res.data, res.err
end

local function checkResult(what, data, err)
    if data and data.userNeedsToAcceptWorkshopLegalAgreement then
        print("You need to accept the Steam Workshop legal agreement before the item can be visible: " .. LEGAL_URL)
    end
    if err or not data or data.result ~= 1 then
        local result = data and data.result
        fail(what .. " failed (EResult " .. tostring(result) .. "): " .. (RESULT_HINTS[result] or "see https://partner.steamgames.com/doc/api/steam_api#EResult"))
    end
end

local luasteam -- set once connected

local function upload(opts, mod)
    local ok, lib = pcall(require, "luasteam")
    if not (ok and lib.init()) then
        fail("couldn't connect to Steam. Is Steam open and logged in, and are luasteam.dll, steam_api64.dll and steam_appid.txt in the working directory?")
    end
    luasteam = lib
    local appId = luasteam.utils.getAppID()

    local id = mod.config.workshopId
    if id then
        print("Updating workshop item " .. id)
    else
        print("Creating a new workshop item...")
        local data, err = wait(function(cb) luasteam.UGC.createItem(appId, "Community", cb) end)
        checkResult("createItem", data, err)
        id = tostring(data.publishedFileId)
        -- (print first: if saving fails, the modder can still add the id by hand)
        print("Created item " .. id)
        saveWorkshopId(mod, id)
        print('Saved as "workshopId" in umg_mod.json')
        print("New items are private. Change the visibility on the item page once it's ready: " .. ITEM_URL .. id)
    end

    local handle = luasteam.UGC.startItemUpdate(appId, luasteam.extra.parseUint64(id))
    assert(luasteam.UGC.setItemContent(handle, steamPath(opts.folder)), "setItemContent failed")
    assert(luasteam.UGC.setItemTitle(handle, mod.config.name), "setItemTitle failed")
    assert(luasteam.UGC.setItemDescription(handle, mod.config.description or ""), "setItemDescription failed")
    if mod.preview then
        assert(luasteam.UGC.setItemPreview(handle, steamPath(mod.preview)), "setItemPreview failed")
    end

    local lastStatus, lastTime = nil, 0
    local data, err = wait(function(cb) luasteam.UGC.submitItemUpdate(handle, opts.changeNote, cb) end, function()
        local status, done, total = luasteam.UGC.getItemUpdateProgress(handle)
        local now = love.timer.getTime()
        if status ~= lastStatus or now - lastTime > 1 then
            lastStatus, lastTime = status, now
            print(("  %s %s/%s bytes"):format(tostring(status), tostring(done), tostring(total)))
        end
    end)
    checkResult("submitItemUpdate", data, err)
    print("Upload done: " .. ITEM_URL .. id)
end

local function main(args)
    local opts = parseArgs(args)
    local mod = loadMod(opts.folder)
    print(("Mod: %s (%s)"):format(mod.config.name, mod.config.modname))
    print("Folder: " .. opts.folder)
    print("Workshop item: " .. (mod.config.workshopId or "none yet, a new item will be created"))
    print("Preview: " .. (mod.preview or "none (add preview.png to the mod folder)"))
    print("Change note: " .. (opts.changeNote or "none"))
    if opts.dryRun then
        print("Dry run: mod folder is valid, nothing uploaded.")
        return
    end
    upload(opts, mod)
end

local co

function love.load(args)
    co = coroutine.create(function() main(args) end)
end

function love.update()
    if luasteam then
        luasteam.runCallbacks()
    end
    local ok, err = coroutine.resume(co)
    if not ok then
        print("ERROR: " .. tostring(err))
        love.event.quit(1)
    elseif coroutine.status(co) == "dead" then
        love.event.quit(0)
    end
end

function love.quit()
    if luasteam then
        luasteam.shutdown()
    end
end
