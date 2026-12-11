# Build modlist from enabled mods at Play
status: open
priority: 1
deps: modding.3 modding.4
created: 2026-12-11 16:36

lootplot/states/menu.lua startHost() currently builds `getModsInSaveDirectory() + "lootplot.s0.bundle"`. Replace that with the enabled, ready user mods from the registry + "lootplot.s0.bundle".
- With no user mods the modlist must be exactly what it is today, so builtin behaviour stays identical.
- server_thread.lua stable-sorts the modlist. Check that workshop idens sort and topo-sort fine.
- ModStruct:get_topo_sorted_dependencies logs and returns {} on a circular dependency, which silently loads nothing. Turn that into a proper error that names the mods (feeds into modding.6).
- Analytics already receives the resolved modlist (analyticsService.setupClient/Server). Check that's fine with workshop ids.
