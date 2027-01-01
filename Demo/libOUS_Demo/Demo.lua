local lib = LibStub("libOUS-1.0")
local UI = lib:CreateContext("libOUS_Demo", { theme = "MidnightGold" })
local window, suspendCompactionDemo

local pages = {
    { id = "Dashboard", text = "Dashboard" },
    { id = "General", text = "General" },
    { id = "Components", text = "Components", iconKey = "icon.Toolbox" },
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
    page.iconKey = page.iconKey or "icon." .. page.id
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

local function demoScroll(options, thumbStyle)
    options.smoothScroll = true
    options.scrollDuration = 0.20
    options.scrollBar = { thumbStyle = thumbStyle or "grip", thumbMode = "fixed", thumbSize = 32 }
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

local nativeFonts = {
    { value = 1, label = "Friz Quadrata (built-in)", font = "Fonts\\FRIZQT__.TTF" },
    { value = 2, label = "Arial Narrow (built-in)", font = "Fonts\\ARIALN.TTF" },
}

local function mediaEntries(category, field, native)
    local entries = {}
    for _, name in ipairs(UI:ListSharedMedia(category)) do
        entries[#entries + 1] = { value = name, [field] = { lsm = category, name = name } }
    end
    for _, entry in ipairs(native or {}) do
        entries[#entries + 1] = entry
    end
    return entries
end

local function fontAsset(value)
    if not value then return nil end
    for _, entry in ipairs(nativeFonts) do
        if entry.value == value then return entry.font end
    end
    return { lsm = "font", name = value }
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
            or "LibSharedMedia is unavailable. Showing built-in media samples.")
    end

    local function resetSampleFont()
        local reset, restored = pcall(sample.SetFont, sample, nativeFont, fontHeight, fontFlags)
        if reset and restored then return true end
        local assigned = pcall(sample.SetFontObject, sample, nativeFontObject)
        return assigned and sample:GetFont() ~= nil
    end

    local function updatePreview()
        local name = selectors.font:GetValue()
        local path = name and UI:ResolveMedia("previewFont", fontAsset(name))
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
        local reference = name == 1 and theme.media.statusBarTexture
            or name and { lsm = "statusbar", name = name }
        texture:SetTexture(UI:ResolveMedia("buttonSurface", reference) or nil)
    end

    local catalogs = {
        { category = "font", field = "font", label = "Registered font", rowHeight = 32,
            previewFontSize = 11, previewFontFlags = "OUTLINE", native = nativeFonts },
        { category = "statusbar", field = "texture", label = "Registered statusbar texture", rowHeight = 32,
            native = {{ value = 1, label = "Blizzard status bar", texture = theme.media.statusBarTexture }} },
        { category = "background", field = "background", label = "Registered background", rowHeight = 36,
            native = {{ value = 1, label = "Blizzard tooltip background",
                background = "Interface\\Tooltips\\UI-Tooltip-Background" }} },
        { category = "border", field = "border", label = "Registered border", rowHeight = 36,
            native = {{ value = 1, label = "Blizzard tooltip border",
                border = "Interface\\Tooltips\\UI-Tooltip-Border" }} },
        { category = "sound", field = "sound", label = "Registered sound", rowHeight = 32,
            native = {
                { value = 1, label = "Blizzard checkbox", soundKit = SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON },
                { value = 2, label = "Blizzard character panel", soundKit = SOUNDKIT.IG_CHARACTER_INFO_OPEN },
            } },
    }
    for _, catalog in ipairs(catalogs) do
        local category, field = catalog.category, catalog.field
        local dropdown = UI:CreateDropdown(content, {
            width = 268, placeholder = catalog.label, scroll = demoScroll({}),
            rowHeight = catalog.rowHeight, previewWidth = 72,
            previewFontSize = catalog.previewFontSize, previewFontFlags = catalog.previewFontFlags,
            soundPreview = category == "sound",
            previewButtonSide = category == "sound" and "LEFT" or nil,
            fontPreviewTooltip = category == "font",
            fontPreviewInLabel = category == "font",
            style = category == "font" and {
                previewFontTemplate = "GameFontNormalSmall",
                previewFontFallback = "Fonts\\FRIZQT__.TTF",
            } or nil,
            onOpen = function(owner)
                owner:SetEntries(mediaEntries(category, field, catalog.native))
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

local function createDemoTabs(page, description, categories, rowGap)
    local entries = {}
    for _, category in ipairs(categories) do
        local name, build = category[1], category[2]
        entries[#entries + 1] = { id = name, createPage = function(categoryPage)
            local scroll = UI:CreateScrollContainer(categoryPage, demoScroll({ hideWhenFits = true }))
            scroll:SetAllPoints(categoryPage)
            local content, rows, y = scroll.content, {}, 0
            local function add(widget)
                rows[#rows + 1] = widget
                widget:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
                y = y + widget:GetHeight() + rowGap
                return widget
            end
            local function relayout()
                y = 0
                for _, widget in ipairs(rows) do
                    widget:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
                    y = y + widget:GetHeight() + rowGap
                end
                scroll:SetContentHeight(y)
            end
            build(content, add, relayout, categoryPage, scroll)
            scroll:SetContentHeight(y)
        end }
    end
    local tabs = UI:CreateTabControl(page, {
        entries = entries, tabWidth = 72, tabHeight = 30, spacing = 5, gap = 14, lazy = true,
    })
    tabs:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -12)
    tabs:SetPoint("BOTTOMRIGHT", page)
    local divider = UI:CreateSeparator(tabs, { height = 5, thickness = 1 })
    divider:SetPoint("TOPLEFT", tabs.tabBar, "BOTTOMLEFT", 0, -4)
    divider:SetPoint("TOPRIGHT", tabs.tabBar, "BOTTOMRIGHT", 0, -4)
    return tabs
end

local function createGeneral(page, description, theme)
    local session = {
        summary = true, details = false, lines = 6, scale = 1.15, preset = "Balanced", note = "", alias = "",
        stats = { "Critical Strike", "Haste" },
    }
    local function save(key)
        return function(_, value) session[key] = value end
    end

    local function section(content, add, text)
        add(UI:CreateLabel(content, { text = text, style = "heading", width = 340, height = 18 }))
    end

    local function addSettings(content, add, _, _, scroll)
        section(content, add, "Display")
        add(UI:CreateCheckbox(content, { text = "Show summary", width = 228, size = 22,
            value = session.summary, onValueChanged = save("summary") }))
        add(UI:CreateCheckbox(content, { text = "Show extra details", height = 24, size = 17,
            value = session.details, onValueChanged = save("details") }))
        add(UI:CreateCheckbox(content, {
            text = "Follow account preference", width = 275, enabled = false, value = true,
        }))

        section(content, add, "Visible statistics")
        add(UI:CreateDropdown(content, { width = 268, popupHeight = 174, scroll = demoScroll({}),
            multiSelect = true, selectedValues = session.stats, onValueChanged = save("stats"),
            entries = {
                { value = "Critical Strike" }, { value = "Haste" }, { value = "Mastery" }, { value = "Versatility" },
                { value = "Movement Speed" }, { value = "Item Level" }, { value = "Leech" }, { value = "Avoidance" },
                { value = "Armor" }, { value = "Resilience", label = "Resilience (unavailable)", disabled = true },
            },
        }))

        section(content, add, "Notes")
        add(UI:CreateEditBox(content, { width = 326, height = 34, maxLetters = 48,
            placeholder = "Type a session note", value = session.note, onValueChanged = save("note") }))
        add(UI:CreateEditBox(content, { width = 218, height = 26, maxLetters = 20,
            placeholder = "Optional short name", value = session.alias, onValueChanged = save("alias") }))
        add(UI:CreateEditBox(content, { width = 238, enabled = false, value = "Read-only example" }))

        section(content, add, "Dialogs and help")
        local feedback = UI:CreateLabel(content, { width = 360, style = "secondary" })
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
        add(feedback)
    end

    local function addAppearance(content, add)
        section(content, add, "Layout")
        add(UI:CreateSlider(content, { text = "Items per page (Enter to apply)", width = 310,
            min = 1, max = 12, step = 1, value = session.lines, editableValue = true, onValueChanged = save("lines") }))
        add(UI:CreateSlider(content, { text = "Preview scale (applies on blur)", width = 300, height = 44,
            min = 0.75, max = 1.5, step = 0.05, value = session.scale, onValueChanged = save("scale"),
            editableValue = true, commitOnFocusLost = true, valueBoxWidth = 72,
            formatValue = function(value) return ("%.2f×"):format(value) end }))
        add(UI:CreateSlider(content, { text = "Automatic spacing", width = 225,
            min = 0, max = 20, value = 8, enabled = false }))

        section(content, add, "Preset")
        local presets = { { value = "Balanced" }, { value = "Compact" }, { value = "Wide" },
            { value = "Tall" }, { value = "Minimal" }, { value = "Studio" }, { value = "Travel" },
            { value = "Shared", label = "Shared (unavailable)", disabled = true } }
        add(UI:CreateDropdown(content, { width = 268, popupHeight = 142, scroll = demoScroll({}),
            entries = presets, value = session.preset, onValueChanged = save("preset") }))
        add(UI:CreateDropdown(content, { width = 190, height = 26, enabled = false,
            placeholder = "Account preset", entries = presets }))
    end

    local function planned(text)
        return function(content, add)
            add(UI:CreateLabel(content, { text = text, style = "secondary", width = 340, height = 44, wrap = true }))
        end
    end
    return createDemoTabs(page, description, {
        { "Settings", addSettings },
        { "Appearance", addAppearance },
        { "Media", function(content, add) addMediaExamples(content, theme, add) end },
        { "Themes", planned("Theme selection and customization are planned.") },
        { "Profiles", planned("Profile management is planned for future integration.") },
    }, 10)
end

local function addTabSectionExamples(content, add, relayout)
    local function note(parent, text, width)
        local label = UI:CreateLabel(parent, { text = text, width = width, height = 45, wrap = true, justifyV = "TOP" })
        label:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, -6)
    end

    add(UI:CreateSeparator(content, { width = 340, title = "Tabs", titleAlign = "LEFT" }))
    add(UI:CreateTabControl(content, {
        width = 350, height = 90, tabWidth = 110, tabHeight = 30, spacing = 5,
        entries = {
            { id = "notes", text = "Notes", iconKey = "icon.General", createPage = function(page)
                local edit = UI:CreateEditBox(page, { width = 280, placeholder = "Type here, then switch tabs" })
                edit:SetPoint("TOPLEFT", page, "TOPLEFT", 6, -6)
            end },
            { id = "about", text = "About", createPage = function(page)
                note(page, "The Notes page keeps its text when you switch tabs.", 320)
            end },
            { id = "locked", text = "Unavailable", enabled = false },
        },
    }))
    add(UI:CreateTabControl(content, {
        orientation = "VERTICAL", width = 350, height = 82, tabWidth = 98, tabHeight = 34, lazy = true,
        entries = {
            { id = "view", text = "View", createPage = function(page)
                local check = UI:CreateCheckbox(page, { text = "Show markers" })
                check:SetPoint("TOPLEFT", page, "TOPLEFT", 6, -6)
            end },
            { id = "help", text = "Help", iconKey = "icon.Help", createPage = function(page)
                note(page, "This page is created the first time you open it.", 214)
            end },
        },
    }))

    add(UI:CreateSeparator(content, { width = 340, title = "Sections", titleAlign = "LEFT" }))
    local details = add(UI:CreateCollapsibleSection(content, {
        title = "Independent notes", iconKey = "icon.General", width = 340, headerHeight = 34,
        contentHeight = 42, onExpandedChanged = relayout,
    }))
    local edit = UI:CreateEditBox(details.content, { width = 284, placeholder = "Collapse while editing this field" })
    edit:SetPoint("TOPLEFT", details.content, "TOPLEFT", 6, -4)
    local folded = add(UI:CreateCollapsibleSection(content, {
        title = "Independent details", expanded = false, width = 340, contentHeight = 42, onExpandedChanged = relayout,
    }))
    note(folded.content, "This section can stay open alongside the notes.", 305)

    add(UI:CreateSeparator(content, { width = 340, title = "Accordion", titleAlign = "LEFT" }))
    local accordion = {}
    local overview = add(UI:CreateCollapsibleSection(content, {
        title = "Overview", accordion = accordion, width = 340, contentHeight = 42, onExpandedChanged = relayout,
    }))
    note(overview.content, "Open the other section to close this one.", 305)
    local detailsTab = add(UI:CreateCollapsibleSection(content, {
        title = "Details", accordion = accordion, expanded = false, width = 340,
        contentHeight = 72, onExpandedChanged = relayout,
    }))
    note(detailsTab.content, "This panel has a different height. The scroll area follows the open section.", 305)
    add(UI:CreateCollapsibleSection(content, {
        title = "Disabled section", width = 340, enabled = false, expanded = false,
    }))
end

local function addColorExamples(content, add, colors)
    local function describe(color)
        return ("#%02X%02X%02X%02X"):format(math.floor(color.r * 255 + 0.5), math.floor(color.g * 255 + 0.5),
            math.floor(color.b * 255 + 0.5), math.floor(color.a * 255 + 0.5))
    end
    add(UI:CreateSeparator(content, { width = 340, title = "Color pickers", titleAlign = "LEFT" }))
    local feedback = UI:CreateLabel(content, {
        text = "Drag the dialog header. Try a preset, then Cancel.", width = 380,
    })
    add(UI:CreateColorPicker(content, {
        label = "Accent color (RGB)", color = colors.antiqueGold, width = 222, height = 34,
        onColorChanged = function(_, color) feedback:SetText("Committed accent: " .. describe(color):sub(1, 7)) end,
    }))

    local original = { r = 0.25, g = 0.57, b = 0.70, a = 0.65 }
    local preview = CreateFrame("Frame", nil, content)
    preview:SetSize(250, 28)
    local ink = preview:CreateTexture(nil, "ARTWORK")
    ink:SetAllPoints()
    local function showColor(_, color) ink:SetColorTexture(color.r, color.g, color.b, color.a) end
    showColor(nil, original)
    add(UI:CreateColorPicker(content, {
        label = "Overlay color (RGBA)", color = original, alpha = true, dialogWidth = 412, dialogHeight = 380,
        classColors = true,
        presets = {
            { label = "Antique gold", color = colors.antiqueGold },
            { label = "Translucent frost", color = { r = 0.32, g = 0.54, b = 0.68, a = 0.35 } },
            { label = "Custom overlay", editable = true },
        },
        onPreview = showColor,
        onColorChanged = function(_, color)
            showColor(nil, color)
            feedback:SetText("Committed overlay: " .. describe(color))
        end,
        onPresetsChanged = function(_, presets, index)
            feedback:SetText("Saved custom preset: " .. describe(presets[index].color))
        end,
    }))
    add(preview)
    add(feedback)
    add(UI:CreateColorPicker(content, { label = "Disabled color", enabled = false, color = colors.secondaryText }))
end

local function buildCooldownAppearance(dialogContent)
    local white = { r = 1, g = 1, b = 1 }
    local defaults = {
        enabled = false, anchor = "CENTER", fontSize = 14, font = false, fontFlags = "OUTLINE",
        offsetX = 0, offsetY = 0, opacity = 1, color = white,
    }
    local icon = UI:CreateItemSpellIcon(dialogContent, { spell = 133, size = 68, tooltip = true })
    icon:SetPoint("TOPLEFT", dialogContent, "TOPLEFT", 12, -20)
    UI:CreateLabel(dialogContent, { text = "Preview", width = 90, justifyH = "CENTER" })
        :SetPoint("TOP", icon, "BOTTOM")
    local anchor = UI:CreateAnchorSelector(dialogContent, {
        buttonSize = 26, showLabel = true, width = 136, tooltips = true,
        onValueChanged = function(_, value) icon:SetCooldownText({ anchor = value }) end,
    })
    anchor:SetPoint("TOPRIGHT", dialogContent, "TOPRIGHT", -8, 0)
    local function toggle(text, y, value, apply)
        UI:CreateLabel(dialogContent, { text = text, width = 112 })
            :SetPoint("TOPLEFT", dialogContent, "TOPLEFT", 104, y)
        local control = UI:CreateSwitch(dialogContent, {
            value = value, onValueChanged = function(_, nextValue) apply(nextValue) end,
        })
        control:SetPoint("TOPLEFT", dialogContent, "TOPLEFT", 104, y - 25)
        return control
    end
    local showText = toggle("Cooldown text", 0, defaults.enabled, function(value) icon:SetCooldownText(value) end)
    local showSwipe = toggle("Cooldown swipe", -57, true, function(value) icon:SetCooldownSwipe(value) end)
    local function separator(y)
        local rule = UI:CreateSeparator(dialogContent, { height = 6 })
        rule:SetPoint("TOPLEFT", dialogContent, "TOPLEFT", 0, y)
        rule:SetPoint("TOPRIGHT", dialogContent, "TOPRIGHT", 0, y)
    end
    separator(-116)

    local start = UI:CreateButton(dialogContent, {
        text = "Start 75-second cooldown", width = 220,
        onClick = function() icon:SetCooldown(GetTime(), 75) end,
    })
    start:SetPoint("TOPLEFT", dialogContent, "TOPLEFT", 0, -128)
    separator(-166)
    local scroll = UI:CreateScrollContainer(dialogContent, demoScroll({ hideWhenFits = true }))
    scroll:SetPoint("TOPLEFT", dialogContent, "TOPLEFT", 0, -178)
    scroll:SetPoint("BOTTOMRIGHT", dialogContent)
    local content = scroll.content
    local y = 0
    local function slider(host, label, key, min, max, step, offset)
        local control = UI:CreateSlider(host, {
            text = label, width = 310, min = min, max = max, step = step, value = defaults[key],
            onValueChanged = function(_, value) icon:SetCooldownText({ [key] = value }) end,
        })
        control:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -offset)
        return control
    end
    local size = slider(content, "Font size", "fontSize", 8, 24, 1, y)
    y = y + size:GetHeight() + 6
    local color = UI:CreateColorPicker(content, {
        label = "Text color", color = white,
        onPreview = function(_, value) icon:SetCooldownText({ color = value }) end,
        onColorChanged = function(_, value) icon:SetCooldownText({ color = value }) end,
    })
    color:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    y = y + color:GetHeight() + 8
    local advanced = UI:CreateCollapsibleSection(content, {
        title = "Advanced", width = 340, contentHeight = 247, expanded = false,
        onExpandedChanged = function(section) scroll:SetContentHeight(y + section:GetHeight()) end,
    })
    advanced:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    local body = advanced.content
    local function fontEntries()
        local entries = mediaEntries("font", "font", nativeFonts)
        table.insert(entries, 1, { value = false, label = "Theme default" })
        return entries
    end
    local font = UI:CreateDropdown(body, {
        width = 310, value = false, entries = fontEntries(), scroll = demoScroll({}),
        fontPreviewInLabel = true, fontPreviewTooltip = true, previewFontSize = 11, previewFontFlags = "OUTLINE",
        style = { previewFontTemplate = "GameFontNormalSmall", previewFontFallback = "Fonts\\FRIZQT__.TTF" },
        onOpen = function(owner) owner:SetEntries(fontEntries()) end,
        onValueChanged = function(_, value) icon:SetCooldownText({ font = fontAsset(value) or false }) end,
    })
    UI:CreateLabel(body, { text = "Font", width = 310 }):SetPoint("TOPLEFT")
    font:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -24)
    local outline = UI:CreateDropdown(body, {
        width = 310, value = defaults.fontFlags, scroll = demoScroll({}),
        entries = {
            { value = "", label = "No outline" }, { value = "OUTLINE", label = "Outline" },
            { value = "THICKOUTLINE", label = "Thick outline" },
        },
        onValueChanged = function(_, value) icon:SetCooldownText({ fontFlags = value }) end,
    })
    outline:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -60)
    local xOffset = slider(body, "X offset", "offsetX", -24, 24, 1, 96)
    local yOffset = slider(body, "Y offset", "offsetY", -24, 24, 1, 145)
    local opacity = slider(body, "Opacity", "opacity", 0, 1, 0.05, 194)
    scroll:SetContentHeight(y + advanced:GetHeight())

    UI:CreateButton(dialogContent, {
        text = "Reset appearance", width = 146,
        onClick = function()
            showText:SetValue(defaults.enabled)
            showSwipe:SetValue(true)
            anchor:SetValue(defaults.anchor)
            size:SetValue(defaults.fontSize)
            color:SetColor(white)
            font:SetValue(false)
            outline:SetValue(defaults.fontFlags)
            xOffset:SetValue(defaults.offsetX)
            yOffset:SetValue(defaults.offsetY)
            opacity:SetValue(defaults.opacity)
            icon:SetCooldownText(defaults)
            icon:SetCooldownSwipe(true)
        end,
    }):SetPoint("LEFT", start, "RIGHT", 8, 0)
