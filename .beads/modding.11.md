# Steamworks partner config for Workshop (manual)
status: parked
priority: 1
created: 2026-12-11 16:36

Human task in the Steamworks partner site for app 3057190. Code can't do it, but nothing works end-to-end without it.
- Enable Steam Workshop (Application > Steam Workshop), "ready-to-use items" type. Set a UGC quota under Steam Cloud if required.
- Set Workshop visibility to public (it starts hidden/dev-only).
- Optionally define tags (luasteam can't set tags anyway, see modding.10).
- Publish the Steamworks changes.
- Then check: the createItem call in the uploader succeeds and https://steamcommunity.com/app/3057190/workshop/ loads.
