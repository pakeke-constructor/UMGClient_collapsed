

local allowed_functions = {
    "setClipboardText",
    "vibrate",
    "getPowerInfo",
    "getOS"
}

return function()
    local system = {}

    for _, key in ipairs(allowed_functions) do
        system[key] = love.system[key]
    end

    function system.openURL(url)
        -- file:// (and other schemes) can launch local programs
        if type(url) ~= "string" or not url:lower():match("^https?://") then
            error("openURL only accepts http(s) URLs", 2)
        end
        return love.system.openURL(url)
    end

    return system
end

