# lootplot

Released game, written in Lua on LÖVE (UMG engine). Written before AI.
Singleplayer, but uses a client-server setup: the server runs in its own thread (`src/server/server_thread.lua`) and talks to the client over a connection.
All game content lives in mods. The engine only provides the API and the mod loader.

Run: `love .` (or `r.bat`)

## Engine (src/)
- `main.lua`: client entry. Globals are locked (undefined/new globals throw errors). Sets `CLIENT_SIDE`/`SERVER_SIDE`.
- `src/client/`
  - `client.lua`, `run.lua`: client boot and main loop.
  - `hoster.lua`: starts the local server thread.
  - `state/`: client state machine (menu, setup, ingame).
  - `session/IngameSession.lua`: client-side game session.
  - `api/`: the sandboxed env exposed to mods on the client (`client.*`, graphics, audio, input...).
  - `ui/`: engine UI elements/styles.
- `src/server/`
  - `server_thread.lua`: server thread entry.
  - `session/ServerSession.lua`: server-side game session. `EntitySyncer.lua` syncs entities to the client.
  - `api/`: the sandboxed env exposed to mods on the server (`server.*`).
- `src/common/`: shared by client and server.
  - `api/umg/umg.lua`: the `umg.*` API (`defineEntityType`, `defineEvent`/`call`/`on`, `defineQuestion`/`ask`/`answer`, `expose`, ...).
  - `session/UMGSession.lua`: engine context. Holds `cy/` (ECS world), `buses/` (EventBus, QuestionBus), `Packer/` (serialization).
  - `session/ModLoader/`: loads mods (`LObj.lua` does the per-mod loading).
  - `mods/`: mod config, identifiers, storage types, downloading. See `_mods.md`, `_mod_types.md`.
  - `connection/`: client-server networking.
  - `save/`: save service.
  - `constants.lua`, `globals.lua`: shared constants/globals.
- `lootplot/`: game-specific menus/states/UI (main menu, settings, credits). Not a mod.
- `def/`: type definitions for the `umg`, client, and server APIs.
- `libs/`: third-party and utility libs (LUI, Slab, kirigami, binser, json...).
- `ARCHITECTURE/`: design notes (sessions, API, setup). `SESSIONS.md` is a good overview. Some notes are from an old refactor and might be out of date.

## Mods (builtin_mods/, separate git repo)
Mod layout:
- `umg_mod.json`: `uses` = dependencies (loaded first), `needs` = addon requirements.
- Load order: root `.lua` files, then `client/` OR `server/` (depending on the side), then `shared/`, then `entities/` (lua + assets).
- `assets/`: images/sounds, auto-loaded.
- Each mod has its own sandboxed env. `require` is relative to the mod root (eg `require("shared.constants")`).
- `client`/`server` globals are only set on their own side (eg `if client then ... end`).
- Mods share APIs with `umg.expose("name", tbl)` (eg `lootplot` exposes `lp`).

Mod types (`src/common/mods/_mod_types.md`): base (toolkit), playable (a game), addon.

Generic engine mods:
- `base`: core components/events. See `base/components.md`, `base/events.md`.
- `sync`: client/server entity and event syncing.
- `rendering`, `ui`, `audio`, `sound`, `juice`, `text`, `localization`.
- `components`, `properties`, `reducers`, `typecheck`, `state`, `scheduling`.
- `spatial`, `physics`, `input`, `control`, `clickables`, `hoverables`, etc.

Game mods:
- `lootplot`: core game API (exposed as `lp`). Plot, PPos (plot position), slots/items, attributes (points/money/level/round), pipeline/queue, triggers. Doesn't assume any game rules. See `lootplot/ARCHITECTURE.md`, `lootplot/LOOTPLOT.md`, `lootplot/shared/exports.lua`.
- `lootplot.singleplayer`: game rules (win condition, shop, base slots).
- `lootplot.s0`: main content. `entities/` has items, slots, curses, trophies, starting items, tutorial, etc. Items are defined with `lp.defineItem("lootplot.s0:<id>", {...})`.
- `lootplot.*` (others): rarities, curses, worldgen, unlocks, targets, backgrounds, compendium, augments, sound, juice.
- `mod_skeleton`: template for a new mod.
- `*_tests`, `test`, `e2e`: tests.

<tools-for-agents>
- sandbox: boots the game for testing, screenshots and recordings. Load the `sandbox` skill.
</tools-for-agents>
