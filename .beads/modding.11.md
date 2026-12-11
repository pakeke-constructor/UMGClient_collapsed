# Steamworks partner config for Workshop (manual)
status: parked
priority: 1
created: 2026-12-11 16:36

Human task in the Steamworks partner site for app 3057190. Code can't do it, but nothing works end-to-end without it.
Workshop itself is live (https://steamcommunity.com/app/3057190/workshop/ loads, createItem works).
Remaining:
- Application > Steam Workshop: tick "Enable ISteamUGC for file transfer". Set a Steam Cloud byte/file quota if none is set.
- Publish the Steamworks changes.
- Then check: `lovec tools/workshop_uploader .ex6/workspace/e2e/example_mod "First version"` (run from repo root) gets past submitItemUpdate.

## Notes
- 2026-12-11 20:50: createItem ok (item 3854246555, private, no content yet). submitItemUpdate fails with EResult 8 (InvalidParam), also without preview.png, appid is correct. Per Steam docs that means ISteamUGC isn't enabled for the app.
