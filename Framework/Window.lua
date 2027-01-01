local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function merged(base, overrides)
    if not overrides or overrides == base then return base end

    local result = {}
    for key, value in pairs(base) do result[key] = value end
    for key, value in pairs(overrides) do result[key] = value end
    return result
end

local paintSurface = lib.PaintSurface
local controlTooltips = setmetatable({}, { __mode = "k" })

function lib.DismissWindowControlTooltips()
    for tip in pairs(controlTooltips) do tip:HideTooltip() end
end

local function nextEscapeName()
    local name
    repeat
        lib.windowSerial = lib.windowSerial + 1
        name = "libOUSWindow" .. lib.windowSerial
    until not _G[name]
    return name
end

local function createWindowButton(frame, style, colors, corner, spec, onClick, activeInk)
    local button = CreateFrame("Button", nil, frame.header)
    button:SetSize(spec.width, spec.height)
    button:SetPoint("RIGHT")

    local states = style.closeColors
    local border = paintSurface(button, corner, style.closeCornerRadius, 0, colors[states.normal.border], -2)
    local background = paintSurface(button, corner, style.closeCornerRadius - style.closeBorderWidth,
        style.closeBorderWidth, colors[states.normal.background], -1)
    local label = button:CreateFontString(nil, "OVERLAY", style.closeFont)
    label:SetAllPoints()
    local icon = button:CreateTexture(nil, "OVERLAY")
    assert(type(spec.iconSize) == "number" and spec.iconSize > 0 and spec.iconSize < math.huge,
        "Window control icon size must be positive and finite")
    local iconSize = math.min(spec.iconSize, spec.width, spec.height)
    icon:SetSize(iconSize, iconSize)
    icon:SetPoint("CENTER")

    local hovered, pressed, active = false, false, false
    local function updateSymbol()
        local texture = spec.texture
        if active and spec.activeTexture ~= nil then texture = spec.activeTexture end
        icon:SetTexture(texture or nil)
        icon:SetShown(not not texture)
        label:SetText(active and spec.activeText or spec.text or style.closeText)
        label:SetShown(not texture)
    end
    local function refresh()
        local enabled, selected = button:IsEnabled(), active and spec.selected
        local isPressed = hovered and pressed
        local state = not enabled and states.disabled or isPressed and states.pressed
            or selected and (states.selected or states.hover) or hovered and states.hover or states.normal
        border(colors[state.border])
        background(colors[state.background])
        local text = enabled and selected and not isPressed and activeInk or colors[state.text]
        icon:SetVertexColor(text.r, text.g, text.b, text.a or 1)
        label:SetTextColor(text.r, text.g, text.b, text.a or 1)
    end

    button:SetScript("OnEnter", function() hovered = true; refresh() end)
    button:SetScript("OnLeave", function() hovered = false; refresh() end)
    button:SetScript("OnMouseDown", function(self, mouseButton)
        if mouseButton == "LeftButton" and self:IsEnabled() then
            pressed = true
            refresh()
        end
    end)
    button:SetScript("OnMouseUp", function(_, mouseButton)
        if mouseButton == "LeftButton" then
            pressed = false
            refresh()
        end
    end)
    button:SetScript("OnHide", function() hovered, pressed = false, false; refresh() end)
    button:SetScript("OnEnable", refresh)
    button:SetScript("OnDisable", function() pressed = false; refresh() end)
    button:SetScript("OnClick", onClick)
    updateSymbol()
    refresh()
    return button, function(value)
        active = value
        updateSymbol()
        refresh()
    end
end

-- Record native call boundaries and propagate native errors to the interaction handler.
local function traceNative(trace, event, method, frame, ...)
    trace(event .. ".attempt")
    local ok, issue = pcall(method, frame, ...)
    trace(event .. (ok and ".returned" or ".error"), issue)
    if not ok then error(issue, 0) end
end

local function snapshotInteractionRectangle(frame)
    local left, top = frame:GetLeft(), frame:GetTop()
    local screenLeft, screenTop = UIParent:GetLeft(), UIParent:GetTop()
    local frameScale, screenScale = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if not (left and top and screenLeft and screenTop and frameScale > 0 and screenScale > 0) then return end
    local ratio = frameScale / screenScale
    local width, height = frame:GetSize()
    return { left = left, top = top, width = width, height = height, scale = frameScale, ratio = ratio,
        x = left - screenLeft / ratio, y = top - screenTop / ratio }
