local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local activeSections = setmetatable({}, { __mode = "k" })

function lib.contextMethods.CreateCollapsibleSection(context, parent, options)
    options = options or {}
    local style, colors = lib.SettingsStyle(context, "collapsibleSection", options)
    local section = CreateFrame("Frame", nil, parent or UIParent)
    local headerHeight = options.headerHeight or style.headerHeight
    local contentHeight = options.contentHeight or style.contentHeight
    local gap = options.gap or style.gap
    assert(headerHeight > 0 and contentHeight >= 0 and gap >= 0, "Invalid section dimensions")
    local accordion = options.accordion
    assert(accordion == nil or type(accordion) == "table", "Accordion token must be a table")
    section:SetWidth(options.width or style.width)
    local expanded = false
    local header = context:CreateButton(section, {
        width = options.headerWidth or section:GetWidth(), height = headerHeight,
        text = options.title or "", icon = options.icon, iconKey = options.iconKey,
        iconSize = options.iconSize or style.iconSize, iconPlacement = "LEFT", enabled = options.enabled,
        style = style.button, colors = options.colors, media = options.media,
        onClick = function() section:SetExpanded(not expanded, true) end,
    })
    header:SetPoint("TOPLEFT", section)
    if not options.headerWidth then header:SetPoint("TOPRIGHT", section) end
    local labelInset = style.indicatorSize + style.indicatorInset + style.indicatorGap
    header.label:SetPoint("RIGHT", header, "RIGHT", -labelInset, 0)

    local indicator = CreateFrame("Frame", nil, header)
    indicator:SetSize(style.indicatorSize, style.indicatorSize)
    indicator:SetPoint("RIGHT", header, "RIGHT", -style.indicatorInset, 0)
    local drawExpanded = lib.SettingsGlyph(indicator, style.expandedGlyph)
    local drawCollapsed = lib.SettingsGlyph(indicator, style.collapsedGlyph)
    local function refreshIndicator()
        local ink = colors[not header:IsEnabled() and style.disabledIndicator
            or expanded and style.expandedIndicator or style.collapsedIndicator]
        drawExpanded(expanded and ink or nil)
        drawCollapsed(not expanded and ink or nil)
    end
    header:HookScript("OnEnable", refreshIndicator)
    header:HookScript("OnDisable", refreshIndicator)

    local content = CreateFrame("Frame", nil, section)
    content:SetPoint("TOPLEFT", section, "TOPLEFT", 0, -headerHeight - gap)
    if options.contentWidth then
        content:SetWidth(options.contentWidth)
    else
        content:SetPoint("TOPRIGHT", section, "TOPRIGHT", 0, -headerHeight - gap)
    end
    content:SetHeight(contentHeight)
    content:Hide()
    section.header, section.content = header, content

    local function updateHeight()
        section:SetHeight(headerHeight + (expanded and gap + contentHeight or 0))
    end

    function section.IsExpanded() return expanded end
    function section.IsEnabled() return header:IsEnabled() end
    function section.SetEnabled(_, enabled) header:SetEnabled(not not enabled) end

    function section.SetContentHeight(_, height)
        assert(height >= 0, "Section content height must be non-negative")
        contentHeight = height
        content:SetHeight(height)
        updateHeight()
    end

    function section.SetHeaderHeight(_, height)
        assert(height > 0, "Section header height must be positive")
        headerHeight = height
        header:SetHeight(height)
        content:SetPoint("TOPLEFT", section, "TOPLEFT", 0, -height - gap)
        if not options.contentWidth then content:SetPoint("TOPRIGHT", section, "TOPRIGHT", 0, -height - gap) end
        updateHeight()
    end

    function section.SetExpanded(_, value, notify)
        local nextExpanded = not not value
        if nextExpanded == expanded then return false end
        expanded = nextExpanded
        if accordion then
            local previous = activeSections[accordion]
            if expanded then
                activeSections[accordion] = section
                if previous then previous:SetExpanded(false) end
            elseif previous == section then
                activeSections[accordion] = nil
            end
        end
        if expanded ~= nextExpanded then return true end
        header:SetSelected(expanded)
        refreshIndicator()
        if expanded then content:Show() else lib.HideContent(content) end
        updateHeight()
        if expanded == nextExpanded and notify and options.onExpandedChanged then
            options.onExpandedChanged(section, expanded)
        end
        return true
    end

    local initiallyExpanded = options.expanded
    if initiallyExpanded == nil then initiallyExpanded = style.expanded end
    if not section:SetExpanded(initiallyExpanded) then
        refreshIndicator()
        updateHeight()
    end
    return section
end
