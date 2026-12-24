local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local groups = { "LEFT", "CENTER", "RIGHT" }
local validGroup = { LEFT = true, CENTER = true, RIGHT = true }
local contexts = setmetatable({}, { __mode = "k" })

local function public(value)
    return not issecretvalue or not issecretvalue(value)
end

local function number(value)
    return public(value) and type(value) == "number" and value > -math.huge and value < math.huge
end

lib.BrokerBarPublic, lib.BrokerBarNumber = public, number

local function validID(value)
    return public(value) and ((type(value) == "string" and value ~= "") or number(value))
end

local function record(value, depth)
    local result = {}
    if public(value) and type(value) == "table" then
        for key, field in pairs(value) do
            if validID(key) and public(field) then
                result[key] = type(field) == "table" and depth > 0 and record(field, depth - 1) or field
            end
        end
    end
    return result
end

local minima = {
    width = 1, height = 1, padding = 0, spacing = 0, entryPadding = 0, iconGap = 0,
    iconSize = 1, iconWidth = 1, iconHeight = 1, borderThickness = 0,
    opacity = 0, fontSize = 1, separatorFontSize = 1, separatorOpacity = 0, separatorSpacing = 0,
}
local optional = { font = true, color = true, background = true, border = true, iconWidth = true,
    iconHeight = true, separatorFont = true }

local function applyStyle(style, patch, defaults)
    for key, value in pairs(patch) do
        if defaults[key] ~= nil or optional[key] then
            if minima[key] then
                if number(value) and value >= minima[key] then
                    style[key] = (key == "opacity" or key == "separatorOpacity") and math.min(1, value) or value
                end
            elseif key == "orientation" then
                if value == "HORIZONTAL" or value == "VERTICAL" then style[key] = value end
            elseif key == "entry" then
                if type(value) == "table" then
                    for field, setting in pairs(value) do style.entry[field] = setting end
                end
            elseif key == "separator" or key == "fontFlags" then
                if type(value) == "string" then style[key] = value end
            else
                style[key] = value
            end
        end
    end
end

function lib.contextMethods:GetBrokerBar(id)
    return validID(id) and contexts[self] and contexts[self][id] or nil
end

