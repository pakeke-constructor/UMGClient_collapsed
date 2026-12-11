

# mods API:
Allows client to query existing mods,
and obtain information about them.

This is NOT related to loading mods!!!
It's moreso related to the config, identifiers, and paths.



See `mods.lua` for the rest of the API



# types of mods:
There are 3 types of mods:
- Base mods:
- Playable mods
- Addon mods

See `_mod_types.md`




# Mod storage types:
- Mods stored in `%APPDATA%/mods/`, are "local" mods
- Mods shipped with UMGClient are "builtin" mods
- Subscribed steam workshop items are "workshop" mods. `workshop.lua` mounts them (read-only) at `workshop/<id>/` in the love VFS.




# Mod identifiers:
Mod identifiers are stored inside `mod_config.uses` and `mod_config.needs`.
There are 3 types:
```json
"/base" // locally installed mod (ie. %appdata%)

"@items"  // builtin mod, built-in to the UMG client.

"#123456" // steam workshop item, by item id
```

If a prefix isn't specified:
```json
"hello"
// checks for `@hello` first (a local mod can never shadow a builtin)
// then, checks for `/hello`
```



# Mod names:
A mod's modname (namespace) is its folder name, unless `umg_mod.json` sets `"modname"`.
Workshop folders are named by item id, so workshop mods should set `"modname"`.
A user mod whose modname (from `"modname"` or its folder name) names a builtin mod is rejected (the mod is not loaded).
Otherwise, if two mods in a modlist share a modname, the ModLoader only loads the one with the lowest mod identifier (and logs an error).



# User mods:
`mods.get_user_mods()` lists local + workshop mods (never builtins), with metadata for the mods menu:
- `umg_mod.json` can set optional `"name"` and `"description"` (display only).
- `preview.png` in the mod root is optional.
- Missing/invalid `umg_mod.json`, unknown mods in `uses`/`needs`, or a modname taken by a builtin -> `state = "broken"` with an `error` string.
- If a workshop item has the same modname as a local mod (a modder's dev copy + subscription), the local mod is used and the workshop item is hidden.

`mods.isEnabled(iden)` / `mods.setEnabled(iden, bool)` persist the user's choice to `mod_settings.json` in the save dir (`{"disabled": {[iden]: true}}`).
Only disabled mods are stored, so new mods are enabled by default. Disabled mods aren't put in the modlist when hosting.

Loading a modlist with a dependency cycle errors with `Circular mod dependency: a uses b uses a`.




# mod environments:

Each mod has a private `setfenv` environment. 
However, most objects and functions across the environment are shared- 
For example, `on` and `call` functions are shared across mods.

The reason this is done is so each mod can have it's own unique `require`
function, so we can require files from the base directory.




