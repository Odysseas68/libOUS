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

local anchorX = { TOPLEFT = 0, LEFT = 0, BOTTOMLEFT = 0, TOP = 0.5, CENTER = 0.5, BOTTOM = 0.5,
    TOPRIGHT = 1, RIGHT = 1, BOTTOMRIGHT = 1 }
local anchorY = { BOTTOMLEFT = 0, BOTTOM = 0, BOTTOMRIGHT = 0, LEFT = 0.5, CENTER = 0.5, RIGHT = 0.5,
    TOPLEFT = 1, TOP = 1, TOPRIGHT = 1 }

local function finite(value)
    return not issecretvalue(value) and type(value) == "number" and value > -math.huge and value < math.huge
end

local function validAnchor(point)
    return not issecretvalue(point) and type(point) == "string" and anchorX[point] ~= nil
end

local function clampPosition(left, bottom, width, height, screenWidth, screenHeight)
    return math.max(0, math.min(screenWidth - width, left)),
        math.max(0, math.min(screenHeight - height, bottom))
end

local function canCompact(region)
    if not region.CanChangeProtectedState or (region.IsForbidden and region:IsForbidden()) then return false end
    local protected, allowed = region:IsProtected(), region:CanChangeProtectedState()
    if issecretvalue(protected) or issecretvalue(allowed) or protected or not allowed then return false end
    if region.GetChildren then
        for _, child in ipairs({ region:GetChildren() }) do
            if not canCompact(child) then return false end
        end
        for _, child in ipairs({ region:GetRegions() }) do
            if not canCompact(child) then return false end
        end
    end
    return true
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
    local temporary, transitioning, resetHeaderClick

    local function blocked()
        if temporary then return "compacted" end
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
    local function screenGeometry()
        local frameScale, screenScale = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
        local width, height = UIParent:GetSize()
        if finite(frameScale) and frameScale > 0 and finite(screenScale) and screenScale > 0
            and finite(width) and width > 0 and finite(height) and height > 0 then
            return frameScale / screenScale, width, height
        end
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
    local function readTitleWidth(shown)
        if shown and not options.minimizedWidth then
            local measured = title:GetUnboundedStringWidth()
            if finite(measured) then return math.ceil(measured) end
        end
        return 0
    end

    -- Measure the compact chrome without changing anchors or the title's text settings.
    local function measureCompact(titleWidth, iconWidth, iconHeight, screenWidth, screenHeight)
        local pad, gap = style.minimizedPadding, setup.titleGap
        local chromeWidth, chromeHeight = 2 * pad, 16
        local hasControl
        for index = #setup.controls, 1, -1 do
            local button = setup.controls[index].button
            if button:IsShown() then
                local width, height = button:GetSize()
                chromeWidth = chromeWidth + width + (hasControl and setup.controlGap or gap)
                chromeHeight = math.max(chromeHeight, height)
                hasControl = true
            end
        end
        if iconWidth then
            chromeWidth = chromeWidth + iconWidth + gap
            chromeHeight = math.max(chromeHeight, iconHeight)
        end
        local preferred = options.minimizedWidth or math.max(style.minimizedWidth, chromeWidth + titleWidth)
        local barHeight = math.max(options.minimizedHeight or style.minimizedHeight, 2 * pad + chromeHeight)
        local width = math.min(math.max(preferred, chromeWidth + 32), screenWidth)
        return width, math.min(barHeight, screenHeight), chromeWidth
    end

    -- Pack the visible controls and size the one-line title against the scaled screen.
    local function layoutCompact(titleWidth)
        if layingOutCompact then return end
        layingOutCompact = true
        local pad, gap = style.minimizedPadding, setup.titleGap
        local icon = emblem and emblem:IsShown() and emblem
        local ratio = scale()
        local width, barHeight, chromeWidth = measureCompact(titleWidth or readTitleWidth(compactState.titleShown),
            icon and icon:GetWidth(), icon and icon:GetHeight(),
            UIParent:GetWidth() / ratio, UIParent:GetHeight() / ratio)
        local last
        for index = #setup.controls, 1, -1 do
            local button = setup.controls[index].button
            if button:IsShown() then
                button:ClearAllPoints()
                button:SetPoint("RIGHT", last or frame.header, last and "LEFT" or "RIGHT",
                    last and -setup.controlGap or 0, 0)
                last = button
            end
        end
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
    local function restoreTitle(saved)
        for button, points in pairs(saved.controlPoints) do applyPoints(button, points) end
        title:SetWordWrap(saved.wordWrap)
        title:SetMaxLines(saved.maxLines)
        title:SetShown(saved.titleShown)
        applyPoints(title, saved.titlePoints)
    end

    local function layoutHeader(compact, titleWidth)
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
            layoutCompact(titleWidth)
        else
            local saved = compactState
            compactState = nil
            frame.header:SetHeight(setup.headerHeight)
            restoreTitle(saved)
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

    function frame.IsTemporarilyCompacted() return temporary ~= nil end

    function frame.GetCompactionOffsets(_, point, relativePoint)
        if transitioning then return nil, "busy" end
        if options.temporaryCompaction ~= true or frame:GetParent() ~= UIParent then return nil, "unsupported" end
        if not canCompact(frame) then return nil, "protected" end
        if not frame:IsVisible() then return nil, "hidden" end
        if not validAnchor(point) then return nil, "placement" end
        if issecretvalue(relativePoint) then return nil, "placement" end
        if relativePoint == nil then relativePoint = point end
        if not validAnchor(relativePoint) then return nil, "placement" end

        local ratio, screenWidth, screenHeight = screenGeometry()
        local left, top = frame:GetLeft(), frame:GetTop()
        local screenLeft, screenTop = UIParent:GetLeft(), UIParent:GetTop()
        if not ratio or not finite(left) or not finite(top) or not finite(screenLeft) or not finite(screenTop) then
            return nil, "screen"
        end
        local width, height
        if minimized or temporary then
            width, height = frame:GetSize()
            if not finite(width) or not finite(height) or width <= 0 or height <= 0 then return nil, "screen" end
            width, height = math.min(width, screenWidth / ratio), math.min(height, screenHeight / ratio)
        else
            local iconSize = emblem and emblem:IsShown() and setup.compactEmblem > 0 and setup.compactEmblem
            width, height = measureCompact(readTitleWidth(title:IsShown()), iconSize, iconSize,
                screenWidth / ratio, screenHeight / ratio)
        end
        width, height = width * ratio, height * ratio
        local bottom = top * ratio - screenTop + screenHeight - height
        left, bottom = clampPosition(left * ratio - screenLeft, bottom, width, height, screenWidth, screenHeight)
        return left + width * anchorX[point] - screenWidth * anchorX[relativePoint],
            bottom + height * anchorY[point] - screenHeight * anchorY[relativePoint]
    end

    local function restoreTemporary()
        local saved = temporary
        frame:SetScale(saved.scale)
        frame:SetSize(saved.width, saved.height)
        applyPoints(frame, saved.points)
        if not minimized then
            applyPoints(frame.header, saved.headerPoints)
            frame.header:SetHeight(saved.headerHeight)
            if emblem then
                emblem:SetSize(saved.emblemWidth, saved.emblemHeight)
                emblem:SetShown(saved.emblemShown)
            end
            if compactState then restoreTitle(compactState) end
        end
        for child, shown in pairs(saved.headerChildren) do child:SetShown(shown) end
        for button, enabled in pairs(saved.buttons) do button:SetEnabled(enabled) end
        for region, points in pairs(saved.bodyPoints) do applyPoints(region, points) end
        frame.content:SetShown(saved.contentShown)
        frame.footer:SetShown(saved.footerShown)
        if frame.resizeGrip then frame.resizeGrip:SetShown(saved.gripShown) end
        if saved.escapeIndex then
            table.insert(UISpecialFrames, math.min(saved.escapeIndex, #UISpecialFrames + 1), setup.escapeName)
            saved.escapeIndex = nil
        end
        if not minimized then compactState = nil end
        temporary = nil
    end

    function frame.RestoreTemporaryCompaction()
        if transitioning then return false, "busy" end
        if not temporary then return false, "unchanged" end
        if InCombatLockdown() then return false, "combat" end
        if frame:GetParent() ~= UIParent then return false, "unsupported" end
        if not canCompact(frame) then return false, "protected" end
        transitioning = true
        local ok = pcall(restoreTemporary)
        transitioning = false
        if not ok then return false, "restore-failed" end
        return true
    end

    function frame.CompactTemporarily(_, placement)
        if transitioning then return false, "busy" end
        if temporary then return false, "unchanged" end
        if options.temporaryCompaction ~= true or frame:GetParent() ~= UIParent then return false, "unsupported" end
        if not canCompact(frame) then return false, "protected" end
        if not frame:IsVisible() then return false, "hidden" end
        if issecretvalue(placement) then return false, "placement" end
        if placement == nil then placement = {} end
        if type(placement) ~= "table" then return false, "placement" end
        local point, relative = placement.point, placement.relativePoint
        local x, y = placement.x, placement.y
        if issecretvalue(point) or issecretvalue(relative) or issecretvalue(x) or issecretvalue(y) then
            return false, "placement"
        end
        if point == nil then point = "TOP" end
        if relative == nil then relative = point end
        if x == nil then x = 0 end
        if y == nil then y = 0 end
        if not validAnchor(point) or not validAnchor(relative) or not finite(x) or not finite(y) then
            return false, "placement"
        end
        local ratio, screenWidth, screenHeight = screenGeometry()
        if not ratio then return false, "screen" end

        local width, height = frame:GetSize()
        local originalScale = frame:GetScale()
        if not finite(width) or not finite(height) or not finite(originalScale)
            or width <= 0 or height <= 0 or originalScale <= 0 then return false, "screen" end
        local saved = {
            points = savePoints(frame), width = width, height = height, scale = originalScale,
            headerPoints = savePoints(frame.header), headerHeight = frame.header:GetHeight(),
            contentShown = frame.content:IsShown(), footerShown = frame.footer:IsShown(),
            gripShown = frame.resizeGrip and frame.resizeGrip:IsShown(), headerChildren = {}, buttons = {},
            bodyPoints = {},
        }
        if InCombatLockdown() then
            for _, anchor in ipairs(saved.points) do
                if anchor[2] ~= UIParent then return false, "unsupported" end
            end
        end
        if emblem then
            saved.emblemWidth, saved.emblemHeight = emblem:GetSize()
            saved.emblemShown = emblem:IsShown()
        end
        local titleWidth = not minimized and readTitleWidth(title:IsShown())
        for _, spec in ipairs(setup.controls) do saved.buttons[spec.button] = spec.button:IsEnabled() end
        for _, child in ipairs({ frame.header:GetChildren() }) do
            if child ~= emblem and saved.buttons[child] == nil then saved.headerChildren[child] = child:IsShown() end
        end

        -- Keep a separate snapshot so normal/minimized restoration bookkeeping stays intact.
        temporary, transitioning = saved, true
        local ok = pcall(function()
            if resetHeaderClick then resetHeaderClick() end
            stop()
            dismiss()
            for index, name in ipairs(UISpecialFrames) do
                if name == setup.escapeName then
                    saved.escapeIndex = index
                    table.remove(UISpecialFrames, index)
                    break
                end
            end
            for child in pairs(saved.headerChildren) do lib.HideContent(child) end
            for button in pairs(saved.buttons) do button:SetEnabled(false) end
            lib.HideContent(frame.content)
            lib.HideContent(frame.footer)
            -- Keep hidden viewports at their expanded size so compact geometry cannot clamp their scroll offsets.
            for _, region in ipairs({ frame.content, frame.footer }) do
                local w, h = region:GetSize()
                if finite(w) and finite(h) and w > 0 and h > 0 then
                    saved.bodyPoints[region] = savePoints(region)
                    region:SetSize(w, h)
                    region:ClearAllPoints()
                    region:SetPoint("TOPLEFT", frame, "TOPLEFT")
                end
            end
            if frame.resizeGrip then frame.resizeGrip:Hide() end
            if not minimized then
                emblemShown = saved.emblemShown
                layoutHeader(true, titleWidth)
            elseif width * ratio > screenWidth or height * ratio > screenHeight then
                frame:SetSize(math.min(width, screenWidth / ratio), math.min(height, screenHeight / ratio))
            end
            local w, h = frame:GetSize()
            w, h = w * ratio, h * ratio
            local left = screenWidth * anchorX[relative] + x - w * anchorX[point]
            local bottom = screenHeight * anchorY[relative] + y - h * anchorY[point]
            left, bottom = clampPosition(left, bottom, w, h, screenWidth, screenHeight)
            placeTopLeft(left, bottom + h - screenHeight)
        end)
        transitioning = false
        if not ok then
            layingOutCompact = false
            -- A failed combat transaction retains its snapshot for recovery after combat.
            frame:RestoreTemporaryCompaction()
            return false, "compact-failed"
        end
        return true
    end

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

    setup.canMove = function() return not temporary and not locked and (minimized or not maximized) end
    setup.canResize = function() return not (temporary or locked or minimized or maximized) end
    setup.moved = function()
        if minimized and not maximized then
            movedLeft, movedTop = topLeft()
            movedWhileMinimized = true
        end
    end

    if options.doubleClickMinimize then
        local last, lastX, lastY, down
        resetHeaderClick = function() down, last = false, nil end
        frame.header:EnableMouse(true)
        frame.header:HookScript("OnMouseDown", function(_, key) down = key == "LeftButton" end)
        frame.header:HookScript("OnDragStart", function() down, last = false, nil end)
        frame.header:HookScript("OnMouseUp", function(_, key)
            if temporary then down, last = false, nil; return end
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
        frame:HookScript("OnHide", resetHeaderClick)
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
