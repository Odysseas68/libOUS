local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function finite(value)
    return type(value) == "number" and value > -math.huge and value < math.huge
end

local function validRange(minimum, maximum)
    return finite(minimum) and finite(maximum) and minimum <= maximum and finite(maximum - minimum)
end

function lib.contextMethods.CreateStatusBar(context, parent, options)
    options = options or {}
    local style, colors = lib.SettingsStyle(context, "statusBar", options)
    local minimum, maximum = options.min or 0, options.max or 100
    local orientation = options.orientation or style.orientation
    local duration = options.duration or style.duration
    assert(validRange(minimum, maximum), "StatusBar requires a finite ordered range")
    assert(orientation == "HORIZONTAL" or orientation == "VERTICAL", "Invalid StatusBar orientation")
    assert(finite(duration) and duration > 0, "StatusBar duration must be positive")

    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)
    local native = CreateFrame("StatusBar", nil, frame)
    native:SetOrientation(orientation)
    native:SetReverseFill(options.reverseFill == true)
    local borderWidth = options.borderWidth or style.borderWidth
    local borderEnabled = options.border
    if borderEnabled == nil then borderEnabled = style.border end
    assert(finite(borderWidth) and borderWidth >= 0, "StatusBar border width must be non-negative")
    if not borderEnabled then borderWidth = 0 end
    if borderWidth > 0 then
        local ink = colors[style.borderColor]
        local edge = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
        edge:SetAllPoints()
        edge:SetColorTexture(ink.r, ink.g, ink.b, ink.a or 1)
    end
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(native)
    local label

    local function layout(_, width, height)
        local inset = math.min(borderWidth, math.max(0, (math.min(width, height) - 1) / 2))
        native:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
        native:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
    end
    frame:SetScript("OnSizeChanged", layout)
    layout(frame, frame:GetSize())

    local function resolveInk(color, opacity)
        local ink = type(color) == "string" and colors[color] or color
        assert(type(ink) == "table" and finite(ink.r) and finite(ink.g) and finite(ink.b), "Invalid StatusBar color")
        local alpha = ink.a or 1
        assert(ink.r >= 0 and ink.r <= 1 and ink.g >= 0 and ink.g <= 1 and ink.b >= 0 and ink.b <= 1
            and finite(alpha) and alpha >= 0 and alpha <= 1, "StatusBar color channels must be in [0, 1]")
        assert(finite(opacity) and opacity >= 0 and opacity <= 1, "Invalid StatusBar opacity")
        return ink.r, ink.g, ink.b, alpha * opacity
    end

    local fillR, fillG, fillB, fillA = resolveInk(options.fillColor or style.fillColor,
        options.fillOpacity or style.fillOpacity)
    function frame.SetFillColor(_, color, opacity)
        fillR, fillG, fillB, fillA = resolveInk(color, opacity or style.fillOpacity)
        native:SetStatusBarColor(fillR, fillG, fillB, fillA)
    end

    function frame.SetBackground(_, color, opacity)
        background:SetColorTexture(resolveInk(color, opacity or style.backgroundOpacity))
    end

    local function applyTexture(texture)
        return (type(texture) == "string" or type(texture) == "number") and native:SetStatusBarTexture(texture)
    end
    function frame.SetFillTexture(_, texture)
        local resolved = context:ResolveMedia("statusBarTexture", texture)
        local applied = applyTexture(resolved)
        if not applied then
            local fallback = context:ResolveMedia("statusBarTexture")
            if fallback == resolved or not applyTexture(fallback) then
                applyTexture(lib:GetTheme().media.statusBarTexture)
            end
        end
        native:SetStatusBarColor(fillR, fillG, fillB, fillA)
        return not not applied
    end

    local target, displayed = minimum, minimum
    local text = options.text
    if text == nil and options.formatValue then text = true end
    local function updateText()
        if not label then return end
        local content = text
        if text == true then
            if options.formatValue then
                content = options.formatValue(displayed, minimum, maximum)
            else
                content = ("%.4g"):format(displayed)
            end
        end
        label:SetText(content or "")
    end

    function frame.SetText(_, value)
        assert(value == nil or type(value) == "boolean" or type(value) == "string", "Invalid StatusBar text")
        text = value
        if value and not label then
            label = context:CreateLabel(frame, {
                style = style.textStyle, colors = options.colors,
                font = options.font, fontSize = options.fontSize or style.fontSize,
                color = options.textColor or style.textColor,
                justifyH = options.justifyH or style.justifyH, justifyV = options.justifyV or style.justifyV,
            })
            label:SetAllPoints(native)
            label:SetFrameLevel(native:GetFrameLevel() + 1)
        end
        if label then label:SetShown(not not value) end
        updateText()
    end

    local function render(value)
        displayed = value
        native:SetValue(maximum > minimum and value or 0)
        updateText()
    end

    local function finish()
        frame:SetScript("OnUpdate", nil)
        render(target)
    end

    local function clamp(value) return math.max(minimum, math.min(maximum, value)) end
    local function applyRange()
        if minimum == maximum then native:SetMinMaxValues(0, 1) else native:SetMinMaxValues(minimum, maximum) end
    end

    function frame.GetRange() return minimum, maximum end
    function frame.GetValue() return target end
    function frame.GetDisplayedValue() return displayed end
    function frame.SetRange(_, low, high)
        if not validRange(low, high) or (low == minimum and high == maximum) then return false end
        minimum, maximum = low, high
        target = clamp(target)
        applyRange()
        finish()
        return true
    end

    function frame.SetValue(_, value, smooth)
        if not finite(value) then return false end
        local nextValue = clamp(value)
        if smooth == nil then smooth = options.smooth == true end
        local changed = nextValue ~= target
        target = nextValue
        if not smooth or not frame:IsVisible() or displayed == target then
            finish()
        elseif changed then
            local from, elapsed = displayed, 0
            frame:SetScript("OnUpdate", function(_, dt)
                elapsed = elapsed + dt
                if elapsed >= duration then
                    finish()
                else
                    render(from + (target - from) * (1 - (1 - elapsed / duration) ^ 3))
                end
            end)
        end
        return changed
    end

    frame:SetScript("OnHide", function()
        if frame:GetScript("OnUpdate") then finish() end
    end)
    frame:SetFillTexture(options.texture)
    frame:SetBackground(options.backgroundColor or style.backgroundColor, options.backgroundOpacity)
    applyRange()
    frame:SetText(text)
    frame:SetValue(finite(options.value) and options.value or minimum, false)
    return frame
end
