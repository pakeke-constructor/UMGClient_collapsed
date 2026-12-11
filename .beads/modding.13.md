# Achievements policy when user mods active
status: parked
priority: 3
created: 2026-12-11 16:36

DECISION NEEDED (user hasn't answered yet). Should Steam achievements and unlocks still be granted while user mods are enabled? Mods could trivially unlock everything.
Options: (a) keep enabled (simplest, player-friendly), (b) disable achievements while any user mod is active, (c) let mods declare "cosmetic only".
If (b): gate umg.unlockAchievement (src/common/api/umg/umg.lua ~line 255) on "no user mods loaded". Maybe also show a small "Modded" indicator in game.
