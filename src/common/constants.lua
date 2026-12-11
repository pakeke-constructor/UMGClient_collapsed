
-- Constants are for real this time.
-- EVERYTHING HERE MUSTTT BE A CONSTANT!!!

local DEV_MODE = false
-- This is slightly sophisticated DEV_MODE check.
-- Basically we assume DEV_MODE if:
-- * `.git` is present in (and only in) the game directory
-- * is not fused.
do
    if love.filesystem.getInfo(".git") then -- a file in git worktrees
        local path = love.filesystem.getRealDirectory(".git")
        DEV_MODE = path == love.filesystem.getSource() and not love.filesystem.isFused()
    end
end

return setmetatable({
    VERSION = "0.0.0";

    DEV_MODE = DEV_MODE,

    DEMO_MODE = love.filesystem.getInfo("LOOTPLOT_DEMO.txt") or false,
    -- we are in DEMO_MODE if LOOTPLOT_DEMO.txt exists. (IE for steam-demo.)
    -- Generate this file via CI-CD option.

    -- path to custom boot state
    CUSTOM_BOOT_STATE = "lootplot.states.menu",
    FILESYSTEM_IDENTITY = "lootplot", --"umg",

    DISCORD_LINK = "https://discord.gg/Pd4nwmy2HJ";

    UDP_PORT = 57843; -- The source udp port to be used client-side, 
    -- by all udp sockets.
    -- (And by the ENet host.)

    HPUNCHER_REQUEST_TIMEOUT = 1; -- anything more than X seconds is a timeout.

    SERVER_CONNECT_TIMEOUT = 8; -- anything more than this is a timeout.

    ENET_REGULAR_CHANNEL = 0; -- ENet channel for regular packets
    ENET_UNRELIABLE_CHANNEL = 1; -- Channel for unreliable packets.

    SHOULD_COMPRESS = false; -- true/false, depending on whether compression
    -- should be used for ENet packets.  (uses LZ4)

    MAX_PLAYERS = 32;

    INVALID_USERNAME_CHARACTERS = "%W", -- any non-alphanumeric are invalid
    MAX_USERNAME_LENGTH = 16,

    MOD_TEXTURE_ATLAS_SIZE = 4096; -- X by X pixels

    COSMETIC_COLOURS = {
        GREY = {140/255, 140/255, 140/255}; -- default

        -- Now increasing with rarity
        BROWN = {100/255, 90/255, 80/255};
        DARK_GREY = {80/255; 80/255; 80/255};
        LIGHT_GREY_BLUE = {80/255, 90/255, 110/255};
        BLUE = {0.2,0.2, 1};
        GREEN = {0.1,0.8,0.1};
        RED = {0.9,0,0};
        GOLD = {255/255, 215/255, 0}
    };

    ONLINE_MODES = {
        -- server online modes enum
        "online", "raw", "offline",
        online = "online", -- online, thru hpuncher
        offline = "offline", -- offline
        raw = "raw" -- online, but not thru hpuncher. (Port forwd most likely)
    };

    SHOW_SPLASH = false;
    
    TEST = true; -- Do we want to do testing?

    --[[
        TODO: Combine all these debug options into one.
    ]]
    DEBUG = true; -- Do we want debug msgs?
    AGGRESSIVE_DEBUG = false, -- aggressive debugging?
    --[[
        TODO: AGGRESSIVE_DEBUG is broken!!!
        We should probably fix e2e tests before running AGGRESSIVE_DEBUG mode.
    ]]

    DEFAULT_CONSOLE_LOG_LEVEL = DEV_MODE and "info" or "warn",
    CONSOLE_LOG_LEVEL_ENVVAR = "UMG_CONSOLE_LOG_LEVEL",
    DEFAULT_FILE_LOG_LEVEL = DEV_MODE and "none" or "info",
    FILE_LOG_LEVEL_ENVVAR = "UMG_FILE_LOG_LEVEL",

    LOVE_EVENTS = {
        "load", "draw", "update", "keypressed", "keyreleased", 
        "textinput", "mousepressed", "mousemoved", "mousereleased",
        "wheelmoved", "focus", "resize", "threaderror",
        "filedropped", "directorydropped" -- There are some more
    };

    KNOWN_UMG_EVENTS = {
        "@tick",
        "@load",
        "@playerJoin", "@playerLeave", "@serverDisconnect",
        "@quit",
        "@draw", "@update",
        "@keypressed", "@textinput", "@keyreleased",
        "@resize",
        "@wheelmoved", "@mousepressed", "@mousereleased", "@mousemoved",
        "@entityInit", "@newEntityType",
        "@debugComponentAccess", "@debugComponentChange",
    },

    KNOWN_UMG_QUESTIONS = {
        -- no questions are emitted by the engine (yet)
    },

    PROFILE_EVENT_BUS = false, -- true = emits event bus profiling data in milliseconds.

    UMG_NAMESPACE_SEPARATOR = ":",

    PCKR_API_REGISTER_PREFIX = "@", -- prepend this to any register alias used while modding.

    BOXER_BUILTIN_PACKET_PREFIX = "@", -- prepend this to builtin packet names
    BOXER_PACKET_VERSION = 39,

    REBOOT_FILE = "REBOOT_OPTIONS",

    FILE_SEP = "/", -- use forward slash for file separation

    ENTITY_DATA_FILE = "entity_data.pckr", -- stores entity-data
    SAVE_DATA_PATH = "saves/",
    CLIENT_SAVE_DATA_PATH = "clientdata/",

    -- mod path for %appdata% only for experimental mods (see _modloader.md)
    LOCAL_MOD_PATH = "mods/",
    -- mod path for mods built INTO UMGClient
    BUILTIN_MOD_PATH = "builtin_mods/",

    MOD_CONFIG_FILE = "umg_mod.json",

    MOD_REQUIRE_CHUNK_PREFIX = "[mods] ", -- when error is thrown, prefix with this

    MOD_DEFINITION_TYPESCRIPT = "/definitions/",
    MOD_DEFINITION_SELENE = "/definitions/",

    IMAGE_PREVIEW_FILES = {
        -- stored at the base of UGCs, that will show up as preview in steam's workshop.
        "preview.gif", "preview.png", "preview.jpg"
    },
    VIEWABLE_IMAGE_PREVIEW_FILES = {
        -- stored at the base of UGCs, that will show up as preview within game client.
        "preview.gif", "preview.png", "preview.jpg"
    },

    UGC_CONFIG_FILE = "/umg_ugc.json", -- stored in the root directory of world/mods
    
    UGC_DISPLAY_FILE = "/display.json", -- stored within the folder of mods and worlds

    UGC_TYPES = {
        mod = "mod",
        world = "world"
    },

    MOD_TYPES = {
        base = "base",
        playable = "playable",
        addon = "addon",
        unknown = "unknown"
    },
    DEFAULT_MOD_TYPE = "unknown",

    MOD_STORAGE_TYPES = {
        ["downloaded"] = "downloaded", -- ie. from steam
        ["local"] = "local", -- ie. in %appdata%/mods
        ["builtin"] = "builtin" -- shipped with UMGClient
    },

    INTERNAL_PATH = "internal_DONT_TOUCH/", -- the directory path for interally used files
    TEMP_PATH = "temporary/", -- temporary files

    BASE_ANALYTICS_SERVER_PATH = "https://srv593957.hstgr.cloud/analytics", -- without trailing slash. empty string = disabled
    FORCE_ANALYTICS_ENVVAR = "UMG_FORCE_ANALYTICS",
},





--=======================================
{ -- METATABLE PROTECTION
    __index = function(t,k)
        error("Accessed unknown CONSTANT: " .. tostring(k))
    end;
    __newindex = function(t,k,v) error("??") end;
    __metatable = "protected"
})

