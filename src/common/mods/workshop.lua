--[[
    Mounts installed steam workshop items into the LOVE VFS,
    at `WORKSHOP_MOD_PATH .. <id>`, so they load like any other mod folder.
    (mod identifier: "#<id>")

    Only the client calls `scan()`. PhysFS mounts are process-global,
    so the server thread sees them too.

    Steam downloads subscribed items by itself; items that are
    downloading / need an update are left unmounted until the next scan.
]]
local workshop = {}


local WORKSHOP_MOD_PATH = constants.WORKSHOP_MOD_PATH


local mountedPaths = {--[[ [id] -> full native path ]]}
local itemStates = {--[[ [id] -> "ready" | "downloading" | "broken" ]]}


local function unmount(id)
    love.filesystem.unmountFullPath(mountedPaths[id])
    mountedPaths[id] = nil
end


local function scanItem(uid)
    local id = tostring(uid)
    local state = luasteam.UGC.getItemState(uid) or {} -- nil when state is "none"
    local ok, _size, path = luasteam.UGC.getItemInstallInfo(uid)
    local ready = ok and state.installed
        and not (state.needsUpdate or state.downloading or state.downloadPending)

    if mountedPaths[id] and (mountedPaths[id] ~= path or not ready) then
        unmount(id)
    end
    if not ready then
        return id, "downloading"
    end
    if not mountedPaths[id] then
        if not love.filesystem.mountFullPath(path, WORKSHOP_MOD_PATH .. id, "read") then
            log.error("Couldn't mount workshop item: ", id, path)
            return id, "broken"
        end
        mountedPaths[id] = path
    end
    return id, "ready"
end


function workshop.scan()
    -- (re)mounts subscribed workshop items. Cheap; call whenever mod-lists are shown.
    itemStates = {}
    if luasteam.CONNECTED then
        for _, uid in ipairs(luasteam.UGC.getSubscribedItems()) do
            local id, state = scanItem(uid)
            itemStates[id] = state
        end
    end
    for id in pairs(mountedPaths) do
        if not itemStates[id] then
            unmount(id) -- unsubscribed
        end
    end
end


function workshop.getItemStates()
    -- [id] -> "ready" | "downloading" | "broken"   (read-only!)
    return itemStates
end


local WORKSHOP_LINK = "https://steamcommunity.com/app/3057190/workshop/"

function workshop.openPage()
    if luasteam.CONNECTED then
        luasteam.friends.activateGameOverlayToWebPage(WORKSHOP_LINK)
    else
        love.system.openURL(WORKSHOP_LINK)
    end
end


return workshop
