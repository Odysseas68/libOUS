local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function overlay(target, source)
    for key, value in pairs(source or {}) do target[key] = value end
    return target
end

function lib.contextMethods.CreateScrollBar(context, parent, options)
    options = options or {}
    local theme, default = context:GetTheme(), lib:GetTheme()
    local style = overlay(overlay(overlay({}, default.scrollBar), theme.scrollBar), options.style)
    local thumbStyle = options.thumbStyle or style.thumbStyle
    assert(thumbStyle == "slim" or thumbStyle == "grip", "Invalid ScrollBar thumb style")
    local thumbWidth = options.style and options.style.thumbWidth
        or (thumbStyle == "grip" and style.gripThumbWidth or style.thumbWidth)
    local colors = overlay(overlay(overlay({}, default.colors), theme.colors), options.colors)
    local media = options.media or {}
    local corner = context:ResolveMedia("scrollCorner", media.scrollCorner)
    local gripPath = thumbStyle == "grip" and context:ResolveMedia("scrollGrip", media.scrollGrip)
    local minimum, maximum = options.min or 0, options.max or 100
    local step = options.step or style.step
    assert(minimum <= maximum, "ScrollBar minimum must not exceed its maximum")
    assert(step >= 0, "ScrollBar step must be non-negative")

    local bar = CreateFrame("Frame", nil, parent or UIParent)
    bar:SetSize(options.width or style.width, options.height or style.height)
    local slider = CreateFrame("Slider", nil, bar)
    slider:SetAllPoints()
    slider:SetOrientation("VERTICAL")
    slider:EnableMouse(true)
    slider:SetMinMaxValues(minimum, maximum)
    -- Keep a positive native step while allowing fractional mouse input in continuous mode.
    slider:SetValueStep(step > 0 and step or 1)
    slider:SetObeyStepOnDrag(step > 0)
    slider:SetValue(options.value or minimum)

    local track = CreateFrame("Frame", nil, slider)
    track:SetWidth(style.trackWidth)
    track:SetPoint("TOP", slider, "TOP")
    track:SetPoint("BOTTOM", slider, "BOTTOM")
    local trackRadius = style.trackWidth / 2
    local _, sizeTrackCorners = lib.PaintSurface(track, corner, trackRadius, 0, colors[style.track], -1)

    -- Let the native slider own dragging and track clicks. Its transparent thumb anchors the themed art.
    slider:SetThumbTexture(corner or default.media.scrollCorner)
    local nativeThumb = slider:GetThumbTexture()
    nativeThumb:SetColorTexture(1, 1, 1, 0)
    local thumb = CreateFrame("Frame", nil, slider)
    thumb:SetFrameLevel(track:GetFrameLevel() + 1)
    thumb:SetPoint("CENTER", nativeThumb, "CENTER")
    local thumbRadius = thumbWidth / 2
    local tintThumb, sizeThumbCorners = lib.PaintSurface(thumb, corner, thumbRadius, 0, colors[style.thumb], -1)
    local grip
    if gripPath and style.gripWidth > 0 and style.gripHeight > 0 then
        grip = thumb:CreateTexture(nil, "OVERLAY")
        grip:SetTexture(gripPath)
        grip:SetPoint("CENTER", thumb, "CENTER")
    end

    local thumbSize = options.thumbSize or style.thumbSize
    local minThumbSize = options.minThumbSize or style.minThumbSize
    local maxThumbSize = options.maxThumbSize or style.maxThumbSize or math.huge
    local mode = options.thumbMode or style.thumbMode
    assert(mode == nil or mode == "fixed" or mode == "proportional", "Invalid ScrollBar thumb mode")
    assert(minThumbSize >= 0 and minThumbSize <= maxThumbSize, "Invalid ScrollBar thumb size limits")
    local fraction = options.visibleFraction
    if mode == "fixed" then fraction = nil end
    if mode == "proportional" and fraction == nil then fraction = 1 end
    if fraction then fraction = math.max(0, math.min(1, fraction)) end
    local enabled, hovered, pressed = options.enabled ~= false, false, false
    local function usable()
        return enabled and maximum > minimum and bar:GetHeight() > 1
    end
    local function layout()
        local height = math.max(1, bar:GetHeight())
        local length = fraction and fraction * height or thumbSize
        local limit = maximum > minimum and height - 1 or height
        length = math.max(1, math.min(limit, maxThumbSize, math.max(minThumbSize, length)))
        local width = bar:GetWidth()
        if nativeThumb:GetWidth() ~= width or nativeThumb:GetHeight() ~= length then
            nativeThumb:SetSize(width, length)
        end
        thumb:SetSize(thumbWidth, length)
        if sizeThumbCorners then sizeThumbCorners(math.min(thumbRadius, length / 2)) end
        if sizeTrackCorners then sizeTrackCorners(math.min(trackRadius, height / 2)) end
        if grip then
            local scale = math.min(1, thumbWidth * 0.75 / style.gripWidth, length * 0.5 / style.gripHeight)
            grip:SetSize(style.gripWidth * scale, style.gripHeight * scale)
        end
    end

    local function refresh()
        local active = usable()
        if slider:IsEnabled() ~= active then slider:SetEnabled(active) end
        if not active then pressed = false end
        local key = not active and style.disabledThumb
            or pressed and style.pressedThumb or hovered and style.hoverThumb or style.thumb
        tintThumb(colors[key])
        if grip then
            local ink = colors[not active and style.disabledGrip
                or pressed and style.pressedGrip or hovered and style.hoverGrip or style.grip]
            grip:SetVertexColor(ink.r, ink.g, ink.b, (ink.a or 1) * style.gripOpacity)
        end
    end

    local writing, lastValue = false, slider:GetValue()
    local onValueChanged = options.onValueChanged
    function bar.GetValue() return slider:GetValue() end
    function bar.GetRange() return minimum, maximum end
    function bar.IsEnabled() return usable() end
    function bar.GetThumbMode() return fraction and "proportional" or "fixed" end

    function bar.SetValue(_, value, notify)
        local previous = slider:GetValue()
        local target = math.max(minimum, math.min(maximum, value))
        if target == previous then return false end
        writing = true
        slider:SetValue(target)
        local actual = slider:GetValue()
        writing, lastValue = false, actual
        if actual == previous then return false end
        if notify and onValueChanged then onValueChanged(bar, actual) end
        return true
    end

    function bar.SetRange(_, low, high)
        assert(low <= high, "ScrollBar minimum must not exceed its maximum")
        if low == minimum and high == maximum then return end
        minimum, maximum = low, high
        local previous = slider:GetValue()
        writing = true
        slider:SetMinMaxValues(low, high)
        slider:SetValue(math.max(low, math.min(high, previous)))
        writing, lastValue = false, slider:GetValue()
        layout()
        refresh()
    end

    function bar.SetStep(_, value)
        assert(value >= 0, "ScrollBar step must be non-negative")
        writing = true
        slider:SetValueStep(value > 0 and value or 1)
        slider:SetObeyStepOnDrag(value > 0)
        writing, lastValue = false, slider:GetValue()
    end

    function bar.SetEnabled(_, value)
        enabled = not not value
        refresh()
    end

    function bar.SetThumbSize(_, size)
        thumbSize, fraction = size, nil
        layout()
    end

    function bar.SetVisibleFraction(_, value)
        local nextFraction = math.max(0, math.min(1, value))
        if fraction == nextFraction then return end
        fraction = nextFraction
        layout()
    end

    slider:SetScript("OnValueChanged", function(_, value)
        if writing or value == lastValue then return end
        lastValue = value
        if bar:IsEnabled() and onValueChanged then onValueChanged(bar, value) end
    end)
    slider:SetScript("OnEnter", function() hovered = true; refresh() end)
    slider:SetScript("OnLeave", function() hovered = false; refresh() end)
    slider:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" and bar:IsEnabled() then
            pressed = true
            refresh()
            if options.onMouseDown then options.onMouseDown(bar) end
        end
    end)
    slider:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then pressed = false; refresh() end
    end)
    slider:SetScript("OnHide", function() hovered, pressed = false, false; refresh() end)
    local onMouseWheel = options.onMouseWheel
    if onMouseWheel then
        slider:EnableMouseWheel(true)
        slider:SetScript("OnMouseWheel", function(_, delta) onMouseWheel(bar, delta) end)
    end
    bar:SetScript("OnSizeChanged", function()
        layout()
        refresh()
    end)
    layout()
    refresh()
    return bar
end
