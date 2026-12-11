# In-game Mods menu (enable/disable)
status: open
priority: 1
deps: modding.3 modding.4
created: 2026-12-11 16:36

User: "I want to have an in-game mods menu to enable/disable mods." "All we really need is a button to enable/disable mods."

- New state, e.g. lootplot/states/ModsState.lua, opened from a "Mods" button on the main menu (lootplot/states/menu.lua). Copy the pattern of SettingState/CreditsState (push/pop, StretchableButton, COMMON_COLOR, sfx, globalScale).
- Lists the user mods from the registry: name, source (local/workshop), on/off toggle. Show "downloading..." / "broken: <err>" states. Optional preview image.
- Empty state: "No mods installed" + the workshop button (modding.9) + a "Open mods folder" button (love.system.openURL("file://"..save dir.."/mods")) for local modders.
- Scrolling if there are many mods.
- Wrap all strings in localization.localize.
- Re-scan mods when the menu opens (see modding.2).
