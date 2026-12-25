local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local order = { "lock", "pin", "minimize", "maximize", "close" }

function lib.GetWindowManagement(default, selected, options, close)
    if not options then return end
    local style = {}
    for key, value in pairs(default) do style[key] = value end
    for key, value in pairs(selected or {}) do style[key] = value end
    local controls, count, span, tallest = {}, 0, 0, 0
    for _, key in ipairs(order) do
        local override = options.controls and options.controls[key]
        if (key == "close" and close) or (key ~= "close" and override) then
            override = type(override) == "table" and override or {}
            local spec = {}
            for field, value in pairs(default.controls[key]) do spec[field] = value end
            for field, value in pairs(selected and selected.controls and selected.controls[key] or {}) do
                spec[field] = value
            end
            spec.width = override.width or options.controlWidth or spec.width or style.controlWidth
            spec.height = override.height or options.controlHeight or spec.height or style.controlHeight
            spec.iconSize = override.iconSize or options.controlIconSize or spec.iconSize or style.controlIconSize
            if override.icon ~= nil then spec.icon = override.icon end
            if override.activeIcon ~= nil then spec.activeIcon = override.activeIcon end
            assert(spec.width > 0 and spec.height > 0, "Window control dimensions must be positive")
            spec.key = key
            count, span, tallest = count + 1, span + spec.width, math.max(tallest, spec.height)
            controls[count] = spec
        end
    end
    local gap = options.controlGap or style.controlGap
    return {
        options = options, style = style, controls = controls, controlGap = gap, tallest = tallest,
        controlSpan = span + math.max(0, count - 1) * gap,
    }
end

local function savePoints(frame)
    local points = {}
    for index = 1, frame:GetNumPoints() do points[index] = { frame:GetPoint(index) } end
    return points
end

local function applyPoints(frame, points)
    frame:ClearAllPoints()
    for _, point in ipairs(points) do frame:SetPoint(unpack(point, 1, 5)) end
end