end

local function sameGeometry(frame, rect)
    local left, top = frame:GetLeft(), frame:GetTop()
    local width, height = frame:GetSize()
    return left and top and math.abs(left - rect.left) < 0.01 and math.abs(top - rect.top) < 0.01
        and math.abs(width - rect.width) < 0.01 and math.abs(height - rect.height) < 0.01
end

local function placeInteractionAnchor(frame, rect)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", rect.x, rect.y)
end

local function matchesNativeAnchor(frame, x, y)
    -- Screen clamping can mask an invalid native anchor even when the visible rectangle is unchanged.
    local point, parent, relativePoint, offsetX, offsetY = frame:GetPoint(1)
    if point == "TOPLEFT" and (not parent or parent == UIParent) and relativePoint == "TOPLEFT" then
        return math.abs(offsetX - x) < 0.01 and math.abs(offsetY - y) < 0.01
    end
    return true
end

local function clamp(value, lower, upper)
    return math.max(lower, math.min(upper, value))
end

local function checkNativeStart(frame, rect, kind, input)
    local actual = snapshotInteractionRectangle(frame)
    if not actual then return false, "unresolved native geometry" end
    local dx, dy = actual.left - rect.left, actual.top - rect.top
    local dw, dh = actual.width - rect.width, actual.height - rect.height
    local expectedX, expectedY = 0, 0
    local matchingAnchor = matchesNativeAnchor(frame, actual.x, actual.y)
    local accepted, model
    if kind == "move" then
        local cursorPixel = 1 / rect.scale
        if input then
            expectedX, expectedY = input.dx / rect.scale, input.dy / rect.scale
            if not frame.IsClampedToScreen or frame:IsClampedToScreen() then
                local leftInset, rightInset, topInset, bottomInset = 0, 0, 0, 0
                if frame.GetClampRectInsets then
                    leftInset, rightInset, topInset, bottomInset = frame:GetClampRectInsets()
                end
                local maxX = UIParent:GetWidth() / rect.ratio - rect.width - rightInset
                local minY = rect.height - UIParent:GetHeight() / rect.ratio - bottomInset
                expectedX = clamp(rect.x + expectedX, -leftInset, math.max(-leftInset, maxX)) - rect.x
                expectedY = clamp(rect.y + expectedY, math.min(-topInset, minY), -topInset) - rect.y
            end
        end
        local unchanged = math.abs(dx) < 0.01 and math.abs(dy) < 0.01
        local catchUp = input and math.abs(dx - expectedX) <= cursorPixel and math.abs(dy - expectedY) <= cursorPixel
        accepted = matchingAnchor and math.abs(dw) < 0.01 and math.abs(dh) < 0.01 and (unchanged or catchUp)
        model = unchanged and "stationary" or catchUp and "cursor catch-up" or "unmatched movement"
    else
        local unchanged = math.abs(dw) < 0.01 and math.abs(dh) < 0.01
        local gripSnap = false
        if input then
            local cursorPixel = 1 / rect.scale
            local width = input.x / rect.scale - rect.left
            local height = rect.top - input.y / rect.scale
            local gapX, gapY = rect.width - width, rect.height - height
            -- The resize grab is inset from the corner. Allow a snap only to this actual grip press.
            if gapX >= input.inset - cursorPixel and gapX <= input.inset + input.size + cursorPixel
                and gapY >= input.inset - cursorPixel and gapY <= input.inset + input.size + cursorPixel then
                local minW, minH, maxW, maxH
                if frame.GetResizeBounds then minW, minH, maxW, maxH = frame:GetResizeBounds() end
                minW, minH = minW or 0, minH or 0
                maxW = maxW and maxW > 0 and maxW or math.huge
                maxH = maxH and maxH > 0 and maxH or math.huge
                expectedX, expectedY = clamp(width, minW, maxW) - rect.width, clamp(height, minH, maxH) - rect.height
                gripSnap = math.abs(dw - expectedX) <= 2 * cursorPixel and math.abs(dh - expectedY) <= 2 * cursorPixel
                    and actual.width >= minW - 0.01 and actual.width <= maxW + 0.01
                    and actual.height >= minH - 0.01 and actual.height <= maxH + 0.01
            end
        end
        accepted = matchingAnchor and math.abs(dx) < 0.01 and math.abs(dy) < 0.01 and (unchanged or gripSnap)
        model = unchanged and "stationary" or gripSnap and "grip snap" or "unmatched resize"
    end
    return accepted, "%s expected %s=%+.2f,%+.2f position=%+.2f,%+.2f size=%+.2f,%+.2f anchor=%s",
        model, kind == "move" and "cursor" or "grip", expectedX, expectedY, dx, dy, dw, dh,
        matchingAnchor and "matched" or "invalid"
