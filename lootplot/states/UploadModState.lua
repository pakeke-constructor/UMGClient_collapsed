local Text = require("src.client.ui.elements.Text")
local Input = require("src.client.ui.elements.Input")

local COMMON_COLOR = require("lootplot.common_color")
local COMMON_IMAGE = require("lootplot.common_image")
local StretchableBox = require("lootplot.elements.StretchableBox")
local StretchableButton = require("lootplot.elements.StretchableButton")
local sfx = require("lootplot.sfx")

local workshop_upload = require("src.common.mods.workshop_upload")


local UploadModState = StateClass()


local function openURL(url)
    if luasteam.CONNECTED then
        luasteam.friends.activateGameOverlayToWebPage(url)
    else
        love.system.openURL(url)
    end
end


local function formatKB(bytes)
    return tostring(math.ceil((tonumber(bytes) or 0) / 1024)) .. "KB"
end


local UploadScene = LUI.Element()

function UploadScene:init(args)
    assert(args.mod and args.onClose)
    local mod = args.mod
    self.info, self.checkError = workshop_upload.check(mod)

    self.title = Text({text = localization.localize"Upload mod", outline = 1})
    self.name = Text({text = mod.name, align = "left", outline = 1})

    local details
    if self.info then
        local item = self.info.config.workshopId
        details = localization.localize"Workshop item" .. ": " .. (item or localization.localize"new")
            .. "\n" .. localization.localize"Preview" .. ": " .. (self.info.preview and "preview.png" or localization.localize"none")
    else
        details = tostring(self.checkError)
    end
    self.details = Text({text = details, align = "left", outline = 1,
        color = (not self.info) and COMMON_COLOR.RED or nil})

    self.noteLabel = Text({text = localization.localize"Change note" .. ":", align = "left", outline = 1})
    self.noteInput = Input({maxLength = 200})
    self.status = Text({text = "", align = "left", outline = 1})

    self.closeButton = StretchableButton({
        color = COMMON_COLOR.RED,
        text = "X",
        scale = 2,
        onClick = function()
            sfx.click()
            return args.onClose()
        end,
    })

    self.uploadButton = StretchableButton({
        color = COMMON_COLOR.GREEN,
        text = localization.localize"Upload",
        scale = 2,
        onClick = function()
            if self.upload and not self.upload:isFinished() then
                return
            end
            sfx.click()
            -- re-check: the first upload writes workshopId into umg_mod.json
            self.info, self.checkError = workshop_upload.check(mod)
            if not self.info then
                self.status:setText(tostring(self.checkError))
                return
            end
            local note = self.noteInput.text:getText()
            self.upload = workshop_upload.start(self.info, note ~= "" and note or nil)
        end
    })

    self.pageButton = StretchableButton({
        color = COMMON_COLOR.BLUE,
        text = localization.localize"Open item page",
        scale = 2,
        onClick = function()
            sfx.click()
            local up = self.upload
            openURL(up.needsLegalAgreement and workshop_upload.LEGAL_URL or up.url)
        end
    })

    self.box = StretchableBox(COMMON_IMAGE.WHITE_PRESSED_BIG, 8, {
        scale = 2,
        color = COMMON_COLOR.DARK_BROWN,
        stretchType = "repeat"
    })

    self:addChild(self.box)
    self:addChild(self.title)
    self:addChild(self.closeButton)
    self:addChild(self.name)
    self:addChild(self.details)
    self:addChild(self.noteLabel)
    self:addChild(self.noteInput)
    self:addChild(self.status)
    self:addChild(self.uploadButton)
    self:addChild(self.pageButton)
end


function UploadScene:getStatus()
    -- returns text, color
    local up = self.upload
    if not up then
        return ""
    end
    local legal = up.needsLegalAgreement
        and ("\n" .. localization.localize"Accept the Workshop legal agreement to make it visible.") or ""
    if up.state == "creating" then
        return localization.localize"Creating workshop item..."
    elseif up.state == "uploading" then
        local done, total = up:getProgress()
        local progress = (total and tonumber(total) > 0) and (" " .. formatKB(done) .. "/" .. formatKB(total)) or ""
        return localization.localize"Uploading..." .. progress
    elseif up.state == "done" then
        local txt = localization.localize"Upload done!"
        if up.isNew then
            txt = txt .. "\n" .. localization.localize"New items are private. Set the visibility on the item page."
        end
        return txt .. legal, COMMON_COLOR.GREEN
    end
    return tostring(up.message) .. legal, COMMON_COLOR.RED
end


function UploadScene:onRender(x, y, w, h)
    local region = Region(x, y, w, h)
    love.graphics.setColor(0, 0, 0, 0.24)
    love.graphics.rectangle("fill", region:get())

    local horizontalWindow = select(2, region:splitHorizontal(2, 7, 2))
    local verticalWindow = select(2, region:splitVertical(1, 9, 1))
    local window = horizontalWindow:intersection(verticalWindow)
    self.box:render(window:get())

    local header, content, footer = window:padRatio(0.04):splitVertical(2, 8, 1.5)

    local _, title, _, closeButtonBase = header:splitHorizontal(1, 7, 1, 2)
    self.title:render(title:padRatio(0.3, 0.3, 0.3, 0.1):get())
    self.closeButton:render(closeButtonBase:padRatio(0.2):get())

    local name, details, noteLabel, noteInput, status = content:padRatio(0.05, 0, 0.05, 0):splitVertical(1.5, 2, 1, 1.5, 3)
    self.name:render(name:padRatio(0.1):get())
    self.details:render(details:padRatio(0.1):get())
    self.noteLabel:render(noteLabel:padRatio(0.1):get())
    self.noteInput:render(noteInput:padRatio(0.1):get())

    local statusText, statusColor = self:getStatus()
    if statusText ~= self.status:getText() then
        self.status:setText(statusText)
    end
    self.status.color = statusColor
    if statusText ~= "" then
        self.status:render(status:padRatio(0.1):get())
    end

    local pageButton, _, uploadButton = footer:padRatio(0.05, 0.1, 0.05, 0.1):splitHorizontal(1, 0.1, 1)
    if self.upload and self.upload.url then
        self.pageButton:render(pageButton:get())
    end
    if self.info and not (self.upload and not self.upload:isFinished()) then
        self.uploadButton:render(uploadButton:get())
    end
end


function UploadModState:init(mod)
    self.scene = UploadScene({
        mod = mod,
        onClose = function()
            return self:pop()
        end
    })
    self.scene:makeRoot()
end


UploadModState:on("update", function(self, dt)
    return self:broadcastBelow("update", dt)
end)

UploadModState:on("draw", function(self)
    love.graphics.setColor(1, 1, 1)
    self:broadcastBelow("draw")
    return self.scene:render(0, 0, love.graphics.getDimensions())
end)

UploadModState:on("keypressed", function(self, key, scancode, isrepeat)
    if scancode == "escape" then
        return self:pop()
    end
    return self.scene:keypressed(key, scancode, isrepeat)
end)

local function forwardToScene(name)
    UploadModState:on(name, function(self, ...)
        return self.scene[name](self.scene, ...)
    end)
end

forwardToScene("textinput")
forwardToScene("mousepressed")
forwardToScene("mousereleased")
forwardToScene("mousemoved")
forwardToScene("wheelmoved")

return UploadModState
