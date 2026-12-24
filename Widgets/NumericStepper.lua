local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function finite(value)
    return type(value) == "number" and value > -math.huge and value < math.huge
end

function lib.contextMethods.CreateNumericStepper(context, parent, options)
    options = options or {}
    local style = lib.SettingsStyle(context, "numericStepper", options)
    local minimum, maximum = options.min or 0, options.max or 100
    local step = options.step or style.step
    assert(finite(minimum) and finite(maximum) and minimum <= maximum and finite(step) and step > 0
        and finite((maximum - minimum) / step), "NumericStepper requires a finite ordered range and a positive step")
    local displayValue = lib.NumberDisplay("NumericStepper", minimum, maximum, step, options.decimalPrecision)

    local buttonWidth = options.buttonWidth or style.buttonWidth
    local buttonHeight = options.buttonHeight or style.buttonHeight
    local fieldWidth = options.fieldWidth or style.fieldWidth
    local fieldHeight = options.fieldHeight or style.fieldHeight
    local gap = options.gap or style.gap
    assert(buttonWidth > 0 and buttonHeight > 0 and fieldHeight > 0 and gap >= 0
        and (not fieldWidth or fieldWidth > 0), "Invalid NumericStepper dimensions")
    local width = options.width or (fieldWidth and fieldWidth + 2 * (buttonWidth + gap)) or style.width
    local height = options.height or math.max(style.height, buttonHeight, fieldHeight)
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(width, height)

    local value, displayedText = minimum
    local enabled = options.enabled ~= false
    local adjusting = false
    local onValueChanged = options.onValueChanged
    local field, minusButton, plusButton

    local function stepValue(index)
        if index <= 0 then return minimum end
        -- Normalize arithmetic noise so typed and button-driven steps compare consistently.
        local target = minimum + index * step
        if target >= maximum then return maximum end
        local rounded = tonumber(("%.15g"):format(target))
        if math.abs(target - rounded) < step * 0.000001 then target = rounded end
        return math.max(minimum, math.min(maximum, target))
    end

    local function stepIndex(target)
        return math.floor((target - minimum) / step + 0.5)
    end

    local function restore()
        displayedText = displayValue(value)
        field:SetValue(displayedText)
    end

    local function refresh()
        local usable = enabled and maximum > minimum
        field:SetEnabled(usable)
        minusButton:SetEnabled(usable and value > minimum)
        plusButton:SetEnabled(usable and value < maximum)
        restore()
    end

    function frame.GetValue() return value end
    function frame.IsEnabled() return enabled end
    function frame.SetEnabled(_, nextEnabled)
        enabled = not not nextEnabled
        refresh()
    end

    function frame.SetValue(_, target, notify)
        if not finite(target) then return false end
        if target <= minimum then
            target = minimum
        elseif target >= maximum then
            target = maximum
        else
            local nearest = stepValue(stepIndex(target))
            target = maximum - target < math.abs(nearest - target) and maximum or nearest
        end
        if target == value then return false end
        value = target
        refresh()
        if notify and onValueChanged then onValueChanged(frame, value) end
        return true
    end

    local function commit(_, text)
        if enabled and text ~= displayedText then frame:SetValue(tonumber(text), true) end
        restore()
    end

    field = context:CreateEditBox(frame, {
        style = options.fieldStyle or style.field, colors = options.colors, media = options.media,
        onEnter = commit,
        onEscape = restore,
        onFocusLost = function(box, reason)
            if reason == "enter" then return end
            if reason == nil and not adjusting and options.commitOnFocusLost == true
                and enabled and frame:IsVisible() and box:IsEnabled() then
                commit(box, box:GetValue())
            else
                restore()
            end
        end,
    })

    local function adjust(direction)
        adjusting = true
        field.input:ClearFocus()
        adjusting = false
        local index = stepIndex(value)
        local nearest = stepValue(index)
        if (direction > 0 and nearest <= value) or (direction < 0 and nearest >= value) then
            index = index + direction
        end
        frame:SetValue(stepValue(index), true)
    end

    local function createButton(glyph, direction)
        local buttonStyle = {}
        for key, setting in pairs(style.button or {}) do buttonStyle[key] = setting end
        buttonStyle.glyph = glyph
        return context:CreateIconButton(frame, {
            style = buttonStyle, colors = options.colors, media = options.media, icon = false,
            onClick = function() adjust(direction) end,
        })
    end

    minusButton = createButton(style.decrementGlyph, -1)
    plusButton = createButton(style.incrementGlyph, 1)
    field:SetPoint("CENTER", frame)
    minusButton:SetPoint("RIGHT", field, "LEFT", -gap, 0)
    plusButton:SetPoint("LEFT", field, "RIGHT", gap, 0)

    local function layout(_, widthNow, heightNow)
        local shown = widthNow > 0 and heightNow > 0
        field:SetShown(shown)
        minusButton:SetShown(shown)
        plusButton:SetShown(shown)
        if not shown then return end
        local actualGap = math.min(gap, widthNow / 8)
        local available = widthNow - 2 * actualGap
        local buttonSide = math.min(buttonWidth, available / 3)
        local availableField = available - 2 * buttonSide
        field:SetSize(math.min(fieldWidth or availableField, availableField), math.min(fieldHeight, heightNow))
        minusButton:SetSize(buttonSide, math.min(buttonHeight, heightNow))
        plusButton:SetSize(buttonSide, math.min(buttonHeight, heightNow))
        minusButton:SetPoint("RIGHT", field, "LEFT", -actualGap, 0)
        plusButton:SetPoint("LEFT", field, "RIGHT", actualGap, 0)
    end

    frame:SetScript("OnSizeChanged", layout)
    layout(frame, frame:GetSize())
    frame:SetValue(options.value)
    refresh()
    return frame
end
