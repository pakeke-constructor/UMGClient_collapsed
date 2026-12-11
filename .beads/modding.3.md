# Unified user-mod registry (local + workshop)
status: closed
priority: 1
deps: modding.2
created: 2026-12-11 16:36

The Mods menu and the Play button need one list of "user mods" with metadata.

- One function (e.g. mods.get_user_mods()) returning entries like `{iden, source = "local"|"workshop", workshopId?, name, description, previewImagePath?, state = "ready"|"downloading"|"broken", error?}`.
- Sources: folders in `%APPDATA%/lootplot/mods/` (skip names starting with `_` or `.`, same as the current getModsInSaveDirectory in lootplot/states/menu.lua) plus mounted workshop items from modding.2.
- Builtin mods are never listed or toggled here.
- Metadata comes from umg_mod.json (add optional "name", "description"). A preview.png in the mod root is optional.
- Invalid umg_mod.json (bad json, unknown `uses`) -> state "broken" with an error string, not a crash.
- If a local mod and a workshop mod are the same mod (the modder has the dev copy plus a subscription), decide whether to prefer local or show both.

Files: src/common/mods/mods.lua, src/common/mods/mod_config.lua, lootplot/states/menu.lua.

Done (2026-12-11):
- `mods.get_user_mods()` (src/common/mods/mods.lua): local folders in `mods/` (skipping `_`/`.`) + `workshop.getItemStates()`, sorted by name. Entries: `{iden, source, workshopId?, modname?, name, description, previewImagePath?, state, error?}`. Doesn't call `workshop.scan()`; the caller does (MenuState:onEnter already does).
- Duplicates: a workshop item with the same modname as a local mod is hidden; the local dev copy wins. (ModLoader would otherwise pick the lowest iden, and `#` sorts before `/`, so the workshop copy would have won.) Downloading items have no modname yet, so they can't be deduped.
- `mod_config.get_mod_config_from_path` returns `config, err`: missing/invalid json, or `uses`/`needs` entries that don't resolve to an existing mod (now also dropped, not just unparseable ones). Warning-level log, since builtin lootplot.singleplayer has stale `uses` (lootplot.levels, lootplot.slots).
- Broken = bad/missing umg_mod.json, unknown uses/needs, modname taken by a builtin, or workshop mount failure (`workshop.lua` now reports `"broken"`).
- `startHost` uses the ready user mods (local + workshop) + "lootplot.s0.bundle". modding.5 still needs to filter by enabled state. Behaviour change: local folders without umg_mod.json are now broken and skipped (they used to load with an error log).
- Test: `.ex6/workspace/user_mods_test.lua`.
