local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods:CreateScrollContainer(parent, options)
    options = options or {}
    local theme, default = self:GetTheme(), lib:GetTheme()
    local style, fallback = theme.scrollContainer or {}, default.scrollContainer
    local gap = options.gap or style.gap or fallback.gap
    local step = options.scrollStep or style.scrollStep or fallback.scrollStep
    local duration = options.scrollDuration or style.scrollDuration or fallback.scrollDuration
    local smooth = options.smoothScroll
    if smooth == nil then smooth = style.smoothScroll end
    if smooth == nil then smooth = fallback.smoothScroll end
    assert(step > 0, "ScrollContainer step must be positive")
    assert(duration > 0, "ScrollContainer duration must be positive")

    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width or fallback.width, options.height or style.height or fallback.height)
    local target, start, elapsed, direction
    local function cancelScroll()
        if target == nil then return end
        target, direction = nil, nil
        frame:SetScript("OnUpdate", nil)
    end
    local onWheel
    local barOptions = {}
    for key, value in pairs(options.scrollBar or {}) do barOptions[key] = value end
    barOptions.min, barOptions.max, barOptions.value, barOptions.step = 0, 0, 0, 0
    barOptions.visibleFraction = 1
    barOptions.onValueChanged = function(_, value) frame:SetScroll(value) end
    barOptions.onMouseDown = cancelScroll
    barOptions.onMouseWheel = function(_, delta) onWheel(frame, delta) end
    local bar = self:CreateScrollBar(frame, barOptions)
    bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT")
    bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")

    local viewport = CreateFrame("ScrollFrame", nil, frame)
    viewport:SetPoint("TOPLEFT", frame, "TOPLEFT")
    viewport:SetPoint("BOTTOMRIGHT", bar, "BOTTOMLEFT", -gap, 0)
    viewport:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, viewport)
    content:SetSize(1, math.max(1, options.contentHeight or 0))
    viewport:SetScrollChild(content)
    frame.viewport, frame.content, frame.scrollBar = viewport, content, bar

    local range = math.max(0, viewport:GetVerticalScrollRange())
    local offset = viewport:GetVerticalScroll()
    local enabled = options.enabled ~= false

    local function onVerticalScroll(_, reportedOffset)
        -- The scroll event carries the new position even during a native layout update.
        offset = reportedOffset
        bar:SetValue(offset)
    end

    local function updateThumbSize()
        if bar:GetThumbMode() ~= "proportional" then return end
        local height = math.max(1, viewport:GetHeight())
        bar:SetVisibleFraction(height / (height + range))
    end

    local function clamp(value) return math.max(0, math.min(range, value)) end
    local function applyScroll(requestedOffset)
        local position = clamp(requestedOffset)
        local previous = offset
        if position == previous then return end
        viewport:SetVerticalScroll(position)
        -- The viewport may already be at this position after a native range clamp.
        if offset == previous and viewport:GetVerticalScroll() == position then
            onVerticalScroll(viewport, position)
        end
    end

    local function advance(_, dt)
        elapsed = elapsed + dt
        if elapsed >= duration then
            local destination = target
            cancelScroll()
            applyScroll(destination)
        else
            local progress = 1 - (1 - elapsed / duration) ^ 3
            applyScroll(start + (target - start) * progress)
        end
    end

    onWheel = function(_, delta)
        if not enabled or delta == 0 then return end
        local distance = -delta * step
        if not smooth then
            applyScroll(offset + distance)
            return
        end
        local nextDirection = distance > 0
        local base = target and direction == nextDirection and target or offset
        local destination = clamp(base + distance)
        if destination == target then return end
        if destination == offset then
            cancelScroll()
        else
            target, start, elapsed, direction = destination, offset, 0, nextDirection
            frame:SetScript("OnUpdate", advance)
        end
    end

    function frame.GetScroll() return offset end
    function frame.GetScrollRange() return range end
    function frame.SetScroll(_, requestedOffset)
        cancelScroll()
        applyScroll(requestedOffset)
    end
    function frame.IsEnabled() return enabled end
    local barEnabled = barOptions.enabled ~= false
    function frame.SetEnabled(_, value)
        enabled = not not value
        if not enabled then cancelScroll() end
        viewport:EnableMouseWheel(enabled)
        bar:SetEnabled(enabled and barEnabled)
    end

    local function onScrollRangeChanged(_, _, reportedRange)
        local nextRange = math.max(0, reportedRange)
        if range ~= nextRange then cancelScroll() end
        range = nextRange
        bar:SetRange(0, range)
        updateThumbSize()
        applyScroll(offset)
        bar:SetValue(offset)
        bar:SetShown(not options.hideWhenFits or range > 0)
    end

    local function updateExtent()
        viewport:UpdateScrollChildRect()
        updateThumbSize()
    end

    function frame.SetContentHeight(_, height)
        content:SetHeight(math.max(1, height))
    end

    function frame.SetScrollStep(_, value)
        assert(value > 0, "ScrollContainer step must be positive")
        step = value
    end

    viewport:SetScript("OnMouseWheel", onWheel)
    frame:HookScript("OnHide", cancelScroll)
    frame:SetEnabled(enabled)
    viewport:SetScript("OnVerticalScroll", onVerticalScroll)
    viewport:SetScript("OnScrollRangeChanged", onScrollRangeChanged)
    content:SetScript("OnSizeChanged", updateExtent)
    local function resize(_, width)
        if width > 0 and width ~= content:GetWidth() then
            content:SetWidth(width)
        else
            updateExtent()
        end
    end
    viewport:SetScript("OnSizeChanged", resize)
    resize(viewport, viewport:GetWidth())
    onScrollRangeChanged(viewport, 0, range)
    return frame
end
