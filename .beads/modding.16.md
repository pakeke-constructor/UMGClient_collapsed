# End-to-end test with real Steam workshop item
status: open
priority: 2
created: 2026-12-11 16:36

Final check against real Steam (the user's Steam account is open on this machine).
Item 3854246555 is uploaded (private, owner = dev account); its umg_mod.json copy (with workshopId) is .ex6/workspace/e2e/example_mod. Account is subscribed.
Scratch tool: `lovec .ex6/workspace/e2e/steamctl <sub|unsub|state|dl> 3854246555` from repo root (dl = ISteamUGC::DownloadItem via FFI, luasteam lacks it).
1. Get Steam to install the item (getItemState().installed).
2. Launch the game: the mod shows in the Mods menu as workshop, Play, the item exists in game.
3. Disable it in the Mods menu, Play: not loaded. The save from step 2 is handled (modding.7).
4. Upload an update, check the game picks up the new version.
5. Unsubscribe, check that nothing crashes and the mod disappears.
6. Launch with Steam closed: builtin + local mods still work.

## Notes
- 2026-12-11 21:00: Upload works only after restarting Steam (before: "no workshop depot found" in workshop_log, EResult 8).
  Download is BLOCKED: Steam\logs\workshop_log.txt says "No workshop depot defined, skipping non-legacy item 3854246555" (both on auto-download and on DownloadItem). The Steam client's app info for 3057190 apparently has no workshop depot on the download side. Check Steamworks: the workshop depot must be in the app's published depot config (and maybe in the public branch / a published build). Then restart Steam and run `steamctl dl`.