end

local function addItemSpellExamples(content, add)
    add(UI:CreateSeparator(content, { width = 340, title = "Item and spell icons", titleAlign = "LEFT" }))
    local row = CreateFrame("Frame", nil, content)
    row:SetSize(340, 58)
    add(row)
    local item = UI:CreateItemSpellIcon(row, {
        item = 6948, qualityBorder = true, count = 3, tooltip = true,
        onClick = function(icon) icon:SetSelected(not icon:IsSelected()) end,
    })
    item:SetPoint("LEFT")
    local spell = UI:CreateItemSpellIcon(row, { spell = 133, size = 54, tooltip = true, selected = true })
    spell:SetPoint("LEFT", item, "RIGHT", 8, 0)
    local disabled = UI:CreateItemSpellIcon(row, {
        spell = 116, width = 42, height = 50, iconSize = 30, enabled = false, desaturated = true,
    })
    disabled:SetPoint("LEFT", spell, "RIGHT", 8, 0)
    local invalid = UI:CreateItemSpellIcon(row, { item = 0, tooltip = true, size = 34, highlighted = true })
    invalid:SetPoint("LEFT", disabled, "RIGHT", 8, 0)
    local info = UI:CreateLabel(content, {
        text = "Hover the item or spell for its native tooltip.", width = 360,
    })
    add(UI:CreateButton(content, {
        text = "Swap icon and show cooldown", width = 230, onClick = function()
            local source = spell:GetSource()
            if source == "spell" then spell:SetItem(117) else spell:SetSpell(133) end
            spell:SetCooldown(GetTime(), 5)
            info:SetText("Replaced icon and started a simulated five-second cooldown.")
        end,
    }))
    add(info)
    local dialog
    add(UI:CreateButton(content, {
        text = "Cooldown appearance", width = 230, onClick = function(owner)
            if not dialog then
                dialog = UI:CreateDialog(owner, {
                    title = "Cooldown appearance", width = 448, height = 480,
                    position = { relativeTo = UIParent }, actions = {{ text = "Close" }},
                })
                buildCooldownAppearance(dialog.content)
            end
            dialog:Show()
        end,
    }))
end

