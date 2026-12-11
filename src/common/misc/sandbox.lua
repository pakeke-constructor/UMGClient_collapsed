--[[
    Engine-wide hardening against mod code.
    (These are reachable from any mod env, so they must be patched globally.)
]]

-- prevent modification of the string metatable
-- selene: allow(incorrect_standard_library_use)
local str_mt = getmetatable("")
str_mt.__metatable = "string metatable is defended"

-- ("").dump is reachable through the string metatable
string.dump = nil

-- ImageData:encode(format, filename) writes into the save-dir root
if love.image then
    local ImageData = getmetatable(love.image.newImageData(1, 1))
    local encode = ImageData.encode
    ImageData.encode = function(self, format, filename)
        if filename ~= nil then
            error("ImageData:encode cannot write files", 2)
        end
        return encode(self, format)
    end
end
