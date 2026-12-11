# Modder docs + example mod
status: open
priority: 2
deps: modding.10
created: 2026-12-11 16:36

Users need to know how to make a mod.
- Short guide (ship it in the repo/uploader folder and/or as a Steam guide): folder layout (umg_mod.json with `uses: ["lootplot.s0"]` etc., client/server/shared/entities/assets), how to test locally in `%APPDATA%/lootplot/mods/<name>`, how to upload with the uploader, how to update.
- Example mod: adds one item via lp.defineItem with its own namespace. Base it on builtin_mods/mod_skeleton.
- Point to the API surface: lp (builtin_mods/lootplot/shared/exports.lua, LOOTPLOT.md), umg (def/umg.lua).
- Optionally upload the example to the Workshop as an official sample.
