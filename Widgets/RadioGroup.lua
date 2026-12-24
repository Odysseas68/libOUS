local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods.CreateRadioGroup(context, parent, options)
    options = options or {}
    local style, colors, corner = lib.SettingsStyle(context, "radioGroup", options)
    local orientation = options.orientation or style.orientation
    local spacing = options.spacing or style.spacing
    local rowHeight = options.rowHeight or style.rowHeight
    local indicatorSize = options.indicatorSize or style.indicatorSize
    assert(orientation == "VERTICAL" or orientation == "HORIZONTAL", "Invalid radio group orientation")
    assert(spacing >= 0 and rowHeight > 0 and indicatorSize > 0, "Invalid radio group dimensions")
    local vertical = orientation == "VERTICAL"
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetWidth(options.width or style.width)
    local rows, definitions, entries = {}, {}, {}
    local value, enabled = nil, options.enabled ~= false
    local onValueChanged = options.onValueChanged

    local function refresh()
        for index, entry in ipairs(entries) do
            local row = rows[index]
            local usable = enabled and entry.enabled
            local selected = value == entry.value
            row.button:SetEnabled(usable)
            row.button:SetSelected(selected)
            row.rim(colors[usable and style.indicatorBorder or style.disabledIndicatorBorder])
            row.fill(colors[usable and style.indicatorBackground or style.disabledIndicatorBackground])
            row.dotColor(colors[usable and style.indicatorDot or style.disabledIndicatorDot])
            row.dot:SetShown(selected)
        end
    end

    local function layout()
        local count = #entries
        local width, height = frame:GetSize()
        local extent = vertical and height or width
        local gap = count > 1 and math.min(spacing, extent / (2 * (count - 1))) or 0
        local size = count > 0 and (extent - gap * (count - 1)) / count or 0
        for index, row in ipairs(rows) do
            local shown = index <= count and width > 0 and height > 0
            row.button:SetShown(shown)
            if shown then
                local offset = (index - 1) * (size + gap)
                row.button:SetPoint("TOPLEFT", frame, "TOPLEFT", vertical and 0 or offset, vertical and -offset or 0)
                row.button:SetSize(vertical and width or size, vertical and size or height)
            end
        end
    end

    local function createRow(index)
        local buttonStyle = {}
        for key, setting in pairs(style.button or {}) do buttonStyle[key] = setting end
        buttonStyle.padding = style.indicatorInset + indicatorSize + style.labelGap
        buttonStyle.textAlign = "LEFT"
        local button = context:CreateButton(frame, {
            style = buttonStyle, colors = options.colors, media = options.media,
            onClick = function()
                local entry = entries[index]
                if enabled and entry and entry.enabled then frame:SetValue(entry.value, true) end
            end,
        })
        local indicator = CreateFrame("Frame", nil, button)
        indicator:SetPoint("LEFT", button, "LEFT", style.indicatorInset, 0)
        indicator:SetSize(indicatorSize, indicatorSize)
        local fill, rim = lib.SettingsSurface(indicator, corner, indicatorSize / 2, style.indicatorBorderWidth,
            colors[style.indicatorBackground], colors[style.indicatorBorder])
        local dot = CreateFrame("Frame", nil, indicator)
        dot:SetPoint("CENTER", indicator)
        local radius = indicatorSize * style.dotScale / 2
        local dotColor, resizeDot = lib.PaintSurface(dot, corner, radius, 0, colors[style.indicatorDot], -1)
        local function resize(_, width, height)
            local side = math.min(indicatorSize, math.max(0, width - 2 * style.indicatorInset), height)
            indicator:SetShown(side > 2 * style.indicatorBorderWidth)
            if side <= 2 * style.indicatorBorderWidth then return end
            indicator:SetSize(side, side)
            local diameter = side * style.dotScale
            dot:SetSize(diameter, diameter)
            if resizeDot then resizeDot(diameter / 2) end
        end
        button:HookScript("OnSizeChanged", resize)
        resize(button, button:GetSize())
        return { button = button, dot = dot, dotColor = dotColor, rim = rim, fill = fill }
    end

    function frame.GetValue() return value end
    function frame.IsEnabled() return enabled end
    function frame.SetEnabled(_, nextEnabled)
        enabled = not not nextEnabled
        refresh()
    end

    function frame.SetValue(_, nextValue, notify)
        local entry = definitions[nextValue]
        if not entry or not entry.enabled or nextValue == value then return false end
        value = nextValue
        refresh()
        if notify and onValueChanged then onValueChanged(frame, value) end
        return true
    end

    function frame.SetEntries(_, nextEntries, notify)
        local list, byValue = {}, {}
        local first
        for index, entry in ipairs(nextEntries or {}) do
            local kind = type(entry.value)
            assert(kind == "string" or kind == "boolean" or (kind == "number" and entry.value == entry.value),
                "Radio entry value must be a string, number or boolean")
            assert(not byValue[entry.value], "Duplicate radio entry value: " .. tostring(entry.value))
            assert(type(entry.label) == "string", "Radio entry label must be a string")
            local item = { value = entry.value, label = entry.label, enabled = entry.enabled ~= false }
            list[index], byValue[item.value] = item, item
            if first == nil and item.enabled then first = item.value end
        end
        local previous = value
        entries, definitions = list, byValue
        if not definitions[value] or not definitions[value].enabled then value = first end
        for index, entry in ipairs(entries) do
            if not rows[index] then rows[index] = createRow(index) end
            rows[index].button:SetLabel(entry.label)
        end
        local count = #entries
        frame:SetHeight(options.height or (vertical and math.max(1, count) * rowHeight
            + math.max(0, count - 1) * spacing or rowHeight))
        layout()
        refresh()
        local changed = previous ~= value
        if changed and notify and onValueChanged then onValueChanged(frame, value) end
        return changed
    end

    frame:SetScript("OnSizeChanged", layout)
    frame:SetEntries(options.entries)
    if options.value ~= nil then frame:SetValue(options.value) end
    return frame
end
