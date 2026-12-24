local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local backends = { native = true, ldb = true, dbicon = true }

function lib.MinimapNumber(value)
    return (not issecretvalue or not issecretvalue(value)) and type(value) == "number"
        and value > -math.huge and value < math.huge
end

local function dependencies(backend)
    if not backends[backend] then return false, "invalid-backend" end
    if backend == "native" then return true end
    local broker = LibStub:GetLibrary("LibDataBroker-1.1", true)
    if not broker then return false, "missing-ldb" end
    if backend == "ldb" then return true, nil, broker end
    local icon = LibStub:GetLibrary("LibDBIcon-1.0", true)
    if not icon then return false, "missing-dbicon" end
    return true, nil, broker, icon
end

function lib.contextMethods.IsMinimapButtonBackendAvailable(_, backend)
    local available, reason = dependencies(backend or "native")
    return available, reason
end

function lib.contextMethods:CreateMinimapButton(options)
    options = options or {}
    local backend = options.backend or "native"
    local available, reason, ldb, dbicon = dependencies(backend)
    if not available then
        if options.fallback ~= "native" or reason == "invalid-backend" then return nil, reason end
        backend = "native"
    end
    local map = Minimap
    if backend ~= "dbicon" then map = options.minimap or map end
    if not map then return nil, "missing-minimap" end
    local style = lib.SettingsStyle(self, "minimapButton", options)
    local mediaKey = options.iconKey or "minimapIcon"
    local function resolveIcon(value) return self:ResolveMedia(mediaKey, value) end
    local handle = {}
    local api, broker, failure
    if backend ~= "dbicon" then
        local width = options.width or options.size or style.width or style.size
        local height = options.height or options.size or style.height or style.size
        local iconWidth = options.iconWidth or options.iconSize or style.iconWidth or style.iconSize
        local iconHeight = options.iconHeight or options.iconSize or style.iconHeight or style.iconSize
        for _, dimension in ipairs({ width, height, iconWidth, iconHeight }) do
            if not lib.MinimapNumber(dimension) or dimension <= 0 then return nil, "invalid-dimensions" end
        end
        local angle = options.position or style.position
        local edgeOffset = options.edgeOffset or style.edgeOffset
        if not lib.MinimapNumber(angle) then return nil, "invalid-position" end
        if not lib.MinimapNumber(edgeOffset) then return nil, "invalid-edge-offset" end
        local binding
        if backend == "ldb" then
            binding, failure = lib.BindMinimapBroker(ldb, options, handle, resolveIcon, false)
            if not binding then return nil, failure end
            broker = binding.broker
        end
        api = lib.CreateNativeMinimapButton(self, handle, map, options, style,
            { width, height, iconWidth, iconHeight, angle, edgeOffset }, resolveIcon, binding)
    else
        api, broker, failure = lib.CreateDBIconMinimapButton(ldb, dbicon, options, handle, resolveIcon)
        if not api then return nil, failure end
    end
    for key, method in pairs(api) do handle[key] = method end
    handle.GetBackend = function() return backend end
    handle.GetBroker = function() return broker end
    return handle
end
