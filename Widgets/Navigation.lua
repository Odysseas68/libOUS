local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods.CreateNavigationGroup(context, parent, options)
    options = options or {}
    local entries, definitions = options.entries or {}, {}
    for _, entry in ipairs(entries) do
        assert(type(entry.id) == "string" and entry.id ~= "", "Navigation ID must be a non-empty string")
        assert(not definitions[entry.id], "Duplicate navigation ID: " .. entry.id)
        definitions[entry.id] = entry
    end
    local initial = options.selected
    if initial ~= nil then
        assert(definitions[initial] and definitions[initial].enabled ~= false,
            "Initial navigation ID must identify an enabled entry")
    end

    local group, buttons, selected = {}, {}, nil
    local onSelect = options.onSelect

    function group.GetButton(_, id)
        return buttons[id]
    end

    function group.GetSelected()
        return selected
    end

    function group.Select(_, id, notify)
        local button = buttons[id]
        if id ~= nil and (not button or not button:IsEnabled()) then return false end
        if id == selected then return false end
        local previous = selected
        if previous then buttons[previous]:SetSelected(false) end
        selected = id
        if button then button:SetSelected(true) end
        if notify and onSelect then onSelect(id, previous, group) end
        return true
    end

    function group.SetEnabled(_, id, enabled)
        local button = buttons[id]
        if not button then return false end
        button:SetEnabled(not not enabled)
        return true
    end

    for _, entry in ipairs(entries) do
        local settings = {}
        for key, value in pairs(options.button or {}) do settings[key] = value end
        local id = entry.id
        settings.text = entry.text or id
        settings.icon, settings.iconKey = entry.icon, entry.iconKey
        settings.enabled, settings.selected = entry.enabled, false
        settings.onClick = function() group:Select(id, true) end
        settings.indicator = entry.indicator
        local button = context:CreateButton(parent, settings)
        buttons[id] = button
        button:HookScript("OnDisable", function()
            if selected == id then group:Select(nil) end
        end)
    end
    if initial ~= nil then group:Select(initial) end
    return group
end
