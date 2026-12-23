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

local function nextEscapeName()
    local name
    repeat
        lib.windowSerial = lib.windowSerial + 1
        name = "libOUSWindow" .. lib.windowSerial
    until not _G[name]
    return name
end

local function createCloseButton(frame, style, colors, corner)
    local button = CreateFrame("Button", nil, frame.header)
    button:SetSize(style.closeSize, style.closeSize)
    button:SetPoint("RIGHT")

    local states = style.closeColors
    local border = paintSurface(button, corner, style.closeCornerRadius, 0, colors[states.normal.border], -2)
    local background = paintSurface(button, corner, style.closeCornerRadius - style.closeBorderWidth,
        style.closeBorderWidth, colors[states.normal.background], -1)
    local label = button:CreateFontString(nil, "OVERLAY", style.closeFont)
    label:SetAllPoints()
    label:SetText(style.closeText)

    local hovered, pressed = false, false
    local function refresh()
        local state = not button:IsEnabled() and states.disabled
            or hovered and (pressed and states.pressed or states.hover) or states.normal
        border(colors[state.border])
        background(colors[state.background])
        local text = colors[state.text]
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
    button:SetScript("OnClick", function() frame:Hide() end)
    refresh()
    return button
end

local function createResizeGrip(frame, style, colors, path)
    local grip = CreateFrame("Frame", nil, frame)
    grip:SetSize(style.resizeGripSize, style.resizeGripSize)
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -style.resizeGripInset, style.resizeGripInset)
    grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")

    local icon = grip:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture(path)

    local hovered, sizing = false, false
    local function refresh()
        local states = style.resizeGripColors
        local color = colors[sizing and states.pressed or hovered and states.hover or states.normal]
        icon:SetVertexColor(color.r, color.g, color.b, color.a or 1)
    end

    grip:SetScript("OnEnter", function() hovered = true; refresh() end)
    grip:SetScript("OnLeave", function() hovered = false; refresh() end)
    grip:SetScript("OnDragStart", function()
        frame:StartSizing("BOTTOMRIGHT")
        sizing = true
        refresh()
    end)
    grip:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        sizing = false
        refresh()
    end)
    grip:SetScript("OnHide", function() hovered, sizing = false, false; refresh() end)
    refresh()
    return grip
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
    local minWidth, minHeight, gripPath
    if options.resizable == true then
        gripPath = self:ResolveMedia("resizeGrip", media.resizeGrip)
        assert(gripPath, "Resizable windows require resizeGrip media")

        local headerWidth = (emblem and style.emblemSize + style.titleGap or 0)
            + (options.closeButton ~= false and style.closeSize + style.titleGap or 0)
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
    end

    local name = options.closeOnEscape ~= false and nextEscapeName() or nil
    local frame = CreateFrame("Frame", name, parent)
    frame:Hide()
    frame:SetSize(width, height)
    frame:SetPoint(point, position.relativeTo or parent, position.relativePoint or point,
        position.x or 0, position.y or 0)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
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
    content:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT")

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
    if options.closeButton ~= false then
        frame.closeButton = createCloseButton(frame, style, colors, corner)
    end

    local title = header:CreateFontString(nil, "OVERLAY", style.titleFont)
    frame.title = title
    title:SetJustifyH("LEFT")
    title:SetTextColor(colors.primaryText.r, colors.primaryText.g, colors.primaryText.b)
    title:SetText(options.title or "")
    title:SetPoint("LEFT", frame.emblemWidget or header, frame.emblemWidget and "RIGHT" or "LEFT",
        frame.emblemWidget and style.titleGap or 0, 0)
    title:SetPoint("RIGHT", frame.closeButton or header, frame.closeButton and "LEFT" or "RIGHT", -style.titleGap, 0)

    -- Use a header drag handle so consumers can put interactive controls in the content.
    if options.movable ~= false then
        frame:SetMovable(true)
        local function registerDragHandle(handle)
            handle:EnableMouse(true)
            handle:RegisterForDrag("LeftButton")
            handle:SetScript("OnDragStart", function() frame:StartMoving() end)
            handle:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
        end
        registerDragHandle(header)
        -- The emblem's stationary hover frame is above the header in the mouse hit order.
        if frame.emblemWidget then
            registerDragHandle(frame.emblemWidget)
            frame.emblemWidget:SetMouseClickEnabled(true)
        end
    end
    if gripPath then
        frame:SetResizable(true)
        frame:SetResizeBounds(minWidth, minHeight, options.maxWidth, options.maxHeight)
        frame.resizeGrip = createResizeGrip(frame, style, colors, gripPath)
    end
    if options.movable ~= false or gripPath then
        frame:HookScript("OnHide", function(window) window:StopMovingOrSizing() end)
    end
    if options.onHide then frame:HookScript("OnHide", options.onHide) end

    return frame
end
