# Persist enabled/disabled user mods
status: open
priority: 1
deps: modding.3
created: 2026-12-11 16:36

User: wants "a button to enable/disable mods". The choice must persist across launches.

- Store it in the save dir, e.g. `mod_settings.json`: `{ disabled = { [iden] = true } }`. Store disabled rather than enabled, so a newly subscribed mod is ON by default (the user subscribed deliberately) and a newly dropped-in local mod is ON (matches current behaviour).
- Small API: isEnabled(iden), setEnabled(iden, bool). Ignore unknown idens on read; don't delete them, since an unsubscribed mod may come back.
- Look at how userService / SettingState persist settings and reuse that if it fits.

Files: src/client/userService.lua (maybe), src/common/mods/.
