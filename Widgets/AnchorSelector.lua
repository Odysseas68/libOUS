local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local positions = {
    { "TOPLEFT", "Top left" }, { "TOP", "Top" }, { "TOPRIGHT", "Top right" },
    { "LEFT", "Left" }, { "CENTER", "Center" }, { "RIGHT", "Right" },
    { "BOTTOMLEFT", "Bottom left" }, { "BOTTOM", "Bottom" }, { "BOTTOMRIGHT", "Bottom right" },
}

function lib.contextMethods:CreateAnchorSelector(parent, options)
    options = options or {}
    local style = lib.SettingsStyle(self, "anchorSelector", options)
    local buttonSize = options.buttonSize or style.buttonSize
    local spacing = options.spacing or style.spacing
    assert(buttonSize > 0 and buttonSize < math.huge and spacing >= 0 and spacing < math.huge,
        "Invalid anchor selector dimensions")
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    local buttons, captions = {}, {}
    local enabled = options.enabled ~= false
    local label
    local grid = 3 * buttonSize + 2 * spacing
    if options.showLabel then
        label = self:CreateLabel(frame, {
            style = style.labelStyle, justifyH = "CENTER", colors = options.colors,
        })
    end
    frame:SetSize(options.width or style.width or grid,
        options.height or style.height or (grid + (label and style.labelHeight + style.labelGap or 0)))

    local value
    function frame.GetValue() return value end
    function frame.IsEnabled() return enabled end
    function frame.SetEnabled(_, nextEnabled)
        enabled = not not nextEnabled
        for _, button in pairs(buttons) do button:SetEnabled(enabled) end
    end
    function frame.SetValue(_, anchor, notify)
        if not buttons[anchor] or anchor == value then return false end
        if value then buttons[value]:SetSelected(false) end
        value = anchor
        buttons[value]:SetSelected(true)
        if label then label:SetText(captions[value]) end
        if notify and options.onValueChanged then options.onValueChanged(frame, value) end
        return true
    end

    local defaultGlyphs = lib:GetTheme().anchorSelector.glyphs
    for _, position in ipairs(positions) do
        local anchor, caption = unpack(position)
        local buttonStyle = {}
        for key, setting in pairs(style.button or {}) do buttonStyle[key] = setting end
        buttonStyle.glyph = style.glyphs[anchor] or defaultGlyphs[anchor]
        captions[anchor] = caption
        buttons[anchor] = self:CreateIconButton(frame, {
            width = buttonSize, height = buttonSize, icon = false, enabled = enabled,
            style = buttonStyle, colors = options.colors, media = options.media,
            tooltip = options.tooltips and { body = caption } or nil,
            onClick = function() frame:SetValue(anchor, true) end,
        })
    end

    local function layout(_, width, height)
        local labelHeight = label and math.min(style.labelHeight, height / 4) or 0
        local labelGap = label and math.min(style.labelGap, height / 8) or 0
        local available = math.min(width, height - labelHeight - labelGap)
        local gap = math.min(spacing, available / 8)
        local size = math.min(buttonSize, (available - 2 * gap) / 3)
        local extent = 3 * size + 2 * gap
        local x = (width - extent) / 2
        for index, position in ipairs(positions) do
            local button = buttons[position[1]]
            button:SetShown(size >= 1)
            if size >= 1 then
                button:SetSize(size, size)
                button:SetPoint("TOPLEFT", frame, "TOPLEFT",
                    x + ((index - 1) % 3) * (size + gap), -math.floor((index - 1) / 3) * (size + gap))
            end
        end
        if label then
            label:SetShown(labelHeight >= 1)
            if labelHeight >= 1 then
                label:SetSize(width, labelHeight)
                label:SetPoint("TOP", frame, "TOP", 0, -extent - labelGap)
            end
        end
    end
    frame:SetScript("OnSizeChanged", layout)
    layout(frame, frame:GetSize())
    if not frame:SetValue(options.value) then frame:SetValue("CENTER") end
    return frame
end