function lib.contextMethods.CreateBrokerBar(context, parent, options)
    options = record(options, 0)
    local id = options.id
    if id ~= nil and not validID(id) then return nil, "invalid bar ID" end
    if id ~= nil and context:GetBrokerBar(id) then return nil, "duplicate bar ID" end
    local entries, index = { LEFT = {}, CENTER = {}, RIGHT = {} }, {}

    local function insert(data, position)
        if not validID(data.id) then return false, "invalid entry ID" end
        if index[data.id] then return false, "duplicate entry ID" end
        data.alignment = data.alignment or "LEFT"
        if not validGroup[data.alignment] then return false, "invalid alignment" end
        if data.broker and (type(data.broker) ~= "string" or data.broker == "") then
            return false, "invalid broker name"
        end
        local group = entries[data.alignment]
        if not public(position) then return false, "invalid position" end
        if position == nil then position = #group + 1 end
        if not number(position) or position ~= math.floor(position) or position < 1 or position > #group + 1 then
            return false, "invalid position"
        end
        local entry = { data = data }
        table.insert(group, position, entry)
        index[data.id] = entry
        return true
    end

    if options.entries ~= nil and type(options.entries) ~= "table" then return nil, "invalid entries" end
    for _, spec in ipairs(options.entries or {}) do
        local ok, reason = insert(record(spec, 3))
        if not ok then return nil, reason end
    end

    local defaults = lib:GetTheme().brokerBar
    local themeStyle, colors = lib.SettingsStyle(context, "brokerBar", {
        colors = record(options.colors, 2),
    })
    local style = record(defaults, 2)
    applyStyle(style, record(themeStyle, 2), defaults)
    applyStyle(style, record(options.style, 2), defaults)
    applyStyle(style, record(options, 2), defaults)

    local bar = CreateFrame("Frame", nil, parent or UIParent, "BackdropTemplate")
    bar:SetSize(style.width, style.height)
    bar:SetClampedToScreen(true)
    if options.shown == false then bar:Hide() end
    local locked = options.locked == true
    local stop
    if options.movable ~= false then
        stop = lib.EnableFrameMovement(bar, nil, function() return not locked end)
    end
    bar:SetDontSavePosition(true)

    local draw, appearance, release = lib.CreateBrokerBarPresentation(context, bar, style, colors)
    local synchronize, resolve, visible
    local settingSize
    local function refresh()
        local names = {}
        for _, entry in pairs(index) do
            if entry.data.shown ~= false and entry.data.broker then names[entry.data.broker] = true end
        end
        synchronize(names)
        visible = draw(entries, resolve)
    end
    synchronize, resolve = lib.CreateBrokerBarLDB(bar, refresh)
    bar:HookScript("OnShow", refresh)
    bar:HookScript("OnHide", function() synchronize(nil) end)
    bar:HookScript("OnSizeChanged", function()
        if not settingSize then refresh() end
    end)

    function bar.GetBarID() return id end
    function bar.IsLocked() return locked end
    function bar.SetLocked(_, value)
        locked = public(value) and value == true
        if locked and stop then stop() end
    end

    function bar:SetAppearance(patch)
        patch = record(patch, 3)
        local nested = record(patch.style, 2)
        nested.entry, patch.entry = nil, nil
        applyStyle(style, nested, defaults)
        applyStyle(style, patch, defaults)
        for key, value in pairs(record(patch.colors, 2)) do colors[key] = value end
        appearance()
        local width, height = self:GetSize()
        if patch.width or patch.height or nested.width or nested.height then
            if patch.width or nested.width then width = style.width end
            if patch.height or nested.height then height = style.height end
            if width ~= self:GetWidth() or height ~= self:GetHeight() then
                settingSize = true
                self:SetSize(width, height)
                settingSize = false
            end
        end
        refresh()
    end

    local function lookup(entryID)
        if validID(entryID) then return index[entryID] end
    end
    local function take(entry)
        local group = entries[entry.data.alignment]
        for position, candidate in ipairs(group) do
            if candidate == entry then
                table.remove(group, position)
                return
            end
        end
    end

    function bar.InsertEntry(_, position, spec)
        local ok, reason = insert(record(spec, 3), position)
        if ok then refresh() end
        return ok, reason
    end
    function bar:AddEntry(spec) return self:InsertEntry(nil, spec) end
    function bar:AddBroker(name, spec, position)
        if not public(name) or type(name) ~= "string" or name == "" then return false, "invalid broker name" end
        spec = record(spec, 3)
        if spec.id == nil then spec.id = name end
        spec.broker = name
        return self:InsertEntry(position, spec)
    end
    function bar.MoveEntry(_, entryID, alignment, position)
        local entry = lookup(entryID)
        if not entry then return false, "unknown entry ID" end
        if not public(alignment) or not validGroup[alignment] then return false, "invalid alignment" end
        local group = entries[alignment]
        local last = #group + (entry.data.alignment == alignment and 0 or 1)
        if not public(position) then return false, "invalid position" end
        if position == nil then position = last end
        if not number(position) or position ~= math.floor(position) or position < 1 or position > last then
            return false, "invalid position"
        end
        take(entry)
        entry.data.alignment = alignment
        table.insert(group, position, entry)
        refresh()
        return true
    end
    function bar.UpdateEntry(_, entryID, patch)
        local entry = lookup(entryID)
        if not entry then return false, "unknown entry ID" end
        patch = record(patch, 3)
        if patch.id ~= nil and patch.id ~= entryID then return false, "cannot change entry ID" end
        if patch.alignment ~= nil and patch.alignment ~= entry.data.alignment then
            return false, "use MoveEntry to change alignment"
        end
        if patch.broker and (type(patch.broker) ~= "string" or patch.broker == "") then
            return false, "invalid broker name"
        end
        if patch.broker ~= nil or patch.tooltip ~= nil then release(entry) end
        for key, value in pairs(patch) do entry.data[key] = value end
        refresh()
        return true
    end
    function bar:SetEntryShown(entryID, shown)
        if not public(shown) or type(shown) ~= "boolean" then return false, "invalid visibility" end
        return self:UpdateEntry(entryID, { shown = shown })
    end
    function bar.RemoveEntry(_, entryID)
        local entry = lookup(entryID)
        if not entry then return false, "unknown entry ID" end
        take(entry)
        index[entryID] = nil
        release(entry)
        refresh()
        return true
    end
    function bar.ClearEntries()
        for _, entry in pairs(index) do release(entry) end
        for _, alignment in ipairs(groups) do entries[alignment] = {} end
        index = {}
        refresh()
    end
    function bar.GetEntry(_, entryID)
        local entry = lookup(entryID)
        if entry then return record(entry.data, 3) end
    end
    local function collect(alignment, ids)
        local result = {}
        if not public(alignment) then return result end
        for _, group in ipairs(groups) do
            if alignment == nil or alignment == group then
                for _, entry in ipairs(entries[group]) do
                    result[#result + 1] = ids and entry.data.id or record(entry.data, 3)
                end
            end
        end
        return result
    end
    function bar.GetEntries(_, alignment) return collect(alignment, false) end
    function bar.GetOrder(_, alignment) return collect(alignment, true) end
    function bar:GetVisibleEntries()
        local ids = {}
        if self:IsVisible() then
            for position, entryID in ipairs(visible) do ids[position] = entryID end
        end
        return ids
    end
    function bar.Refresh() refresh() end

    if id ~= nil then
        contexts[context] = contexts[context] or {}
        contexts[context][id] = bar
    end
    appearance()
    refresh()
    return bar
end
