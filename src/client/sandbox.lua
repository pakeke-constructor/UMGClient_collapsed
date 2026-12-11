local inspect = require("libs.nm_inspect.inspect")
local crashReport = require("src.common.misc.crashReport")
local constants = require("src.common.constants")

--[[
Sandbox API for agents: boot the game straight into a test-script, with no boilerplate.
Usage (from project root):   lovec . --sandbox .ex6/workspace/my_test.lua
See _ex6/_skills/sandbox.md.

The script runs as a coroutine on the CLIENT (main thread), so it can block with plain function calls:
sandbox.wait(seconds), sandbox.nextFrame(), and screenshots/recordings (which return once the png is written).
The game quits when the script ends.

Script globals: `sandbox`, then (once mods are loaded) the client env of lootplot.singleplayer (`lp`, `umg`, `client`...),
then the engine's globals.
Each frame, the script is resumed BEFORE the client updates.
]]
---@class sandbox
---@field session table? the client's IngameSession (set once it exists)
local sandbox = {}

local SANDBOX_IDENTITY = constants.FILESYSTEM_IDENTITY .. "_sandbox"
local STALE_RUN_AGE = 3600 -- seconds: leftover run-dirs (eg from killed processes) older than this get deleted
local PLAYABLE_MOD = "lootplot.singleplayer" -- the script (and sandbox.srv) see this mod's env
local MODLIST = {"lootplot.s0.bundle"}

