local Text = require("src.client.ui.elements.Text")
local Toggle = require("src.client.ui.elements.Toggle")
local Image = require("src.client.ui.elements.Image")

local COMMON_COLOR = require("lootplot.common_color")
local COMMON_IMAGE = require("lootplot.common_image")
local StretchableBox = require("lootplot.elements.StretchableBox")
local StretchableButton = require("lootplot.elements.StretchableButton")
local sfx = require("lootplot.sfx")
local globalScale = require("lootplot.globalScale")

local UploadModState = require("lootplot.states.UploadModState")
local workshop = require("src.common.mods.workshop")
local mods = require("src.common.mods.mods")


local ModsState = StateClass()


local ROW_HEIGHT = 30 -- (multiplied by globalScale)


local ModRow = LUI.Element()

function ModRow:init(mod, onUpload)
    local source = mod.source == "workshop" and localization.localize"Workshop" or localization.localize"Local"
    local status = source
    if mod.state == "downloading" then
        status = source .. " - " .. localization.localize"Downloading..."
    elseif mod.state == "broken" then
        status = source .. " - " .. localization.localize"Broken" .. ": " .. tostring(mod.error)
    end

    self.name = Text({text = mod.name, align = "left", outline = 1})
    self.status = Text({text = status, align = "left", outline = 1,
        color = mod.state == "broken" and COMMON_COLOR.RED or nil})
    self:addChild(self.name)
    self:addChild(self.status)

    if mod.previewImagePath then
        local ok, img = pcall(love.graphics.newImage, mod.previewImagePath)
        if ok then
            self.preview = Image({image = img})
            self:addChild(self.preview)
        end
    end

    if mod.state == "ready" then
        self.toggle = Toggle({
            value = mods.isEnabled(mod.iden),
            onValueChanged = function(enabled)
                sfx.click()
                mods.setEnabled(mod.iden, enabled)
            end
        })
        self:addChild(self.toggle)
    end

    if mod.state == "ready" and mod.source == "local" and luasteam.CONNECTED then
        self.uploadButton = StretchableButton({
            color = COMMON_COLOR.GREEN,
            text = localization.localize"Upload",
            scale = 1,
            onClick = function()
                sfx.click()
                onUpload(mod)
            end
        })
        self:addChild(self.uploadButton)
    end
end

function ModRow:onRender(x, y, w, h)
    local region = Region(x, y, w, h):padRatio(0.1)
    local preview, text, upload, toggle = region:splitHorizontal(region.h, region.w - 5 * region.h, 3 * region.h, region.h)
    if self.preview then
        self.preview:render(preview:get())
    end
    local name, status = text:padRatio(0.05, 0, 0, 0):splitVertical(3, 2)
    self.name:render(name:get())
    self.status:render(status:get())
    if self.uploadButton then
        self.uploadButton:render(upload:padRatio(0, 0.1, 0, 0.1):get())
    end
    if self.toggle then
        self.toggle:render(toggle:get())
    end
end


local ModList = LUI.Element()

function ModList:init(modList, onUpload)
    self.rows = {}
    for _, mod in ipairs(modList) do
        local row = ModRow(mod, onUpload)
        table.insert(self.rows, row)
        self:addChild(row)
    end
end

function ModList:getHeight()
    return #self.rows * ROW_HEIGHT * globalScale.get()
end

function ModList:onRender(x, y, w, h)
    local rowH = ROW_HEIGHT * globalScale.get()
    for i, row in ipairs(self.rows) do
        row:render(x, y + (i - 1) * rowH, w, rowH)
    end
end


local ModsScene = LUI.Element()

function ModsScene:init(args)
    assert(args.onClose and args.onUpload)
    self.title = Text({text = localization.localize"Mods", outline = 1})

    self.closeButton = StretchableButton({
        color = COMMON_COLOR.RED,
        text = "X",
        scale = 2,
        onClick = function()
            sfx.click()
            return args.onClose()
        end,
    })

    self.box = StretchableBox(COMMON_IMAGE.WHITE_PRESSED_BIG, 8, {
        scale = 2,
        color = COMMON_COLOR.DARK_BROWN,
        stretchType = "repeat"
    })

    self.folderButton = StretchableButton({
        color = COMMON_COLOR.BLUE,
        text = localization.localize"Open mods folder",
        scale = 2,
        onClick = function()
            sfx.click()
            love.filesystem.createDirectory(constants.LOCAL_MOD_PATH)
            love.system.openURL("file://" .. love.filesystem.getSaveDirectory() .. "/" .. constants.LOCAL_MOD_PATH)
        end
    })
    self.workshopButton = StretchableButton({
        color = COMMON_COLOR.GREEN,
        text = localization.localize"Workshop",
        scale = 2,
        onClick = function()
            sfx.click()
            workshop.openPage()
        end
    })

    self:addChild(self.box)
    self:addChild(self.title)
    self:addChild(self.closeButton)
    self:addChild(self.folderButton)
    self:addChild(self.workshopButton)

    workshop.scan()
    local modList = mods.get_user_mods()
    if #modList > 0 then
        self.scrollBox = ui.elements.ScrollBox({content = ModList(modList, args.onUpload)})
        self:addChild(self.scrollBox)
    else
        self.emptyText = Text({text = localization.localize"No mods installed", outline = 1})
        self:addChild(self.emptyText)
    end
end

function ModsScene:onRender(x, y, w, h)
    -- Make below state slightly darker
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

    local listBox = content:padRatio(0.05, 0, 0.05, 0.05)
    if self.scrollBox then
        love.graphics.push("all")
        love.graphics.setColor(0, 0, 0)
        love.graphics.setLineWidth(4)
        love.graphics.rectangle("line", listBox:get())
        listBox = listBox:padUnit(4)
        love.graphics.setColor(COMMON_COLOR.ULTRA_DARK_BROWN)
        love.graphics.rectangle("fill", listBox:get())
        self.scrollBox:render(listBox:get())
        love.graphics.pop()
    else
        self.emptyText:render(listBox:padRatio(0.3):get())
    end

    local folderButton, _, workshopButton = footer:padRatio(0.05, 0.1, 0.05, 0.1):splitHorizontal(1, 0.1, 1)
    self.folderButton:render(folderButton:get())
    self.workshopButton:render(workshopButton:get())
end


function ModsState:init()
    self.scene = ModsScene({
        onClose = function()
            return self:pop()
        end,
        onUpload = function(mod)
            return self:push(UploadModState(mod))
        end
    })
    self.scene:makeRoot()
end


ModsState:on("update", function(self, dt)
    return self:broadcastBelow("update", dt)
end)

ModsState:on("draw", function(self)
    love.graphics.setColor(1, 1, 1)
    self:broadcastBelow("draw")
    return self.scene:render(0, 0, love.graphics.getDimensions())
end)

ModsState:on("keypressed", function(self, key, scancode)
    if scancode == "escape" then
        return self:pop()
    end
end)

local function forwardToScene(name)
    ModsState:on(name, function(self, ...)
        return self.scene[name](self.scene, ...)
    end)
end

forwardToScene("mousepressed")
forwardToScene("mousereleased")
forwardToScene("mousemoved")
forwardToScene("wheelmoved")

return ModsState
