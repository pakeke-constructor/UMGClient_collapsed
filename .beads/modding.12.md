# Mod sandbox security audit
status: open
priority: 2
created: 2026-12-11 16:36

Up to now only the devs (plus a few local modders) ran mod code. With the Workshop, players will run strangers' Lua with one click. Check what a mod can reach.

- The env is built in src/common/api/_G.lua, src/client/api/_G.lua, src/server/api (curated os, debug, string, love.*, etc). List everything exposed and look for escapes: io, os.execute/remove/rename, loadstring/load with a custom env, debug.getupvalue/setfenv/getfenv, require of arbitrary engine modules, love.filesystem write outside the mod's save dir, love.system.openURL, luasteam/ffi access, string.dump, metatable tricks on shared tables.
- Fix the easy holes. Write down accepted risks (Steam's Workshop TOS covers some of it, and most games accept "mods are code").