local function addIndicatorExamples(content, add)
    add(UI:CreateSeparator(content, { width = 340, title = "Indicators", titleAlign = "LEFT" }))
    for _, atlas in ipairs({
        "CharacterCreate-NewLabel", "Mode-Selection-New", "NewCharacter-Alliance",
        "NewCharacter-Horde", "UI-Journeys-GreatVault-Tag-new",
    }) do
        local name = add(UI:CreateLabel(content, { text = atlas, width = 234, height = 40 }))
        UI:CreateIndicator(name, {
            preset = "NEW", atlas = atlas, position = { point = "LEFT", relativePoint = "RIGHT", x = 8 },
        })
    end
    for _, row in ipairs({
        {{ preset = "NEW" }, { preset = "UPDATED" }, { preset = "BETA" }},
        {{ text = "CUSTOM" }, { textureKey = "icon.Help", size = 22 },
            { atlas = "libOUS-IntentionalMissingAtlas", text = "FALLBACK" }},
    }) do
        local samples = CreateFrame("Frame", nil, content)
        samples:SetSize(338, 40)
        add(samples)
        local previous
        for _, appearance in ipairs(row) do
            local indicator = UI:CreateIndicator(samples, appearance)
            indicator:ClearAllPoints()
            indicator:SetPoint("LEFT", previous or samples, previous and "RIGHT" or "LEFT", previous and 12 or 0, 0)
            previous = indicator
        end
    end
    local status = UI:CreateLabel(content, { width = 340, text = "Try the card, switch or navigation." })
    local card = add(UI:CreateCard(content, {
        width = 236, height = 84, iconKey = "icon.General", iconSize = 28,
        title = "Display options", description = "Compact module card",
        indicator = { preset = "NEW", tooltip = { body = "The card remains clickable." } },
        onClick = function() status:SetText("Card clicked.") end,
        switch = { onValueChanged = function(_, value) status:SetText(value and "Switch on." or "Switch off.") end },
    }))
    local nav = UI:CreateNavigationGroup(content, {
        button = { width = 236, height = 34 },
        entries = {{ id = "display", text = "Display", iconKey = "icon.General", indicator = { preset = "BETA" } }},
        onSelect = function() status:SetText("Navigation selected.") end,
    })
    add(nav:GetButton("display"))
    local updated = false
    local visibility = add(UI:CreateButton(content, {
        text = "Toggle indicator", width = 142,
        onClick = function() card.indicator:SetShown(not card.indicator:IsShown()) end,
    }))
    UI:CreateButton(content, {
        text = "Change indicator", width = 142,
        onClick = function()
            updated = not updated
            card.indicator:SetAppearance({ preset = updated and "UPDATED" or "NEW" })
        end,
    }):SetPoint("LEFT", visibility, "RIGHT", 8, 0)
    add(status)
end