local runDir ---@type string? our save-dir, under SANDBOX_IDENTITY
local scriptPath ---@type string?
local clientState ---@type table?
---@type file*?
local logFile
local time = 0
local frame = 0 -- frames updated so far. Shown in sandbox.log, so agents can see which frame things happened on
local timers = {} -- {time:number, fn:function}[]: callbacks scheduled by sandbox.after
local script ---@type thread? the test-script coroutine. nil when not in sandbox mode
-- Watchdog: if the script is still blocked at this game-time, error (with the line it's stuck on),
-- so a hung script can never leave the agent hanging forever.
local timeoutAt = 90

---@param text string
local function write(text)
    print(text)
    if logFile then
        logFile:write(text, "\n")
        logFile:flush() -- flush every line, so the log is readable even if the process gets killed
    end
end

--- Deletes everything in the save-dir under `path`. (Not the game's source files, which are mounted at the same paths)
---@param path string
local function deleteRecursive(path)
    local save = love.filesystem.getSaveDirectory()
    for _, item in ipairs(love.filesystem.getDirectoryItems(path)) do
        local p = path == "" and item or (path .. "/" .. item)
        if love.filesystem.getRealDirectory(p) == save then
            if love.filesystem.getInfo(p, "directory") then
                deleteRecursive(p)
            end
            love.filesystem.remove(p)
        end
    end
end

local function deleteRunDir()
    if not runDir then return end
    love.filesystem.setIdentity(SANDBOX_IDENTITY)
    deleteRecursive(runDir)
    love.filesystem.remove(runDir)
    runDir = nil
end

--- Switches to a fresh, throwaway save-dir, so sandbox runs never touch the player's real save/settings.
--- Each run gets its own dir, so sandboxes can run in parallel.
local function useThrowawaySaveDir()
    love.filesystem.setIdentity(SANDBOX_IDENTITY)
    local now = os.time()
    for _, item in ipairs(love.filesystem.getDirectoryItems("")) do
        local t = tonumber(item:match("^run_(%d+)_"))
        if t and now - t > STALE_RUN_AGE then
            deleteRecursive(item)
            love.filesystem.remove(item)
        end
    end
    runDir = ("run_%d_%d"):format(now, math.floor(love.timer.getTime() * 1e6) % 1e6)
    love.filesystem.setIdentity(SANDBOX_IDENTITY .. "/" .. runDir)
end

---@param msg any
local function errorhandler(msg)
    write("ERROR: " .. crashReport(msg, 2))
    pcall(deleteRunDir)
    -- no error-screen: quit immediately (exit code 1), so the agent isn't left hanging
    return function() return 1 end
end

--- The script failed: report ITS stack (not ours, the sandbox's)
---@param msg string
local function failScript(msg)
    error(crashReport(msg, 0, script), 0)
end

local function resumeScript()
    local ok, err = coroutine.resume(script)
    if not ok then failScript(err) end
    if coroutine.status(script) == "dead" then
        if #timers > 0 then
            write(string.format("WARNING: script ended with %d sandbox.after callback(s) that never fired", #timers))
        end
        love.event.quit()
    end
end

---@param name string
local function assertInScript(name)
    assert(script and coroutine.running() == script,
        "sandbox." .. name .. ": can only be called from the sandbox script, not from sandbox.after callbacks")
end

---@param t number game-time
local function waitForTime(t)
    while time < t - 1e-6 do
        coroutine.yield()
    end
end

--[[
Spoofed input. In sandbox mode the real mouse/keyboard state is replaced by these,
so the agent's actual mouse can't leak into a test, and scripts can drive input themselves.
(Done at boot, before mods copy love.mouse/love.keyboard into their envs.)
]]
local mouseX, mouseY = 0, 0 -- screen-pixels
local heldButtons = {} -- [button] -> true
local heldKeys = {} -- [key] -> true. Keys double as scancodes (qwerty)

---@param held table
---@param ... any
local function anyHeld(held, ...)
    for i = 1, select("#", ...) do
        if held[select(i, ...)] then return true end
    end
    return false
end

local function spoofInput()
    love.mouse.getPosition = function() return mouseX, mouseY end
    love.mouse.getX = function() return mouseX end
    love.mouse.getY = function() return mouseY end
    love.mouse.isDown = function(...) return anyHeld(heldButtons, ...) end
    love.keyboard.isDown = function(...) return anyHeld(heldKeys, ...) end
    love.keyboard.isScancodeDown = love.keyboard.isDown
end

local function getModEnv()
    local modLoader = sandbox.session and sandbox.session.modLoader
    return modLoader and modLoader.done and modLoader.modEnvs[PLAYABLE_MOD]
end

local scriptEnv = setmetatable({}, {__index = function(_, k)
    local modEnv = getModEnv()
    local v = modEnv and modEnv[k]
    if v == nil then v = rawget(_G, k) end
    if v == nil then error("Undefined variable: " .. tostring(k), 2) end
    return v
end})

--- Called from main.lua, before anything touches the save-dir. Checks for `--sandbox <script>`.
---@param args string[]
function sandbox.init(args)
    for i, a in ipairs(args) do
        if a == "--sandbox" then
            scriptPath = assert(args[i + 1], "usage: love . --sandbox <script.lua>")
        end
    end
    if scriptPath then
        love.errorhandler = errorhandler -- boot errors must exit too, not hang on the error-screen
        useThrowawaySaveDir()
    end
end

---@return boolean
function sandbox.isActive()
    return scriptPath ~= nil
end

--- Called from client.lua once the client is set up: starts the script.
---@param state table ClientState
function sandbox.start(state)
    clientState = state
    love.errorhandler = errorhandler
    local quit = love.quit
    love.quit = function()
        local r = quit()
        deleteRunDir()
        return r
    end
    love.audio.setVolume(0) -- sandbox runs are for agents; don't blast audio at the human
    -- Fresh save-dir => the menu shows the analytics popup, and re-pushes it whenever it's re-entered,
    -- so startHost's popAboveStates would loop forever. Answer it.
    userService.setAnalyticsConsent(false)
    spoofInput()
    local fn = assert(loadfile(scriptPath))
    setfenv(fn, scriptEnv)
    -- xpcall: report the error from inside, while the stack is live (an errored coroutine's top frame loses its locals)
    script = coroutine.create(function()
        local ok, err = xpcall(fn, crashReport)
        if not ok then error(err, 0) end
    end)
    resumeScript()
end

---@param path string
local function openLog(path)
    logFile = assert(io.open(path, "w"))
    log.registerLogger({
        level = "trace",
        output = function(level, lineinfo, text)
            if logFile then
                logFile:write(string.format("[%s] %s: %s\n", level:upper(), lineinfo, text))
                logFile:flush()
            end
        end
    })
end

--- Hosts a fresh game (temp save, lootplot.s0.bundle) and starts a new run.
--- Blocks until the run exists on the client, is visible on screen, and its start-of-run pipeline is done (so clicks work).
--- All output from sandbox.log, `log.*` (client AND server) and errors goes to `logPath`.
---@param logPath string e.g. ".ex6/workspace/my_test.log"
---@param opts {starterItem:string?, difficulty:string?, background:string?, modlist:string[]?}?
function sandbox.setup(logPath, opts)
    assertInScript("setup")
    opts = opts or {}
    openLog(logPath)
    local LaunchOptions = require("src.common.misc.LaunchOptions")
    clientState:startHost(LaunchOptions({
        modlist = opts.modlist or MODLIST,
        onlineMode = "offline",
        sandbox = true, -- (enables src/server/sandbox_server.lua)
    }))
    assert(sandbox.waitUntil(getModEnv, 60), "sandbox.setup: mods never loaded")
    local env = getModEnv()

    -- lootplot.singleplayer pushes its NewRunState once the server tells it there's no saved run.
    -- Catch it, and do what its "start" button does (see NewRunState.lua)
    local pushed = {} -- [zorder] -> state
    local push = env.state.push
    env.state.push = function(s, z)
        pushed[z] = s
        return push(s, z)
    end
    local Z_ORDER = env.require("client.z_order")
    assert(sandbox.waitUntil(function() return pushed[Z_ORDER.NEW_RUN_STATE] end, 30), "sandbox.setup: no new-run screen")
    env.state.push = push

    local lp = env.lp
    env.state.pop(pushed[Z_ORDER.NEW_RUN_STATE])
    env.state.push(env.require("client.states.LPState")(), Z_ORDER.LOOTPLOT_STATE)
    lp.singleplayer.setHUDEnabled(true)
    env.require("shared.run_manager").sendStartRunPacket({
        starterItem = opts.starterItem or "lootplot.s0:one_ball",
        worldgenItem = lp.worldgen.WORLDGEN_ITEMS[1],
        difficulty = opts.difficulty or lp.DIFFICULTY_TYPES[1],
        seed = "",
        background = opts.background or lp.backgrounds.getRegisteredBackgrounds()[1].id,
    })
    assert(sandbox.waitUntil(function() return lp.singleplayer.getRun() end, 20), "sandbox.setup: run never started")
    -- wait until the plot's entities have synced to the client (their count stops changing)
    local plot = lp.singleplayer.getRun():getPlot()
    local function countEntities()
        local n = 0
        plot:foreachLayerEntry(function() n = n + 1 end)
        return n
    end
    local lastCount, stableFrames = 0, 0
    assert(sandbox.waitUntil(function()
        local n = countEntities()
        stableFrames = (n > 0 and n == lastCount) and stableFrames + 1 or 0
        lastCount = n
        return stableFrames >= 10
    end, 20), "sandbox.setup: plot never synced")
    waitForTime(time + 0.3) -- the first few frames are a blank tan screen, until the background shows up
    -- a new run's pipeline runs for a few seconds; until it's done, the server ignores clicks
    sandbox.waitForPipeline()
end

--- Like print, but goes to the sandbox log too. Tables are pretty-printed.
---@param ... any
function sandbox.log(...)
    local parts = {}
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        local mt = type(v) == "table" and getmetatable(v)
        parts[i] = (type(v) ~= "table" or (mt and mt.__tostring)) and tostring(v) or inspect(v, {depth = 2})
    end
    write(string.format("[f%d %.2fs] %s", frame, time, table.concat(parts, "\t")))
end

--- Blocks the script for `seconds` of game-time.
---@param seconds number
function sandbox.wait(seconds)
    assertInScript("wait")
    waitForTime(time + seconds)
end

--- Blocks until `fn()` returns truthy (checked every frame), or until `timeout` seconds of game-time pass.
--- Usage: `assert(sandbox.waitUntil(function() return x > 3 end, 5), "x never got above 3")`
---@param fn fun(): any
---@param timeout number seconds
---@return boolean happened true if `fn()` returned truthy, false if timed out
function sandbox.waitUntil(fn, timeout)
    assertInScript("waitUntil")
    local deadline = time + timeout
    while not fn() do
        if time >= deadline - 1e-6 then
            return false
        end
        coroutine.yield()
    end
    return true
end

local replies = {} -- [request id] -> result text of sandbox.srv
local lastRequestId = 0

--- Runs `code` on the SERVER thread (REPL-style: an expression returns its value), in lootplot.singleplayer's
--- server env (`lp`, `umg`, `server`...). Blocks until the server replies, then returns the formatted result
--- ("=> value", or "ERROR: ..." if it errored).
---@param code string
---@return string
function sandbox.srv(code)
    assertInScript("srv")
    lastRequestId = lastRequestId + 1
    local id = lastRequestId
    channelService.sendSandboxLua(id, code)
    if not sandbox.waitUntil(function() return replies[id] end, 10) then
        error("srv: no reply from the server", 2)
    end
    local text = replies[id]
    replies[id] = nil
    return text
end

--- Blocks until the plot's pipeline (activations, triggers, etc) is idle on the SERVER.
--- While it runs, the server ignores player actions (clicking buttons, moving items), so wait for this before clicking.
---@param timeout number? seconds of game-time, default 20
function sandbox.waitForPipeline(timeout)
    assertInScript("waitForPipeline")
    local ok = sandbox.waitUntil(function()
        return sandbox.srv("lp.singleplayer.getRun():getPlot():isPipelineRunning()") == "=> false"
    end, timeout or 20)
    if not ok then
        error("waitForPipeline: pipeline still running after " .. (timeout or 20) .. "s", 2)
    end
end

--- Changes the watchdog: errors if the script is still running after `seconds` of total game-time. Default 90.
---@param seconds number
function sandbox.setTimeout(seconds)
    timeoutAt = seconds
end

--- Blocks the script until the next frame. (By then, this frame has been updated + drawn.)
function sandbox.nextFrame()
    assertInScript("nextFrame")
    coroutine.yield()
end

--- Runs `fn` after `seconds` of game-time, without blocking the script. (Eg to poke state mid-recording.)
--- `fn` can't call blocking functions. Note the game quits when the script ends, even if callbacks are pending.
---@param seconds number game-time from now
---@param fn function
function sandbox.after(seconds, fn)
    timers[#timers + 1] = {time = time + seconds, fn = fn}
end

--- world-pixels -> screen-pixels, using the current camera
---@param x number
---@param y number
---@return number, number
local function toScreen(x, y)
    return assert(getModEnv(), "sandbox: mods aren't loaded yet (call sandbox.setup)").camera.get():toCameraCoords(x, y)
end

---@return number
local function getZoom()
    return getModEnv().camera.get():getZoom()
end

--- Moves the spoofed mouse, in screen-pixels.
---@param x number
---@param y number
function sandbox.setMouse(x, y)
    local dx, dy = x - mouseX, y - mouseY
    mouseX, mouseY = x, y
    love.mousemoved(x, y, dx, dy, false)
end

--- Moves the spoofed mouse to a world-pixel position.
---@param x number
---@param y number
function sandbox.setMouseWorld(x, y)
    sandbox.setMouse(toScreen(x, y))
end

---@param button integer? default 1 (LMB)
function sandbox.mouseDown(button)
    heldButtons[button or 1] = true
    love.mousepressed(mouseX, mouseY, button or 1, false, 1)
end

---@param button integer? default 1 (LMB)
function sandbox.mouseUp(button)
    heldButtons[button or 1] = nil
    love.mousereleased(mouseX, mouseY, button or 1, false, 1)
end

--- Clicks at the current mouse position: held for one frame.
---@param button integer? default 1 (LMB)
function sandbox.click(button)
    assertInScript("click")
    sandbox.mouseDown(button)
    coroutine.yield()
    sandbox.mouseUp(button)
end

--- Drags from the current mouse position to x,y (screen-pixels), over `seconds` of game-time. Blocks until released.
---@param x number
---@param y number
---@param seconds number
---@param button integer? default 1 (LMB)
function sandbox.drag(x, y, seconds, button)
    assertInScript("drag")
    local x0, y0, t0 = mouseX, mouseY, time
    sandbox.mouseDown(button)
    local k
    repeat
        coroutine.yield()
        k = math.min(1, (time - t0) / math.max(seconds, 1e-9))
        sandbox.setMouse(x0 + (x - x0) * k, y0 + (y - y0) * k)
    until k >= 1
    sandbox.mouseUp(button)
end

--- Holds a key down until sandbox.keyUp.
---@param key string
function sandbox.keyDown(key)
    heldKeys[key] = true
    love.keypressed(key, key, false)
end

---@param key string
function sandbox.keyUp(key)
    heldKeys[key] = nil
    love.keyreleased(key, key)
end

--- Presses a key: held for one frame.
---@param key string
function sandbox.press(key)
    assertInScript("press")
    sandbox.keyDown(key)
    coroutine.yield()
    sandbox.keyUp(key)
end

--[[
Screenshots / recordings. (See _ex6/_skills/sandbox.md)
All regions are in WORLD-pixels; they get converted to screen-pixels with the current camera.
]]
local SCREENSHOT_ENTITY_PADDING = 3 -- world-pixels of padding around an entity's image
local DEFAULT_ENTITY_SIZE = 16 -- world-pixels, for entities without an image
local RECORD_FRAMES = 16 -- recordings are a 4x4 grid, read like a book
local RECORD_COLUMNS = 4
local MIN_OUTPUT_SIZE = 768 -- outputs are upscaled (nearest, integer factor) up to this size, so tiny pixelart is readable

---@param path string
---@param imageData love.ImageData
local function savePng(path, imageData)
    local w, h = imageData:getDimensions()
    local s = math.max(1, math.floor(MIN_OUTPUT_SIZE / math.max(w, h)))
    if s > 1 then
        local src = imageData
        imageData = love.image.newImageData(w * s, h * s)
        imageData:mapPixel(function(x, y)
            return src:getPixel(math.floor(x / s), math.floor(y / s))
        end)
    end
    local f = assert(io.open(path, "wb"))
    f:write(imageData:encode("png"):getString())
    f:close()
end

---@param ent table entity
---@return number cx, number cy, number halfW, number halfH world-space crop around the entity's image + padding
local function getEntityBounds(ent)
    local w, h = DEFAULT_ENTITY_SIZE, DEFAULT_ENTITY_SIZE
    if ent.image then
        w, h = getModEnv().rendering.getImageSize(ent.image)
    end
    local p = SCREENSHOT_ENTITY_PADDING
    -- images are drawn centered on x, (y - z/2) (see rendering mod)
    return ent.x, ent.y - (ent.z or 0) / 2, w / 2 + p, h / 2 + p
end

---@class sandbox.Frame
---@field image love.ImageData full screenshot
---@field x number screen-space center of the crop
---@field y number
---@field halfW number half-size of the crop, in screen-pixels
---@field halfH number

--- Captures the screen at the end of this frame. `getBounds` is called at capture-time
--- (so it matches what was actually drawn), and returns a world-space center + half-sizes.
---@param getBounds fun(): (number, number, number, number) cx, cy, halfW, halfH
---@param callback fun(frame: sandbox.Frame)
local function captureFrame(getBounds, callback)
    love.graphics.captureScreenshot(function(imageData)
        local cx, cy, halfW, halfH = getBounds()
        local x, y = toScreen(cx, cy)
        -- screenshots are in pixels; the camera works in DPI-scaled units
        local dpi = love.graphics.getDPIScale()
        local s = getZoom() * dpi
        callback({image = imageData, x = x * dpi, y = y * dpi, halfW = halfW * s, halfH = halfH * s})
    end)
end

---@param frame sandbox.Frame
---@param out love.ImageData
---@param dx integer
---@param dy integer
---@param halfW number
---@param halfH number
local function pasteFrame(frame, out, dx, dy, halfW, halfH)
    local sx, sy = math.floor(frame.x - halfW + 0.5), math.floor(frame.y - halfH + 0.5)
    out:paste(frame.image, dx, dy, sx, sy, math.floor(halfW * 2 + 0.5), math.floor(halfH * 2 + 0.5))
end

local function regionGetter(x, y, w, h)
    return function()
        return x + w / 2, y + h / 2, w / 2, h / 2
    end
end

local function entityGetter(ent)
    return function()
        return getEntityBounds(ent)
    end
end

---@param path string
---@param getBounds function
local function screenshot(path, getBounds)
    local frame
    captureFrame(getBounds, function(f) frame = f end)
    while not frame do
        coroutine.yield()
    end
    local w, h = math.floor(frame.halfW * 2 + 0.5), math.floor(frame.halfH * 2 + 0.5)
    local out = love.image.newImageData(w, h)
    pasteFrame(frame, out, 0, 0, frame.halfW, frame.halfH)
    frame.image:release()
    savePng(path, out)
end

---@param path string
---@param timeStep number
---@param getBounds function
local function record(path, timeStep, getBounds)
    local frames = {} ---@type sandbox.Frame[]
    local startTime = time
    for i = 1, RECORD_FRAMES do
        waitForTime(startTime + (i - 1) * timeStep) -- from startTime (not the previous frame), so frame-snapping doesn't drift
        captureFrame(getBounds, function(f) frames[i] = f end)
    end
    while not frames[RECORD_FRAMES] do
        coroutine.yield()
    end

    -- every cell is the same size: big enough to fit the largest crop (eg if the entity grows)
    local halfW, halfH = 0, 0
    for _, f in ipairs(frames) do
        halfW, halfH = math.max(halfW, f.halfW), math.max(halfH, f.halfH)
    end
    local cw, ch = math.floor(halfW * 2 + 0.5), math.floor(halfH * 2 + 0.5)
    local rows = math.ceil(RECORD_FRAMES / RECORD_COLUMNS)
    -- 1px magenta grid-lines between cells
    local out = love.image.newImageData(RECORD_COLUMNS * (cw + 1) + 1, rows * (ch + 1) + 1)
    out:mapPixel(function(x, y)
        if x % (cw + 1) == 0 or y % (ch + 1) == 0 then
            return 1, 0, 1, 1
        end
        return 0, 0, 0, 1
    end)
    for j, f in ipairs(frames) do
        local col, row = (j - 1) % RECORD_COLUMNS, math.floor((j - 1) / RECORD_COLUMNS)
        pasteFrame(f, out, col * (cw + 1) + 1, row * (ch + 1) + 1, halfW, halfH)
        f.image:release()
    end
    savePng(path, out)
end

--- Screenshot a world-region. If x,y,w,h is nil, screenshots the whole screen (incl. UI).
--- Captured at the end of the current frame; blocks until the png is written.
---@param path string png file, relative to cwd
---@param x number? world-pixels, top-left
---@param y number?
---@param w number?
---@param h number?
function sandbox.screenshotRegion(path, x, y, w, h)
    assertInScript("screenshotRegion")
    if not x then
        local done = false
        love.graphics.captureScreenshot(function(imageData)
            savePng(path, imageData)
            done = true
        end)
        while not done do
            coroutine.yield()
        end
        return
    end
    screenshot(path, regionGetter(x, y, w, h))
end

--- Screenshot an entity: its image + SCREENSHOT_ENTITY_PADDING.
---@param path string png file, relative to cwd
---@param ent table entity (client-side)
function sandbox.screenshotEntity(path, ent)
    assertInScript("screenshotEntity")
    screenshot(path, entityGetter(ent))
end

--- Records a world-region: 16 screenshots, `timeStep` seconds apart, combined into a 4x4 grid png.
---@param path string png file, relative to cwd
---@param timeStep number seconds between frames
---@param x number world-pixels, top-left
---@param y number
---@param w number
---@param h number
function sandbox.recordRegion(path, timeStep, x, y, w, h)
    assertInScript("recordRegion")
    assert(x and y and w and h, "sandbox.recordRegion: needs a region")
    record(path, timeStep, regionGetter(x, y, w, h))
end

--- Records an entity, following it: 16 screenshots, `timeStep` seconds apart, combined into a 4x4 grid png.
---@param path string png file, relative to cwd
---@param timeStep number seconds between frames
---@param ent table entity (client-side)
function sandbox.recordEntity(path, timeStep, ent)
    assertInScript("recordEntity")
    record(path, timeStep, entityGetter(ent))
end

---@param dt number
function sandbox.update(dt)
    if not script then return end
    time = time + dt
    frame = frame + 1
    local msg = channelService.popSandboxResult()
    while msg do
        replies[msg[1]] = msg[2]
        msg = channelService.popSandboxResult()
    end
    if time >= timeoutAt and coroutine.status(script) == "suspended" then
        failScript(string.format(
            "sandbox: script timed out after %.1fs of game-time (see sandbox.setTimeout). Still blocked here:", time))
    end
    local i = 1
    while i <= #timers do
        local t = timers[i]
        if time >= t.time - 1e-6 then
            table.remove(timers, i)
            t.fn()
        else
            i = i + 1
        end
    end
    if coroutine.status(script) == "suspended" then
        resumeScript()
    end
end

return sandbox
