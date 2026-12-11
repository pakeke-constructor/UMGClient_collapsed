
love.graphics.setDefaultFilter("nearest", "nearest")


setmetatable(_G, {__index = function(_,k)
    error("Undefined variable: "..tostring(k), 2)
end;
__newindex = function(_,k,_)
    error("Non local created: " .. tostring(k), 2)
end})


local constants = require("src.common.constants")
love.filesystem.setIdentity(constants.FILESYSTEM_IDENTITY)

-- Agent sandbox (`love . --sandbox script.lua`). Before anything touches the save-dir (eg log.lua opens a log-file): it uses a throwaway one.
rawset(_G, "sandbox", require("src.client.sandbox"))
sandbox.init(arg)
-----





rawset(_G, "CLIENT_SIDE", true)
rawset(_G, "SERVER_SIDE", false)
-- we are on client-side


-----
-----============================
----- Common globals
-----
----- Shared between client/server for consistency,
----- (And so that there's a single source of truth)
require("src.common.globals")
-----=============================
-----


assert(ffi.abi("le"), "Bad endianness. This game will not run on your computer.")


rawset(_G, "Slab",    require "libs.nm_Slab")
rawset(_G, "Region",    require "libs.kirigami.region")
rawset(_G, "LUI",       require "libs.LUI")

rawset(_G, "LoadingLogo", require "src.client.misc.LoadingLogo.LoadingLogo")


rawset(_G, "ui",        require "src.client.ui.ui")


rawset(_G, "userService", require("src.client.userService"))

rawset(_G, "localization",     require("src.client.localization"))

require("src.client.client")