local function addBasicExamples(content, add, colors, _, page)
    add(UI:CreateLabel(content, { text = "Heading", style = "heading" }))
    add(UI:CreateLabel(content, { text = "Normal label" }))
    add(UI:CreateLabel(content, { text = "Secondary label", style = "secondary" }))
    add(UI:CreateLabel(content, {
        text = "This label wraps within its own width. The consumer controls its height and position.",
        width = 245, height = 44, wrap = true, justifyV = "TOP",
    }))
    add(UI:CreateLabel(content, {
        text = "Custom size and color", fontSize = 17, color = colors.highlightGold,
        width = 270, height = 30,
    }))
    add(UI:CreateSeparator(content, { width = 340, height = 12 }))
    add(UI:CreateSeparator(content, { width = 340, title = "Icon buttons", titleAlign = "LEFT" }))

    local feedback = UI:CreateLabel(content, { text = "Click an icon button or hover for a tooltip.", width = 400 })
    local help = add(UI:CreateIconButton(content, {
        iconKey = "icon.Help", tooltip = { body = "Click to select or deselect this button." },
        onClick = function(button)
            button:SetSelected(not button:IsSelected())
            feedback:SetText(button:IsSelected() and "Help selected." or "Help deselected.")
        end,
    }))
    local divider = UI:CreateSeparator(content, { orientation = "VERTICAL", height = 36 })
    divider:SetPoint("LEFT", help, "RIGHT", 8, 0)
    local swap = UI:CreateIconButton(content, {
        width = 56, height = 36, iconWidth = 28, iconHeight = 28,
        iconKey = "icon.Utilities", iconTint = colors.highlightGold,
        tooltip = { body = "Click to switch this button's icon." },
        onClick = function(button)
            local useAlternate = not button:IsSelected()
            button:SetSelected(useAlternate)
            button:SetIcon(useAlternate and UI:ResolveMedia("icon.FAQ") or nil)
            feedback:SetText(useAlternate and "FAQ icon displayed." or "Utilities icon displayed.")
        end,
    })
    swap:SetPoint("LEFT", divider, "RIGHT", 8, 0)
    local disabled = UI:CreateIconButton(content, { iconKey = "icon.Changelog", enabled = false })
    disabled:SetPoint("LEFT", swap, "RIGHT", 12, 0)
    add(feedback)
    local button = add(UI:CreateButton(content, {
        text = "Select this button", width = 186,
        onClick = function(owner)
            owner:SetSelected(not owner:IsSelected())
            feedback:SetText(owner:IsSelected() and "Button selected." or "Button deselected.")
        end,
    }))
    UI:CreateTooltip(button, { title = "Button", body = "Click to toggle the selected state.", hover = true })

    addItemSpellExamples(content, add)
    add(UI:CreateSeparator(content, { width = 340, title = "Context menus", titleAlign = "LEFT" }))
    local menuFeedback = UI:CreateLabel(content, { text = "Choose a menu action.", width = 340 })
    local target = add(UI:CreateButton(content, { text = "Right-click for actions", width = 226 }))
    local targetMenu = UI:CreateContextMenu(target, {
        entries = {
            { type = "heading", label = "Display mode" },
            { id = "compact", label = "Compact", checked = true, iconKey = "icon.General" },
            { id = "expanded", label = "Expanded" },
            { type = "separator" },
            { id = "unavailable", label = "Unavailable", enabled = false, iconKey = "icon.Help" },
        },
        onSelect = function(_, id) menuFeedback:SetText("Selected: " .. id) end,
    })
    target:HookScript("OnMouseUp", function(_, mouseButton)
        if mouseButton == "RightButton" then targetMenu:Open() end
    end)

    local longMenu
    local edge = CreateFrame("Frame", nil, page)
    edge:SetSize(1, 1)
    edge:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT")
    local longButton = add(UI:CreateButton(content, {
        text = "Open long menu at screen edge", width = 250, onClick = function() longMenu:Open(edge) end,
    }))
    local entries = {{ type = "heading", label = "Simulated entries" }}
    for index = 1, 18 do
        entries[#entries + 1] = { id = "item-" .. index, label = "Example " .. index, enabled = index ~= 3 }
    end
    longMenu = UI:CreateContextMenu(longButton, {
        width = 244, maxHeight = 205, iconWidth = 20, iconHeight = 16, entries = entries,
        onSelect = function(_, id) menuFeedback:SetText("Selected: " .. id) end,
    })
    add(menuFeedback)
    addIndicatorExamples(content, add)
end

local function addInputExamples(content, add, colors)
    local state = UI:CreateLabel(content, { text = "Change the switch or checkbox.", width = 340 })
    add(UI:CreateSwitch(content, { onValueChanged = function(_, value)
        state:SetText(value and "Switch on." or "Switch off.")
    end }))
    add(UI:CreateCheckbox(content, { text = "Enable simulated alerts", onValueChanged = function(_, value)
        state:SetText(value and "Alerts enabled." or "Alerts disabled.")
    end }))
    add(state)
    add(UI:CreateSlider(content, { text = "Simulated interval", min = 1, max = 10, value = 5, editableValue = true }))
    add(UI:CreateDropdown(content, {
        placeholder = "Select a display mode", entries = {{ value = "Compact" }, { value = "Expanded" }},
    }))
    add(UI:CreateSeparator(content, { width = 340, title = "Radio groups", titleAlign = "LEFT" }))
    local radioFeedback = UI:CreateLabel(content, { text = "Choose an enabled option.", width = 340 })
    add(UI:CreateRadioGroup(content, {
        width = 220,
        entries = {
            { value = "Compact", label = "Compact" }, { value = "Expanded", label = "Expanded" },
            { value = "Unavailable", label = "Unavailable", enabled = false },
        },
        onValueChanged = function(_, value) radioFeedback:SetText("Layout: " .. value) end,
    }))
    add(UI:CreateRadioGroup(content, {
        orientation = "HORIZONTAL", width = 340, height = 36, indicatorSize = 18, spacing = 6,
        entries = {{ value = "Left", label = "Left" }, { value = "Right", label = "Right" }},
        value = "Right",
        onValueChanged = function(_, value) radioFeedback:SetText("Alignment: " .. value) end,
    }))
    add(UI:CreateRadioGroup(content, {
        orientation = "HORIZONTAL", width = 340, enabled = false,
        entries = {{ value = 1, label = "Locked" }, { value = 2, label = "Unavailable" }},
    }))
    add(radioFeedback)

    add(UI:CreateSeparator(content, { width = 340, title = "Numeric steppers", titleAlign = "LEFT" }))
    local stepperFeedback = UI:CreateLabel(content, { text = "Use the buttons or type a value.", width = 340 })
    local function stepperChanged(_, value)
        stepperFeedback:SetText("Committed value: " .. value)
    end
    add(UI:CreateLabel(content, { text = "Items (0 to 10)", style = "secondary" }))
    add(UI:CreateNumericStepper(content, { min = 0, max = 10, value = 4, onValueChanged = stepperChanged }))
    add(UI:CreateLabel(content, { text = "Scale (0.50 to 1.50)", style = "secondary" }))
    add(UI:CreateNumericStepper(content, {
        min = 0.5, max = 1.5, step = 0.05, decimalPrecision = 2, value = 1.25, commitOnFocusLost = true,
        width = 240, height = 38, buttonWidth = 36, buttonHeight = 36, fieldWidth = 124, fieldHeight = 34,
        onValueChanged = stepperChanged,
    }))
    add(UI:CreateLabel(content, { text = "Disabled stepper", style = "secondary" }))
    add(UI:CreateNumericStepper(content, { value = 25, enabled = false }))
    add(stepperFeedback)
    addColorExamples(content, add, colors)

    add(UI:CreateSeparator(content, { width = 340, title = "Keybind inputs", titleAlign = "LEFT" }))
    local bindingFeedback = UI:CreateLabel(content, {
        text = "Click to capture, Escape to cancel, or use × to clear.", width = 360,
    })
    local function bindingChanged(_, value)
        bindingFeedback:SetText("Simulated binding: " .. (value or "Unbound"))
    end
    add(UI:CreateKeybindInput(content, { label = "Keyboard", value = "F8", onValueChanged = bindingChanged }))
    add(UI:CreateKeybindInput(content, {
        label = "Modifiers", value = "ALT-CTRL-G", width = 340, height = 36, onValueChanged = bindingChanged,
    }))
    add(UI:CreateKeybindInput(content, {
        label = "Mouse button", value = "BUTTON4", allowMouse = true, onValueChanged = bindingChanged,
    }))
    add(UI:CreateKeybindInput(content, {
        label = "Ctrl required",
        validate = function(_, value)
            return value == nil or value:find("CTRL-", 1, true) ~= nil, "Hold Ctrl with a key"
        end,
        onValueChanged = bindingChanged,
    }))
    add(UI:CreateKeybindInput(content, { label = "Disabled", value = "SHIFT-F8", enabled = false }))
    add(bindingFeedback)

    add(UI:CreateSeparator(content, { width = 340, title = "Anchor selectors", titleAlign = "LEFT" }))
    local anchorFeedback = UI:CreateLabel(content, { text = "Selected anchor: CENTER", width = 310 })
    local function anchorChanged(_, value) anchorFeedback:SetText("Selected anchor: " .. value) end
    local selector = add(UI:CreateAnchorSelector(content, {
        width = 126, height = 128, buttonSize = 32, spacing = 5, showLabel = true, tooltips = true,
        onValueChanged = anchorChanged,
    }))
    UI:CreateAnchorSelector(content, { enabled = false, value = "LEFT", showLabel = true })
        :SetPoint("TOPLEFT", selector, "TOPRIGHT", 18, 0)
    add(anchorFeedback)
    add(UI:CreateButton(content, {
        text = "Select bottom right", width = 176,
        onClick = function() selector:SetValue("BOTTOMRIGHT", true) end,
    }))
end

local function openExampleDialog(title, height, build)
    local dialog
    return function(owner)
        if not dialog then
            dialog = UI:CreateDialog(owner, {
                title = title, height = height, modal = true, position = { relativeTo = UIParent },
                actions = {{ text = "Close" }},
            })
            build(dialog.content)
        end
        dialog:Show()
    end
end

local function addMultilineExamples(content)
    local y = 0
    local function add(widget)
        widget:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        y = y + widget:GetHeight() + 6
    end
    add(UI:CreateLabel(content, { text = "Editable notes", style = "secondary" }))
    local noteLines = {
        "Check the flight routes before leaving town.", "Restock at the inn.", "Sort the contents of the toolbox.",
        "Record new fishing spots in the journal.", "Review the northern routes.", "Leave room for a new entry.",
    }
    local notes = table.concat(noteLines, "\n")
    local limit = 280
    local counter = UI:CreateLabel(content, { text = #notes .. " / " .. limit, style = "secondary" })
    add(UI:CreateMultilineEditBox(content, {
        width = 340, height = 84, fontSize = 14, maxLetters = limit, text = notes,
        placeholder = "Add notes here",
        onTextChanged = function(_, text)
            local _, characters = text:gsub("[^\128-\191]", "")
            counter:SetText(characters .. " / " .. limit)
        end,
    }))
    add(counter)
    add(UI:CreateLabel(content, { text = "Read-only notes", style = "secondary" }))
    add(UI:CreateMultilineEditBox(content, {
        width = 340, height = 68, readOnly = true,
        text = "Select and copy these notes using your usual shortcut.\nThe contents stay unchanged.",
    }))
    add(UI:CreateLabel(content, { text = "Disabled notes", style = "secondary" }))
    add(UI:CreateMultilineEditBox(content, { width = 340, height = 68, enabled = false, text = "Notes are disabled." }))
end

local function addTextExamples(content, add)
    add(UI:CreateEditBox(content, { width = 286, placeholder = "Type a short note", maxLetters = 48 }))
    add(UI:CreateSeparator(content, { width = 340, title = "Search box", titleAlign = "LEFT" }))
    local names = { "Compass", "Field journal", "Flight map", "Fishing log", "Toolbox" }
    local results = UI:CreateLabel(content, {
        text = table.concat(names, "\n"), width = 320, height = 88, justifyV = "TOP",
    })
    add(UI:CreateSearchBox(content, {
        width = 320, height = 36, iconWidth = 19, iconHeight = 17, maxLetters = 40,
        placeholder = "Filter the example items",
        onTextChanged = function(_, text)
            local matches, query = {}, text:lower()
            for _, name in ipairs(names) do
                if name:lower():find(query, 1, true) then matches[#matches + 1] = name end
            end
            results:SetText(#matches > 0 and table.concat(matches, "\n") or "No matching items.")
        end,
    }))
    add(results)
    add(UI:CreateSearchBox(content, { text = "Disabled search", enabled = false }))
    add(UI:CreateButton(content, {
        text = "Open multiline examples", width = 235,
        onClick = openExampleDialog("Multiline text", 460, addMultilineExamples),
    }))
end

local function createResponsiveLayoutExample(owner)
    local example = UI:CreateWindow({
        title = "Responsive Layout", width = 830, height = 490, resizable = true,
        minWidth = 540, minHeight = 340, position = { relativeTo = UIParent },
    })
    local body = example.content
    local scroll = UI:CreateScrollContainer(body, demoScroll({ hideWhenFits = true }))
    scroll:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -138)
    scroll:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT")
    local status = UI:CreateLabel(body, { text = "Resize the window to reflow the grid.", width = 460 })
    status:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -104)
    local grid = UI:CreateResponsiveGrid(scroll.content, {
        minColumns = 1, maxColumns = 4, minItemWidth = 200, maxItemWidth = 240,
        onLayoutChanged = function(_, height, columns)
            scroll:SetContentHeight(height)
            status:SetText(("%d columns · %d units of content"):format(columns, math.floor(height + 0.5)))
        end,
    })
    grid:SetPoint("TOPLEFT", scroll.content, "TOPLEFT")
    grid:SetPoint("TOPRIGHT", scroll.content, "TOPRIGHT")

    local function picker(caption, x, y, entries, value, change)
        local label = UI:CreateLabel(body, { text = caption, width = 154, style = "secondary", height = 16 })
        label:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
        local control = UI:CreateDropdown(body, { width = 154, entries = entries, value = value,
            onValueChanged = function(_, nextValue) change(nextValue) end })
        control:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y - 16)
    end
    picker("Columns", 0, 0, {
        { value = 1, label = "1 to 4" }, { value = 2, label = "Prefer 2, up to 3" },
    }, 1, function(min) grid:SetLayout({ minColumns = min, maxColumns = min == 1 and 4 or 3 }) end)
    picker("Item width", 166, 0, {
        { value = "flex", label = "Flexible" }, { value = "fixed", label = "Fixed at 200" },
    }, "flex", function(value) grid:SetLayout({ flexibleWidth = value == "flex" }) end)
    picker("Maximum item width", 332, 0, {
        { value = 240, label = "240 units" }, { value = 320, label = "320 units" },
    }, 240, function(value) grid:SetLayout({ maxItemWidth = value }) end)
    picker("Alignment and spacing", 0, 52, {
        { value = "LEFT", label = "Left / compact" },
        { value = "CENTER", label = "Center / standard" },
        { value = "RIGHT", label = "Right / wide" },
    }, "LEFT", function(value)
        local spacing = ({ LEFT = 8, CENTER = 12, RIGHT = 20 })[value]
        grid:SetLayout({ alignment = value, spacingX = spacing, spacingY = spacing })
    end)
    grid:SetLayout({ spacingX = 8, spacingY = 8 })

    local cards = {}
    for index = 1, 7 do
        local number = index
        local card = UI:CreateCard(grid, {
            title = "Sample card " .. number, description = "Resize the window to change the number of columns.",
            height = 88, iconKey = "icon.General", switch = { value = number % 2 == 0 },
            onClick = function() status:SetText("Opened sample card " .. number) end,
        })
        cards[index] = card
        grid:AddChild(card)
    end
    local extra = CreateFrame("Frame", nil, grid)
    extra:SetHeight(66)
    UI:CreateLabel(extra, { text = "Consumer-created frame", width = 185 }):SetPoint("TOPLEFT")
    UI:CreateCheckbox(extra, { text = "Remember this choice", width = 178 })
        :SetPoint("TOPLEFT", extra, "TOPLEFT", 0, -24)
    grid:AddChild(extra)

    local extraAdded = true
    local function action(text, x, run)
        UI:CreateButton(body, { text = text, width = 154, onClick = run })
            :SetPoint("TOPLEFT", body, "TOPLEFT", x, -68)
    end
    action("Hide / show first card", 166, function() cards[1]:SetShown(not cards[1]:IsShown()) end)
    action("Remove / add frame", 332, function()
        if extraAdded then
            grid:RemoveChild(extra)
            extra:Hide()
        else
            extra:Show()
            grid:AddChild(extra)
        end
        extraAdded = not extraAdded
    end)
    owner:HookScript("OnHide", function() example:Hide() end)
    return example
end

local function addLayoutExamples(content, add, _, relayout, page)
    local feedback = UI:CreateLabel(content, { text = "Click the card or choose a navigation entry.", width = 370 })
    add(UI:CreateCard(content, {
        title = "Display card", description = "The card and its switch act independently.", iconKey = "icon.General",
        switch = { value = true, onValueChanged = function(_, value)
            feedback:SetText(value and "Card switch on." or "Card switch off.")
        end },
        onClick = function() feedback:SetText("Card opened.") end,
    }))
    local navigation = UI:CreateNavigationGroup(content, {
        entries = {{ id = "overview", text = "Overview" }, { id = "activity", text = "Activity" }},
        selected = "overview", button = { width = 132 },
        onSelect = function(id) feedback:SetText("Navigation: " .. id) end,
    })
    local first = add(navigation:GetButton("overview"))
    navigation:GetButton("activity"):SetPoint("LEFT", first, "RIGHT", 6, 0)
    add(feedback)
    addTabSectionExamples(content, add, relayout)

    local scrollValue = UI:CreateLabel(content, { text = "Scrollbar: 40" })
    local bar = add(UI:CreateScrollBar(content, { height = 90, min = 0, max = 100, value = 40,
        onValueChanged = function(_, value) scrollValue:SetText("Scrollbar: " .. value) end,
    }))
    scrollValue:SetPoint("TOPLEFT", bar, "TOPRIGHT", 8, 0)
    add(UI:CreateButton(content, {
        text = "Compare scrollbar styles", width = 212,
        onClick = openExampleDialog("Scrollbar styles", 280, function(body)
            for index, name in ipairs({ "Slim", "Grip" }) do
                local heading = UI:CreateLabel(body, { text = name, style = "heading", width = 166 })
                heading:SetPoint("TOPLEFT", body, "TOPLEFT", (index - 1) * 182, 0)
                local view = UI:CreateScrollContainer(body,
                    demoScroll({ width = 166, height = 145, contentHeight = 360 }, name:lower()))
                view:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -6)
                for rowIndex = 1, 15 do
                    local row = UI:CreateLabel(view.content, { text = "Simulated row " .. rowIndex, width = 138 })
                    row:SetPoint("TOPLEFT", view.content, "TOPLEFT", 0, -(rowIndex - 1) * 24)
                end
            end
        end),
    }))
    local responsive
    add(UI:CreateButton(content, { text = "Open Responsive Layout", width = 226, onClick = function()
        if not responsive then responsive = createResponsiveLayoutExample(page) end
        responsive:Show()
    end }))
end

local function addMinimapExamples(content, add)
    add(UI:CreateSeparator(content, { width = 340, title = "Minimap buttons", titleAlign = "LEFT" }))
    local handles, saved, alternate = {}, {}, {}
    local dbIconSettings = { minimapPos = 150 }
    local backend = "native"
    local availability = UI:CreateLabel(content, { width = 360, style = "secondary" })
    local status = UI:CreateLabel(content, { width = 360, text = "Choose a backend and show its button." })

    local function refreshAvailability()
        local broker = UI:IsMinimapButtonBackendAvailable("ldb") and "available" or "unavailable"
        local icon = UI:IsMinimapButtonBackendAvailable("dbicon") and "available" or "unavailable"
        availability:SetText(("LibDataBroker %s · LibDBIcon %s"):format(broker, icon))
    end
    content:HookScript("OnShow", refreshAvailability)
    refreshAvailability()
    add(availability)
    add(UI:CreateDropdown(content, {
        value = backend, entries = {
            { value = "native", label = "Native" }, { value = "ldb", label = "Native + LibDataBroker" },
            { value = "dbicon", label = "LibDBIcon" },
        },
        onOpen = refreshAvailability, onValueChanged = function(_, value) backend = value end,
    }))

    local function action(label, run)
        add(UI:CreateButton(content, { text = label, width = 215, onClick = function()
            local handle = handles[backend]
            if handle then run(handle) else status:SetText("Show the selected backend first.") end
        end }))
    end
    add(UI:CreateButton(content, { text = "Create or show minimap button", width = 215, onClick = function()
        refreshAvailability()
        if not handles[backend] then
            local options = {
                backend = backend, name = "libOUS_Demo_" .. backend, label = "libOUS Demo",
                registerLauncher = backend ~= "native", iconKey = "icon.General",
                tooltip = { title = "libOUS Demo", body = "Click to report the mouse button. Drag to reposition." },
                onClick = function(handle, mouseButton)
                    status:SetText(handle:GetBackend() .. " · " .. mouseButton)
                end,
            }
            if backend == "dbicon" then options.settings = dbIconSettings
            else
                options.width, options.height = 38, 34
                options.position = backend == "native" and 225 or 185
            end
            local handle, reason = UI:CreateMinimapButton(options)
            if not handle then status:SetText("Unavailable: " .. reason); return end
            handles[backend] = handle
        end
        handles[backend]:Show()
        status:SetText(("Shown at %.0f°"):format(handles[backend]:GetPosition()))
    end }))
    action("Hide selected button", function(handle) handle:Hide(); status:SetText("Minimap button hidden.") end)
    action("Toggle position lock", function(handle)
        handle:SetLocked(not handle:IsLocked())
        status:SetText(handle:IsLocked() and "Position locked." or "Position unlocked.")
    end)
    action("Remember position", function(handle)
        saved[backend] = handle:GetPosition()
        status:SetText(("Remembered %.0f°"):format(saved[backend]))
    end)
    action("Restore position", function(handle)
        if saved[backend] then
            handle:SetPosition(saved[backend])
            status:SetText(("Restored %.0f°"):format(saved[backend]))
        else status:SetText("Remember a position first.") end
    end)
    action("Swap icon", function(handle)
        alternate[backend] = not alternate[backend]
        local changed = handle:SetIcon(UI:ResolveMedia(alternate[backend] and "icon.Help" or "icon.General"))
        status:SetText(changed and "Icon updated." or "Icon updates are unavailable for this backend.")
    end)
    add(UI:CreateButton(content, { text = "Hide all demo minimap buttons", width = 215, onClick = function()
        for _, handle in pairs(handles) do handle:Hide() end
        status:SetText("All demo minimap buttons hidden.")
    end }))
    add(status)
end

local function createManagedWindowExample(owner, temporaryDemo)
    local status
    local function describe(frame)
        local mode = frame:IsMinimized() and "Minimized" or frame:IsMaximized() and "Maximized" or "Normal"
        status:SetText(mode .. (frame:IsLocked() and " | Locked" or " | Unlocked")
            .. (frame:IsPinned() and " | Pinned" or " | Unpinned"))
    end
    local frame = UI:CreateWindow({
        title = temporaryDemo and "Compaction test window" or "Enhanced Window Management",
        position = temporaryDemo and { point = "RIGHT", x = -24 } or { relativeTo = UIParent, x = 28, y = -24 },
        width = 620, height = 420, footerHeight = 32,
        minWidth = 490, minHeight = 260, maxWidth = 1220, maxHeight = 900,
        resizable = true,
        management = {
            temporaryCompaction = temporaryDemo,
            controls = { lock = true, pin = true, minimize = true, maximize = true },
            doubleClickMinimize = true,
            onStateChanged = describe,
        },
    })
    local tabs = UI:CreateTabControl(frame.content, {
        entries = {
            { id = "settings", text = "Settings" },
            { id = "notes", text = "Notes" },
        },
    })
    tabs:SetAllPoints(frame.content)
    local settings, notes = tabs:GetPage("settings"), tabs:GetPage("notes")
    local scroll = UI:CreateScrollContainer(settings, demoScroll({ hideWhenFits = true }))
    scroll:SetAllPoints(settings)
    local body = scroll.content
    UI:CreateEditBox(body, { width = 270, value = "Unsubmitted draft" }):SetPoint("TOPLEFT")
    UI:CreateDropdown(body, { width = 230, value = "compact", entries = {
        { value = "compact", label = "Compact layout" }, { value = "spacious", label = "Spacious layout" },
    } }):SetPoint("TOPLEFT", body, "TOPLEFT", 0, -38)
    for index = 1, 12 do
        UI:CreateCheckbox(body, { text = "Optional setting " .. index, value = index % 2 == 0 })
            :SetPoint("TOPLEFT", body, "TOPLEFT", 0, -74 - (index - 1) * 32)
    end
    scroll:SetContentHeight(460)
    UI:CreateEditBox(notes, { width = 270, placeholder = "Type a note" }):SetPoint("TOPLEFT")

    local resetPosition = UI:CreateButton(frame.footer, {
        text = "Reset position", width = 114, onClick = function() frame:ResetPosition() end,
    })
    resetPosition:SetPoint("LEFT")
    local resetSize = UI:CreateButton(frame.footer, {
        text = "Reset size", width = 94, onClick = function() frame:ResetSize() end,
    })
    resetSize:SetPoint("LEFT", resetPosition, "RIGHT", 6, 0)
    status = UI:CreateLabel(frame.footer, { width = 222, style = "secondary" })
    status:SetPoint("LEFT", resetSize, "RIGHT", 10, 0)
    describe(frame)
    if not temporaryDemo then owner:HookScript("OnHide", function() frame:Hide() end) end
    return frame
end

local function addResizeDiagnostics(panel, target)
    local body = panel.content
    local toggle = UI:CreateSwitch(body, { value = false, onValueChanged = function(_, value)
        target:SetDiagnosticsEnabled(value)
    end })
    toggle:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -213)
    UI:CreateLabel(body, { text = "Enable resize diagnostics", width = 228 })
        :SetPoint("LEFT", toggle, "RIGHT", 8, 0)
    local viewer, log
    local view = UI:CreateButton(body, { text = "View / copy log", width = 145, onClick = function()
        if not viewer then
            viewer = UI:CreateDialog(panel, { title = "Resize diagnostic log", width = 600, height = 385,
                modal = true, actions = {{ text = "Close" }} })
            log = UI:CreateMultilineEditBox(viewer.content, { readOnly = true, width = 560, height = 264 })
            log:SetPoint("TOPLEFT")
        end
        local report = target:GetDiagnosticLog()
        log:SetText(report ~= "" and report or "No events recorded.")
        viewer:Show()
    end })
    view:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -248)
    UI:CreateButton(body, { text = "Clear log", width = 110, onClick = function()
        target:ClearDiagnosticLog()
        if log then log:SetText("No events recorded.") end
    end }):SetPoint("LEFT", view, "RIGHT", 8, 0)

    local unsubscribe, abnormalOnly = nil, true
    local latest = UI:CreateLabel(body, { text = "Live subscription off.", width = 334, height = 32, wrap = true })
    latest:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -326)
    local live = UI:CreateSwitch(body, { value = false, onValueChanged = function(_, value)
        if value and not unsubscribe then
            unsubscribe = target:SubscribeWindowDiagnostics(function(event)
                latest:SetText(("%s: %s"):format(event.classification, event.kind))
            end, function(_, classification)
                return not abnormalOnly or classification == "abnormal"
            end)
            latest:SetText("Waiting for matching events.")
        elseif not value and unsubscribe then
            unsubscribe()
            unsubscribe = nil
            latest:SetText("Live subscription off.")
        end
    end })
    live:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -288)
    UI:CreateLabel(body, { text = "Live events", width = 104 }):SetPoint("LEFT", live, "RIGHT", 8, 0)
    UI:CreateDropdown(body, { width = 140, value = "abnormal",
        entries = {{ value = "abnormal", label = "Abnormal only" }, { value = "all", label = "All classes" }},
        onValueChanged = function(_, value) abnormalOnly = value == "abnormal" end,
    }):SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -288)
    panel:HookScript("OnHide", function() live:SetValue(false, true) end)
