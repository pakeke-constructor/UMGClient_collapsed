--[[
    Uploads a local mod to the Steam Workshop, from the Mods menu.
    Same rules as tools/workshop_uploader (the standalone uploader).

    Steam results arrive through luasteam.update(), which the client calls every frame.
]]
local workshop_upload = {}


local ITEM_URL = "https://steamcommunity.com/sharedfiles/filedetails/?id="
local LEGAL_URL = "https://steamcommunity.com/sharedfiles/workshoplegalagreement"
local MODNAME_PATTERN = "^[%w_%.]+$"
local MAX_PREVIEW_SIZE = 1024 * 1024
local RESULT_HINTS = {
    [8] = "Invalid param. Restart Steam and try again.",
    [9] = "File not found. Check the mod folder and preview.png.",
    [15] = "Access denied. Does this Steam account own lootplot?",
    [25] = "Limit exceeded. preview.png must be under 1MB.",
}


local function nativePath(path)
    local p = love.filesystem.getRealDirectory(path) .. "/" .. path
    if love.system.getOS() == "Windows" then
        p = p:gsub("/", "\\")
    end
    return p
end


function workshop_upload.check(mod)
    --[[
        mod: a local mod entry from mods.get_user_mods().
        returns info, nil   if the mod can be uploaded
        returns nil, err    otherwise
    ]]
    if not luasteam.CONNECTED then
        return nil, "Steam isn't running"
    end
    if mod.source ~= "local" or mod.state ~= "ready" then
        return nil, "Only working local mods can be uploaded"
    end
    local configPath = mod.path .. "/umg_mod.json"
    local text = love.filesystem.read(configPath)
    local ok, config = pcall(json.decode, text or "")
    if not ok or type(config) ~= "table" then
        return nil, "umg_mod.json doesn't parse"
    end
    if type(config.name) ~= "string" or config.name == "" then
        return nil, 'umg_mod.json needs a "name"'
    end
    if type(config.modname) ~= "string" or not config.modname:match(MODNAME_PATTERN) then
        return nil, 'umg_mod.json needs a "modname"'
    end
    if config.description ~= nil and type(config.description) ~= "string" then
        return nil, '"description" in umg_mod.json must be a string'
    end
    if config.workshopId ~= nil and not (type(config.workshopId) == "string" and config.workshopId:match("^%d+$")) then
        return nil, '"workshopId" in umg_mod.json must be a string of digits'
    end
    local previewPath = mod.path .. "/preview.png"
    local preview = love.filesystem.getInfo(previewPath, "file")
    if preview and preview.size and preview.size >= MAX_PREVIEW_SIZE then
        return nil, "preview.png must be under 1MB"
    end
    return {
        config = config,
        configText = text,
        configPath = configPath,
        folder = nativePath(mod.path),
        preview = preview and nativePath(previewPath),
    }
end


local Upload = tools.Class()

--[[
    state: "creating" | "uploading" | "done" | "failed"
    message: shown to the user (error, or notes like the legal agreement)
    url: the item page, once the item exists
]]

function Upload:init(info, changeNote)
    self.info = info
    self.changeNote = changeNote
    self.appId = luasteam.utils.getAppID()
    self.id = info.config.workshopId
    if self.id then
        self:submit()
    else
        self:create()
    end
end

function Upload:fail(msg)
    self.state = "failed"
    self.message = msg
end

function Upload:checkResult(data, err)
    if data and data.userNeedsToAcceptWorkshopLegalAgreement then
        self.needsLegalAgreement = true
    end
    if err or not data or data.result ~= 1 then
        local result = data and data.result
        self:fail("Steam error " .. tostring(result) .. ". " .. (RESULT_HINTS[result] or ""))
        return false
    end
    return true
end

function Upload:create()
    self.state = "creating"
    luasteam.UGC.createItem(self.appId, "Community", function(data, err)
        if not self:checkResult(data, err) then
            return
        end
        self.id = tostring(data.publishedFileId)
        self.url = ITEM_URL .. self.id
        self.isNew = true
        -- save the id, so the next upload updates this item.
        -- (inserted as text, to keep the modder's formatting)
        local info = self.info
        local text = info.configText:gsub("^(%s*{)", '%1\n    "workshopId": "' .. self.id .. '",', 1)
        if not love.filesystem.write(info.configPath, text) then
            self:fail('Couldn\'t save "workshopId": ' .. self.id .. ' to umg_mod.json. Add it by hand!')
            return
        end
        self:submit()
    end)
end

function Upload:submit()
    self.state = "uploading"
    self.url = ITEM_URL .. self.id
    local info = self.info
    local UGC = luasteam.UGC
    local handle = UGC.startItemUpdate(self.appId, luasteam.extra.parseUint64(self.id))
    local ok = UGC.setItemContent(handle, info.folder)
        and UGC.setItemTitle(handle, info.config.name)
        and UGC.setItemDescription(handle, info.config.description or "")
        and (not info.preview or UGC.setItemPreview(handle, info.preview))
    if not ok then
        self:fail("Steam rejected the mod's files")
        return
    end
    self.handle = handle
    UGC.submitItemUpdate(handle, self.changeNote, function(data, err)
        self.handle = nil
        if self:checkResult(data, err) then
            self.state = "done"
        end
    end)
end

function Upload:getProgress()
    -- returns bytesDone, bytesTotal  (nil when unknown)
    if self.handle then
        local _status, done, total = luasteam.UGC.getItemUpdateProgress(self.handle)
        return done, total
    end
end

function Upload:isFinished()
    return self.state == "done" or self.state == "failed"
end


function workshop_upload.start(info, changeNote)
    -- info: from workshop_upload.check
    return Upload(info, changeNote)
end

workshop_upload.ITEM_URL = ITEM_URL
workshop_upload.LEGAL_URL = LEGAL_URL


return workshop_upload
