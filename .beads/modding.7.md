# Run-save compatibility when modlist changes
status: open
priority: 2
deps: modding.5
created: 2026-12-11 16:36

lootplot uses one persistent save ("save1", lootplot/states/menu.lua PERSISTENT_SAVE_NAME). If a run was saved with mod X (its items are on the plot) and X is then disabled or unsubscribed, loading the run will reference entity types that don't exist.

- Find out what happens today when a saved run contains an unknown etype (Packer/ deserialization, lootplot.singleplayer run loading). Crash? Silently dropped?
- Store the user-mod list with the run save. On load, if it differs: drop the in-progress run (keep unlocks/progress), or warn and let the player choose. Don't silently crash.
- Unlocks/stats from modded items (lootplot.unlocks) shouldn't break when the mod disappears.

Files: src/common/save/save_service.lua, src/server/session/ServerSession.lua, builtin_mods/lootplot.singleplayer, builtin_mods/lootplot.unlocks.
