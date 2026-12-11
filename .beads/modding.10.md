# Standalone workshop uploader script
status: open
priority: 2
created: 2026-12-11 16:36

User: "Ship a separate uploader script". No in-game publishing.

Approach: a tiny LOVE app (e.g. tools/workshop_uploader/main.lua, run with `lovec tools/workshop_uploader <mod_folder>`). It reuses luasteam.dll + steam_appid.txt. luasteam already has createItem/startItemUpdate/setItemContent/Title/Description/Preview/submitItemUpdate/getItemUpdateProgress. The old src/common/ugc_handler/publisher.lua shows the call sequence; grab it before modding.1 deletes it.
Alternative: steamcmd `workshop_build_item` with a .vdf. No code, but modders need steamcmd + login. Pick whichever is simpler for modders.

- First upload: createItem -> write the returned id back into the mod folder (e.g. "workshopId" in umg_mod.json) so later runs update instead of creating a new item.
- Title/description from umg_mod.json, preview.png from the mod root, change note from a CLI arg.
- Validate before upload: umg_mod.json parses, required fields exist, the folder isn't a builtin mod.
- Handle userNeedsToAcceptWorkshopLegalAgreement: print the legal agreement URL.
- Visibility/tags can't be set (luasteam lacks setItemVisibility/setItemTags). Find out what visibility createItem defaults to and tell the modder to change it on the item page. Or extend luasteam if that turns out important.
- Print progress (getItemUpdateProgress) and the final item URL.
- Must run on the developer's machine with Steam open, logged in, and owning the game.
