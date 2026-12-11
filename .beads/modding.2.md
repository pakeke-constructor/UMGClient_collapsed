# Mount installed workshop items into LOVE VFS
status: closed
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

Done (2026-12-11):
- `src/common/mods/workshop.lua`: `scan()` mounts ready items at `workshop/<id>/` (constants.WORKSHOP_MOD_PATH), unmounts unsubscribed / downloading / moved ones. `getItemStates()` -> `[id] = "ready"|"downloading"`. Called on client boot (client.lua) and MenuState:onEnter. The Mods menu (modding.8) should call `scan()` too.
- luasteam: `getItemState` returns nil for state "none", otherwise a flags table (installed, needsUpdate, downloading, downloadPending, ...). `getItemInstallInfo` returns `false` or `true, size, folder, timestamp`.
- Identifier `#<id>`. All mod paths are VFS paths now, so `is_local` was removed (mod_identifiers, mod_config, mods, ModLoader, LObj, FSysObj).
- PhysFS mounts are process-global: verified that a thread started after `mountFullPath` sees them (`.ex6/workspace/mounttest/`). The server thread needs nothing extra.
- Modname: umg_mod.json `"modname"` field (pattern `^[%w_%.]+$`), defaulting to the folder name. That applies to all mods; builtins don't set it. `"modname"` instead of `"name"` because modding.3 wants `"name"` as the display name. A modname that names a builtin mod is rejected (mod not loaded). Other duplicates: ModLoader loads only the lowest mod_iden, because topo order differs between client and server, so "first loaded wins" made the two sides disagree.
- Tests: `.ex6/workspace/workshop_test.lua`, `workshop_dup_test.lua` (fake luasteam.UGC + `fake_ws/`). `sandbox.setup` gained `opts.modlist`.
