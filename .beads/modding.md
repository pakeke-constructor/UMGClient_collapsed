# Steam Workshop modding for lootplot
status: open
priority: 1
created: 2026-12-11 16:36

User: "implement modding for lootplot, using steam's service." Built-in mods must stay identical; this is for users.
User scope decisions (2026-12-11):
- In-game mods menu to enable/disable mods. That's the only in-game mod UI, plus a button that links to the Steam Workshop (maybe replacing the Wishlist button).
- Ship a separate uploader script. No in-game publishing.
- "The old mod-downloader and mod-identifiers stuff is REALLY old code. Throw it all out."
- No in-game workshop browser. Users subscribe on the Steam workshop page and Steam downloads the items.

Findings:
- Steam works from this machine: appid 3057190, luasteam.init() ok, 0 subscribed items. Smoke test: `.ex6/workspace/steamtest/` (copy dlls + steam_appid.txt, run `C:/_PROGRAMMING/LOVE/LOVE12/lovec .`).
- luasteam.UGC has: addDependency, createItem, getItemInstallInfo, getItemState, getItemUpdateProgress, getNumSubscribedItems, getSubscribedItems, removeDependency, setItemContent/Description/Preview/Title, startItemUpdate, submitItemUpdate, subscribeItem, unsubscribeItem, start/stopPlaytimeTracking. It does NOT have downloadItem, setItemTags, setItemVisibility, UGC queries, or the ItemInstalled callback. luasteam.friends.activateGameOverlayToWebPage exists.
- LOVE 12 has `love.filesystem.mountFullPath(path, mountpoint, "read")`, verified working. Workshop folders can be mounted into the VFS, so the existing loader (which only supports VFS paths; FSysObj errors on non-local paths) works unchanged.
- Local user mods already work: lootplot/states/menu.lua `getModsInSaveDirectory()` loads every folder in `%APPDATA%/lootplot/mods/` + "lootplot.s0.bundle".

Rough order: 1 -> 2 -> 3 -> 4/5 -> 8 -> 6/7 -> 16. 9, 10, 11, 12, 13 can be done in parallel.

## Notes
- 2026-12-12: User changed scope: "add an `upload mod` panel in the UI". Mods menu rows (local, working mods, Steam connected) now have an Upload button -> lootplot/states/UploadModState.lua (change note, progress, item page link). Logic: src/common/mods/workshop_upload.lua (same rules as tools/workshop_uploader, which is kept). client.lua now calls luasteam.update() every frame (Steam callbacks never ran in-game before).
