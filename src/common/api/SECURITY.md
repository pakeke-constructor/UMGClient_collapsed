# Mod sandbox: security notes

Workshop mods are untrusted Lua. This file covers the sandbox model, the risks we accept, and the rules for adding API.

## Sandbox model
- The env is built in `src/common/api/_G.lua`, `src/client/api/_G.lua` and `src/server/api/_G.lua`. Those files are the source of truth for what mods can reach.
  The env's metatable `__index`es `modLoader.globals` (the `umg.expose`d tables, shared by all mods).
- Mod files are loaded with `loadstring(src, name, "t")` (text only, no bytecode) and `setfenv`'d to the mod env.
  Mods can't get `setfenv`/`getfenv`/`load`/`dofile`/`io`/`package`/`jit`/`ffi`/`luasteam`/`love.thread`/`love.event`, or the real `love.filesystem`/`os`/`debug`.
- `require` only loads `.lua` files inside the mod's own folder (dots become slashes, so `..` is impossible), plus the preloaded `love`, `utf8`, `bit`, `json`.
- All file access goes through `FSysObj`, which prefixes the mod's folder (or its save folder). PhysFS rejects `..`, `:` and `\`.
  Only `client/server.getSaveFilesystem()` can write, and only inside the mod's own save folder.
- `getmetatable` only works on tables. Engine-wide patches (string metatable, `string.dump`, `ImageData:encode` to file) live in `src/common/misc/sandbox.lua`.
- There's no network access. Mods can't open URLs, read the clipboard, record the microphone, or open file pickers.

## Accepted risks ("mods are code")
- **Clipboard overwrite**: `setClipboardText` is kept (useful for "copy seed").
- **Achievements**: `umg.achievements.unlockAchievement` can unlock any Steam achievement. This is cheating, not a security issue.
- **Analytics spam**: `umg.analytics.collect` sends JSON to our analytics backend.
- **Denial of service / griefing**: infinite loops, huge allocations (`love.data.newByteData`), filling the disk via the save filesystem, `love.window` (close, resize, message boxes), `server.shutdown`, crashing Box2D/LÖVE with bad arguments.
- **Mod-vs-mod tampering**: mods share `umg.expose`d tables, entities, the event buses, and the methods tables of LÖVE types (`obj.__index`). `rawset` bypasses read-only proxies.
  Everything runs in one process, so real isolation between mods isn't possible.
- **cdata pointers**: `Data:getFFIPointer()` returns a `void*` cdata. Without `ffi` it can't be dereferenced or used for arithmetic.
- **Native crashes**: bugs in LÖVE/LuaJIT/Box2D/drivers reachable through the exposed API (eg malformed images/fonts/shaders).
- Steam's Workshop TOS and the subscribe-to-install flow cover the rest: players choose which mods to run.

## When adding API
- Never expose a function that takes a path without routing it through the mod's `fsysObj`.
- Never expose engine tables directly. Copy the whitelisted fields (a shared table can be mutated by every mod).
- Prefer whitelists. If you copy a whole `love.*` module with `pairs`, new LÖVE versions can add unsafe functions (eg `love.window.showFileDialog`); strip those.
- Check LÖVE objects returned to mods for methods that touch files/the OS/devices (they're reachable via `obj.method`).
- Don't expose anything that reads private data (clipboard, mic, files outside the mod) or leaves the machine (URLs, sockets).
