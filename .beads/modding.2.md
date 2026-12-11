# Mount installed workshop items into LOVE VFS
status: open
priority: 1
deps: modding.1
created: 2026-12-11 16:36

Subscribed workshop mods live in steam's folder (outside LOVE's VFS). The loader (LObj/FSysObj/load_tree) only reads VFS paths, so mount each item read-only and treat it like any other mod folder.

- On client boot (after luasteam init): for each id in luasteam.UGC.getSubscribedItems(), check getItemState(id).installed, then `ok, size, path = getItemInstallInfo(id)`, then `love.filesystem.mountFullPath(path, "workshop/"..tostring(id), "read")`.
- Pick an identifier for workshop mods, e.g. `#<id>` -> path `workshop/<id>/`. Wire it into mod_identifiers.get_path / parse.
- Mods with needsUpdate/downloading set: skip them for now and expose their state so the Mods menu can show "downloading". luasteam has no downloadItem; Steam downloads subscribed items itself.
- Re-scan when the main menu / Mods menu opens so mid-session subscriptions show up (unmount + remount if the path changes).
- Verify that the server thread (src/server/server_thread.lua) sees the mounts. PhysFS should be process-global; test it. If not, pass mount paths through launchOptions and mount in the thread.
- The mod's modname comes from the folder name today (mods.get_basic_mod_info). For workshop items the folder name is the id. Decide how modname/namespace is derived (e.g. a "name" field in umg_mod.json) and handle collisions with builtin/local mod names.
- If steam isn't connected, there are no workshop mods. Local mods still work.

Files: src/common/misc/luasteam.lua, src/common/mods/mod_identifiers.lua, src/common/mods/mods.lua, src/common/session/ModLoader/ModLoader.lua.
