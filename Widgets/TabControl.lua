local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods.CreateTabControl(context, parent, options)
    options = options or {}
    local style = lib.SettingsStyle(context, "tabControl", options)
    local orientation = options.orientation or style.orientation
    local tabWidth, tabHeight = options.tabWidth or style.tabWidth, options.tabHeight or style.tabHeight
    local spacing, gap = options.spacing or style.spacing, options.gap or style.gap
    assert(orientation == "HORIZONTAL" or orientation == "VERTICAL", "Invalid tab orientation")
    assert(tabWidth > 0 and tabHeight > 0 and spacing >= 0 and gap >= 0, "Invalid tab dimensions")
    local vertical = orientation == "VERTICAL"
    local entries, definitions = options.entries or {}, {}
    local first
    for _, entry in ipairs(entries) do
        assert(type(entry.id) == "string" and entry.id ~= "", "Tab ID must be a non-empty string")
        assert(not definitions[entry.id], "Duplicate tab ID: " .. entry.id)
        assert(entry.createPage == nil or type(entry.createPage) == "function", "Tab createPage must be a function")
        definitions[entry.id] = entry
        if not first and entry.enabled ~= false then first = entry.id end
    end
    local initial = options.selected or first
    assert(initial == nil or definitions[initial] and definitions[initial].enabled ~= false,
        "Initial tab ID must identify an enabled tab")

    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)
    local tabBar = CreateFrame("Frame", nil, frame)
    tabBar:SetPoint("TOPLEFT", frame)
    local content = CreateFrame("Frame", nil, frame)
    if vertical then
        tabBar:SetWidth(tabWidth)
        tabBar:SetPoint("BOTTOMLEFT", frame)
        content:SetPoint("TOPLEFT", tabBar, "TOPRIGHT", gap, 0)
    else
        tabBar:SetHeight(tabHeight)
        tabBar:SetPoint("TOPRIGHT", frame)
        content:SetPoint("TOPLEFT", tabBar, "BOTTOMLEFT", 0, -gap)
    end
    content:SetPoint("BOTTOMRIGHT", frame)
    frame.tabBar, frame.content = tabBar, content

    local pages, buttons, selected = {}, {}, nil
    local function ensurePage(id)
        if pages[id] then return pages[id] end
        local page = CreateFrame("Frame", nil, content)
        page:SetAllPoints(content)
        page:Hide()
        local build = definitions[id].createPage
        if build then build(page, id) end
        pages[id] = page
        return page
    end

    function frame.GetSelected() return selected end
    function frame.GetPage(_, id) return pages[id] end

    function frame.Select(_, id, notify)
        local button = buttons[id]
        if not button or not button:IsEnabled() or id == selected then return false end
        local page = ensurePage(id)
        local previous = selected
        selected = id
        if previous then
            buttons[previous]:SetSelected(false)
            lib.HideContent(pages[previous])
        end
        if selected ~= id then return true end
        button:SetSelected(true)
        page:Show()
        if selected == id and notify and options.onSelect then options.onSelect(id, previous, frame) end
        return true
    end

    for index, entry in ipairs(entries) do
        local id = entry.id
        local button = context:CreateButton(tabBar, {
            width = tabWidth, height = tabHeight, iconSize = options.iconSize or style.iconSize,
            text = entry.text or id, icon = entry.icon, iconKey = entry.iconKey, enabled = entry.enabled,
            style = style.button, colors = options.colors, media = options.media,
            onClick = function() frame:Select(id, true) end,
        })
        local x = vertical and 0 or (index - 1) * (tabWidth + spacing)
        local y = vertical and -(index - 1) * (tabHeight + spacing) or 0
        button:SetPoint("TOPLEFT", tabBar, "TOPLEFT", x, y)
        buttons[id] = button
        if options.lazy ~= true then ensurePage(id) end
    end
    if initial then frame:Select(initial) end
    return frame
end
