local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local DEFAULT_THEME = "MidnightGold"

function lib:RegisterTheme(key, theme)
    assert(type(key) == "string" and key ~= "", "Theme key must be a non-empty string")
    assert(type(theme) == "table", "Theme definition must be a table")
    self.themes[key] = theme
end

function lib:GetTheme(key)
    return self.themes[key or DEFAULT_THEME]
end

function lib:CreateContext(name, options)
    assert(type(name) == "string" and name ~= "", "Context name must be a non-empty string")
    options = options or {}
    local theme = options.theme or DEFAULT_THEME
    assert(self:GetTheme(theme), "Unknown libOUS theme: " .. tostring(theme))

    local media = {}
    for key, path in pairs(options.media or {}) do
        media[key] = path
    end

    return setmetatable({ name = name, theme = theme, media = media }, { __index = self.contextMethods })
end

function lib.contextMethods:GetTheme()
    return lib:GetTheme(self.theme)
end
