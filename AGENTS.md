# lootplot

Released game, written in Lua on LÖVE (UMG engine). Written before AI.
Singleplayer, but uses a client-server setup: server runs in its own thread (`src/server/server_thread.lua`).
All game content lives in mods. The engine only provides the API.

Run: `love .` (or `r.bat`)

## Index
- `main.lua`: client entry. Globals are locked (undefined/new globals throw errors).
- `src/client/`: client. States (menu/ingame), session, UI, hosting, client API.
- `src/server/`: server thread, `ServerSession`, entity syncing, server API.
- `src/common/`: shared by client and server. `api/umg` (the `umg.*` API), `session/` (ModLoader, buses, Packer), `mods/` (mod config/ids/downloading), save, connection, constants.
- `lootplot/`: client-side menus/states/UI for the game (not a mod).
- `def/`: type definitions for the `umg`, client, and server APIs.
- `libs/`: third-party and utility libs.
- `ARCHITECTURE/`: old design notes. Might be out of date.

## builtin_mods/ (separate git repo)
Each mod is a folder with `umg_mod.json` (`uses` = dependencies) and `client/`, `server/`, `shared/` folders.
- Generic engine mods: `base`, `sync`, `rendering`, `ui`, `components`, `spatial`, `state`, `input`, etc.
- `lootplot`: core game API (Plot, PPos, pipeline, buses, components). Doesn't assume any game rules. See `lootplot/ARCHITECTURE.md`.
- `lootplot.singleplayer`: game rules (win condition, shop, base slots).
- `lootplot.s0`: main content. Items, slots, curses, trophies, etc. are in `entities/`.
- `lootplot.*` (others): rarities, curses, worldgen, unlocks, targets, backgrounds, compendium, etc.
- `*_tests`, `test`, `e2e`: tests.
