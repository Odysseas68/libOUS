local lib = LibStub("libOUS-1.0")
local UI = lib:CreateContext("libOUS_Demo", { theme = "MidnightGold" })
local window

local pages = {
    { id = "Dashboard", text = "Dashboard" },
    { id = "General", text = "General" },
    { id = "XPBar", text = "XP Bar" },
    { id = "Reputation", text = "Reputation" },
    { id = "Delves", text = "Delves" },
    { id = "FlightMaster", text = "Flight Master" },
    { id = "FlightRouting", text = "Flight Routing" },
    { id = "ForeverMap", text = "Forever Map" },
    { id = "Utilities", text = "Utilities" },
    { id = "Openables", text = "Openables" },
    { id = "StatsBar", text = "Stats Bar" },
    { id = "AutoRemount", text = "Auto Remount" },
    { id = "FasterLoot", text = "Faster Loot" },
    { id = "FishingTracker", text = "Fishing Tracker" },
    { id = "JunkBroker", text = "Junk Broker" },
    { id = "Toolbox", text = "Toolbox" },
    { id = "Help", text = "Help" },
    { id = "FAQ", text = "FAQ" },
    { id = "Changelog", text = "Changelog" },
}
local pageTitles = {}
for _, page in ipairs(pages) do
    page.iconKey = "icon." .. page.id
    pageTitles[page.id] = page.text
end

local modules = {
    { "XPBar", "Experience and reputation progress" },
    { "FlightMaster", "Flight times and learned taxi routes" },
    { "FlightRouting", "Visualize taxi routes" },
    { "ForeverMap", "Map and quest guidance" },
    { "Utilities", "Repair, junk and rare tools" },
    { "Openables", "Find containers ready to open" },
    { "StatsBar", "Character statistics at a glance" },
    { "AutoRemount", "Remount after gathering" },
    { "FasterLoot", "Streamline loot collection" },
    { "FishingTracker", "Review fishing sessions" },
    { "Toolbox", "Quick access to utility actions" },
}

local function demoScroll(options)
    options.smoothScroll = true
    options.scrollBar = { thumbMode = "fixed", thumbSize = 28 }
    return options
end

local function createNavigation(content, theme, showPage)
    local width, rowHeight, spacing = 210, 48, 4
    local scroll = UI:CreateScrollContainer(content, demoScroll({
        width = width + theme.scrollBar.width + theme.scrollContainer.gap,
        contentHeight = #pages * (rowHeight + spacing) - spacing,
        scrollStep = rowHeight + spacing,
        hideWhenFits = true,
    }))
    scroll:SetPoint("TOPLEFT", content, "TOPLEFT", 12, -12)
    scroll:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 12, 12)
    local entries = scroll.content

    local navigation = UI:CreateNavigationGroup(entries, {
        entries = pages,
        selected = "Dashboard",
        button = { width = width, height = rowHeight, iconSize = 40 },
        onSelect = showPage,
    })
    for index, page in ipairs(pages) do
        navigation:GetButton(page.id):SetPoint("TOPLEFT", entries, "TOPLEFT", 0, -(index - 1) * (rowHeight + spacing))
    end
    return scroll, navigation
end

