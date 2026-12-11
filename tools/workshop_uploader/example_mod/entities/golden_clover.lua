
local loc = localization.localize

-- Names must be namespaced by your mod's "modname" (from umg_mod.json).
lp.defineItem("lootplot_example:golden_clover", {
    image = "golden_clover", -- golden_clover.png, next to this file
    name = loc("Golden Clover"),

    rarity = lp.rarities.UNCOMMON,
    triggers = {"PULSE"},

    basePrice = 6,
    baseMaxActivations = 5,
    basePointsGenerated = 10,
    baseMoneyGenerated = 1,
})
