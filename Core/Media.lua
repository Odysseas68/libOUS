local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local supported = { font = true, background = true, border = true, statusbar = true, sound = true }

local function sharedMedia()
    return LibStub:GetLibrary("LibSharedMedia-3.0", true)
end

function lib.contextMethods.HasSharedMedia()
    return sharedMedia() ~= nil
end

function lib.contextMethods.ListSharedMedia(_, category)
    local media = supported[category] and sharedMedia()
    local names = {}
    if media then
        for index, name in ipairs(media:List(category) or {}) do names[index] = name end
    end
    return names
end

function lib.contextMethods.ResolveSharedMedia(_, category, name)
    if type(name) ~= "string" then return nil end
    local media = supported[category] and sharedMedia()
    local entries = media and media:HashTable(category)
    if not entries then return nil end
    -- Read the exact registration. Fetch can substitute a global override even with noDefault.
    local value = entries[name]
    if value == "" then return false end
    return value
end

local function resolve(context, value)
    if type(value) == "table" and value.lsm ~= nil then
        return context:ResolveSharedMedia(value.lsm, value.name)
    end
    return value
end

function lib.contextMethods:ResolveMedia(key, explicit)
    local value = resolve(self, explicit)
    if value ~= nil then return value end
    value = resolve(self, self.media[key])
    if value ~= nil then return value end

    local theme = self:GetTheme()
    value = resolve(self, theme.media and theme.media[key])
    if value ~= nil then return value end
    return resolve(self, lib:GetTheme().media[key])
end