local function createDashboard(page, description, navigation, theme)
    local dashboard = CreateFrame("Frame", nil, page)
    dashboard:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -10)
    dashboard:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT")
    local summary = dashboard:CreateFontString(nil, "OVERLAY", theme.window.bodyFont)
    summary:SetPoint("TOPLEFT")
    local color = theme.colors.secondaryText
    summary:SetTextColor(color.r, color.g, color.b)

    local cardHeight, gap = 102, 12
    local scroll = UI:CreateScrollContainer(dashboard, demoScroll({
        scrollStep = cardHeight + gap,
        hideWhenFits = true,
    }))
    scroll:SetPoint("TOPLEFT", summary, "BOTTOMLEFT", 0, -12)
    scroll:SetPoint("BOTTOMRIGHT", dashboard, "BOTTOMRIGHT")
    local grid = scroll.content

    local cards, moduleState = {}, {}
    local function updateSummary()
        local enabled = 0
        for _, value in pairs(moduleState) do if value then enabled = enabled + 1 end end
        summary:SetText(("Simulated modules enabled: %d / %d"):format(enabled, #modules))
    end
    for index, module in ipairs(modules) do
        local id = module[1]
        moduleState[id] = id ~= "ForeverMap" and id ~= "FasterLoot"
        cards[index] = UI:CreateCard(grid, {
            title = pageTitles[id],
            description = module[2],
            iconKey = "icon." .. id,
            height = cardHeight,
            onClick = function() navigation:Select(id, true) end,
            switch = {
                width = 61,
                height = 24,
                value = moduleState[id],
                onValueChanged = function(_, value)
                    moduleState[id] = value
                    updateSummary()
                end,
            },
        })
    end

    local function layout(_, width)
        if width <= 0 then return end
        local columns = math.max(1, math.min(3, math.floor((width + gap) / (230 + gap))))
        local cardWidth = math.floor((width - gap * (columns - 1)) / columns)
        local rows = math.ceil(#cards / columns)
        scroll:SetContentHeight(rows * (cardHeight + gap) - gap)
        for index, card in ipairs(cards) do
            local column, row = (index - 1) % columns, math.floor((index - 1) / columns)
            card:SetWidth(cardWidth)
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", grid, "TOPLEFT", column * (cardWidth + gap), -row * (cardHeight + gap))
        end
    end
    scroll.viewport:HookScript("OnSizeChanged", layout)
    updateSummary()
    layout(scroll.viewport, scroll.viewport:GetWidth())
    return dashboard
end

local function addMediaExamples(content, theme, add)
    local preview = CreateFrame("Frame", nil, content)
    preview:SetSize(268, 62)
    local caption = "Discipline. Clarity. Adventure."
    local nativeSample = preview:CreateFontString(nil, "OVERLAY", theme.window.bodyFont)
    nativeSample:SetPoint("TOPLEFT")
    local nativeFont, fontHeight, fontFlags = nativeSample:GetFont()
    if nativeFont then nativeSample:SetText(caption) end
    local nativeFontObject = nativeSample:GetFontObject()
    local ink = theme.colors.primaryText
    nativeSample:SetTextColor(ink.r, ink.g, ink.b)
    local sample = preview:CreateFontString(nil, "OVERLAY", theme.window.bodyFont)
    sample:SetPoint("TOPLEFT", preview, "TOPLEFT", 0, -20)
    sample:SetPoint("RIGHT", preview, "RIGHT")
    sample:SetJustifyH("LEFT")
    sample:SetWordWrap(false)
    sample:SetTextColor(ink.r, ink.g, ink.b)
    local texture = preview:CreateTexture(nil, "ARTWORK")
    texture:SetPoint("BOTTOMLEFT")
    texture:SetSize(228, 14)

    local status = content:CreateFontString(nil, "OVERLAY", theme.window.bodyFont)
    status:SetHeight(20)
    local muted = theme.colors.secondaryText
    status:SetTextColor(muted.r, muted.g, muted.b)
    add(status)

    local selectors = {}
    local function refreshStatus()
        local available = UI:HasSharedMedia()
        status:SetText(available and "LibSharedMedia is available."
            or "LibSharedMedia is unavailable. Showing native Midnight Gold media.")
        selectors.sound:SetEnabled(available)
    end

    local function resetSampleFont()
        local reset, restored = pcall(sample.SetFont, sample, nativeFont, fontHeight, fontFlags)
        if reset and restored then return true end
        local assigned = pcall(sample.SetFontObject, sample, nativeFontObject)
        return assigned and sample:GetFont() ~= nil
    end

    local function updatePreview()
        local name = selectors.font:GetValue()
        local path = name and UI:ResolveMedia("previewFont", { lsm = "font", name = name })
        local initialized = resetSampleFont()
        local showPreview = false
        if initialized and path then
            sample:SetText(caption)
            local ok, applied = pcall(sample.SetFont, sample, path, fontHeight, fontFlags)
            if ok and applied then
                local measured, width = pcall(sample.GetUnboundedStringWidthForText, sample, caption)
                showPreview = measured and width > 0
            end
            if not showPreview then resetSampleFont() end
        end
        sample:SetShown(showPreview)
        name = selectors.statusbar:GetValue()
        local reference = name and { lsm = "statusbar", name = name }
        texture:SetTexture(UI:ResolveMedia("buttonSurface", reference) or nil)
    end

    local catalogs = {
        { category = "font", field = "font", label = "Registered font", rowHeight = 32,
            previewFontSize = 11, previewFontFlags = "OUTLINE" },
        { category = "statusbar", field = "texture", label = "Registered statusbar texture", rowHeight = 32 },
        { category = "background", field = "background", label = "Registered background", rowHeight = 36 },
        { category = "border", field = "border", label = "Registered border", rowHeight = 36 },
        { category = "sound", field = "sound", label = "Registered sound", rowHeight = 32 },
    }
    for _, catalog in ipairs(catalogs) do
        local category, field = catalog.category, catalog.field
        local dropdown = UI:CreateDropdown(content, {
            width = 268, placeholder = catalog.label, scroll = demoScroll({}),
            rowHeight = catalog.rowHeight, previewWidth = 72,
            previewFontSize = catalog.previewFontSize, previewFontFlags = catalog.previewFontFlags,
            soundPreview = category == "sound",
            fontPreviewTooltip = category == "font",
            fontPreviewInLabel = category == "font",
            style = category == "font" and {
                previewFontTemplate = "GameFontNormalSmall",
                previewFontFallback = "Fonts\\FRIZQT__.TTF",
            } or nil,
            onOpen = function(owner)
                local entries = {}
                for index, name in ipairs(UI:ListSharedMedia(category)) do
                    entries[index] = { value = name, [field] = { lsm = category, name = name } }
                end
                owner:SetEntries(entries)
                refreshStatus()
                updatePreview()
            end,
            onValueChanged = updatePreview,
        })
        selectors[category] = dropdown
        add(dropdown)
    end

    add(preview)
    add(UI:CreateButton(content, { text = "Restore Midnight Gold", width = 228, onClick = function()
        for _, dropdown in pairs(selectors) do dropdown:SetValue(nil) end
        refreshStatus()
        updatePreview()
    end }))
    preview:HookScript("OnShow", refreshStatus)
    refreshStatus()
    updatePreview()
end

local function createGeneral(page, description, theme)
    local scroll = UI:CreateScrollContainer(page, demoScroll({ hideWhenFits = true }))
    scroll:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -16)
    scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT")
    local content = scroll.content
    local y = 0
    local session = {
        summary = true, details = false, lines = 6, scale = 1.15, preset = "Balanced", note = "", alias = "",
        stats = { "Critical Strike", "Haste" },
    }
    local function save(key)
        return function(_, value) session[key] = value end
    end

    local function add(widget)
        widget:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        y = y + widget:GetHeight() + 10
    end

    local function section(text)
        local title = content:CreateFontString(nil, "OVERLAY", theme.window.titleFont)
        title:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        local accent = theme.colors.highlightGold
        title:SetTextColor(accent.r, accent.g, accent.b)
        title:SetText(text)
        y = y + 28
    end

    section("Display")
    add(UI:CreateCheckbox(content, { text = "Show summary", width = 228, size = 22,
        value = session.summary, onValueChanged = save("summary") }))
    add(UI:CreateCheckbox(content, { text = "Show extra details", height = 24, size = 17,
        value = session.details, onValueChanged = save("details") }))
    add(UI:CreateCheckbox(content, { text = "Follow account preference", width = 275, enabled = false, value = true }))

    section("Layout")
    add(UI:CreateSlider(content, { text = "Items per page (Enter to apply)", width = 310,
        min = 1, max = 12, step = 1, value = session.lines, editableValue = true, onValueChanged = save("lines") }))
    add(UI:CreateSlider(content, { text = "Preview scale (applies on blur)", width = 300, height = 44,
        min = 0.75, max = 1.5, step = 0.05, value = session.scale, onValueChanged = save("scale"),
        editableValue = true, commitOnFocusLost = true, valueBoxWidth = 72,
        formatValue = function(value) return ("%.2f×"):format(value) end }))
    add(UI:CreateSlider(content, { text = "Automatic spacing", width = 225,
        min = 0, max = 20, value = 8, enabled = false }))

    section("Preset")
    local presets = { { value = "Balanced" }, { value = "Compact" }, { value = "Wide" },
        { value = "Tall" }, { value = "Minimal" }, { value = "Studio" }, { value = "Travel" },
        { value = "Shared", label = "Shared (unavailable)", disabled = true } }
    add(UI:CreateDropdown(content, { width = 268, popupHeight = 142, scroll = demoScroll({}),
        entries = presets, value = session.preset, onValueChanged = save("preset") }))
    add(UI:CreateDropdown(content, { width = 190, height = 26, enabled = false,
        placeholder = "Account preset", entries = presets }))

    section("Visible statistics")
    add(UI:CreateDropdown(content, { width = 268, popupHeight = 174, scroll = demoScroll({}),
        multiSelect = true, selectedValues = session.stats, onValueChanged = save("stats"),
        entries = {
            { value = "Critical Strike" }, { value = "Haste" }, { value = "Mastery" }, { value = "Versatility" },
            { value = "Movement Speed" }, { value = "Item Level" }, { value = "Leech" }, { value = "Avoidance" },
            { value = "Armor" }, { value = "Resilience", label = "Resilience (unavailable)", disabled = true },
        },
    }))

    section("Notes")
    add(UI:CreateEditBox(content, { width = 326, height = 34, maxLetters = 48,
        placeholder = "Type a session note", value = session.note, onValueChanged = save("note") }))
    add(UI:CreateEditBox(content, { width = 218, height = 26, maxLetters = 20,
        placeholder = "Optional short name", value = session.alias, onValueChanged = save("alias") }))
    add(UI:CreateEditBox(content, { width = 238, enabled = false, value = "Read-only example" }))

    section("Dialogs and help")
    local feedback = content:CreateFontString(nil, "OVERLAY", theme.window.bodyFont)
    local ink = theme.colors.secondaryText
    feedback:SetTextColor(ink.r, ink.g, ink.b)
    local examples = {
        {
            title = "Information",
            message = "These controls demonstrate libOUS settings widgets. Example values last for this session.",
            tip = "Open an information dialog while leaving the rest of the window usable.",
            actions = { { text = "Close" } },
        },
        {
            title = "Confirmation",
            modal = true,
            message = "Mark this example as reviewed for the current session?",
            tip = "Confirm or cancel a simulated change. A modal dialog blocks the window underneath it.",
            actions = {
                { text = "Cancel", onClick = function() feedback:SetText("Review cancelled.") end },
                { text = "Confirm", onClick = function()
                    session.reviewed = true
                    feedback:SetText("Example marked as reviewed for this session.")
                end },
            },
        },
        {
            title = "Warning",
            message = "Session values will reset when the UI is reloaded.",
            tip = "Show a warning with the same Midnight Gold controls.",
            actions = { { text = "Acknowledge", width = 116 } },
        },
    }
    for _, example in ipairs(examples) do
        local dialog
        local button = UI:CreateButton(content, {
            text = example.title,
            onClick = function()
                if not dialog then
                    dialog = UI:CreateDialog(scroll, {
                        position = { relativeTo = page },
                        title = example.title,
                        message = example.message,
                        modal = example.modal,
                        actions = example.actions,
                    })
                end
                dialog:Show()
            end,
        })
        UI:CreateTooltip(button, { title = example.title, body = example.tip, hover = true, width = 234 })
        add(button)
    end
    feedback:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    y = y + 24
    section("Media")
    addMediaExamples(content, theme, add)
    scroll:SetContentHeight(y)
    return scroll
end

local function createDemoWindow()
    local frame = UI:CreateWindow({
        title = "libOUS " .. lib.version,
        width = 1050,
        height = 700,
        animateEmblem = true,
        footerHeight = 32,
        resizable = true,
        minWidth = 800,
        minHeight = 500,
        maxWidth = 1600,
        maxHeight = 1000,
    })

    local theme = UI:GetTheme()
    local colors = theme.colors
    local background = frame.content:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(colors.panelBackground.r, colors.panelBackground.g, colors.panelBackground.b)

    local page = CreateFrame("Frame", nil, frame.content)
    local heading = page:CreateFontString(nil, "OVERLAY", theme.window.titleFont)
    heading:SetPoint("TOPLEFT")
    heading:SetTextColor(colors.primaryText.r, colors.primaryText.g, colors.primaryText.b)
    local description = page:CreateFontString(nil, "OVERLAY", theme.window.bodyFont)
    description:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -12)
    description:SetJustifyH("LEFT")
    description:SetTextColor(colors.secondaryText.r, colors.secondaryText.g, colors.secondaryText.b)
    local dashboard, general
    local function showPage(id)
        heading:SetText(pageTitles[id])
        dashboard:SetShown(id == "Dashboard")
        if id == "Dashboard" then
            description:SetText("libOUS " .. lib.version .. " module overview")
        elseif id == "General" then
            description:SetText("Example preferences for this session")
            if not general then general = createGeneral(page, description, theme) end
        else
            description:SetText("This page is a placeholder.")
        end
        if general then general:SetShown(id == "General") end
    end

    local scroll, navigation = createNavigation(frame.content, theme, showPage)
    page:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 4, -8)
    page:SetPoint("BOTTOMRIGHT", frame.content, "BOTTOMRIGHT", -20, 12)
    dashboard = createDashboard(page, description, navigation, theme)
    showPage("Dashboard")

    local slogan = frame.footer:CreateFontString(nil, "OVERLAY", theme.window.bodyFont)
    slogan:SetPoint("LEFT")
    slogan:SetTextColor(colors.secondaryText.r, colors.secondaryText.g, colors.secondaryText.b)
    slogan:SetText("Discipline. Clarity. Adventure.")

    return frame
end

SLASH_LIBOUSDEMO1 = "/libousdemo"
SlashCmdList.LIBOUSDEMO = function()
    if not window then window = createDemoWindow() end
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
    end
end
