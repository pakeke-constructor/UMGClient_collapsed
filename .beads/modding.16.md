# End-to-end test with real Steam workshop item
status: parked
priority: 2
deps: modding.5 modding.8 modding.10 modding.11 modding.14
created: 2026-12-11 16:36

Final check against real Steam (the user's Steam account is open on this machine).
1. Upload the example mod (modding.14) with the uploader. Keep it private/hidden if possible. Item 3854246555 already exists (private, empty); its umg_mod.json copy with the workshopId is in .ex6/workspace/e2e/example_mod.
2. Subscribe (on the web page, or with luasteam.UGC.subscribeItem in a scratch script). Wait for getItemState().installed.
3. Launch the game: the mod shows in the Mods menu as workshop, Play, the item exists in game.
4. Disable it in the Mods menu, Play: not loaded. The save from step 3 is handled (modding.7).
5. Upload an update, check the game picks up the new version.
6. Unsubscribe, check that nothing crashes and the mod disappears.
7. Launch with Steam closed: builtin + local mods still work.
Clean up the test item afterwards (or keep it as the official sample).
