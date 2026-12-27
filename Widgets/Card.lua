local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function overlay(target, source)
    for key, value in pairs(source or {}) do target[key] = value end
    return target
end

function lib.contextMethods.CreateCard(context, parent, options)
    options = options or {}
    local theme, default = context:GetTheme(), lib:GetTheme()
    local themed, overrides = theme.card or {}, options.style or {}
    local style = overlay(overlay(overlay({}, default.card), themed), overrides)
    local colors = overlay(overlay(overlay({}, default.colors), theme.colors), options.colors)
    local width, height = options.width or style.width, options.height or style.height
    local card = CreateFrame("Frame", nil, parent or UIParent)
    card:SetSize(width, height)

    local onClick = options.onClick
    local background = context:CreateButton(card, {
        width = width,
        height = height,
        style = overlay(overlay(overlay({}, default.card.button), themed.button), overrides.button),
        colors = options.colors,
        media = options.media,
        enabled = options.enabled,
        onClick = onClick and function(_, mouseButton) onClick(card, mouseButton) end,
    })
    background:SetAllPoints(card)
    if not onClick then background:SetMouseClickEnabled(false) end

    local icon = background:CreateTexture(nil, "ARTWORK")
    local iconSize = options.iconSize or style.iconSize
    local padding, gap = style.padding, style.iconGap
    icon:SetSize(iconSize, iconSize)
    icon:SetPoint("TOPLEFT", background, "TOPLEFT", padding, -padding)

    local title = background:CreateFontString(nil, "OVERLAY", style.titleFont)
    title:SetPoint("TOPRIGHT", background, "TOPRIGHT", -padding, -padding)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    local description = background:CreateFontString(nil, "OVERLAY", style.descriptionFont)
    local function layoutDescription(reserve)
        description:ClearAllPoints()
        description:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -style.descriptionGap)
        description:SetPoint("TOPRIGHT", title, "BOTTOMRIGHT", 0, -style.descriptionGap)
        if reserve then description:SetPoint("BOTTOM", background, "BOTTOM", 0, reserve) end
    end
    layoutDescription()
    description:SetJustifyH("LEFT")
    description:SetMaxLines(style.descriptionLines)

    local function refresh()
        local ink = colors[background:IsEnabled() and style.titleColor or style.disabledTitleColor]
        title:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
        local secondary = colors[style.descriptionColor]
        description:SetTextColor(secondary.r, secondary.g, secondary.b, secondary.a or 1)
        icon:SetAlpha(background:IsEnabled() and 1 or style.disabledIconAlpha)
    end
    background:HookScript("OnEnable", refresh)
    background:HookScript("OnDisable", refresh)

    if options.switch then
        local switch = context:CreateSwitch(card, options.switch == true and {} or options.switch)
        local position = options.switchPosition or style.switchPosition
        local point = position.point or style.switchPosition.point
        switch:SetPoint(point, card, position.relativePoint or point, position.x or 0, position.y or 0)
        -- Separate native buttons with the switch above the card hit target.
        switch:SetFrameLevel(background:GetFrameLevel() + 1)
        card.switch = switch
    end

    function card.SetIcon(_, path)
        icon:SetTexture(path or nil)
        icon:SetShown(not not path)
        title:ClearAllPoints()
        title:SetPoint("TOPRIGHT", background, "TOPRIGHT", -padding, -padding)
        title:SetPoint("TOPLEFT", background, "TOPLEFT", path and padding + iconSize + gap or padding, -padding)
    end

    function card.SetTitle(_, text) title:SetText(text or "") end
    function card.SetDescription(_, text) description:SetText(text or "") end
    function card.SetEnabled(_, enabled) background:SetEnabled(not not enabled) end
    function card.IsEnabled() return background:IsEnabled() end
    function card.GetValue() if card.switch then return card.switch:GetValue() end end
    function card.SetValue(_, value, notify)
        return card.switch ~= nil and card.switch:SetValue(value, notify)
    end

    local path = options.icon
    if options.iconKey then path = context:ResolveMedia(options.iconKey, path) end
    card:SetIcon(path)
    card:SetTitle(options.title)
    card:SetDescription(options.description)
    if options.indicator then
        card.indicator = lib.AttachIndicator(context, card, options.indicator, "card")
        card.indicator:SetFrameLevel(background:GetFrameLevel() + 1)
        if not options.indicator.position and card.indicator:GetPoint(1) == "BOTTOMLEFT" then
            local function reserveIndicatorSpace(indicator)
                local _, _, _, _, inset = indicator:GetPoint(1)
                layoutDescription(indicator:IsShown() and inset + indicator:GetHeight() + style.descriptionGap or nil)
            end
            for _, script in ipairs({ "OnShow", "OnHide", "OnSizeChanged" }) do
                card.indicator:HookScript(script, reserveIndicatorSpace)
            end
            reserveIndicatorSpace(card.indicator)
        end
    end
    refresh()
    return card
end
