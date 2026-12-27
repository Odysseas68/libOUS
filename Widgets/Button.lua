local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local transparent = { r = 1, g = 1, b = 1, a = 0 }

local function overlay(target, source)
    for key, value in pairs(source or {}) do target[key] = value end
    return target
end

local function createButton(context, parent, options, iconOnly)
    options = options or {}
    parent = parent or UIParent
    local theme, default = context:GetTheme(), lib:GetTheme()
    local selectedStyle, overrides = theme.button or {}, options.style or {}
    local style = overlay(overlay({}, default.button), selectedStyle)
    local iconStyle = iconOnly and theme.iconButton or nil
    if iconOnly then overlay(overlay(style, default.iconButton), iconStyle) end
    overlay(style, overrides)
    local colors = overlay(overlay(overlay({}, default.colors), theme.colors), options.colors)
    local states = {}
    for name, state in pairs(default.button.states) do
        local merged = overlay(overlay({}, state), selectedStyle.states and selectedStyle.states[name])
        if iconStyle and iconStyle.states then overlay(merged, iconStyle.states[name]) end
        states[name] = overlay(merged, overrides.states and overrides.states[name])
    end

    local placement = options.iconPlacement or style.iconPlacement
    assert(placement == "LEFT" or placement == "RIGHT", "Button icon placement must be LEFT or RIGHT")
    local media = options.media or {}
    local corner = context:ResolveMedia("buttonCorner", media.buttonCorner)
    local surface = context:ResolveMedia("buttonSurface", media.buttonSurface)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(options.width or style.width, options.height or style.height)
    button:RegisterForClicks("LeftButtonUp")

    local normal = states.normal
    local border, resizeBorder = lib.PaintSurface(button, corner, style.cornerRadius, 0, colors[normal.border], -2)
    local background, resizeBackground = lib.PaintSurface(button, corner, style.cornerRadius - style.borderWidth,
        style.borderWidth, colors[normal.background], -1)
    local brush
    if surface then
        brush = button:CreateTexture(nil, "BACKGROUND")
        brush:SetPoint("TOPLEFT", button, "TOPLEFT", style.cornerRadius, -style.borderWidth)
        brush:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -style.cornerRadius, style.borderWidth)
        brush:SetTexture(surface)
    end

    local label = button:CreateFontString(nil, "OVERLAY", style.font)
    button.label = label
    label:SetWordWrap(false)
    local drawGlyph
    if style.glyph then drawGlyph = lib.SettingsGlyph(button, style.glyph) end
    local icon = button:CreateTexture(nil, "ARTWORK")
    local iconSize = options.iconSize or style.iconSize
    icon:SetSize(options.iconWidth or iconSize, options.iconHeight or iconSize)
    if iconOnly then
        local tint = options.iconTint
        if tint == nil then tint = style.iconTint end
        if tint then icon:SetVertexColor(tint.r, tint.g, tint.b, tint.a or 1) end
    end
    local padding, gap = style.padding, style.iconGap
    local hovered, pressed, selected = false, false, options.selected == true
    local iconPath, indicator
    local showBackground, showHover = true, true

    local function layout()
        local reserve = indicator and not options.indicator.position and indicator:IsShown()
            and indicator:GetWidth() + gap or 0
        label:ClearAllPoints()
        icon:ClearAllPoints()
        if iconOnly then
            icon:SetPoint("CENTER", button)
            return
        elseif not iconPath then
            label:SetPoint("LEFT", button, "LEFT", padding, 0)
            label:SetPoint("RIGHT", button, "RIGHT", -(style.textRightInset or padding) - reserve, 0)
        elseif placement == "LEFT" then
            icon:SetPoint("LEFT", button, "LEFT", padding, 0)
            label:SetPoint("LEFT", icon, "RIGHT", gap, 0)
            label:SetPoint("RIGHT", button, "RIGHT", -padding - reserve, 0)
        else
            icon:SetPoint("RIGHT", button, "RIGHT", -padding - reserve, 0)
            label:SetPoint("LEFT", button, "LEFT", padding, 0)
            label:SetPoint("RIGHT", icon, "LEFT", -gap, 0)
        end
        label:SetJustifyH(style.textAlign or (iconPath and placement or "CENTER"))
    end

    local function refresh()
        local state = not button:IsEnabled() and states.disabled
            or hovered and pressed and states.pressed
            or selected and (hovered and states.selectedHover or states.selected)
            or hovered and states.hover or states.normal
        local ink = colors[state.text]
        local useHover = hovered and button:IsEnabled()
        local surfaceState = useHover and not showHover and (selected and states.selected or states.normal) or state
        local visible = showBackground or (useHover and showHover)
        local fill = colors[surfaceState.background]
        background(visible and fill or transparent)
        border(visible and colors[surfaceState.border] or transparent)
        if brush then brush:SetVertexColor(fill.r, fill.g, fill.b, visible and style.surfaceAlpha or 0) end
        label:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
        if drawGlyph then drawGlyph(ink) end
        icon:SetAlpha(state.iconAlpha)
    end

    function button.SetLabel(_, text)
        label:SetText(text or "")
    end

    function button.SetIcon(_, texture)
        if iconOnly then texture = context:ResolveMedia(options.iconKey or "icon", texture) end
        iconPath = texture
        icon:SetTexture(texture or nil)
        icon:SetShown(not not texture)
        layout()
    end

    function button.SetSelected(_, value)
        selected = value == true
        refresh()
    end

    function button.IsSelected()
        return selected
    end

    button:SetScript("OnEnter", function() hovered = true; refresh() end)
    button:SetScript("OnLeave", function() hovered, pressed = false, false; refresh() end)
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
    local onClick = options.onClick
    if onClick then
        button:SetScript("OnClick", function(self, mouseButton)
            if self:IsEnabled() then onClick(self, mouseButton) end
        end)
    end

    local initialIcon = options.icon
    if iconOnly then
        label:Hide()
        local function resize(_, width, height)
            local radius = math.min(style.cornerRadius, width / 2, height / 2)
            if resizeBorder then resizeBorder(radius) end
            if resizeBackground then resizeBackground(math.max(0, radius - style.borderWidth)) end
            if brush then
                brush:SetPoint("TOPLEFT", button, "TOPLEFT", radius, -style.borderWidth)
                brush:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -radius, style.borderWidth)
            end
        end
        button:HookScript("OnSizeChanged", resize)
        resize(button, button:GetSize())
        if options.tooltip then
            local tooltipOptions = overlay({}, options.tooltip)
            tooltipOptions.hover = true
            context:CreateTooltip(button, tooltipOptions)
        end
    elseif options.iconKey then
        initialIcon = context:ResolveMedia(options.iconKey, initialIcon)
    end
    button:SetIcon(initialIcon)
    if not iconOnly and not options.deferLabel then button:SetLabel(options.text) end
    if not iconOnly and options.indicator then
        indicator = lib.AttachIndicator(context, button, options.indicator, "navigation")
        button.indicator = indicator
        for _, script in ipairs({ "OnShow", "OnHide", "OnSizeChanged" }) do indicator:HookScript(script, layout) end
        layout()
    end
    if options.enabled == false then button:Disable() end
    refresh()
    local function setSurfaceVisibility(idle, hover)
        if showBackground == idle and showHover == hover then return end
        showBackground, showHover = idle, hover
        refresh()
    end
    return button, icon, setSurfaceVisibility
end

function lib.contextMethods:CreateButton(parent, options)
    local button = createButton(self, parent, options, false)
    return button
end

function lib.CreateIconButton(context, parent, options)
    return createButton(context, parent, options, true)
end

function lib.contextMethods:CreateIconButton(parent, options)
    local button = lib.CreateIconButton(self, parent, options)
    return button
end
