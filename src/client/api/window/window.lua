


return function()
    local window = {}

    for k,v in pairs(love.window)do
        window[k] = v
    end

    -- native file picker leaks full paths; native window handle
    window.showFileDialog = nil
    window.getPointer = nil

    return window
end

