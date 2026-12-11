

local container_types = {
    data = true,
    string = true
}



return function(lobj)
    local filesystem = {}
    local fsysObj = lobj.fsysObj

    function filesystem.getInfo(...)
        return fsysObj:getInfo(...)
    end

    function filesystem.getDirectoryItems(...)
        return fsysObj:getDirectoryItems(...)
    end

    filesystem.newFileData = function(contents, filename)
        if filename == nil then
            return fsysObj:newFileData(contents)
        else
            return love.filesystem.newFileData(contents, filename)
        end
    end

    -- love.filesystem.read([container_type,] fname, size)
    filesystem.read = function(a, b, c)
        if container_types[a] and type(b) == "string" then
            return fsysObj:read(b, a, c)
        end
        return fsysObj:read(a, "string", b)
    end

    return filesystem
end
