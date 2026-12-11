# Delete old mod-downloader/UGC/identifier code
status: closed
priority: 1
created: 2026-12-11 16:36

User: "the old mod-downloader and mod-identifiers stuff is REALLY old code. throw it all out." Clear the ground before adding workshop support. Built-in mod loading must behave exactly as it does now.

Delete:
- src/common/ugc_handler/ (ugch, publisher, versioning, ugc_info, ugc.md). The publisher's luasteam call sequence can serve as a reference for modding.10, so copy what's useful before deleting.
- src/common/mods/mod_downloader.lua, generate_mod_folder.lua, mod_objects.lua (check that nothing uses it first).
- assets/mod_identifiers/ (HARDCODED_MOD_IDENTIFIERS.json + md).
- ModStruct:get_mod_to_download / is_mod_and_deps_ready, LaunchOptions.modstruct (if unused).
- constants: UGC_CONFIG_FILE, IMAGE_PREVIEW_FILES/VIEWABLE_IMAGE_PREVIEW_FILES, MOD_STORAGE_TYPES "downloaded" (if unused).
- Old docs: src/common/mods/_mods.md sections on steam ids / "name:id" identifiers.
- Probably also the old UMG menu src/client/state/menu/ (host/join/create). Lootplot boots via constants.CUSTOM_BOOT_STATE = "lootplot.states.menu". Verify it's dead first.

Simplify src/common/mods/mod_identifiers.lua to `@builtin` and `/local` only (modding.2 adds workshop). Drop the ugch.check_id branches, the "name:id" parsing, and the hardcoded ids.
mods.mod_is_ready becomes trivially true or gets removed.

Verify: `love .` -> Play. Same mods load in the same topo order (compare the "Loading mod:" log lines before/after).