end

local function createTemporaryCompactionExample(owner)
    local target = createManagedWindowExample(owner, true)
    local dismissedForCombat
    local panel = UI:CreateDialog(owner, {
        title = "Temporary compaction", width = 370, height = 482, modal = false,
        position = { point = "LEFT", relativeTo = UIParent, x = 24 }, actions = {{ text = "Close" }},
        onDismiss = function(_, reason) dismissedForCombat = reason == "combat" end,
    })
    local body = panel.content
    local anchor = UI:CreateAnchorSelector(body, { value = "TOPRIGHT", showLabel = true })
    anchor:SetPoint("TOPLEFT")
    local offsetLimit = math.max(16384, math.ceil(UIParent:GetWidth()), math.ceil(UIParent:GetHeight()))
    local x = UI:CreateNumericStepper(body, {
        width = 138, min = -offsetLimit, max = offsetLimit, step = 0.01, decimalPrecision = 2, value = -24,
    })
    x:SetPoint("TOPLEFT", body, "TOPLEFT", 164, -16)
    UI:CreateLabel(body, { text = "X offset", width = 138, style = "secondary" })
        :SetPoint("BOTTOMLEFT", x, "TOPLEFT")
    local y = UI:CreateNumericStepper(body, {
        width = 138, min = -offsetLimit, max = offsetLimit, step = 0.01, decimalPrecision = 2, value = -24,
    })
    y:SetPoint("TOPLEFT", body, "TOPLEFT", 164, -68)
    UI:CreateLabel(body, { text = "Y offset", width = 138, style = "secondary" })
        :SetPoint("BOTTOMLEFT", y, "TOPLEFT")
    local automatic = UI:CreateSwitch(body, { value = false })
    automatic:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -117)
    UI:CreateLabel(body, { text = "Compact on combat entry", width = 225 })
        :SetPoint("LEFT", automatic, "RIGHT", 8, 0)
    local status = UI:CreateLabel(body, {
        width = 320, text = "Use the target window's title-bar controls to set its state.",
    })
    status:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -185)
    UI:CreateButton(body, { text = "Use current window position", width = 242, onClick = function()
        local offsetX, offsetY = target:GetCompactionOffsets(anchor:GetValue())
        if offsetX == nil then
            status:SetText("Position capture: " .. offsetY)
            return
        end
        x:SetValue(offsetX)
        y:SetValue(offsetY)
        status:SetText("Captured the target window's position.")
    end }):SetPoint("TOPLEFT", body, "TOPLEFT", 0, -148)
    local function compact()
        local ok, reason = target:CompactTemporarily({ point = anchor:GetValue(), x = x:GetValue(), y = y:GetValue() })
        status:SetText(ok and "Target compacted." or "Compaction: " .. reason)
        return ok
    end
    local function restore()
        local ok, reason = target:RestoreTemporaryCompaction()
        status:SetText(ok and "Target restored." or "Restoration: " .. reason)
        return ok
    end
    local action = UI:CreateButton(panel.footer, { text = "Compact", width = 92, onClick = compact })
    action:SetPoint("LEFT")
    UI:CreateButton(panel.footer, { text = "Restore", width = 92, onClick = restore })
        :SetPoint("LEFT", action, "RIGHT", 6, 0)
    addResizeDiagnostics(panel, target)

    local restoreAfterCombat
    local function restoreCombatTarget()
        if restoreAfterCombat then
            restore()
            restoreAfterCombat = target:IsTemporarilyCompacted()
        end
    end
    local function reopenPanel() panel:Show() end
    suspendCompactionDemo = function()
        -- The dialog's Escape handler can dismiss it before the demo receives combat entry.
        local wasOpen = panel:IsShown() or dismissedForCombat
        if wasOpen and target:IsShown() and automatic:GetValue() and not target:IsTemporarilyCompacted() then
            compact()
            restoreAfterCombat = target:IsTemporarilyCompacted()
        end
        panel:Dismiss("demo-combat")
        dismissedForCombat = false
        return restoreCombatTarget, wasOpen and reopenPanel or nil
    end
    return function()
        target:Show()
        panel:Show()
    end
end

