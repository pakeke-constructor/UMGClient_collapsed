---
name: sandbox
description: Boots a sandbox; use this whenever you want to test your changes in-game, or SEE the game (screenshots of entities/regions, recording animations as a 4x4 frame-grid).
---

## Sandbox (src/client/sandbox.lua, src/server/sandbox_server.lua)
Boot the game into a scratch test-script, to spawn things, click things, inspect state and read logs.
Write a script in `.ex6/workspace/`, then run from project root: `timeout 120 lovec . --sandbox .ex6/workspace/my_test.lua`
```lua
-- .ex6/workspace/my_test.lua (runs as a coroutine on the CLIENT main thread)
sandbox.setup(".ex6/workspace/my_test.log") -- fresh save, new run, plot synced + visible, start-of-run pipeline done. ~7-8s.
-- opts (all optional): sandbox.setup(logPath, {starterItem = "lootplot.s0:one_ball", difficulty = ..., background = ..., modlist = {"lootplot.s0.bundle"}})
local plot = lp.singleplayer.getRun():getPlot()
plot:foreachItem(function(ent, ppos)
    sandbox.log(ent:type(), ent.x, ent.y) -- like print, but also writes to the log. Tables are pretty-printed.
end)
local ball
plot:foreachItem(function(ent) if ent:type() == "lootplot.s0:one_ball" then ball = ent end end)
sandbox.screenshotEntity(".ex6/workspace/my_test.png", ball) -- blocks until the png is written; view it with read_image
sandbox.log(sandbox.srv([[
    local o = lp.singleplayer.getRun():getPlot():getOwnerEntity()
    return lp.getMoney(o), lp.getPoints(o), lp.getRound(o)
]])) -- "=> 10	0	-1"
-- the game quits when the script ends
```
- Script globals: `sandbox`, then lootplot.singleplayer's CLIENT env (`lp`, `umg`, `client`, `camera`, `rendering`, `state`...), then the engine's globals.
- The default starter (`lootplot.s0:one_ball`) starts at Round -1 on purpose.
- Blocking calls: `sandbox.setup`, `sandbox.wait(seconds)`, `sandbox.nextFrame()`, `sandbox.srv`, `sandbox.waitForPipeline`, `click/press/drag`, and all screenshot/record functions.
- `sandbox.waitUntil(fn, timeout)`: blocks until `fn()` is truthy. Returns true if OK, false if timed out. Idiom: `assert(sandbox.waitUntil(function() return x > 3 end, 5), "x never got above 3")`
- The script errors after 90s of game-time (watchdog, shows the line it's stuck on). Change it with `sandbox.setTimeout(seconds)`.
- Game-time is real dt (no fixed dt), so timings vary slightly between runs.
- `sandbox.log` lines are prefixed with `[f<frame> <time>s]`.
- `sandbox.after(seconds, fn)`: non-blocking callback, eg to poke state mid-recording. (`fn` can't block.)
- Each frame, the script resumes BEFORE the client updates.

## Server: sandbox.srv(code)
Game logic is server-authoritative; entities on the client are synced copies. To change state, use the server.
`sandbox.srv(code)` runs Lua on the SERVER thread (REPL-style: an expression returns its value), in lootplot.singleplayer's
SERVER env (`lp`, `umg`, `server`...), blocks, and returns a string: `"=> v1\tv2"`, `"=> (no value)"`, or `"ERROR: <traceback>"`. Log it.
- Each chunk is separate: locals don't carry over. Pass data in by string-formatting it into the code.
- Spawn an item (on a real slot; most plot positions are empty/locked):
```lua
local sx, sy
plot:foreachSlot(function(ent, ppos) if ent:type() == "lootplot.s0:slot" and not lp.posToItem(ppos) then sx, sy = ppos:getCoords() end end)
sandbox.log(sandbox.srv(([[lp.forceSpawnItem(lp.singleplayer.getRun():getPlot():getPPos(%d, %d),
    server.entities["lootplot.s0:golden_blocks"], lp.singleplayer.PLAYER_TEAM)]]):format(sx, sy))) -- "=> <ent: lootplot.s0:golden_blocks id=...>"
assert(sandbox.waitUntil(function() return lp.posToItem(plot:getPPos(sx, sy)) end, 5), "never synced")
```
  Also `lp.trySpawnItem`, `lp.tryActivateEntity(ent)`.
- Lookups: `plot:foreachItem(fn(ent, ppos))`, `plot:foreachSlot(...)`, `lp.posToItem(ppos)`, `lp.posToSlot(ppos)`, `lp.getPos(ent)`.
- The plot also contains an invisible `lootplot.s0.worldgen:basic_worldgen` item: filter by `ent:type()`.
- Starting slots: pulse_button_slot, reroll_button_slot, simple_next_level_button_slot, shop_slot x3, food_shop_slot x2, sell_slot, slot x9, and many `lootplot.unlocks:locked_slot`.
- Spawned entities take a few frames to sync to the client. Before screenshotting them, `sandbox.waitUntil(...)` until the client sees them (eg `lp.posToItem(ppos)` on the client).

## Input
Spoofed input (the real mouse/keyboard are ignored): `setMouse(x,y)` (screen px), `setMouseWorld(x,y)`, `mouseDown/mouseUp(btn?)`, `keyDown/keyUp(key)`. Blocking: `click(btn?)`, `press(key)`, `drag(x,y,seconds,btn?)`.
- Click an entity: `sandbox.setMouseWorld(ent.x, ent.y); sandbox.click()`. No wait needed.
- Selecting an item shows its tooltip. Click an item, then an empty slot, to move it.
- IMPORTANT: after anything that starts the pipeline (pulse button, activations, reroll, next-level), call `sandbox.waitForPipeline()` before the next click.
  While the pipeline runs, the server SILENTLY ignores player actions.
```lua
sandbox.setup(".ex6/workspace/reroll.log")
local plot = lp.singleplayer.getRun():getPlot()
local reroll
plot:foreachSlot(function(ent) if ent:type() == "lootplot.s0:reroll_button_slot" then reroll = ent end end)
sandbox.setMouseWorld(reroll.x, reroll.y)
sandbox.click()
sandbox.waitForPipeline()
sandbox.log(sandbox.srv("return lp.getMoney(lp.singleplayer.getRun():getPlot():getOwnerEntity())")) -- "=> 8" (reroll costs $2)
```

## Logs, errors, save-data
- The log gets `sandbox.log`, `log.*` output from client AND server, and errors. It's noisy (eg base-price warnings):
  grep `^\[f` for sandbox.log lines, `^ERROR` for errors.
- On error (or watchdog timeout), a crash report (stack, source lines, locals + upvalues per frame) goes to the log, and the game exits with code 1 (no blocking error-screen).
- `localization.lua: Couldn't find en.json` on stdout is harmless.
- Each run uses a throwaway save identity (`lootplot_sandbox/run_*`), deleted on quit. The player's real save/settings are never touched. Runs can go in parallel.
- Audio is muted.

# Screenshots & recordings
Output is a png; view it with `read_image`.

## Which tool to use?

1. **No visuals needed?** (money, points, positions, which items exist, "did X happen") -> DON'T screenshot. Use `sandbox.log(...)` / `sandbox.srv(...)`. It's cheaper and exact.
2. **Static visuals?** (layout, a sprite, tooltips, UI, colors) -> **screenshot**.
3. **Motion / anything over time?** (animations, juice, tweens, particles, activation bounces) -> **record**.

**ALWAYS prefer `screenshotEntity` / `recordEntity` over `screenshotRegion` / `recordRegion`.**
Entities are way easier to track, and the crop stays focused on the entity, even while it moves.
Use `screenshotRegion(path)` (no region) for the whole screen incl. UI/tooltips.

## API

```lua
sandbox.screenshotEntity(path, ent)               -- the entity's image + 3px padding (SCREENSHOT_ENTITY_PADDING)
sandbox.screenshotRegion(path, x, y, w, h)        -- a world-region. If x,y,w,h is nil: screenshots the whole screen (incl. UI).
sandbox.recordEntity(path, time_step, ent)        -- 16 frames, time_step seconds apart, following the entity
sandbox.recordRegion(path, time_step, x, y, w, h) -- 16 frames, time_step seconds apart, of a fixed world-region
```

- `ent` must be a CLIENT-side entity (eg from `plot:foreachItem` in the script).
- `x, y, w, h` are in **WORLD-pixels** (same units as `ent.x`, `ent.y`), `x,y` = top-left corner. NOT screen-pixels.
- Entity crops are the entity's image (16x16 if it has none), centered on `ent.x, ent.y - ent.z/2`, plus 3px padding.
- Captures happen at the **end of the current frame**, so the image shows exactly what was drawn that frame.
- All of these **block** the script until the png is written. (`record*` blocks for `15 * time_step` seconds.)
  To change things mid-recording, schedule it beforehand with `sandbox.after(seconds, fn)`.
- Output is upscaled (nearest-neighbour, integer factor) so small things are readable. Pixel-art stays crisp.

## Reading a recording: READ IT LIKE A BOOK

A recording is ONE png containing a 4x4 grid of frames, separated by magenta lines:

```
 1  2  3  4      <- first row: frames 1..4 (left -> right)
 5  6  7  8      <- then the next row
 9 10 11 12
13 14 15 16      <- frame 16 is the last frame
```

- Frame 1 is the top-left. Read left->right, then go down a row. Frame 16 is the bottom-right.
- Frame `i` is captured `(i-1) * time_step` seconds after you call `record*`.
  So `time_step = 0.1` covers 1.5 seconds (frames at 0.0, 0.1, ..., 1.5s).
- `recordEntity`: every cell is centered on the entity, so the entity stays put and **the background moves instead**.
  Cells are all the same size: big enough to fit the largest frame (eg if the entity grows mid-animation).
- `recordRegion`: the cells show the same fixed world-region every frame; things move across it.
- Areas outside the screen are black.

## Choosing time_step

- Total span = `15 * time_step`. Pick it so the whole animation fits: eg a 0.4s bounce -> `time_step = 0.03`.
- Frames snap to real game-frames, so `time_step` below ~0.017 gives duplicate frames.

## Example

```lua
sandbox.setup(".ex6/workspace/anim_test.log")
local plot = lp.singleplayer.getRun():getPlot()
local ball, pulse
plot:foreachItem(function(ent) if ent:type() == "lootplot.s0:one_ball" then ball = ent end end)
plot:foreachSlot(function(ent) if ent:type() == "lootplot.s0:pulse_button_slot" then pulse = ent end end)

sandbox.screenshotEntity(".ex6/workspace/ball.png", ball)             -- static look
sandbox.setMouseWorld(pulse.x, pulse.y)
sandbox.click()                                                       -- activates the plot
sandbox.recordEntity(".ex6/workspace/ball_anim.png", 0.05, ball)      -- 0.75s of activation
sandbox.waitForPipeline()
sandbox.log(sandbox.srv("local o = lp.singleplayer.getRun():getPlot():getOwnerEntity(); return lp.getMoney(o), lp.getRound(o)"))
-- "=> 22	0": the pulse button activates everything, then ends the round (points reset, money gets income)
-- the game quits when the script ends
```
Then: `read_image(".ex6/workspace/ball_anim.png")`, and read the frames like a book.
