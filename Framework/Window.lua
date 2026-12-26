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

-- Observe native calls while preserving the original exception and cleanup paths.
local function traceNative(trace, event, method, frame, ...)
    trace(event .. ".attempt")
    local ok, issue = pcall(method, frame, ...)
    trace(event .. (ok and ".returned" or ".error"), issue)
    if not ok then error(issue, 0) end
end

local function normalizeResizeAnchor(frame, trace)
    trace("resize.normalize.before")
    local left, top = frame:GetLeft(), frame:GetTop()
    local screenLeft, screenTop = UIParent:GetLeft(), UIParent:GetTop()
    local frameScale, screenScale = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if not (left and top and screenLeft and screenTop and frameScale > 0 and screenScale > 0) then
        trace("resize.normalize.rejected", "unresolved screen geometry")
        return false
    end
    local ratio = frameScale / screenScale
    local width, height = frame:GetSize()
    local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left - screenLeft / ratio, top - screenTop / ratio)
    local newLeft, newTop = frame:GetLeft(), frame:GetTop()
    local newWidth, newHeight = frame:GetSize()
    -- Account for floating-point roundoff when comparing the resolved rectangle.
    if newLeft and newTop and math.abs(newLeft - left) < 0.01 and math.abs(newTop - top) < 0.01
        and math.abs(newWidth - width) < 0.01 and math.abs(newHeight - height) < 0.01 then
        trace("resize.normalize.after", "geometry preserved")
        return true
    end
    trace("resize.normalize.after", "geometry changed; resize skipped")
    frame:ClearAllPoints()
    frame:SetPoint(point, relativeTo, relativePoint, x, y)
    trace("resize.normalize.rollback", "restored original anchor")
    return false
end

local function createResizeGrip(frame, style, colors, path, canResize)
    local grip = CreateFrame("Frame", nil, frame)
    grip:SetSize(style.resizeGripSize, style.resizeGripSize)
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -style.resizeGripInset, style.resizeGripInset)
    grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")

    local icon = grip:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture(path)

    local hovered, sizing = false, false
    -- Private observer used by the demo.
    local function trace(event, detail)
        if grip._resizeTrace then pcall(grip._resizeTrace, event, sizing, detail) end
    end
    local function native(event, method, ...)
        if not grip._resizeTrace then return method(frame, ...) end
        traceNative(trace, event, method, frame, ...)
    end
    local function refresh()
        local states = style.resizeGripColors
        local color = colors[sizing and states.pressed or hovered and states.hover or states.normal]
        icon:SetVertexColor(color.r, color.g, color.b, color.a or 1)
    end

    grip:SetScript("OnEnter", function() hovered = true; refresh() end)
    grip:SetScript("OnLeave", function() hovered = false; refresh() end)
    local function stop(reason)
        if not sizing then return end
        trace("resize.stop.request", type(reason) == "string" and reason or "window management or hide")
        sizing = false
        grip:UnregisterEvent("PLAYER_REGEN_DISABLED")
        native("native.stop", frame.StopMovingOrSizing)
        refresh()
    end
    grip:SetScript("OnDragStart", function()
        trace("grip.drag-start")
        if sizing or InCombatLockdown() or (frame.IsForbidden and frame:IsForbidden()) or frame:IsProtected()
            or (canResize and not canResize()) then return end
        if frame:GetParent() == UIParent and frame:GetNumPoints() == 1 then
            if not normalizeResizeAnchor(frame, trace) then return end
        end
        native("native.start", frame.StartSizing, "BOTTOMRIGHT")
        sizing = true
        grip:RegisterEvent("PLAYER_REGEN_DISABLED")
        refresh()
        trace("resize.active")
    end)
    grip:SetScript("OnDragStop", function() trace("grip.drag-stop"); stop("drag-stop") end)
    grip:SetScript("OnEvent", function(_, event) stop(event) end)
    grip:SetScript("OnHide", function() hovered = false; stop("grip hide"); refresh() end)
    refresh()
    return grip, stop
end

function lib.EnableFrameMovement(frame, header, canMove, onMoved)
    local moving, events, activeHandle
    local function handleName(handle) return handle == header and "title-bar" or "window-background" end
    local function trace(event, detail, handle)
        if frame._moveTrace then pcall(frame._moveTrace, event, moving == true, handle or activeHandle, detail) end
    end
    local function native(event, method)
        if not frame._moveTrace then return method(frame) end
        traceNative(trace, event, method, frame)
    end
    local function stop()
        if not moving then return end
        trace("move.stop.request")
        moving = false
        events:UnregisterEvent("PLAYER_REGEN_DISABLED")
        native("native.move.stop", frame.StopMovingOrSizing)
        activeHandle = nil
        if onMoved then onMoved() end
    end

    local function start(handle)
        trace("move.drag-start", nil, handleName(handle))
        if moving or InCombatLockdown() or frame:IsProtected() or (canMove and not canMove()) then return end
        if not events then
            events = CreateFrame("Frame", nil, frame)
            events:SetScript("OnEvent", stop)
        end
        activeHandle = handleName(handle)
        native("native.move.start", frame.StartMoving)
        moving = true
        events:RegisterEvent("PLAYER_REGEN_DISABLED")
        trace("move.active")
    end

    local function dragStop(handle)
        trace("move.drag-stop", nil, handleName(handle))
        stop()
    end
    frame:SetMovable(true)
    -- Mouse-enabled children own their own clicks. The window receives unused background clicks.
    for _, handle in ipairs({frame, header}) do
        handle:EnableMouse(true)
        handle:RegisterForDrag("LeftButton")
        handle:SetScript("OnDragStart", start)
        handle:SetScript("OnDragStop", dragStop)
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

    if options.movable ~= false then
        local stop = lib.EnableFrameMovement(frame, header, setup and function()
            return not setup.canMove or setup.canMove()
        end, setup and function()
            if setup.moved then setup.moved() end
        end)
        if setup then setup.stopMoving = stop end
        if frame.emblemWidget then
            -- The emblem owns its hover area and leaves dragging to the surrounding header.
            frame.emblemWidget:SetMouseClickEnabled(true)
        end
    end
    if gripPath then
        frame:SetResizable(true)
        frame:SetResizeBounds(minWidth, minHeight, options.maxWidth, options.maxHeight)
        local grip, stop = createResizeGrip(frame, style, colors, gripPath, setup and function()
            return not setup.canResize or setup.canResize()
        end)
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
