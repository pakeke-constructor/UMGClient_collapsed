---@meta

---@class umg
---@field DEVELOPMENT_MODE boolean|nil
---@field DEMO_MODE boolean|nil
umg = {}

---@param ent any
---@return boolean
function umg.exists(ent)
end

---@param ent any
---@return boolean
function umg.isEntity(ent)
end

---@param ... string
---@return EntityGroup
function umg.group(...)
end
umg.view = umg.group

---@param id integer
---@return Entity?
function umg.getEntity(id)
end

---@param etypeName string
---@param etypeTable table<string, any>
function umg.defineEntityType(etypeName, etypeTable)
end

---@param resource table
---@param alias string
function umg.register(resource, alias)
end

---@param ... any
---@return string
function umg.serialize(...)
end


---@class EntityTypeClass
local EntityTypeClass = {}

---@return string typename the etypes qualified type-name (eg my_mod:shotgun )
function EntityTypeClass:getTypename()
end

---@alias EntityType table<string,any>|fun(...):Entity|EntityTypeClass

---@param data string
---@param options? {entityTypeFallbackHandler?:fun(name:string):(EntityType?),resourceFallbackHandler?:fun(name:string):any}
---@return any
function umg.deserialize(data, options)
end

---@param ... any
---@return string
function umg.serializeVolatile(...)
end

---@param data string
---@param options? {entityTypeFallbackHandler?:fun(name:string):(EntityType?),resourceFallbackHandler?:fun(name:string):any}
---@return any
function umg.deserializeVolatile(data, options)
end

---@param packetName string
---@param options {dynamic:boolean,typelist:("number"|"string"|"boolean"|"entity")[]}
function umg.definePacket(packetName, options)
end

---@param clientId any
---@return table
function umg.getClientInfo(clientId)
end

---@param str string
function umg.isNamespaced(str)
end

---@return {modname:string}?
function umg.getLoadingContext()
end

---@return string
function umg.getModName()
end

---Modnames of the loaded user (local/workshop) mods, in load order.
---@return string[]
function umg.getUserMods()
end

---@param modname string
---@param str string
---@return string
function umg.makeNamespacedString(modname, str)
end

---@param str string
---@return string,string
function umg.splitNamespacedString(str)
end

---@param name string
function umg.defineEvent(name)
end

---@param name string
---@return boolean
function umg.isEventDefined(name)
end

---@param name string
---@param ... any
function umg.call(name, ...)
end

---@param name string
---@param ... any
function umg.rawcall(name, ...)
end

---@alias UMGCallback string
---| "@tick"
---| "@load" 
---| "@playerJoin" 
---| "@playerLeave"
---| "@quit"
---| "@draw" 
---| "@update"
---| "@keypressed" 
---| "@textinput" 
---| "@keyreleased"
---| "@resize"
---| "@wheelmoved" 
---| "@mousepressed" 
---| "@mousereleased" 
---| "@mousemoved"
---| "@entityInit" 
---| "@newEntityType"
---| "@debugComponentAccess" 
---| "@debugComponentChange"

---@param name UMGCallback
---@param callback fun(...:any)
function umg.on(name, callback)
end

---@param name UMGCallback
---@param prio integer
---@param callback fun(...:any)
function umg.on(name, prio, callback)
end

---@param question string
---@param reducer fun(...:any):...
function umg.defineQuestion(question, reducer)
end

---@param question string
---@return fun(...:any):...
function umg.getQuestionReducer(question)
end

---@param question string
---@param ... any
---@return any ...
function umg.ask(question, ...)
end

---@param question string
---@param callback fun(...:any):...
function umg.answer(question, callback)
end

umg.melt = error

---@param variable_name string
---@param value any
function umg.expose(variable_name, value)
end

---@return umg.FilesystemObject
function umg.getModFilesystem()
end

umg.log = {}

---@param ... any
function umg.log.trace(...)
end

---@param ... any
function umg.log.debug(...)
end

---@param ... any
function umg.log.info(...)
end

---@param ... any
function umg.log.warn(...)
end

---@param ... any
function umg.log.error(...)
end

---@param ... any
function umg.log.fatal(...)
end

umg.analytics = {}

---@param name string
---@param contents table<string,any>|any[]
function umg.analytics.collect(name, contents)
end


