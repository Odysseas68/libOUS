local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function overlay(target, source)
    for key, value in pairs(source or {}) do target[key] = value end
    return target
end

function lib.contextMethods.CreateSwitch(context, parent, options)
    options = options or {}
    local theme, default = context:GetTheme(), lib:GetTheme()
    local themed, overrides = theme.switch or {}, options.style or {}
    local style = overlay(overlay(overlay({}, default.switch), themed), overrides)
    local colors = overlay(overlay(overlay({}, default.colors), theme.colors), options.colors)
    local states = {}
    for name, state in pairs(default.switch.states) do
        states[name] = overlay(overlay(overlay({}, state), themed.states and themed.states[name]),
            overrides.states and overrides.states[name])
    end
    local media = options.media or {}
    local corner = context:ResolveMedia("switchCorner", media.switchCorner)
    local surface = context:ResolveMedia("switchSurface", media.switchSurface)
    local duration = style.duration
    assert(type(duration) == "number" and duration >= 0 and duration < math.huge,
        "Switch duration must be non-negative and finite")
    assert(options.value == nil or type(options.value) == "boolean", "Switch value must be boolean")

    local button = CreateFrame("Button", nil, parent or UIParent)
    button:SetSize(options.width or style.width, options.height or style.height)
    button:RegisterForClicks("LeftButtonUp")
    button:SetPropagateMouseClicks(false)

    local value = options.value == true
    local initial = states[value and "on" or "off"]
    local radius = math.min(button:GetSize()) / 2
    local border, resizeBorder = lib.PaintSurface(button, corner, radius, 0, colors[initial.border], -2)
    local track, resizeTrack = lib.PaintSurface(button, corner, math.max(0, radius - style.borderWidth),
        style.borderWidth, colors[initial.track], -1)

    local thumb = CreateFrame("Frame", nil, button)
    local paintThumb, resizeThumb = lib.PaintSurface(thumb, corner, radius, 0, colors[initial.thumb], -1)
    local finishTexture
    if surface then
        finishTexture = thumb:CreateTexture(nil, "BACKGROUND")
        finishTexture:SetAllPoints()
        finishTexture:SetTexture(surface)
    end

    local label
    local showLabels = options.showLabels
    if showLabels == nil then showLabels = style.showLabels end
    if showLabels then
        label = button:CreateFontString(nil, "OVERLAY", style.font)
    end

    local hovered, pressed = false, false
    local position, travel = value and 1 or 0, 0
    local labelCenter, labelHalfWidth = 0, 0
    local function placeThumb()
        local left = style.inset + position * travel
        thumb:SetPoint("LEFT", button, "LEFT", left, 0)
        if label then
            local thumbRadius = thumb:GetWidth() / 2
            local separation = math.abs(left + thumbRadius - labelCenter) - thumbRadius - labelHalfWidth
            local clearance = separation - style.labelGap
            local alpha = 0
            if clearance > 0 then
                alpha = style.labelFade > 0 and math.min(1, clearance / style.labelFade) or 1
            end
            label:SetAlpha(alpha)
        end
    end

    local function refresh()
        local state = states[value and "on" or "off"]
        local surfaceKey = not button:IsEnabled() and state.disabledTrack
            or pressed and hovered and state.pressedTrack or hovered and state.hoverTrack or state.track
        border(colors[button:IsEnabled() and state.border or state.disabledBorder])
        track(colors[surfaceKey])
        local metal = colors[button:IsEnabled() and state.thumb or state.disabledThumb]
        paintThumb(metal)
        if finishTexture then finishTexture:SetVertexColor(metal.r, metal.g, metal.b, style.surfaceAlpha) end
        if label then
            local text = colors[button:IsEnabled() and state.text or state.disabledText]
            label:SetTextColor(text.r, text.g, text.b, text.a or 1)
            label:SetText(value and style.onText or style.offText)
            local width = button:GetWidth()
            local offset = thumb:GetWidth() / 2
            labelCenter = width / 2 + (value and -offset or offset)
            labelHalfWidth = label:GetStringWidth() / 2
            label:SetPoint("CENTER", button, "LEFT", labelCenter, 0)
        end
        placeThumb()
    end

    local function layout(_, width, height)
        local space = math.max(1, width - 2 * style.inset)
        local size = math.max(1, math.min(height - 2 * style.inset, space / 2))
        local cornerRadius = math.min(width, height) / 2
        if resizeBorder then resizeBorder(cornerRadius) end
        if resizeTrack then resizeTrack(math.max(0, cornerRadius - style.borderWidth)) end
        thumb:SetSize(size, size)
        if resizeThumb then resizeThumb(size / 2) end
        travel = space - size
        refresh()
    end

    local function finish()
        button:SetScript("OnUpdate", nil)
        position = value and 1 or 0
        placeThumb()
    end

    local function slide()
        if duration == 0 or not button:IsVisible() or not button:IsEnabled() then
            finish()
            return
        end
        local start, target, elapsed = position, value and 1 or 0, 0
        button:SetScript("OnUpdate", function(_, delta)
            elapsed = elapsed + delta
            if elapsed >= duration then
                finish()
                return
            end
            local t = elapsed / duration
            position = start + (target - start) * t * t * (3 - 2 * t)
            placeThumb()
        end)
    end

    local onValueChanged = options.onValueChanged
    function button.GetValue()
        return value
    end

    function button.SetValue(_, nextValue, notify)
        assert(type(nextValue) == "boolean", "Switch value must be boolean")
        if value == nextValue then return false end
        value = nextValue
        refresh()
        slide()
        if notify and onValueChanged then onValueChanged(button, value) end
        return true
    end

    button:SetScript("OnSizeChanged", layout)
    button:SetScript("OnEnter", function() hovered = true; refresh() end)
    button:SetScript("OnLeave", function() hovered, pressed = false, false; refresh() end)
    button:SetScript("OnMouseDown", function(self, mouseButton)
        if self:IsEnabled() and mouseButton == "LeftButton" then pressed = true; refresh() end
    end)
    button:SetScript("OnMouseUp", function(_, mouseButton)
        if mouseButton == "LeftButton" then pressed = false; refresh() end
    end)
    button:SetScript("OnEnable", refresh)
    button:SetScript("OnDisable", function() pressed = false; finish(); refresh() end)
    button:SetScript("OnHide", function() hovered, pressed = false, false; finish(); refresh() end)
    button:SetScript("OnClick", function(self)
        if self:IsEnabled() then self:SetValue(not value, true) end
    end)

    layout(button, button:GetSize())
    if options.enabled == false then button:Disable() end
    return button
end
