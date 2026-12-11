# End-to-end test with real Steam workshop item
status: open
priority: 2
created: 2026-12-11 16:36

Final check against real Steam. Most of it passed on 2026-12-11 (upload, auto-download on subscribe, workshop mod in Mods list + in game, disable -> not loaded, update picked up, unsubscribe -> gone, no crash).
Item 3854246555 = the public example mod (same content as tools/workshop_uploader/example_mod). Dev account subscribed. Its umg_mod.json copy (with workshopId) is .ex6/workspace/e2e/example_mod.
Scratch tool: `lovec .ex6/workspace/e2e/steamctl <sub|unsub|state|dl> 3854246555` from repo root. Sandbox scripts: .ex6/workspace/e2e/ws_*.lua.
Remaining (needs the real menu/save, the sandbox uses a throwaway save per run):
1. Real game: start a run with the mod enabled, quit, disable it in the Mods menu, Continue: shows the "Can't continue: this run used mods..." dialog (modding.7). Re-enable: continue works.
2. Launch with Steam closed: builtin + local mods still work.

## Notes
- 2026-12-12: Item 3854246555 was REMOVED by Steam moderation ("violates Steam Community & Content Guidelines", only visible to uploader). Updates now fail with EResult 9 (workshop_log.txt: "Getting Workshop info ... failed : File Not Found"), from both the standalone uploader and the in-game panel. Needs a new example item (or an appeal); the in-game panel's successful-upload path is untested because of this.