end

local function canInteract(frame)
    return not InCombatLockdown() and not frame:IsProtected()
        and (not frame.IsForbidden or not frame:IsForbidden())
end

local function createWindowInteraction(frame, stabilize)
    local events, active
    local function finish(kind, reason)
        local operation = active
        if not operation or operation.kind ~= kind or operation.stopping then return end
        if operation.starting then
            operation.interrupted = reason
            return
        end
        operation.stopping = true
        events:UnregisterEvent("PLAYER_REGEN_DISABLED")
        events:UnregisterEvent("GLOBAL_MOUSE_UP")
        operation.trace(kind .. ".stop.request", reason)
        local ok, issue = pcall(traceNative, operation.trace, operation.prefix .. "stop",
            frame.StopMovingOrSizing, frame)
        if operation.recover and ok and canInteract(frame) then
            local rect = operation.recover
            local width, height = frame:GetSize()
            if width ~= rect.width or height ~= rect.height then frame:SetSize(rect.width, rect.height) end
            placeInteractionAnchor(frame, rect)
            local restored = sameGeometry(frame, rect) and matchesNativeAnchor(frame, rect.x, rect.y)
            operation.trace(kind .. ".start.recovery", restored
                and "verified geometry restored" or "geometry restoration could not be verified")
        elseif operation.recover then
            operation.trace(kind .. ".start.recovery", "native stop failed or geometry is restricted")
        end
        active = nil
        if operation.onStop then operation.onStop(operation.accepted) end
        if not ok then error(issue, 0) end
    end

    local function start(kind, trace, prefix, method, onStop, input, ...)
        if active then
            trace(kind .. ".start.blocked", active.kind .. " already in progress")
            return false
        end
        if not canInteract(frame) then return false end
        if not events then
            events = CreateFrame("Frame", nil, frame)
            events:SetScript("OnEvent", function(_, event, button)
                if active and (event == "PLAYER_REGEN_DISABLED" or button == "LeftButton") then
                    finish(active.kind, event)
                end
            end)
        end
        local operation = { kind = kind, trace = trace, prefix = prefix, onStop = onStop, starting = true }
        active = operation
        local standalone = stabilize and frame:GetParent() == UIParent and frame:GetNumPoints() == 1
        local rect = standalone and snapshotInteractionRectangle(frame)
        local function initialize(...)
            if standalone then
                if not rect then
                    trace(kind .. ".normalize.rejected", "unresolved screen geometry")
                    return false
                end
                traceNative(trace, prefix .. "prepare.stop", frame.StopMovingOrSizing, frame)
                if operation.interrupted or not canInteract(frame) then return false end
                trace(kind .. ".normalize.before")
                local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
                placeInteractionAnchor(frame, rect)
                if not sameGeometry(frame, rect) then
                    trace(kind .. ".normalize.after", "geometry changed; start skipped")
                    frame:ClearAllPoints()
                    frame:SetPoint(point, relativeTo, relativePoint, x, y)
                    trace(kind .. ".normalize.rollback", "restored original anchor")
                    return false
                end
                trace(kind .. ".normalize.after", "geometry preserved")
            end
            if operation.interrupted or not canInteract(frame) then return false end
            operation.nativeAttempted = true
            traceNative(trace, prefix .. "start", method, frame, ...)
            if operation.interrupted then return false end
            if rect then
                local function report(valid, ...)
                    if kind == "move" then
                        local detail = select(1, ...)
                        trace(kind .. (valid and ".start.accepted" or ".start.rejected"), detail, nil, select(2, ...))
                    else
                        trace(kind .. (valid and ".start.accepted" or ".start.rejected"), ...)
                    end
                    return valid
                end
                if not report(checkNativeStart(frame, rect, kind, input)) then
                    operation.recover = rect
                    return false
                end
            end
            return true
        end
        local ok, accepted = pcall(initialize, ...)
        operation.starting = false
        if not ok or not accepted then
            if operation.nativeAttempted then
                if not ok and not operation.interrupted then operation.recover = rect end
                finish(kind, operation.interrupted or "initialization failed")
            else
                active = nil
                if onStop then onStop(false) end
            end
            if not ok then error(accepted, 0) end
            return false
        end
        operation.accepted = true
        events:RegisterEvent("PLAYER_REGEN_DISABLED")
        events:RegisterEvent("GLOBAL_MOUSE_UP")
        return true
    end
    return start, finish
