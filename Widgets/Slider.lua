local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function decimalPlaces(value)
    local text = ("%.12g"):format(value)
    local fraction = text:match("%.(%d+)") or ""
    local exponent = tonumber(text:match("e([+-]%d+)")) or 0
    return math.max(0, #fraction - exponent)
end

function lib.contextMethods.CreateSlider(context, parent, options)
    options = options or {}
    local style, colors, corner = lib.SettingsStyle(context, "slider", options)
    local minimum, maximum = options.min or 0, options.max or 100
    local step = options.step or style.step
    assert(minimum <= maximum and step >= 0, "Slider requires an ordered range and non-negative step")
    local precision = options.decimalPrecision
    if precision ~= nil then
        assert(type(precision) == "number" and precision >= 0 and precision <= 12 and precision % 1 == 0,
            "Slider decimalPrecision must be an integer from 0 to 12")
    elseif step > 0 then
        local places = math.max(decimalPlaces(step), decimalPlaces(minimum), decimalPlaces(maximum))
        if places <= 12 then precision = places end
    end
    local numberFormat = precision and ("%." .. precision .. "f") or "%.7g"
    local function displayValue(value)
        local text = numberFormat:format(value)
        if precision and precision > 0 then text = text:gsub("(%..-)0+$", "%1"):gsub("%.$", "") end
        return text == "-0" and "0" or text
    end

    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)
    local hasLabel = options.text ~= nil and options.text ~= ""
    local showValue = options.showValue ~= false
    local editable = showValue and options.editableValue == true
    local valueBoxHeight = options.valueBoxHeight or style.valueBoxHeight
    local headerHeight = (hasLabel or showValue) and style.headerHeight or 0
    if editable then headerHeight = math.max(headerHeight, valueBoxHeight + style.valueBoxGap) end
    local slider = CreateFrame("Slider", nil, frame)
    slider:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -headerHeight)
    slider:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
    slider:SetOrientation("HORIZONTAL")
    slider:EnableMouse(true)
    slider:SetMinMaxValues(minimum, maximum)
    slider:SetValueStep(step > 0 and step or 1)
    slider:SetObeyStepOnDrag(step > 0)
    slider:SetStepsPerPage(0)

    local track = CreateFrame("Frame", nil, slider)
    track:SetHeight(style.trackHeight)
    track:SetPoint("LEFT", slider, "LEFT", style.thumbSize / 2, 0)
    track:SetPoint("RIGHT", slider, "RIGHT", -style.thumbSize / 2, 0)
    lib.PaintSurface(track, corner, style.trackHeight / 2, 0, colors[style.track], -2)
    local fill = track:CreateTexture(nil, "BACKGROUND", nil, -1)
    fill:SetPoint("LEFT", track, "LEFT")
    fill:SetHeight(style.trackHeight)

    slider:SetThumbTexture(corner or lib:GetTheme().media.settingsCorner)
    local nativeThumb = slider:GetThumbTexture()
    nativeThumb:SetSize(style.thumbSize, style.thumbSize)
    nativeThumb:SetColorTexture(1, 1, 1, 0)
    local thumb = CreateFrame("Frame", nil, slider)
    thumb:SetAllPoints(nativeThumb)
    thumb:SetFrameLevel(track:GetFrameLevel() + 1)
    local tintThumb = lib.PaintSurface(thumb, corner, style.thumbRadius, 0, colors[style.thumb], -1)

    local valueBox, valueLabel, label, displayedText
    local function restoreValue()
        displayedText = displayValue(slider:GetValue())
        valueBox:SetValue(displayedText)
    end
    local function commitValue(_, text)
        local number = text ~= displayedText and tonumber(text)
        if number and number > -math.huge and number < math.huge then frame:SetValue(number, true) end
        restoreValue()
    end
    if editable then
        valueBox = context:CreateEditBox(frame, {
            width = options.valueBoxWidth or style.valueBoxWidth,
            height = valueBoxHeight,
            style = options.valueBoxStyle,
            onEnter = commitValue,
            onFocusLost = function(box, reason)
                if reason == "enter" then return end
                if reason == nil and options.commitOnFocusLost == true and frame:IsVisible() and box:IsEnabled() then
                    commitValue(box, box:GetValue())
                else
                    restoreValue()
                end
            end,
        })
        valueBox:SetPoint("TOPRIGHT")
        frame.valueBox = valueBox
    elseif showValue then
        valueLabel = frame:CreateFontString(nil, "OVERLAY", style.font)
        valueLabel:SetPoint("TOPRIGHT")
    end
    if hasLabel then
        label = frame:CreateFontString(nil, "OVERLAY", style.font)
        label:SetPoint("TOPLEFT")
        local display = valueBox or valueLabel
        label:SetPoint("TOPRIGHT", display or frame, display and "TOPLEFT" or "TOPRIGHT", -style.labelGap, 0)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        label:SetText(options.text)
    end

    local enabled, hovered, pressed = options.enabled ~= false, false, false
    local writing, last = false, slider:GetValue()
    local onValueChanged, formatValue = options.onValueChanged, options.formatValue
    local function refresh()
        local usable = slider:IsEnabled()
        local actual = slider:GetValue()
        local width = maximum > minimum and track:GetWidth() * (actual - minimum) / (maximum - minimum) or 0
        fill:SetShown(width > 0)
        if width > 0 then fill:SetWidth(width) end
        local gold = colors[usable and style.fill or style.disabledFill]
        fill:SetColorTexture(gold.r, gold.g, gold.b, gold.a or 1)
        tintThumb(colors[not usable and style.disabledThumb
            or pressed and style.pressedThumb or hovered and style.hoverThumb or style.thumb])
        local ink = colors[usable and style.text or style.disabledText]
        if label then label:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1) end
        if valueLabel then
            valueLabel:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
            valueLabel:SetText(formatValue and formatValue(actual) or displayValue(actual))
        end
        if valueBox and not valueBox.input:HasFocus() then restoreValue() end
    end

    function frame.GetValue() return slider:GetValue() end
    function frame.IsEnabled() return slider:IsEnabled() end
    function frame.SetEnabled(_, nextEnabled)
        enabled = not not nextEnabled
        if not enabled then pressed = false end
        slider:SetEnabled(enabled and maximum > minimum)
        if valueBox then valueBox:SetEnabled(slider:IsEnabled()) end
        refresh()
    end

    function frame.SetValue(_, value, notify)
        local target = math.max(minimum, math.min(maximum, value))
        if step > 0 and target > minimum and target < maximum then
            target = math.min(maximum, minimum + math.floor((target - minimum) / step + 0.5) * step)
        end
        local previous = slider:GetValue()
        if target == previous then return false end
        writing = true
        slider:SetValue(target)
        writing, last = false, slider:GetValue()
        refresh()
        if last == previous then return false end
        if notify and onValueChanged then onValueChanged(frame, last) end
        return true
    end

    slider:SetScript("OnValueChanged", function(_, value)
        if writing or last == value then return end
        last = value
        refresh()
        if slider:IsEnabled() and onValueChanged then onValueChanged(frame, value) end
    end)
    slider:SetScript("OnEnter", function() hovered = true; refresh() end)
    slider:SetScript("OnLeave", function() hovered = false; refresh() end)
    slider:SetScript("OnMouseDown", function(_, mouseButton)
        if mouseButton == "LeftButton" and slider:IsEnabled() then
            if valueBox and valueBox.input:HasFocus() then valueBox.input:ClearFocus() end
            pressed = true
            refresh()
        end
    end)
    slider:SetScript("OnMouseUp", function(_, mouseButton)
        if mouseButton == "LeftButton" then pressed = false; refresh() end
    end)
    slider:SetScript("OnHide", function() hovered, pressed = false, false; refresh() end)
    track:SetScript("OnSizeChanged", refresh)
    frame:SetValue(options.value or minimum)
    frame:SetEnabled(enabled)
    return frame
end