local function addFrameExamples(content, add, _, _, page)
    local sample
    add(UI:CreateButton(content, { text = "Open sample window", width = 210, onClick = function()
        if not sample then
            sample = UI:CreateWindow({ parent = page, title = "Sample window", width = 355, height = 195,
                position = { relativeTo = UIParent }, resizable = true, minWidth = 310, minHeight = 145 })
            UI:CreateLabel(sample.content, { text = "Drag the header or resize the window.", width = 290 })
                :SetPoint("TOPLEFT")
            page:HookScript("OnHide", function() sample:Hide() end)
        end
        sample:Show()
    end }))
    add(UI:CreateButton(content, {
        text = "Open sample dialog", width = 210,
        onClick = openExampleDialog("Sample dialog", 194, function(body)
            UI:CreateLabel(body, { text = "Close this modal with Escape or Close.", width = 300 }):SetPoint("TOPLEFT")
        end),
    }))
    local managed
    local titles = {
        "Enhanced Window Management",
        "OUS",
        "Odysseus Utility Suite",
        ("Odysseus Utility Suite – "):rep(16) .. "End of title",
    }
    local titleIndex = 1
    add(UI:CreateButton(content, { text = "Enhanced Window Management", width = 246, onClick = function()
        if not managed then managed = createManagedWindowExample(page) end
        managed:Show()
    end }))
    add(UI:CreateButton(content, { text = "Cycle managed window title", width = 246, onClick = function()
        if not managed then managed = createManagedWindowExample(page) end
        titleIndex = titleIndex % #titles + 1
        managed.title:SetText(titles[titleIndex])
        managed:Show()
    end }))
    local openCompaction
    add(UI:CreateButton(content, { text = "Temporary compaction", width = 246, onClick = function()
        if not openCompaction then openCompaction = createTemporaryCompactionExample(page) end
        openCompaction()
    end }))
    add(UI:CreateLabel(content, { text = "Hover over the emblem to animate it.", width = 300 }))
    add(UI:CreateEmblem(content, { size = 56 }))
    addMinimapExamples(content, add)
end