end

local function createResizeGrip(frame, style, colors, path, canResize, beginInteraction, endInteraction)
    local grip = CreateFrame("Frame", nil, frame)
    grip:SetSize(style.resizeGripSize, style.resizeGripSize)
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -style.resizeGripInset, style.resizeGripInset)
    grip:EnableMouse(true)

    local icon = grip:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture(path)

    local hovered, sizing = false, false
    local function trace(event, ...)
        if grip._resizeTrace then pcall(grip._resizeTrace, event, sizing, ...) end
    end
    local function refresh()
        local states = style.resizeGripColors
        local color = colors[sizing and states.pressed or hovered and states.hover or states.normal]
        icon:SetVertexColor(color.r, color.g, color.b, color.a or 1)
    end
    local function released()
        local wasSizing = sizing
        sizing = false
        refresh()
        if wasSizing then trace("resize.inactive") end
    end
    local function stop(reason)
        endInteraction("resize", type(reason) == "string" and reason or "window management or hide")
    end

    grip:SetScript("OnEnter", function() hovered = true; refresh() end)
    grip:SetScript("OnLeave", function() hovered = false; refresh() end)
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or (canResize and not canResize()) then return end
        local x, y = GetCursorPosition()
        local press = { x = x, y = y, inset = style.resizeGripInset, size = style.resizeGripSize }
        trace("resize.mouse-start", button)
        if beginInteraction("resize", trace, "native.", frame.StartSizing, released, press, "BOTTOMRIGHT") then
            sizing = true
            refresh()
            trace("resize.active")
        end
    end)
    grip:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then stop("mouse-up") end end)
    grip:SetScript("OnHide", function() hovered = false; stop("grip hide"); refresh() end)
    refresh()
    return grip, stop
end

function lib.EnableFrameMovement(frame, header, canMove, onMoved, beginInteraction, endInteraction)
    if not beginInteraction then beginInteraction, endInteraction = createWindowInteraction(frame, false) end
    local moving, activeHandle, pressedHandle, pressX, pressY
    local emblem = header and frame.emblemWidget
    local function handleName(handle)
        if handle == header then return "title-bar" end
        if handle == emblem then return "emblem" end
        return "window-background"
    end
    local function trace(event, detail, handle, ...)
        if frame._moveTrace then pcall(frame._moveTrace, event, moving == true, handle or activeHandle, detail, ...) end
    end
    local function released(accepted)
        moving = false
        trace("move.inactive")
        activeHandle = nil
        if accepted and onMoved then onMoved() end
    end
    local function stop(reason)
        pressedHandle = nil
        endInteraction("move", type(reason) == "string" and reason or "window management or hide")
    end
    local function start(handle)
        local name = handleName(handle)
        local input
        if pressedHandle == handle then
            local x, y = GetCursorPosition()
            input = { dx = x - pressX, dy = y - pressY }
        end
        pressedHandle = nil
        trace("move.drag-start", nil, name)
        if activeHandle or (canMove and not canMove()) then return end
        activeHandle = name
        if beginInteraction("move", trace, "native.move.", frame.StartMoving, released, input) then
            moving = true
            trace("move.active")
        else
            activeHandle = nil
        end
    end

    frame:SetMovable(true)
    -- Mouse-enabled children own their own clicks. The window receives unused background clicks.
    local function dragStop(handle)
        trace("move.drag-stop", nil, handleName(handle))
        stop("drag-stop")
    end
    for _, handle in ipairs({frame, header, emblem}) do
        if handle == emblem then handle:SetMouseClickEnabled(true) else handle:EnableMouse(true) end
        handle:HookScript("OnMouseDown", function(source, button)
            if button ~= "LeftButton" then return end
            pressedHandle = source
            pressX, pressY = GetCursorPosition()
        end)
        handle:RegisterForDrag("LeftButton")
        handle:SetScript("OnDragStart", start)
        handle:SetScript("OnDragStop", dragStop)
        handle:HookScript("OnMouseUp", function(_, button) if button == "LeftButton" then stop("mouse-up") end end)
    end
    frame:HookScript("OnHide", stop)
    return stop
