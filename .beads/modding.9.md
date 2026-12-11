# Workshop button on main menu
status: open
priority: 2
created: 2026-12-11 16:36

User: "another button to link to steam workshop. (maybe replace Wishlist button?)"

- lootplot/states/menu.lua has wishlistButton (LOOTPLOT_WISHLIST_LINK). Replace it with "Workshop" -> https://steamcommunity.com/app/3057190/workshop/
- Prefer luasteam.friends.activateGameOverlayToWebPage(url) when luasteam.CONNECTED. Fall back to love.system.openURL.
- In demo mode (constants DEMO_MODE / LOOTPLOT_DEMO.txt), wishlist probably still makes more sense. Keep Wishlist there.
- Use the same button inside the Mods menu (modding.8).
