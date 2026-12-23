local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods.CreateCheckbox(context, parent, options)
    options = options or {}
    local style, colors, corner = lib.SettingsStyle(context, "checkbox", options)
    local size = options.size or style.size
    local text = options.text or ""
    assert(options.value == nil or type(options.value) == "boolean", "Checkbox value must be boolean")
    local button = CreateFrame("Button", nil, parent or UIParent)
    button:SetSize(options.width or (text == "" and size or style.width),
        options.height or (text == "" and size or math.max(size, style.height)))
    button:RegisterForClicks("LeftButtonUp")
    local box = CreateFrame("Frame", nil, button)
    box:SetPoint("LEFT")
    local function layout(_, width, height)
        local side = math.min(size, width, height)
        box:SetSize(side, side)
    end
    button:SetScript("OnSizeChanged", layout)
    layout(button, button:GetSize())
    local fill, border = lib.SettingsSurface(box, corner, style.radius, style.borderWidth,
        colors[style.off], colors[style.border])
    local mark = lib.SettingsGlyph(box, style.mark)
    local label = button:CreateFontString(nil, "OVERLAY", style.font)
    button.label = label
    label:SetPoint("LEFT", box, "RIGHT", style.gap, 0)
    label:SetPoint("RIGHT")
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    function button.SetLabel(_, value)
        label:SetText(value)
        label:SetShown(value ~= nil and value ~= "")
    end
    if not options.deferLabel then button:SetLabel(text) end

    local value = options.value == true
    local hovered, pressed = false, false
    local onValueChanged = options.onValueChanged
    local function refresh()
        local enabled = button:IsEnabled()
        local key = not enabled and (value and style.disabledOn or style.disabledOff)
            or hovered and pressed and (value and style.pressedOn or style.pressedOff)
            or hovered and (value and style.hoverOn or style.hoverOff)
            or (value and style.on or style.off)
        fill(colors[key])
        border(colors[not enabled and style.disabledBorder or hovered and style.hoverBorder or style.border])
        mark(value and colors[enabled and style.markColor or style.disabledMark] or nil)
        local ink = colors[enabled and style.text or style.disabledText]
        label:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
    end

    function button.GetValue() return value end
    function button.SetValue(_, nextValue, notify)
        assert(type(nextValue) == "boolean", "Checkbox value must be boolean")
        if value == nextValue then return false end
        value = nextValue
        refresh()
        if notify and onValueChanged then onValueChanged(button, value) end
        return true
    end

    button:SetScript("OnEnter", function() hovered = true; refresh() end)
    button:SetScript("OnLeave", function() hovered, pressed = false, false; refresh() end)
    button:SetScript("OnMouseDown", function(self, mouseButton)
        if self:IsEnabled() and mouseButton == "LeftButton" then pressed = true; refresh() end
    end)
    button:SetScript("OnMouseUp", function(_, mouseButton)
        if mouseButton == "LeftButton" then pressed = false; refresh() end
    end)
    button:SetScript("OnHide", function() hovered, pressed = false, false; refresh() end)
    button:SetScript("OnEnable", refresh)
    button:SetScript("OnDisable", function() pressed = false; refresh() end)
    button:SetScript("OnClick", function(self)
        if self:IsEnabled() then self:SetValue(not value, true) end
    end)
    if options.enabled == false then button:Disable() end
    refresh()
    return button
end
