local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function overlay(target, source)
    for key, value in pairs(source or {}) do target[key] = value end
    return target
end

function lib.contextMethods.CreateButton(context, parent, options)
    options = options or {}
    parent = parent or UIParent
    local theme, default = context:GetTheme(), lib:GetTheme()
    local selectedStyle, overrides = theme.button or {}, options.style or {}
    local style = overlay(overlay(overlay({}, default.button), selectedStyle), overrides)
    local colors = overlay(overlay(overlay({}, default.colors), theme.colors), options.colors)
    local states = {}
    for name, state in pairs(default.button.states) do
        states[name] = overlay(overlay(overlay({}, state), selectedStyle.states and selectedStyle.states[name]),
            overrides.states and overrides.states[name])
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
    local border = lib.PaintSurface(button, corner, style.cornerRadius, 0, colors[normal.border], -2)
    local background = lib.PaintSurface(button, corner, style.cornerRadius - style.borderWidth,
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
    icon:SetSize(iconSize, iconSize)
    local padding, gap = style.padding, style.iconGap
    local hovered, pressed, selected = false, false, options.selected == true
    local iconPath

    local function layout()
        label:ClearAllPoints()
        icon:ClearAllPoints()
        if not iconPath then
            label:SetPoint("LEFT", button, "LEFT", padding, 0)
            label:SetPoint("RIGHT", button, "RIGHT", -(style.textRightInset or padding), 0)
        elseif placement == "LEFT" then
            icon:SetPoint("LEFT", button, "LEFT", padding, 0)
            label:SetPoint("LEFT", icon, "RIGHT", gap, 0)
            label:SetPoint("RIGHT", button, "RIGHT", -padding, 0)
        else
            icon:SetPoint("RIGHT", button, "RIGHT", -padding, 0)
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
        local fill, ink = colors[state.background], colors[state.text]
        background(fill)
        border(colors[state.border])
        if brush then brush:SetVertexColor(fill.r, fill.g, fill.b, style.surfaceAlpha) end
        label:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
        if drawGlyph then drawGlyph(ink) end
        icon:SetAlpha(state.iconAlpha)
    end

    function button.SetLabel(_, text)
        label:SetText(text or "")
    end

    function button.SetIcon(_, texture)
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
    if options.iconKey then initialIcon = context:ResolveMedia(options.iconKey, initialIcon) end
    button:SetIcon(initialIcon)
    if not options.deferLabel then button:SetLabel(options.text) end
    if options.enabled == false then button:Disable() end
    refresh()
    return button
end
