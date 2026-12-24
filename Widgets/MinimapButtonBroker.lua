local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function validName(name)
    return type(name) == "string" and name ~= ""
end

function lib.BindMinimapBroker(ldb, options, handle, resolveIcon, needsName, dbicon)
    local broker, name = options.broker, options.name
    if broker ~= nil and type(broker) ~= "table" then return nil, "invalid-broker" end
    if name ~= nil and not validName(name) then return nil, "invalid-name" end
    local registeredName = broker and ldb:GetNameByDataObject(broker)
    if registeredName and name and registeredName ~= name then return nil, "broker-name-mismatch" end
    name = registeredName or name
    local registered = name and ldb:GetDataObjectByName(name)
    if broker and registered and broker ~= registered then return nil, "broker-name-in-use" end
    if dbicon and name and dbicon:IsRegistered(name) then return nil, "duplicate-dbicon" end
    if registered then return { broker = registered, name = name } end

    if not options.registerLauncher then
        if broker and not needsName then return { broker = broker } end
        return nil, "missing-broker"
    end
    if not name then return nil, "missing-name" end
    local attributes = {}
    if broker then
        -- NewDataObject consumes the input table. Register a copy of consumer-owned attributes.
        for key, value in pairs(broker) do attributes[key] = value end
    else
        attributes.type = "launcher"
        attributes.label = options.label or name
        attributes.text = attributes.label
        if options.onClick then
            attributes.OnClick = function(frame, mouseButton) options.onClick(handle, mouseButton, frame) end
        end
        local info = options.tooltip
        if info then
            attributes.OnTooltipShow = function(tooltip)
                tooltip:AddLine(info.title or options.label or name)
                if info.body then tooltip:AddLine(info.body, 1, 1, 1, true) end
                for _, line in ipairs(info.lines or {}) do tooltip:AddLine(line, 1, 1, 1, true) end
            end
        end
    end
    attributes.type = attributes.type or "launcher"
    if not attributes.icon then attributes.icon = resolveIcon(options.icon) end
    if (needsName or not broker) and not attributes.icon then return nil, "missing-broker-icon" end
    local object = ldb:NewDataObject(name, attributes)
    if not object then return nil, "broker-name-in-use" end
    return { broker = object, name = name, owned = not broker }
end

function lib.CreateDBIconMinimapButton(ldb, dbicon, options, handle, resolveIcon)
    local required = { "Register", "IsRegistered", "GetMinimapButton", "Refresh", "Lock", "Unlock", "Show", "Hide" }
    for _, method in ipairs(required) do
        if type(dbicon[method]) ~= "function" then return nil, nil, "unsupported-dbicon" end
    end
    if options.width or options.height or options.iconWidth or options.iconHeight or options.minimap then
        return nil, nil, "unsupported-dbicon-dimensions"
    end
    if options.size and (not lib.MinimapNumber(options.size) or options.size <= 0) then
        return nil, nil, "invalid-dimensions"
    end
    if (options.size and not dbicon.SetButtonSize) or
        ((options.icon ~= nil or options.iconSize) and not dbicon.SetButtonIcon) then
        return nil, nil, "unsupported-dbicon-appearance"
    end
    if options.iconSize and (not lib.MinimapNumber(options.iconSize) or options.iconSize <= 0) then
        return nil, nil, "invalid-dimensions"
    end
    local settings = options.settings
    if settings == nil then settings = {} end
    if type(settings) ~= "table" then return nil, nil, "invalid-settings" end
    local position = options.position
    if position == nil then position = settings.minimapPos end
    if position ~= nil and not lib.MinimapNumber(position) then return nil, nil, "invalid-position" end

    local binding, reason = lib.BindMinimapBroker(ldb, options, handle, resolveIcon, true, dbicon)
    if not binding then return nil, nil, reason end
    local broker, name = binding.broker, binding.name
    if not broker.icon then return nil, nil, "missing-broker-icon" end
    if options.position ~= nil then settings.minimapPos = position % 360 end
    if options.shown ~= nil then settings.hide = not options.shown end
    if options.locked ~= nil then settings.lock = options.locked == true or nil end
    dbicon:Register(name, broker, settings)
    dbicon:Refresh(name, settings)
    if options.size then dbicon:SetButtonSize(name, options.size) end
    if options.icon ~= nil or options.iconSize then
        dbicon:SetButtonIcon(name, options.icon ~= nil and resolveIcon(options.icon) or broker.icon, options.iconSize)
    end
    local function frame() return dbicon:GetMinimapButton(name) end

    return {
        GetFrame = frame,
        IsShown = function() return frame():IsShown() end,
        Show = function() settings.hide = false; dbicon:Show(name) end,
        Hide = function() settings.hide = true; dbicon:Hide(name) end,
        GetPosition = function() return (settings.minimapPos or 225) % 360 end,
        RefreshPosition = function() dbicon:Refresh(name, settings) end,
        SetPosition = function(_, angle)
            if not lib.MinimapNumber(angle) then return false, "invalid-position" end
            local changed = (settings.minimapPos or 225) % 360 ~= angle % 360
            settings.minimapPos = angle % 360
            dbicon:Refresh(name, settings)
            return changed
        end,
        IsLocked = function() return settings.lock == true end,
        SetLocked = function(_, value)
            if value then dbicon:Lock(name) else dbicon:Unlock(name) end
            return true
        end,
        IsEnabled = function() return nil, "unsupported" end,
        SetEnabled = function() return false, "unsupported" end,
        SetIcon = function(_, value)
            if not dbicon.SetButtonIcon then return false, "unsupported" end
            local asset = value == nil and broker.icon or resolveIcon(value)
            if not asset then return false, "missing-broker-icon" end
            if binding.owned then broker.icon = asset end
            dbicon:SetButtonIcon(name, asset, options.iconSize)
            return true
        end,
    }, broker
end