end

function lib.contextMethods:CreateWindow(options)
    options = options or {}
    local default = lib:GetTheme()
    local selected = self:GetTheme()
    local style = merged(default.window, selected.window)
    local colors = merged(default.colors, selected.colors)
    if style ~= default.window then
        style.closeColors = merged(default.window.closeColors, style.closeColors)
        style.resizeGripColors = merged(default.window.resizeGripColors, style.resizeGripColors)
    end
    local parent = options.parent or UIParent
    local position = options.position or {}
    local point = position.point or "CENTER"
    local media = options.media or {}
    local corner = self:ResolveMedia("windowCorner", media.windowCorner)
    local emblem = options.emblem
    if emblem == nil then emblem = media.emblem end
    emblem = self:ResolveMedia("emblem", emblem)

    local padding = options.padding or style.padding
    local headerHeight = options.headerHeight or style.headerHeight
    local footerHeight = options.footerHeight or style.footerHeight
    local width, height = options.width or style.width, options.height or style.height
    local setup = lib.GetWindowManagement(default.window.management, style.management, options.management,
        options.closeButton ~= false)
    if setup then headerHeight = math.max(headerHeight, setup.tallest) end
    local controlSpan = setup and setup.controlSpan or (options.closeButton ~= false and style.closeSize or 0)
    local minWidth, minHeight, gripPath
    if options.resizable == true then
        gripPath = self:ResolveMedia("resizeGrip", media.resizeGrip)
        assert(gripPath, "Resizable windows require resizeGrip media")

        local headerWidth = (emblem and style.emblemSize + style.titleGap or 0)
            + (controlSpan > 0 and controlSpan + style.titleGap or 0)
        local cornerSpan = 2 * style.cornerRadius
        local gripSpan = style.resizeGripSize + style.resizeGripInset
        minWidth = math.max(options.minWidth or 0, cornerSpan, gripSpan, 2 * padding + headerWidth + 1)
        local chromeHeight = 2 * padding + headerHeight + footerHeight + 1
        minHeight = math.max(options.minHeight or 0, cornerSpan, gripSpan, chromeHeight)
        assert(not options.maxWidth or options.maxWidth >= minWidth,
            "maxWidth is below the effective minimum width")
        assert(not options.maxHeight or options.maxHeight >= minHeight,
            "maxHeight is below the effective minimum height")
        width = math.max(minWidth, math.min(width, options.maxWidth or width))
        height = math.max(minHeight, math.min(height, options.maxHeight or height))
    elseif setup then
        width = math.min(width, options.maxWidth or width)
        height = math.min(height, options.maxHeight or height)
    end

    local name = options.closeOnEscape ~= false and nextEscapeName() or nil
    local frame = CreateFrame("Frame", name, parent)
    frame:Hide()
    frame:SetSize(width, height)
    local anchor = { point, position.relativeTo or parent, position.relativePoint or point,
        position.x or 0, position.y or 0 }
    frame:SetPoint(unpack(anchor))
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetDontSavePosition(true)
    frame:EnableMouse(true)
    if name then table.insert(UISpecialFrames, name) end

    paintSurface(frame, corner, style.cornerRadius, 0, colors.antiqueGold, -2)
    paintSurface(frame, corner, style.cornerRadius - style.borderWidth, style.borderWidth,
        colors.mainBackground, -1)

    local header = CreateFrame("Frame", nil, frame)
    local footer = CreateFrame("Frame", nil, frame)
    local content = CreateFrame("Frame", nil, frame)
    frame.header, frame.footer, frame.content = header, footer, content

    header:SetPoint("TOPLEFT", frame, "TOPLEFT", padding, -padding)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -padding, -padding)
    header:SetHeight(headerHeight)
    footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", padding, padding)
    footer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -padding, padding)
    footer:SetHeight(footerHeight)
    content:SetPoint("TOPLEFT", header, "BOTTOMLEFT")
    if footerHeight == 0 then
        -- Give the body a valid lower anchor even when the footer has no layout area.
        content:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -padding, padding)
    else
        content:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT")
    end

    if emblem then
        frame.emblemWidget = self:CreateEmblem(header, {
            texture = emblem,
            size = style.emblemSize,
            animate = options.animateEmblem,
            duration = options.emblemDuration,
        })
        frame.emblemWidget:SetPoint("LEFT")
        frame.emblem = frame.emblemWidget.texture
    end
    local function close()
        if not frame.IsTemporarilyCompacted or not frame:IsTemporarilyCompacted() then frame:Hide() end
    end
    local function controlTexture(key, override)
        if override == nil then override = media[key] end
        return self:ResolveMedia(key, override)
    end
    local leftmost
    if setup then
        local actions = {
            close = close,
            minimize = function() frame:ToggleMinimized(true) end,
            maximize = function() frame:ToggleMaximized(true) end,
            lock = function() frame:SetLocked(not frame:IsLocked(), true) end,
            pin = function() frame:SetPinned(not frame:IsPinned(), true) end,
        }
        frame.windowControls = {}
        for index = #setup.controls, 1, -1 do
            local spec = setup.controls[index]
            spec.texture = controlTexture(spec.iconKey, spec.icon)
            if spec.activeIconKey or spec.activeIcon ~= nil then
                spec.activeTexture = controlTexture(spec.activeIconKey or spec.iconKey, spec.activeIcon)
            end
            local button, paint = createWindowButton(frame, style, colors, corner, spec, actions[spec.key],
                colors[setup.style.activeText])
            if leftmost then
                button:ClearAllPoints()
                button:SetPoint("RIGHT", leftmost, "LEFT", -setup.controlGap, 0)
            end
            leftmost = button
            spec.button = button
            frame.windowControls[spec.key] = button
            if spec.key == "close" then frame.closeButton = button end
            local tip = self:CreateTooltip(button, { body = spec.hint, hover = true })
            controlTooltips[tip] = true
            spec.refresh = function(active)
                paint(active)
                tip:SetContent(nil, active and spec.activeHint or spec.hint)
            end
        end
    elseif options.closeButton ~= false then
        frame.closeButton = createWindowButton(frame, style, colors, corner, {
            width = style.closeSize, height = style.closeSize, iconSize = options.closeIconSize or style.closeIconSize,
            texture = controlTexture(style.closeIconKey, options.closeIcon),
        }, close)
        leftmost = frame.closeButton
    end

    local title = header:CreateFontString(nil, "OVERLAY", style.titleFont)
    frame.title = title
    title:SetJustifyH("LEFT")
    title:SetTextColor(colors.primaryText.r, colors.primaryText.g, colors.primaryText.b)
    title:SetText(options.title or "")
    local icon = frame.emblemWidget
    title:SetPoint("LEFT", icon or header, icon and "RIGHT" or "LEFT", icon and style.titleGap or 0, 0)
    title:SetPoint("RIGHT", leftmost or header, leftmost and "LEFT" or "RIGHT", -style.titleGap, 0)

    local beginInteraction, endInteraction = createWindowInteraction(frame, true)
    if options.movable ~= false then
        local stop = lib.EnableFrameMovement(frame, header, setup and function()
            return not setup.canMove or setup.canMove()
        end, setup and function()
            if setup.moved then setup.moved() end
        end, beginInteraction, endInteraction)
        if setup then setup.stopMoving = stop end
    end
    if gripPath then
        frame:SetResizable(true)
        frame:SetResizeBounds(minWidth, minHeight, options.maxWidth, options.maxHeight)
        local grip, stop = createResizeGrip(frame, style, colors, gripPath, setup and function()
            return not setup.canResize or setup.canResize()
        end, beginInteraction, endInteraction)
        frame.resizeGrip = grip
        frame:HookScript("OnHide", stop)
        if setup then setup.stopSizing = stop end
    end
    if setup then
        setup.escapeName = name
        setup.width, setup.height = width, height
        setup.maxWidth, setup.maxHeight = options.maxWidth, options.maxHeight
        setup.defaultPoints, setup.titleGap = { anchor }, style.titleGap
        setup.padding, setup.headerHeight, setup.emblemSize = padding, headerHeight, style.emblemSize
        local compactEmblem = setup.options.minimizedEmblemSize or setup.style.minimizedEmblemSize
        setup.compactEmblem = emblem and math.max(0, compactEmblem) or 0
        setup.chromeWidth = 2 * padding + controlSpan + style.titleGap + (emblem and style.emblemSize or 0) + 32
        setup.chromeHeight = 2 * padding + headerHeight + footerHeight + 1
        lib.InstallWindowManagement(frame, setup)
    end
    if options.onHide then frame:HookScript("OnHide", options.onHide) end
    lib.InstallWindowDiagnostics(frame)

    return frame
end
