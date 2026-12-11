# Graceful failure when a user mod errors on load
status: open
priority: 2
deps: modding.5
created: 2026-12-11 16:36

User mods will break: bad Lua, API changes after game updates, missing deps. Today a load error kills the game (client and server thread). Players need a way out without manually deleting files.

- Catch errors while loading user mods (LObj:loadMod / ModLoader.loadMod, both sides) and report which mod failed + the error.
- Simplest robust flow: error screen "Mod X failed to load: <err>" with [Disable mod & return to menu]. That calls setEnabled(iden, false) from modding.4. Partial loading inside one session is not worth supporting.
- Also cover runtime errors from mod code mid-run, at minimum in the crash handler (`love.errorhandler`): list the active user mods so players and devs know mods were involved.
- Builtin mod errors must keep the current behaviour.
