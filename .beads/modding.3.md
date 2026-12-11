# Unified user-mod registry (local + workshop)
status: open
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