function lib.InstallWindowManagement(frame, setup)
    local options, style = setup.options, setup.style
    local minimized, maximized, locked, pinned = false, false, false, false
    local normalWidth, normalHeight, normalPoints
    local savedStrata, contentShown, footerShown, emblemShown
    local movedLeft, movedTop, movedWhileMinimized
    local changed = options.onStateChanged
    local title, emblem = frame.title, frame.emblemWidget
    local compactState, layingOutCompact

    local function blocked()
        if frame:IsProtected() then return "protected" end
        if InCombatLockdown() then return "combat" end
    end
    local function stop()
        if setup.stopMoving then setup.stopMoving() end
        if setup.stopSizing then setup.stopSizing() end
    end
    local function dismiss()
        lib.DismissDropdownPopups(frame)
        lib.DismissContextMenus(frame)
    end
    local function notify(requested, state, value)
        if requested and changed then changed(frame, state, value) end
    end
    local function update()
        if frame.resizeGrip then frame.resizeGrip:SetShown(not (minimized or maximized or locked)) end
        local states = { lock = locked, pin = pinned, minimize = minimized, maximize = maximized }
        for _, spec in ipairs(setup.controls) do
            if spec.refresh then spec.refresh(states[spec.key]) end
        end
    end
    local function scale()
        return frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    end
    local function topLeft()
        local left, top = frame:GetLeft(), frame:GetTop()
        if left and top and frame:IsVisible() then
            local ratio = scale()
            return left * ratio - (UIParent:GetLeft() or 0), top * ratio - (UIParent:GetTop() or UIParent:GetHeight())
        end
    end
    local function placeTopLeft(left, top)
        local ratio = scale()
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left / ratio, top / ratio)
    end
    local function maximizeGeometry()
        local ratio = scale()
        local margin = math.max(0, options.screenMargin or style.screenMargin)
        local screenWidth, screenHeight = UIParent:GetWidth() / ratio, UIParent:GetHeight() / ratio
        local width = math.max(setup.chromeWidth, screenWidth - 2 * margin)
        local height = math.max(setup.chromeHeight, screenHeight - 2 * margin)
        frame:SetSize(math.max(1, math.min(screenWidth, width, setup.maxWidth or width)),
            math.max(1, math.min(screenHeight, height, setup.maxHeight or height)))
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    -- Pack the visible controls and size the one-line title against the scaled screen.
    local function layoutCompact()
        if layingOutCompact then return end
        layingOutCompact = true
        local pad, gap = style.minimizedPadding, setup.titleGap
        local chromeWidth, chromeHeight = 2 * pad, 16
        local last
        for index = #setup.controls, 1, -1 do
            local button = setup.controls[index].button
            if button:IsShown() then
                local width, height = button:GetSize()
                chromeWidth = chromeWidth + width + (last and setup.controlGap or gap)
                chromeHeight = math.max(chromeHeight, height)
                button:ClearAllPoints()
                button:SetPoint("RIGHT", last or frame.header, last and "LEFT" or "RIGHT",
                    last and -setup.controlGap or 0, 0)
                last = button
            end
        end

        local icon = emblem and emblem:IsShown() and emblem
        if icon then
            chromeWidth = chromeWidth + icon:GetWidth() + gap
            chromeHeight = math.max(chromeHeight, icon:GetHeight())
        end

        local titleWidth = 0
        if compactState.titleShown and not options.minimizedWidth then
            local measured = title:GetUnboundedStringWidth()
            if not issecretvalue(measured) then titleWidth = math.ceil(measured) end
        end
        local preferred = options.minimizedWidth or math.max(style.minimizedWidth, chromeWidth + titleWidth)
        local ratio = scale()
        local width = math.min(math.max(preferred, chromeWidth + 32), UIParent:GetWidth() / ratio)
        local barHeight = math.max(options.minimizedHeight or style.minimizedHeight, 2 * pad + chromeHeight)
        barHeight = math.min(barHeight, UIParent:GetHeight() / ratio)
        frame:SetSize(width, barHeight)
        frame.header:SetHeight(math.max(1, barHeight - 2 * pad))
        title:SetShown(compactState.titleShown and width > chromeWidth)
        title:ClearAllPoints()
        if width > chromeWidth then
            title:SetPoint("LEFT", icon or frame.header, icon and "RIGHT" or "LEFT", icon and gap or 0, 0)
            title:SetPoint("RIGHT", last or frame.header, last and "LEFT" or "RIGHT", last and -gap or 0, 0)
        end
        layingOutCompact = false
    end

    local function refreshCompact()
        if minimized and compactState and frame:IsVisible() and not blocked() then layoutCompact() end
    end

    -- Save the consumer's title and control layout before applying compact-only constraints.
    local function layoutHeader(compact)
        local pad = compact and style.minimizedPadding or setup.padding
        frame.header:ClearAllPoints()
        frame.header:SetPoint("TOPLEFT", frame, "TOPLEFT", pad, -pad)
        frame.header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -pad, -pad)
        if emblem then
            local size = compact and setup.compactEmblem or setup.emblemSize
            if size > 0 then emblem:SetSize(size, size) end
            emblem:SetShown(emblemShown and size > 0)
        end
        if compact then
            compactState = {
                titlePoints = savePoints(title), titleShown = title:IsShown(),
                wordWrap = title:CanWordWrap(), maxLines = title:GetMaxLines(), controlPoints = {},
            }
            for _, spec in ipairs(setup.controls) do
                compactState.controlPoints[spec.button] = savePoints(spec.button)
            end
            title:SetWordWrap(false)
            title:SetMaxLines(1)
            layoutCompact()
        else
            local saved = compactState
            compactState = nil
            frame.header:SetHeight(setup.headerHeight)
            for button, points in pairs(saved.controlPoints) do applyPoints(button, points) end
            title:SetWordWrap(saved.wordWrap)
            title:SetMaxLines(saved.maxLines)
            title:SetShown(saved.titleShown)
            applyPoints(title, saved.titlePoints)
        end
    end
    local function rememberNormal()
        normalWidth, normalHeight = frame:GetSize()
        normalPoints = savePoints(frame)
    end
    local function restoreNormal()
        frame:SetSize(normalWidth, normalHeight)
        if movedWhileMinimized and movedLeft and movedTop then
            placeTopLeft(movedLeft, movedTop)
        else
            applyPoints(frame, normalPoints)
        end
        movedWhileMinimized = false
    end
    local function expand()
        if not minimized then return end
        minimized = false
        layoutHeader(false)
        frame.content:SetShown(contentShown)
        frame.footer:SetShown(footerShown)
    end

    function frame.IsMinimized() return minimized end
    function frame.IsMaximized() return maximized end
    function frame.IsLocked() return locked end
    function frame.IsPinned() return pinned end

    function frame.Minimize(_, shouldNotify)
        local reason = blocked()
        if reason then return false, reason end
        if minimized then return false, "unchanged" end
        stop()
        dismiss()
        if not maximized then rememberNormal() end
        local left, top = topLeft()
        minimized, movedWhileMinimized = true, false
        contentShown, footerShown = frame.content:IsShown(), frame.footer:IsShown()
        emblemShown = frame.emblemWidget and frame.emblemWidget:IsShown()
        lib.HideContent(frame.content)
        lib.HideContent(frame.footer)
        layoutHeader(true)
        if left and top then placeTopLeft(left, top) end
        update()
        notify(shouldNotify, "minimized", true)
        return true
    end

    function frame.Restore(_, shouldNotify)
        local reason = blocked()
        if reason then return false, reason end
        if not minimized and not maximized then return false, "unchanged" end
        stop()
        dismiss()
        if minimized then
            expand()
            if maximized then maximizeGeometry() else restoreNormal() end
            update()
            notify(shouldNotify, "minimized", false)
        else
            maximized = false
            restoreNormal()
            update()
            notify(shouldNotify, "maximized", false)
        end
        return true
    end

    function frame.ToggleMinimized(_, shouldNotify)
        if minimized then return frame:Restore(shouldNotify) end
        return frame:Minimize(shouldNotify)
    end

    local function setMaximized(value, shouldNotify)
        local reason = blocked()
        if reason then return false, reason end
        if maximized == value and not minimized then return false, "unchanged" end
        stop()
        dismiss()
        local wasMinimized, wasMaximized = minimized, maximized
        if not minimized and not maximized then rememberNormal() end
        if minimized and movedWhileMinimized and movedLeft and movedTop and not maximized then
            normalPoints = {{ "TOPLEFT", UIParent, "TOPLEFT", movedLeft / scale(), movedTop / scale() }}
        end
        expand()
        movedWhileMinimized = false
        maximized = value
        if maximized then maximizeGeometry() else restoreNormal() end
        update()
        if wasMinimized then notify(shouldNotify, "minimized", false) end
        if wasMaximized ~= value then notify(shouldNotify, "maximized", value) end
        return true
    end
    function frame.Maximize(_, shouldNotify) return setMaximized(true, shouldNotify) end
    function frame.ToggleMaximized(_, shouldNotify) return setMaximized(not maximized, shouldNotify) end

    function frame.SetLocked(_, value, shouldNotify)
        local reason = blocked()
        if reason then return false, reason end
        value = value == true
        if locked == value then return false, "unchanged" end
        stop()
        locked = value
        update()
        notify(shouldNotify, "locked", locked)
        return true
    end

    function frame.SetPinned(_, value, shouldNotify)
        local reason = blocked()
        if reason then return false, reason end
        value = value == true
        if pinned == value then return false, "unchanged" end
        local strata = frame:GetFrameStrata()
        if value and (strata == "FULLSCREEN_DIALOG" or strata == "TOOLTIP") then return false, "strata" end
        dismiss()
        if value then savedStrata = strata end
        frame:SetFrameStrata(value and "FULLSCREEN" or savedStrata)
        pinned = value
        update()
        notify(shouldNotify, "pinned", pinned)
        return true
    end

    function frame.ResetPosition()
        local reason = blocked()
        if reason then return false, reason end
        stop()
        normalPoints = setup.defaultPoints
        movedWhileMinimized = false
        if minimized or not maximized then applyPoints(frame, normalPoints) end
        return true
    end
    function frame.ResetSize()
        local reason = blocked()
        if reason then return false, reason end
        stop()
        normalWidth, normalHeight = setup.width, setup.height
        if not minimized and not maximized then frame:SetSize(normalWidth, normalHeight) end
        return true
    end

    setup.canMove = function() return not locked and (minimized or not maximized) end
    setup.canResize = function() return not (locked or minimized or maximized) end
    setup.moved = function()
        if minimized and not maximized then
            movedLeft, movedTop = topLeft()
            movedWhileMinimized = true
        end
    end

    if options.doubleClickMinimize then
        local last, lastX, lastY, down
        frame.header:EnableMouse(true)
        frame.header:HookScript("OnMouseDown", function(_, key) down = key == "LeftButton" end)
        frame.header:HookScript("OnDragStart", function() down, last = false, nil end)
        frame.header:HookScript("OnMouseUp", function(_, key)
            if key ~= "LeftButton" or not down then return end
            down = false
            local now = GetTime()
            local x, y = GetCursorPosition()
            local distance = 6 * frame:GetEffectiveScale()
            if last and now - last <= style.doubleClickInterval
                and math.abs(x - lastX) <= distance and math.abs(y - lastY) <= distance then
                last = nil
                frame:ToggleMinimized(true)
            else
                last, lastX, lastY = now, x, y
            end
        end)
        frame:HookScript("OnHide", function() down, last = false, nil end)
    end

    -- Native setters and visibility changes update compact geometry without polling.
    local titleSetters = { "SetText", "SetFormattedText", "SetFont", "SetFontHeight", "SetFontObject", "SetTextScale" }
    for _, method in ipairs(titleSetters) do hooksecurefunc(title, method, refreshCompact) end
    hooksecurefunc(frame, "SetScale", refreshCompact)
    local function watchChrome(region)
        region:HookScript("OnShow", refreshCompact)
        region:HookScript("OnHide", refreshCompact)
        region:HookScript("OnSizeChanged", refreshCompact)
    end
    for _, spec in ipairs(setup.controls) do watchChrome(spec.button) end
    if emblem then watchChrome(emblem) end

    local events = CreateFrame("Frame", nil, frame)
    local function updateScreen()
        if blocked() then return end
        if minimized then layoutCompact()
        elseif maximized then maximizeGeometry() end
    end
    events:SetScript("OnEvent", updateScreen)
    frame:HookScript("OnShow", function()
        events:RegisterEvent("DISPLAY_SIZE_CHANGED")
        events:RegisterEvent("UI_SCALE_CHANGED")
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        updateScreen()
    end)
    frame:HookScript("OnHide", function()
        events:UnregisterEvent("DISPLAY_SIZE_CHANGED")
        events:UnregisterEvent("UI_SCALE_CHANGED")
        events:UnregisterEvent("PLAYER_REGEN_ENABLED")
    end)
    update()
end
