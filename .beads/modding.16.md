# End-to-end test with real Steam workshop item
status: open
priority: 2
created: 2026-12-11 16:36

Final check against real Steam. Most of it passed on 2026-12-11 (upload, auto-download on subscribe, workshop mod in Mods list + in game, disable -> not loaded, update picked up, unsubscribe -> gone, no crash).
Item 3854246555 (private, dev account subscribed). Its umg_mod.json copy (with workshopId) is .ex6/workspace/e2e/example_mod (currently basePointsGenerated = 15, the repo example has 10).
Scratch tool: `lovec .ex6/workspace/e2e/steamctl <sub|unsub|state|dl> 3854246555` from repo root. Sandbox scripts: .ex6/workspace/e2e/ws_*.lua.
Remaining (needs the real menu/save, the sandbox uses a throwaway save per run):
1. Real game: start a run with the mod enabled, quit, disable it in the Mods menu, Continue: shows the "Can't continue: this run used mods..." dialog (modding.7). Re-enable: continue works.
2. Launch with Steam closed: builtin + local mods still work.
3. Decide: keep 3854246555 as the official sample (re-upload from tools/workshop_uploader/example_mod with the id) or delete it.