umg.achievements = {}

--- Unlocks an achievement. WARNING: This is an expensive operation!!!
--- This will flush the data to steam, sending over network.
---@param achievementName string
---@return boolean success Whether the operation succeeded
function umg.achievements.unlockAchievement(achievementName)
end

--- Returns true if the achievement is unlocked,
--- false if the achievement hasnt yet been achieved,
--- and nil if the achievement is invalid, OR if there is no steam connection.
---@param achievementName string
---@return boolean|nil
function umg.achievements.getAchievement(achievementName)
end


---@class EntityClass
---@field public id integer
local EntityClass = {}

---@return string
function EntityClass:type()
end

---deletes an entity through buffering
function EntityClass:shallowDelete()
end

---deletes an entity, and also deletes all entities inside of `Entity`
function EntityClass:delete()
end

---shallow clones an entity
---@return Entity
function EntityClass:shallowClone()
end

---deep clones an entity
---@return Entity
function EntityClass:clone()
end

---adds components
---@param compName string
---@param value any
function EntityClass:addComponent(compName, value)
end

---@param compName string
function EntityClass:removeComponent(compName)
end

---@return fun(t: table<string, any>, idx?: string):(string, any), table<string, any>
function EntityClass:components()
end

---@param compName string
---@return any
function EntityClass:getComponent(compName)
end

---@param compName string
---@return boolean
function EntityClass:hasComponent(compName)
end

---checks if component is a shared component
---@param compName string
---@return boolean
function EntityClass:isSharedComponent(compName)
end

---checks if component is a regular component
---@param compName string
---@return boolean
function EntityClass:isRegularComponent(compName)
end

---@return boolean
function EntityClass:isDeleted()
end

---entities are ALWAYS owned on the server
---@return boolean
function EntityClass:isOwned()
end

---@return boolean
function EntityClass:isClientSide()
end

---@alias Entity EntityClass|table<string, any>

---@class EntityGroupClass
local EntityGroupClass = {}

---@param callback fun(ent:Entity)
function EntityGroupClass:onAdded(callback)
end

---@param callback fun(ent:Entity)
function EntityGroupClass:onRemoved(callback)
end

---@param ent Entity
---@return boolean
function EntityGroupClass:has(ent)
end

---@return integer
function EntityGroupClass:size()
end

---@alias EntityGroup EntityGroupClass|Entity[]

---@class umg.FilesystemObject
local FilesystemObject = {}

---@param fname string
---@param filtertype love.FileType
---@return {type:love.FileType,size:integer,modtime:integer,readonly: boolean}?
function FilesystemObject:getInfo(fname, filtertype)
end

---@param fname string
---@param func fun(path:string,filename:string,ext:string)
function FilesystemObject:foreachFile(fname, func)
end

---@param dir string
---@return string[]
function FilesystemObject:getDirectoryItems(dir)
end

---@param dir string
---@return boolean
function FilesystemObject:createDirectory(dir)
end

---@param fname string
---@return string?,string?
function FilesystemObject:read(fname)
end

---@param fname string
---@param data string|love.Data
---@param size integer?
---@return boolean,string?
function FilesystemObject:write(fname, data, size)
end

---@param fname string
---@param data string|love.Data
---@param size integer?
---@return boolean,string?
function FilesystemObject:append(fname, data, size)
end

---@param fname string
---@param mode love.FileMode
---@return (love.File)?,string?
function FilesystemObject:openFile(fname, mode)
end

---@param fname string
---@return love.FileData?,string?
function FilesystemObject:newFileData(fname)
end

---@param contents string|love.Data
---@param fname string
---@return love.FileData
function FilesystemObject:newFileData(contents, fname)
end

---@param path string
---@return boolean
function FilesystemObject:exists(path)
end

---@param path string
---@return boolean
function FilesystemObject:remove(path)
end

---@return boolean
function FilesystemObject:isWritable()
end

---@param subpath string?
---@param readwrite boolean?
---@return umg.FilesystemObject
function FilesystemObject:cloneWithSubpath(subpath, readwrite)
end

json = {}

---@param data string
---@param opts {null:any}?
---@return any
function json.decode(data, opts)
end

---@param data any
---@return string
function json.encode(data)
end

return umg
