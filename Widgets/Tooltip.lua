local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods.CreateTooltip(context, owner, options)
    options = options or {}
    owner = owner or UIParent
    local style, colors, corner = lib.SettingsStyle(context, "tooltip", options)
    local tooltip = CreateFrame("Frame", nil, UIParent)
    tooltip:SetFrameStrata("TOOLTIP")
    tooltip:SetClampedToScreen(true)
    tooltip:SetClipsChildren(true)
    tooltip:EnableMouse(false)
    tooltip:Hide()
    tooltip:SetWidth(math.min(options.width or style.width, UIParent:GetWidth()))
    lib.SettingsSurface(tooltip, corner, style.radius, style.borderWidth,
        colors[style.background], colors[style.border])

    local function makeText(font, ink)
        local label = tooltip:CreateFontString(nil, "OVERLAY", font)
        label:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
        label:SetJustifyH("LEFT")
        label:SetJustifyV("TOP")
        label:SetWordWrap(options.wrap ~= false)
        return label
    end

    local labels = { makeText(style.titleFont, colors[style.title]), makeText(style.bodyFont, colors[style.body]),
        makeText(style.extraFont, colors[style.extra]) }
    local content = CreateFrame("Frame", nil, tooltip)
    tooltip.content = content
    local contentHeight = options.contentHeight or 0
    local function layout()
        local width = math.max(1, tooltip:GetWidth() - 2 * style.padding)
        local y = style.padding
        for _, label in ipairs(labels) do
            if label:IsShown() then
                label:SetWidth(width)
                label:SetPoint("TOPLEFT", tooltip, "TOPLEFT", style.padding, -y)
                y = y + label:GetStringHeight() + style.gap
            end
        end
        if contentHeight > 0 then
            content:SetPoint("TOPLEFT", tooltip, "TOPLEFT", style.padding, -y)
            content:SetSize(width, contentHeight)
            y = y + contentHeight + style.gap
        end
        content:SetShown(contentHeight > 0)
        tooltip:SetHeight(math.max(2 * style.padding, math.min(UIParent:GetHeight(), y + style.padding - style.gap)))
    end

    function tooltip.SetContent(_, title, body, lines)
        local values = { title or "", body or "", table.concat(lines or {}, "\n") }
        for index, label in ipairs(labels) do
            label:SetText(values[index])
            label:SetShown(values[index] ~= "")
        end
        layout()
    end

    function tooltip.SetContentHeight(_, height)
        contentHeight = math.max(0, height)
        layout()
    end

    local timer
    local function cancel()
        if timer then
            timer:Cancel()
            timer = nil
        end
    end

    function tooltip:HideTooltip()
        cancel()
        self:Hide()
    end

    function tooltip:ShowTooltip(position)
        cancel()
        if not owner:IsVisible() then return false end
        position = position or options.position or {}
        self:ClearAllPoints()
        self:SetPoint(position.point or style.point, position.relativeTo or owner,
            position.relativePoint or style.relativePoint, position.x or style.x, position.y or style.y)
        self:Show()
        layout()
        return true
    end

    owner:HookScript("OnHide", function() tooltip:HideTooltip() end)
    tooltip:HookScript("OnHide", cancel)
    local width = tooltip:GetWidth()
    tooltip:HookScript("OnSizeChanged", function(_, actualWidth)
        if width == actualWidth then return end
        width = actualWidth
        layout()
    end)

    if options.hover then
        local delay = options.delay or style.delay
        assert(delay >= 0, "Tooltip delay must be non-negative")
        owner:HookScript("OnEnter", function()
            cancel()
            if delay == 0 then
                tooltip:ShowTooltip()
            else
                timer = C_Timer.NewTimer(delay, function()
                    timer = nil
                    if owner:IsVisible() and owner:IsMouseOver() then tooltip:ShowTooltip() end
                end)
            end
        end)
        owner:HookScript("OnLeave", function() tooltip:HideTooltip() end)
    end

    tooltip:SetContent(options.title, options.body, options.lines)
    return tooltip
end
