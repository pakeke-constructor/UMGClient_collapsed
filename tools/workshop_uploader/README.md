# Making a lootplot mod

A mod is a folder of Lua files and images. The quickest start is to copy `example_mod/` (next to this file). It adds one item, the Golden Clover.

## Folder layout

```
my_mod/
    umg_mod.json     -- required
    preview.png      -- optional. Shown in the Mods menu and on the Workshop (under 1MB)
    client/          -- lua files here only run on the client (rendering, UI, input)
    server/          -- lua files here only run on the server (game logic)
    shared/          -- lua files here run on both
    entities/        -- lua files run on both. Images/sounds in here are loaded too
    assets/          -- images (.png) and sounds (.wav, .mp3), loaded automatically
```

Load order: lua files in the root folder, then `client/` or `server/`, then `shared/`, then `entities/`. Files and folders starting with `_` are skipped.
The game runs a server and a client, even in singleplayer. Item/slot definitions must run on both sides, so put them in `entities/` or `shared/`.
Images are referenced by file name, without the extension: `entities/golden_clover.png` -> `image = "golden_clover"`. Use names that won't clash with other mods.
Inside a mod, `require` is relative to the mod's folder: `require("shared.helpers")`.

### umg_mod.json

```json
{
    "name": "Example Mod",
    "modname": "lootplot_example",
    "description": "Adds a Golden Clover item.",
    "type": "addon",
    "uses": ["lootplot.s0"]
}
```

- `name`, `description`: shown in the Mods menu and used as the Workshop title/description.
- `modname`: your namespace. Letters, digits, `_` and `.` only, and it must be unique. Everything you define has to be prefixed with it: `lp.defineItem("lootplot_example:golden_clover", ...)`. Don't change it after release, or saved runs lose your items.
- `uses`: the mods yours depends on. They load first. `lootplot.s0` is the main game content (and it pulls in `lootplot`, rarities, etc.). To depend on another Workshop mod, use `"#<workshop item id>"`.
- `workshopId`: written by the uploader the first time you upload. Keep it, because it's how later uploads update the same item.

## Testing locally

1. Put your mod folder in `%APPDATA%/lootplot/mods/<folder>`. The **Mods** menu has an **Open mods folder** button that opens it.
2. Start the game, open **Mods**, and check that your mod is listed and enabled. If `umg_mod.json` is broken, the mod is shown as broken with the reason.
3. Press **Play**. Enabled mods are loaded when the game starts.
4. After editing your mod, restart the game.

If you're also subscribed to your own mod on the Workshop, the local copy is used and the Workshop copy is hidden.

## Uploading to the Steam Workshop

The uploader is the LÖVE program in this folder. You need:
- LÖVE 12 (`lovec` is the console version, so you can see the output).
- Steam open and logged in to an account that owns lootplot.
- `luasteam.dll`, `steam_api64.dll` and `steam_appid.txt` in the folder you run it from.

```
lovec <path to workshop_uploader> <path to my_mod> --dry-run       (checks the folder, uploads nothing)
lovec <path to workshop_uploader> <path to my_mod> "First version"
```

The first upload creates the Workshop item, saves its id as `workshopId` in your `umg_mod.json`, and prints the item's page. New items are private. Set the visibility on that page when the mod is ready. If Steam asks you to, accept the Workshop legal agreement (the uploader prints the link).
Everything in the mod folder gets uploaded, so keep junk out of it.

### Updating

Run the same command again with a change note:

```
lovec <path to workshop_uploader> <path to my_mod> "Fixed the clover's price"
```

Because `workshopId` is set, this updates the existing item. Players get the update through Steam automatically.

## API reference

There's no separate API doc yet. These files are the reference:
- `lp` (the lootplot API: items, slots, plot, points/money, triggers): `builtin_mods/lootplot/shared/exports.lua`, `builtin_mods/lootplot/LOOTPLOT.md`.
- Item examples: `builtin_mods/lootplot.s0/entities/items/`. Most item properties (`basePointsGenerated`, `baseMoneyGenerated`, `triggers`, `rarity`, `shape`/`target`, `activateDescription`, `onActivate`...) are used there.
- `umg` (events, questions, entities): `def/umg.lua`. Core components/events: `builtin_mods/base/components.md`, `builtin_mods/base/events.md`.
- Builtin mods can't be uploaded, and a `modname` that matches a builtin mod is rejected.