local function createTableDemo(owner)
    local dialog = UI:CreateDialog(owner, {
        title = "Simulated data tables", width = 568, height = 432, modal = true,
        position = { relativeTo = UIParent }, actions = {{ text = "Close" }},
    })
    local body = dialog.content
    local single = UI:CreateDataTable(body, {
        width = 144, height = 183, headers = false,
        rows = {
            { id = "north", cells = { text = "North" }, iconKey = "icon.General" },
            { id = "south", cells = { text = "South" } },
            { id = "east", cells = { text = "East" }, enabled = false },
            { id = "west", cells = { text = "West" } },
        },
    })
    UI:CreateLabel(body, { text = "Single selection", width = 144, style = "secondary" }):SetPoint("TOPLEFT")
    single:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -30)
    single:SetSelection({"north"})

    local data, groups = {}, { "North", "South", "East", "West" }
    for index = 1, 180 do
        data[index] = {
            id = index,
            cells = { name = ("Supply run %03d"):format(index), region = groups[(index - 1) % #groups + 1],
                units = (index * 17) % 97 },
            iconKey = index % 4 == 1 and "icon.Toolbox" or nil,
            enabled = index % 11 ~= 0, selectable = index % 13 ~= 0,
        }
    end
    local feedback = UI:CreateLabel(body, { text = "Click rows to select them. Right-click for actions.", width = 520 })
    local menu, contextID
    local grid = UI:CreateDataTable(body, {
        width = 374, height = 251, rows = data, multiSelect = true, striped = true,
        columns = {
            { id = "name", title = "Name", sort = "text" },
            { id = "region", title = "Region", width = 96, sort = "text" },
            { id = "units", title = "Units", width = 70, align = "RIGHT", sort = "number" },
        },
        onSelectionChanged = function(_, ids) feedback:SetText("Selected rows: " .. #ids) end,
        onDoubleClick = function(_, _, row) feedback:SetText("Opened " .. row.cells.name) end,
        onRightClick = function(_, id, row)
            contextID = id
            menu:SetEntries({ { id = "inspect", label = "Inspect supply run" },
                { id = "select", label = "Select only this run", enabled = row.selectable ~= false } })
            menu:Open()
        end,
    })
    grid:SetPoint("TOPLEFT", single, "TOPRIGHT", 12, 0)
    feedback:SetPoint("TOPLEFT", grid, "BOTTOMLEFT", -156, -8)
    menu = UI:CreateContextMenu(grid, {
        onSelect = function(_, id)
            if id == "select" then grid:SetSelection({contextID}, true) end
            feedback:SetText(("Supply run %03d: %s"):format(contextID, id == "inspect" and "inspected" or "selected"))
        end,
    })
    local search = UI:CreateSearchBox(body, {
        width = 374, height = 27, placeholder = "Filter supply runs or regions",
        onTextChanged = function(_, query)
            menu:Dismiss()
            local filtered, pattern = {}, query:lower()
            for _, row in ipairs(data) do
                if row.cells.name:lower():find(pattern, 1, true) or row.cells.region:lower():find(pattern, 1, true) then
                    filtered[#filtered + 1] = row
                end
            end
            grid:SetRows(filtered)
            feedback:SetText(("Matching rows: %d. Selected: %d."):format(#filtered, #grid:GetSelection()))
        end,
    })
    search:SetPoint("BOTTOMLEFT", grid, "TOPLEFT", 0, 3)
    return dialog
end

local function addTreeExamples(body)
    local nodes = {
        { id = "routes", label = "Simulated routes", iconKey = "icon.FlightRouting", expanded = true, children = {
            { id = "north", label = "North district", iconKey = "icon.ForeverMap", expanded = true, children = {} },
            { id = "south", label = "South district", iconKey = "icon.ForeverMap", children = {} },
        } },
        { id = "training", label = "Training", iconKey = "icon.General", children = {
            { id = "practice", label = "Practice route" },
            { id = "locked", label = "Unavailable route", enabled = false },
        } },
    }
    for _, district in ipairs(nodes[1].children) do
        for index = 1, 24 do
            local key = district.id .. "-" .. index
            district.children[index] = { id = key, label = ("Route %02d"):format(index), iconKey = "icon.FlightMaster",
                children = {
                    { id = key .. "-brief", label = "Briefing", selectable = false },
                    { id = key .. "-supplies", label = "Supplies", iconKey = "icon.Toolbox" },
                    { id = key .. "-notes", label = "Notes", enabled = index % 4 ~= 0 },
                } }
        end
    end

    local feedback = UI:CreateLabel(body, { text = "Select a node or right-click for actions.", width = 350 })
    local menu, contextNode
    local tree = UI:CreateTreeView(body, {
        width = 370, height = 234, nodes = nodes, connectionLines = true,
        onSelectionChanged = function(_, _, node)
            feedback:SetText(node and ("Selected: " .. node.label) or "Selection cleared.")
        end,
        onExpansionChanged = function(_, id, expanded)
            feedback:SetText((expanded and "Expanded: " or "Collapsed: ") .. id)
        end,
        onDoubleClick = function(_, _, node) feedback:SetText("Opened: " .. node.label) end,
        onRightClick = function(_, _, node)
            contextNode = node
            menu:Open()
        end,
    })
    menu = UI:CreateContextMenu(tree, {
        entries = {{ id = "inspect", label = "Inspect node" }},
        onSelect = function() feedback:SetText("Inspected: " .. contextNode.label) end,
    })
    local expand = UI:CreateButton(body, {
        text = "Expand All", width = 110, onClick = function()
            tree:ExpandAll()
            feedback:SetText("Expanded all branches.")
        end,
    })
    local collapse = UI:CreateButton(body, {
        text = "Collapse All", width = 110, onClick = function()
            tree:CollapseAll()
            feedback:SetText("Collapsed all branches.")
        end,
    })
    expand:SetPoint("TOPLEFT")
    collapse:SetPoint("LEFT", expand, "RIGHT", 8, 0)
    tree:SetPoint("TOPLEFT", expand, "BOTTOMLEFT", 0, -8)
    feedback:SetPoint("TOPLEFT", tree, "BOTTOMLEFT", 0, -8)
end

local function addDualListExamples(body)
    local feedback = UI:CreateLabel(body, { text = "Use the arrows to transfer entries.", width = 360 })
    local function report(_, ids)
        local names = {}
        for index = 1, math.min(6, #ids) do names[index] = tostring(ids[index]) end
        local order = #names > 0 and table.concat(names, ", ") or "none"
        if #ids > #names then order = order .. (" (+%d)"):format(#ids - #names) end
        feedback:SetText("Selected order: " .. order)
    end

    local single = UI:CreateDualListSelector(body, {
        width = 370, height = 128, availableTitle = "Available stats", selectedTitle = "Active stats",
        doubleClickTransfer = true, showCounts = true, selectedIDs = { "pace" },
        entries = {
            { id = "distance", label = "Distance", iconKey = "icon.FlightRouting" },
            { id = "pace", label = "Pace", iconKey = "icon.StatsBar" },
            { id = "stops", label = "Stops", iconKey = "icon.FlightMaster" },
            { id = "alerts", label = "Alerts (locked)", locked = true },
        },
        onValueChanged = report,
    })
    single:SetPoint("TOPLEFT")

    local demoModules = {{ id = "core", label = "Core (locked)", iconKey = "icon.General", locked = true }}
    for index = 1, 24 do
        demoModules[#demoModules + 1] = { id = index, label = ("Module %02d"):format(index),
            iconKey = index % 2 == 0 and "icon.Toolbox" or "icon.Utilities" }
    end
    local initial = { 2, 4, "core", 6, 8 }
    local multiple = UI:CreateDualListSelector(body, {
        width = 370, height = 188, availableTitle = "Available modules", selectedTitle = "Active modules",
        entries = demoModules, selectedIDs = initial, multiSelect = true, reorder = true, showCounts = true,
        onValueChanged = report,
    })
    multiple:SetPoint("TOPLEFT", single, "BOTTOMLEFT", 0, -10)
    feedback:SetPoint("TOPLEFT", multiple, "BOTTOMLEFT", 0, -6)
    local reset = UI:CreateButton(body, { text = "Reset both lists", onClick = function()
        single:SetSelectedIDs({"pace"})
        multiple:SetSelectedIDs(initial)
        feedback:SetText("Restored the original lists.")
    end })
    reset:SetPoint("TOPLEFT", feedback, "BOTTOMLEFT", 0, -4)
end

local function buildChartExamples(body)
    local function samples(first, second, distribution)
        return {
            categories = { "Mon", "Tue", "Wed", "Thu", "Fri" },
            series = {
                { label = "Planned", values = first },
                { label = "Completed", values = second, color = { r = 0.34, g = 0.64, b = 0.86 } },
            },
            segments = {
                { label = "Research", value = distribution[1] },
                { label = "Practice", value = distribution[2], color = { r = 0.34, g = 0.64, b = 0.86 } },
                { label = "Review", value = distribution[3] },
            },
        }
    end
    local original = samples({ 8, 15, 11, 19, 17 }, { -2, 8, 6, 13, 16 }, { 24, 42, 34 })
    local alternate = samples({ 3, 10, 14, 8, 16 }, { 1, 7, nil, -4, 12 }, { 56, 32, 12 })
    local chart = UI:CreateChart(body, {
        title = "Simulated activity", data = original, width = 486, height = 254, xLabel = "Day",
        yLabel = "Entries", percentages = true, tooltips = true,
        formatValue = function(value) return ("%g entries"):format(value) end,
    })
    chart:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -70)

    local kind = UI:CreateDropdown(body, {
        width = 146, value = "LINE", entries = {
            { value = "LINE", label = "Line chart" }, { value = "BAR", label = "Grouped bars" },
            { value = "PIE", label = "Pie chart" },
        },
        onValueChanged = function(_, value) chart:SetOptions({ type = value }) end,
    })
    kind:SetPoint("TOPLEFT")
    local grid = UI:CreateCheckbox(body, { text = "Grid", width = 84, value = true,
        onValueChanged = function(_, value) chart:SetAppearance({ grid = value }) end })
    grid:SetPoint("LEFT", kind, "RIGHT", 12, 0)
    local legend = UI:CreateCheckbox(body, { text = "Legend", width = 96, value = true,
        onValueChanged = function(_, value) chart:SetAppearance({ legend = value }) end })
    legend:SetPoint("LEFT", grid, "RIGHT", 6, 0)
    UI:CreateCheckbox(body, { text = "Compact", width = 103,
        onValueChanged = function(_, value) chart:SetSize(value and 330 or 486, value and 216 or 254) end })
        :SetPoint("LEFT", legend, "RIGHT", 6, 0)
    local useAlternate = false
    local replace = UI:CreateButton(body, { text = "Replace samples", width = 146, onClick = function()
        useAlternate = not useAlternate
        chart:SetData(useAlternate and alternate or original)
    end })
    replace:SetPoint("TOPLEFT", kind, "BOTTOMLEFT", 0, -6)
    UI:CreateButton(body, { text = "Empty dataset", width = 126, onClick = function() chart:SetData({}) end })
        :SetPoint("LEFT", replace, "RIGHT", 8, 0)
end

local function buildBrokerBarExamples(body, dialogWidth, dialogHeight)
    local feedback = UI:CreateLabel(body, { text = "Drag any bar by its unused background.", width = 554 })
    feedback:SetPoint("TOPLEFT", body, "TOPLEFT")
    local function entry(id, label, value, icon, alignment)
        return {
            id = id, label = label, value = value, icon = icon and UI:ResolveMedia("icon." .. icon) or false,
            alignment = alignment,
            tooltip = { title = label ~= "" and label or id, body = "Simulated broker bar entry" },
            onLeftClick = function() feedback:SetText(id .. " left-clicked") end,
            onRightClick = function() feedback:SetText(id .. " right-clicked") end,
        }
    end
    local names = { "TopBar", "CurrencyBar", "UtilitiesBar" }
    local bars = {
        TopBar = assert(UI:CreateBrokerBar(UIParent, {
            id = "DemoTopBar", width = 560, height = 36, separator = "|", entries = {
                entry("route", "Route", "N", "FlightRouting", "LEFT"),
                entry("zone", "Zone", 2, "Delves", "LEFT"),
                entry("time", "Time", "14:30", "General", "CENTER"),
                entry("fps", "FPS", 60, "StatsBar", "RIGHT"),
            },
        })),
        CurrencyBar = assert(UI:CreateBrokerBar(UIParent, {
            id = "DemoCurrencyBar", width = 476, height = 52, iconSize = 27,
            backgroundColor = "darkGunmetal", separator = "·", entries = {
                entry("coins_demo", "Gold", 421, "JunkBroker", "LEFT"),
                entry("tokens_demo", "Tokens", 12, "Reputation", "LEFT"),
            },
        })),
        UtilitiesBar = assert(UI:CreateBrokerBar(UIParent, {
            id = "DemoUtilitiesBar", width = 54, height = 212, orientation = "VERTICAL",
            showLabel = false, showText = false, iconSize = 24, separator = "-", entries = {
                entry("tools", "Toolbox", nil, "Toolbox", "LEFT"),
                entry("settings", "Settings", nil, "General", "LEFT"),
                entry("map", "Map", nil, "ForeverMap", "CENTER"),
                entry("help", "Help", nil, "Help", "RIGHT"),
            },
        })),
    }
    local edgeGap = 12
    bars.TopBar:SetPoint("BOTTOM", UIParent, "CENTER", 0, dialogHeight / 2 + edgeGap)
    bars.CurrencyBar:SetPoint("TOP", UIParent, "CENTER", 0, -dialogHeight / 2 - edgeGap)
    bars.UtilitiesBar:SetPoint("LEFT", UIParent, "CENTER", dialogWidth / 2 + edgeGap, 0)
    local bar, current, picked = bars.TopBar, {}, nil
    local choices = {}
    for i, name in ipairs(names) do choices[i] = { value = name, label = name } end
    local changeBar
    local selector = UI:CreateDropdown(body, {
        width = 178, entries = choices, value = names[1],
        onValueChanged = function(_, name) changeBar(name) end,
    })
    selector:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -28)
    local loadEditor
    local target = UI:CreateDropdown(body, { width = 183, placeholder = "Select an entry",
        onValueChanged = function(_, id)
            current[bar] = id
            loadEditor(bar:GetEntry(id))
        end })
    target:SetPoint("TOPLEFT", body, "TOPLEFT", 188, -28)
    local function refreshEntries()
        local rows = {}
        for i, spec in ipairs(bar:GetEntries()) do
            rows[i] = { value = spec.id, label = ("%s (%s)"):format(spec.id, spec.alignment) }
        end
        if not bar:GetEntry(current[bar]) then current[bar] = nil end
        target:SetEntries(rows)
        target:SetValue(current[bar])
    end
    local function caption(text, x, y, width)
        local title = UI:CreateLabel(body, { text = text, width = width, height = 16, style = "secondary" })
        title:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
    end
    local function field(text, x, maxLetters)
        caption(text, x, 174, 178)
        local input = UI:CreateEditBox(body, { width = 178, placeholder = text, maxLetters = maxLetters })
        input:SetPoint("TOPLEFT", body, "TOPLEFT", x, -192)
        return input
    end
    local entryID, entryLabel, entryText = field("Custom entry ID", 0, 32), field("Label", 188, 32),
        field("Text or value", 376, 40)
    local icons, iconByPath = {{ value = false, label = "No icon" }}, {}
    for _, name in ipairs({ "FlightRouting", "General", "StatsBar", "JunkBroker", "Reputation", "Delves",
        "Toolbox", "ForeverMap", "Help", "Utilities" }) do
        local asset = UI:ResolveMedia("icon." .. name)
        if asset then
            icons[#icons + 1] = { value = name, label = name }
            iconByPath[asset] = name
        end
    end
    local icon = UI:CreateDropdown(body, { width = 178, entries = icons, value = false })
    icon:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -226)
    local alignment = UI:CreateDropdown(body, { width = 183, value = "LEFT", entries = {
        { value = "LEFT", label = "Left" },
        { value = "CENTER", label = "Center" },
        { value = "RIGHT", label = "Right" },
    } })
    alignment:SetPoint("TOPLEFT", body, "TOPLEFT", 188, -226)
    loadEditor = function(spec)
        local native = spec and not spec.broker and spec
        entryID:SetValue(native and tostring(native.id) or "")
        entryLabel:SetValue(native and native.label or "")
        entryText:SetValue(native and tostring(native.text or native.value or "") or "")
        icon:SetValue(native and iconByPath[native.icon] or false)
        alignment:SetValue(spec and spec.alignment or "LEFT")
    end
    local function button(text, x, y, action, width)
        local control = UI:CreateButton(body, { text = text, width = width or 178, onClick = function()
            local ok, reason = action()
            if ok == false then feedback:SetText(reason) end
        end })
        control:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
    end
    local function result(id, verb)
        current[bar] = id
        refreshEntries()
        local message = verb .. " " .. id .. "."
        local spec = bar:GetEntry(id)
        if not bar:IsVisible() then message = message .. " Bar is hidden."
        elseif spec.shown == false then message = message .. " Entry is hidden."
        else
            local visible
            for _, visibleID in ipairs(bar:GetVisibleEntries()) do
                if visibleID == id then visible = true; break end
            end
            if not visible then
                message = message .. (spec.broker and " Broker is not displayed." or " Hidden by overflow.")
            end
        end
        feedback:SetText(message)
    end
    local function save(mode)
        local id = entryID:GetValue():match("^%s*(.-)%s*$")
        local label = entryLabel:GetValue():match("^%s*(.-)%s*$")
        local value = entryText:GetValue():match("^%s*(.-)%s*$")
        local iconName = icon:GetValue()
        if id == "" then return false, "Enter a custom entry ID." end
        if not iconName and bar == bars.UtilitiesBar then return false, "Choose an icon for UtilitiesBar." end
        if not iconName and label == "" and value == "" then return false, "Enter a label, text or an icon." end
        local spec = entry(id, label, value, iconName, alignment:GetValue())
        local ok, reason
        if mode == "update" then
            local original = bar:GetEntry(current[bar])
            if not original or original.broker then return false, "Select a native entry to update." end
            if tostring(original.id) ~= id then return false, "Entry IDs stay fixed when editing." end
            spec.id = original.id
            local nextGroup = spec.alignment
            spec.alignment = nil
            ok, reason = bar:UpdateEntry(original.id, spec)
            if ok and nextGroup ~= original.alignment then ok, reason = bar:MoveEntry(original.id, nextGroup) end
        elseif mode == "insert" then
            ok, reason = bar:InsertEntry(1, spec)
        else
            ok, reason = bar:AddEntry(spec)
        end
        if ok then result(spec.id, mode == "update" and "Updated" or mode == "insert" and "Inserted" or "Added") end
        if reason == "duplicate entry ID" then reason = "Entry ID already exists: " .. id end
        return ok, reason
    end
    button("Add entry", 376, 226, function() return save("add") end, 84)
    button("Insert first", 470, 226, function() return save("insert") end, 84)
    button("Update entry", 0, 260, function() return save("update") end)
    button("Remove entry", 188, 260, function()
        local id = current[bar]
        local ok, reason = bar:RemoveEntry(id)
        if ok then
            refreshEntries()
            loadEditor()
            feedback:SetText("Removed " .. id .. ".")
        end
        return ok, reason
    end)
    button("Cycle alignment", 376, 260, function()
        local spec = bar:GetEntry(current[bar])
        if not spec then return false, "Select an entry first." end
        local nextGroup = { LEFT = "CENTER", CENTER = "RIGHT", RIGHT = "LEFT" }
        local ok, reason = bar:MoveEntry(spec.id, nextGroup[spec.alignment], 1)
        if ok then
            alignment:SetValue(nextGroup[spec.alignment])
            result(spec.id, "Moved")
        end
        return ok, reason
    end)
    button("Move to group front", 0, 294, function()
        local spec = bar:GetEntry(current[bar])
        if not spec then return false, "Select an entry first." end
        local ok, reason = bar:MoveEntry(spec.id, spec.alignment, 1)
        if ok then result(spec.id, "Moved") end
        return ok, reason
    end)
    button("Show / hide entry", 188, 294, function()
        local spec = bar:GetEntry(current[bar])
        if not spec then return false, "Select an entry first." end
        local ok, reason = bar:SetEntryShown(spec.id, spec.shown == false)
        if ok then result(spec.id, "Updated visibility for") end
        return ok, reason
    end)
    button("Show / hide bar", 376, 294, function() bar:SetShown(not bar:IsShown()) end)
    button("Lock / unlock bar", 0, 328, function()
        bar:SetLocked(not bar:IsLocked())
        feedback:SetText(bar:IsLocked() and "Bar locked" or "Bar unlocked")
    end)
    local appearance = {
        [bars.TopBar] = { separator = "|", spacing = 3 },
        [bars.CurrencyBar] = { separator = "·", spacing = 3 },
        [bars.UtilitiesBar] = { separator = "-", spacing = 3 },
    }
    local function applySeparator(value, choice)
        appearance[bar].separator = value
        appearance[bar].separatorPreset = choice
        bar:SetAppearance({ separator = value })
    end
    local atlasPresets = {
        gold = "Professions-ChatIcon-Quality-Tier5",
        goldCap = "Professions-ChatIcon-Quality-Tier5-Cap",
    }
    local separator
    local preset = UI:CreateDropdown(body, {
        width = 134, value = "|", entries = {
            { value = "", label = "None" },
            { value = "-", label = "Dash (-)" },
            { value = "--", label = "Double dash (--)" },
            { value = "|", label = "Vertical line (|)" },
            { value = "•", label = "Bullet (•)" },
            { value = "gold", label = "Gold gem" },
            { value = "goldCap", label = "Gold gem (Cap)" },
            { value = "·", label = "Middle dot (·)" },
            { value = "/", label = "Slash (/)" },
            { value = "custom", label = "Custom" },
        },
        onValueChanged = function(owner, value)
            if value == "custom" then
                appearance[bar].separatorPreset = value
            else
                local markup = value
                if atlasPresets[value] then
                    local reason
                    markup, reason = UI:FormatBrokerBarAtlas(atlasPresets[value], 12, 12)
                    if not markup then
                        local settings = appearance[bar]
                        owner:SetValue(settings.separatorPreset or settings.separator)
                        feedback:SetText(reason)
                        return
                    end
                end
                separator:SetValue(markup)
                applySeparator(markup, value)
            end
        end,
    })
    caption("Separator preset", 0, 64, 142)
    preset:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -82)
    separator = UI:CreateEditBox(body, {
        width = 146, value = "|",
        onValueChanged = function(_, value)
            preset:SetValue("custom")
            applySeparator(value, "custom")
        end,
    })
    caption("Custom separator", 152, 64, 146)
    separator:SetPoint("TOPLEFT", body, "TOPLEFT", 152, -82)
    local spacing = UI:CreateSlider(body, {
        width = 112, text = "Spacing", min = 0, max = 12, step = 1, value = 3,
        onValueChanged = function(_, value)
            appearance[bar].spacing = value
            bar:SetAppearance({ separatorSpacing = value })
        end,
    })
    spacing:SetPoint("TOPLEFT", body, "TOPLEFT", 308, -82)
    local separatorColor = UI:CreateColorPicker(body, {
        label = "Separator color", width = 166, color = { r = 0.8, g = 0.7, b = 0.4 },
        onColorChanged = function(_, color)
            appearance[bar].color = color
            bar:SetAppearance({ separatorColor = color })
        end,
    })
    separatorColor:SetPoint("TOPLEFT", body, "TOPLEFT", 430, -82)
    local function atlasInput(text, width, x)
        caption(text, x, 118, width)
        local input = UI:CreateEditBox(body, { width = width })
        input:SetPoint("TOPLEFT", body, "TOPLEFT", x, -136)
        return input
    end
    local atlasName = atlasInput("Atlas name", 235, 0)
    local atlasWidth, atlasHeight = atlasInput("Width", 64, 245), atlasInput("Height", 64, 319)
    button("Use atlas", 393, 136, function()
        local name = atlasName:GetValue():match("^%s*(.-)%s*$")
        local width, height = atlasWidth:GetValue(), atlasHeight:GetValue()
        local markup, reason = UI:FormatBrokerBarAtlas(name,
            width ~= "" and (tonumber(width) or width) or nil, height ~= "" and (tonumber(height) or height) or nil)
        if not markup then return false, reason end
        separator:SetValue(markup)
        preset:SetValue("custom")
        applySeparator(markup, "custom")
        feedback:SetText("Atlas separator applied.")
    end, 118)
    UI:CreateIconButton(body, {
        width = 30, height = 28, iconKey = "icon.Help", tooltip = { title = "Atlas separators",
            body = "Paste AtlasViewer Name into Atlas name, enter dimensions, and choose Use atlas. "
                .. "Custom separator accepts raw inline markup. The installed AtlasViewer's Inline option "
                .. "copies CreateAtlasMarkup(...), which is Lua code." },
    }):SetPoint("TOPLEFT", body, "TOPLEFT", 521, -136)
    local function appearanceToggle(text, key, x)
        local control = UI:CreateCheckbox(body, { text = text, width = 178, value = true,
            onValueChanged = function(_, value)
                appearance[bar][key] = value
                bar:SetAppearance({ [key] = value })
            end })
        control:SetPoint("TOPLEFT", body, "TOPLEFT", x, -328)
        return control
    end
    local backgrounds = appearanceToggle("Entry backgrounds", "showEntryBackground", 188)
    local hover = appearanceToggle("Entry hover surface", "showEntryHover", 376)
    button("Toggle bar backdrop", 376, 366, function()
        local settings = appearance[bar]
        settings.alternate = not settings.alternate
        bar:SetAppearance({ backgroundColor = settings.alternate and "mainBackground" or "panelBackground",
            opacity = settings.alternate and 0.8 or 1 })
    end)
    local brokers = UI:CreateDropdown(body, {
        width = 178, placeholder = "Optional LDB broker",
        onOpen = function(owner)
            local rows = {}
            for i, name in ipairs(UI:ListBrokers()) do rows[i] = { value = name, label = name } end
            owner:SetEntries(rows)
        end,
        onValueChanged = function(_, value) picked = value end,
    })
    brokers:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -366)
    button("Insert LDB broker", 188, 366, function()
        if not picked then return false, "Select an available LDB broker first." end
        local ok, reason = bar:AddBroker(picked)
        if ok then
            result(picked, "Inserted")
            loadEditor(bar:GetEntry(picked))
        end
        return ok, reason
    end)
    button("Hide all demo bars", 0, 400, function()
        for _, demo in pairs(bars) do demo:Hide() end
    end)
    button("Show all demo bars", 188, 400, function()
        for _, demo in pairs(bars) do demo:Show() end
    end)
    changeBar = function(name)
        bar = bars[name]
        refreshEntries()
        loadEditor(bar:GetEntry(current[bar]))
        local settings = appearance[bar]
        separator:SetValue(settings.separator)
        preset:SetValue(settings.separatorPreset or settings.separator)
        spacing:SetValue(settings.spacing)
        separatorColor:SetColor(settings.color or { r = 0.8, g = 0.7, b = 0.4 })
        backgrounds:SetValue(settings.showEntryBackground ~= false)
        hover:SetValue(settings.showEntryHover ~= false)
    end
    refreshEntries()
end

local function addDataExamples(content, add, colors)
    local function percent(value, minimum, maximum)
        return ("%.0f%%"):format((value - minimum) / (maximum - minimum) * 100)
    end
    local immediate = add(UI:CreateStatusBar(content, { value = 55, formatValue = percent }))
    local smooth = add(UI:CreateStatusBar(content, {
        width = 310, height = 28, value = 55, reverseFill = true, smooth = true, formatValue = percent,
        fillColor = colors.highlightGold, backgroundColor = colors.mainBackground, backgroundOpacity = 0.8,
    }))
    local vertical = add(UI:CreateStatusBar(content, {
        orientation = "VERTICAL", width = 40, height = 100, value = 55, smooth = true, text = true,
        fillColor = { r = 0.32, g = 0.60, b = 0.80 }, fillOpacity = 0.85, border = false, fontSize = 11,
    }))
    local note = UI:CreateLabel(content, { text = "Vertical, smooth", style = "secondary" })
    note:SetPoint("TOPLEFT", vertical, "TOPRIGHT", 8, 0)
    add(UI:CreateSlider(content, {
        text = "Simulated progress", min = 0, max = 100, value = 55, width = 310,
        onValueChanged = function(_, value)
            immediate:SetValue(value)
            smooth:SetValue(value)
            vertical:SetValue(value)
        end,
    }))
    add(UI:CreateDropdown(content, {
        placeholder = "Registered statusbar texture", width = 275, previewWidth = 66,
        onOpen = function(owner)
            owner:SetEntries(mediaEntries("statusbar", "texture", {{
                value = 1, label = "Midnight Gold default", texture = UI:ResolveMedia("statusBarTexture"),
            }}))
        end,
        onValueChanged = function(_, name)
            immediate:SetFillTexture(type(name) == "string" and { lsm = "statusbar", name = name } or nil)
        end,
    }))
    local tableDialog
    add(UI:CreateButton(content, {
        text = "Open data table examples", width = 232,
        onClick = function(owner)
            if not tableDialog then tableDialog = createTableDemo(owner) end
            tableDialog:Show()
        end,
    }))
    add(UI:CreateButton(content, {
        text = "Open tree view examples", width = 232,
        onClick = openExampleDialog("Simulated route tree", 410, addTreeExamples),
    }))
    add(UI:CreateButton(content, {
        text = "Open dual-list examples", width = 232,
        onClick = openExampleDialog("Simulated list selections", 504, addDualListExamples),
    }))
    local chartDialog
    add(UI:CreateButton(content, {
        text = "Open chart examples", width = 232, onClick = function(owner)
            if not chartDialog then
                chartDialog = UI:CreateDialog(owner, {
                    title = "Chart examples", width = 520, height = 424,
                    position = { relativeTo = UIParent }, actions = {{ text = "Close" }},
                })
                buildChartExamples(chartDialog.content)
            end
            chartDialog:Show()
        end,
    }))
    local brokerDialog
    add(UI:CreateButton(content, {
        text = "Open Data Broker Bars", width = 232, onClick = function(owner)
            if not brokerDialog then
                local width = math.min(664, UIParent:GetWidth() - 144)
                local height = math.min(536, UIParent:GetHeight() - 144)
                brokerDialog = UI:CreateDialog(owner, {
                    title = "Data Broker Bars", width = width, height = height,
                    position = { relativeTo = UIParent }, actions = {{ text = "Close" }},
                })
                local scroll = UI:CreateScrollContainer(brokerDialog.content,
                    demoScroll({ contentHeight = 434, hideWhenFits = true }))
                scroll:SetAllPoints(brokerDialog.content)
                buildBrokerBarExamples(scroll.content, width, height)
            end
            brokerDialog:Show()
        end,
    }))
end

local function createComponents(page, description, theme)
    local function example(build)
        return function(content, add, relayout, categoryPage)
            build(content, add, theme.colors, relayout, categoryPage)
        end
    end
    return createDemoTabs(page, description, {
        { "Basic", example(addBasicExamples) },
        { "Inputs", example(addInputExamples) },
        { "Text", example(addTextExamples) },
        { "Layout", example(addLayoutExamples) },
        { "Frames", example(addFrameExamples) },
        { "Data", example(addDataExamples) },
    }, 6)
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
    local dashboard, general, components
    local function showPage(id)
        heading:SetText(pageTitles[id])
        dashboard:SetShown(id == "Dashboard")
        if id == "Dashboard" then
            description:SetText("libOUS " .. lib.version .. " module overview")
        elseif id == "General" then
            description:SetText("Example preferences for this session")
            if not general then general = createGeneral(page, description, theme) end
        elseif id == "Components" then
            description:SetText("Reusable controls and settings inputs")
            if not components then components = createComponents(page, description, theme) end
        else
            description:SetText("This page is a placeholder.")
        end
        if general then general:SetShown(id == "General") end
        if components then components:SetShown(id == "Components") end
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

local combatEvents = CreateFrame("Frame")
combatEvents:RegisterEvent("PLAYER_REGEN_DISABLED")
combatEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
local suspended, reopenWindow, restoreTarget, reopenPanel
combatEvents:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        if suspended then return end
        suspended = true
        reopenWindow = window and window:IsShown()
        if suspendCompactionDemo then restoreTarget, reopenPanel = suspendCompactionDemo() end
        if reopenWindow then window:Hide() end
    elseif suspended then
        suspended = false
        if restoreTarget then restoreTarget() end
        if reopenWindow then window:Show() end
        if reopenPanel then reopenPanel() end
        reopenWindow, restoreTarget, reopenPanel = nil, nil, nil
    end
end)

SLASH_LIBOUSDEMO1 = "/libousdemo"
SlashCmdList.LIBOUSDEMO = function()
    if InCombatLockdown() then return end
    if not window then window = createDemoWindow() end
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
    end
end
