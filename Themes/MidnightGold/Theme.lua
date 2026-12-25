local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local mediaRoot = lib.mediaRoot .. "MidnightGold\\Media\\"
local corner = mediaRoot .. "Borders\\WindowCorner.tga"
local media = {
    emblem = mediaRoot .. "Emblems\\libOUS_Emblem.tga",
    windowCorner = corner,
    resizeGrip = mediaRoot .. "Widgets\\ResizeGrip.tga",
    buttonCorner = corner,
    buttonSurface = mediaRoot .. "Widgets\\ButtonSurface.tga",
    itemSpellPlaceholder = 134400,
    minimapIcon = mediaRoot .. "Emblems\\libOUS_Emblem.tga",
    statusBarTexture = "Interface\\TargetingFrame\\UI-StatusBar",
    settingsCorner = corner,
    switchCorner = corner,
    switchSurface = mediaRoot .. "Widgets\\SwitchThumb.tga",
    scrollCorner = corner,
}
local icons = {
    "General", "XPBar", "Reputation", "Delves", "FlightMaster", "FlightRouting", "ForeverMap",
    "Utilities", "Openables", "StatsBar", "AutoRemount", "FasterLoot", "FishingTracker", "JunkBroker",
    "Toolbox", "Help", "FAQ", "Changelog", "Dashboard",
}
for _, name in ipairs({ "Lock", "Unlock", "Pin", "Minimize", "RestoreMinimized",
    "Maximize", "RestoreMaximized", "Close" }) do
    media["windowControl" .. name] = mediaRoot .. "Widgets\\WindowControls\\" .. name .. ".tga"
end
for _, name in ipairs(icons) do
    media["icon." .. name] = mediaRoot .. "Icons\\" .. name .. ".tga"
end

local presetColors = {
    { "Black", 0x000000 }, { "Graphite", 0x303033 }, { "Gray", 0x808080 },
    { "Ivory", 0xE0DEDA }, { "White", 0xFFFFFF }, { "Red", 0xDC3F45 },
    { "Crimson", 0x964858 }, { "Orange", 0xE28139 }, { "Antique gold", 0xB89A55 },
    { "Yellow", 0xF5D95B }, { "Lime", 0xA7C64C }, { "Emerald", 0x467B5B },
    { "Teal", 0x388B98 }, { "Cyan", 0x62CDDC }, { "Frost blue", 0x528AAE },
    { "Royal blue", 0x4F60CE }, { "Violet", 0x9463C5 }, { "Rose", 0xD980AC },
}
local colorPresets = {}
for index, preset in ipairs(presetColors) do
    local rgb = preset[2]
    colorPresets[index] = { label = preset[1], color = {
        r = math.floor(rgb / 65536) / 255, g = (math.floor(rgb / 256) % 256) / 255, b = (rgb % 256) / 255,
    } }
end

local function anchorArrow(x, y)
    if x ~= 0 and y ~= 0 then x, y = x / math.sqrt(2), y / math.sqrt(2) end
    local tipX, tipY = 0.22 * x, 0.22 * y
    return { relative = true, thickness = 1.5, segments = {
        { -0.22 * x, -0.22 * y, tipX, tipY },
        { tipX, tipY, 0.04 * x - 0.13 * y, 0.04 * y + 0.13 * x },
        { tipX, tipY, 0.04 * x + 0.13 * y, 0.04 * y - 0.13 * x },
    } }
end

lib:RegisterTheme("MidnightGold", {
    name = "Midnight Gold",
    colors = {
        mainBackground = { r = 0x17 / 255, g = 0x17 / 255, b = 0x19 / 255 },
        panelBackground = { r = 0x20 / 255, g = 0x20 / 255, b = 0x23 / 255 },
        darkGunmetal = { r = 0x30 / 255, g = 0x30 / 255, b = 0x33 / 255 },
        antiqueGold = { r = 0xB8 / 255, g = 0x9A / 255, b = 0x55 / 255 },
        highlightGold = { r = 0xD4 / 255, g = 0xB6 / 255, b = 0x6E / 255 },
        brightMetallicGold = { r = 0xE5 / 255, g = 0xC6 / 255, b = 0x7F / 255 },
        primaryText = { r = 0xE0 / 255, g = 0xDE / 255, b = 0xDA / 255 },
        secondaryText = { r = 0xA8 / 255, g = 0xA8 / 255, b = 0xAA / 255 },
        closeHoverBackground = { r = 0x3B / 255, g = 0x34 / 255, b = 0x28 / 255 },
        closePressedBackground = { r = 0x27 / 255, g = 0x25 / 255, b = 0x21 / 255 },
        buttonHoverBackground = { r = 0x3D / 255, g = 0x37 / 255, b = 0x2C / 255 },
        buttonSelectedBackground = { r = 0x4F / 255, g = 0x42 / 255, b = 0x29 / 255 },
        buttonSelectedHoverBackground = { r = 0x59 / 255, g = 0x4A / 255, b = 0x2D / 255 },
        brushedAluminium = { r = 0xB8 / 255, g = 0xBA / 255, b = 0xB9 / 255 },
        switchPaleGold = { r = 0xF5 / 255, g = 0xE2 / 255, b = 0xB9 / 255 },
        switchOffHover = { r = 0x42 / 255, g = 0x42 / 255, b = 0x44 / 255 },
        switchOnPressed = { r = 0xA7 / 255, g = 0x86 / 255, b = 0x49 / 255 },
        switchOnDisabled = { r = 0x61 / 255, g = 0x54 / 255, b = 0x3B / 255 },
        switchGoldMuted = { r = 0x9A / 255, g = 0x84 / 255, b = 0x56 / 255 },
        switchAluminiumMuted = { r = 0x77 / 255, g = 0x78 / 255, b = 0x7A / 255 },
        dialogShade = { r = 0x17 / 255, g = 0x17 / 255, b = 0x19 / 255, a = 0.62 },
    },
    media = media,
    label = {
        width = 200, height = 24, justifyH = "LEFT", justifyV = "MIDDLE", wrap = false,
        styles = {
            heading = { font = "GameFontNormalLarge", color = "highlightGold" },
            normal = { font = "GameFontHighlight", color = "primaryText" },
            secondary = { font = "GameFontHighlightSmall", color = "secondaryText" },
        },
    },
    separator = {
        orientation = "HORIZONTAL", width = 200, height = 24, verticalWidth = 12, verticalHeight = 48,
        thickness = 1, color = "antiqueGold", opacity = 0.65,
        titleStyle = "heading", titleAlign = "CENTER", titleSpacing = 8,
    },
    iconButton = { width = 36, height = 36, iconSize = 24 },
    minimapButton = {
        size = 34, iconSize = 20, position = 225, edgeOffset = 5,
        button = { cornerRadius = 16 },
    },
    brokerBar = {
        showEntryBackground = true, showEntryHover = true,
        width = 480, height = 34, orientation = "HORIZONTAL", padding = 4, spacing = 4,
        entryPadding = 5, iconGap = 4, iconSize = 18, showIcon = true, showLabel = true, showText = true,
        backgroundColor = "panelBackground", borderColor = "antiqueGold", borderThickness = 1, opacity = 1,
        fontSize = 12, fontFlags = "", separator = "", separatorFontSize = 12,
        separatorColor = "secondaryText", separatorOpacity = 1, separatorSpacing = 3,
        entry = { cornerRadius = 3, borderWidth = 0, surfaceAlpha = 0 },
    },
    anchorSelector = {
        buttonSize = 28, spacing = 4, labelGap = 4, labelHeight = 18, labelStyle = "secondary",
        button = { cornerRadius = 4 },
        glyphs = {
            TOPLEFT = anchorArrow(-1, 1), TOP = anchorArrow(0, 1), TOPRIGHT = anchorArrow(1, 1),
            LEFT = anchorArrow(-1, 0), RIGHT = anchorArrow(1, 0),
            BOTTOMLEFT = anchorArrow(-1, -1), BOTTOM = anchorArrow(0, -1), BOTTOMRIGHT = anchorArrow(1, -1),
            CENTER = { relative = true, thickness = 1.5, segments = {
                { -0.16, 0, 0, 0.16 }, { 0, 0.16, 0.16, 0 },
                { 0.16, 0, 0, -0.16 }, { 0, -0.16, -0.16, 0 },
            } },
        },
    },
    itemSpellIcon = {
        size = 44, inset = 5, qualityBorderWidth = 1, qualityBorderAlpha = 1,
        countFont = "GameFontHighlightSmall", countColor = "primaryText", countDisabledColor = "secondaryText",
        countInset = 2, highlightColor = "highlightGold", highlightAlpha = 0.18,
        cooldownColor = "mainBackground", cooldownAlpha = 0.72, tooltipAnchor = "ANCHOR_RIGHT",
        cooldownText = {
            enabled = false, anchor = "CENTER", offsetX = 0, offsetY = 0,
            fontObject = "GameFontHighlight", fontSize = 14, fontFlags = "OUTLINE",
            color = { r = 1, g = 1, b = 1 }, opacity = 1,
        },
    },
    chart = {
        width = 400, height = 240, type = "LINE", padding = 12, axisInset = 54, labelHeight = 18,
        background = "panelBackground", axisColor = "secondaryText", gridColor = "darkGunmetal",
        titleStyle = "heading", labelStyle = "secondary", titleColor = "highlightGold", labelColor = "secondaryText",
        legend = true, grid = true, ticks = 4,
        seriesColors = { "highlightGold", "brushedAluminium", "switchGoldMuted", "primaryText" },
        lineThickness = 2, markers = true, markerSize = 5, percentages = false, tooltips = false,
        emptyText = "No data to display.",
    },
    statusBar = {
        width = 240, height = 22, orientation = "HORIZONTAL", duration = 0.25,
        fillColor = "antiqueGold", fillOpacity = 1, backgroundColor = "darkGunmetal", backgroundOpacity = 1,
        border = true, borderWidth = 1, borderColor = "antiqueGold",
        textStyle = "normal", textColor = "primaryText", justifyH = "CENTER", justifyV = "MIDDLE",
    },
    contextMenu = {
        width = 228, maxHeight = 250, rowHeight = 28, headingHeight = 22, separatorHeight = 8, spacing = 3,
        iconSize = 17, padding = 6, gap = 4, screenMargin = 4, radius = 6, borderWidth = 1,
        background = "mainBackground", border = "antiqueGold", headingStyle = "heading", headingColor = "highlightGold",
        checkSize = 12, checkInset = 7, checkColor = "brightMetallicGold", disabledCheckColor = "secondaryText",
        check = { thickness = 1.5, segments = { { -4, 0, -1, -3 }, { -1, -3, 5, 4 } } },
        button = { textAlign = "LEFT", cornerRadius = 4, padding = 7 },
        separator = { thickness = 1 }, scrollBar = { width = 12, trackWidth = 3, thumbWidth = 3 },
    },
    dataTable = {
        width = 380, height = 220, rowHeight = 26, headerHeight = 28, padding = 7, iconSize = 17, iconGap = 6,
        striped = false, alternateBackground = "darkGunmetal", cellFont = "GameFontHighlight",
        emptyText = "No rows to display.", ascendingText = " ^", descendingText = " v",
        rowButton = { padding = 7, iconGap = 6, cornerRadius = 3, surfaceAlpha = 0,
            states = { normal = { background = "panelBackground", border = "panelBackground" } } },
        headerButton = { textAlign = "LEFT", padding = 7, cornerRadius = 3, surfaceAlpha = 0 },
        scrollBar = { width = 14, trackWidth = 3, thumbWidth = 3 },
    },
    treeView = {
        width = 320, height = 220, rowHeight = 28, indent = 18, padding = 6, iconSize = 17, iconGap = 5,
        minLabelWidth = 28, toggleSize = 18, lineWidth = 1, lineColor = "antiqueGold", connectionLines = false,
        emptyText = "No nodes to display.", expandText = "+", collapseText = "-", disabledIconAlpha = 0.45,
        rowButton = { padding = 6, textAlign = "LEFT", cornerRadius = 3, surfaceAlpha = 0,
            states = { normal = { background = "panelBackground", border = "panelBackground" } } },
        toggleButton = { padding = 2, textAlign = "CENTER", cornerRadius = 3, surfaceAlpha = 0 },
        scrollBar = { width = 14, trackWidth = 3, thumbWidth = 3 },
    },
    dualListSelector = {
        width = 480, height = 220, titleHeight = 24, gap = 9, buttonSize = 24, buttonGap = 4,
        availableTitle = "Available", selectedTitle = "Selected", titleStyle = "heading", showCounts = false,
        availableEmptyText = "No available entries", selectedEmptyText = "No selected entries",
        list = { rowHeight = 24, iconSize = 16 },
        button = { cornerRadius = 4 },
        actionText = {
            add = "Move highlighted entries to Selected", addAll = "Move all eligible entries to Selected",
            remove = "Move highlighted entries to Available", removeAll = "Move all eligible entries to Available",
            up = "Move highlighted entries up", down = "Move highlighted entries down",
        },
        arrows = {
            add = { thickness = 1.5, segments = { { -2, 4, 2, 0 }, { 2, 0, -2, -4 } } },
            remove = { thickness = 1.5, segments = { { 2, 4, -2, 0 }, { -2, 0, 2, -4 } } },
            addAll = { thickness = 1.5, segments = {
                { -6, 4, -2, 0 }, { -2, 0, -6, -4 }, { 0, 4, 4, 0 }, { 4, 0, 0, -4 },
            } },
            removeAll = { thickness = 1.5, segments = {
                { 6, 4, 2, 0 }, { 2, 0, 6, -4 }, { 0, 4, -4, 0 }, { -4, 0, 0, -4 },
            } },
            up = { thickness = 1.5, segments = { { -4, -2, 0, 2 }, { 0, 2, 4, -2 } } },
            down = { thickness = 1.5, segments = { { -4, 2, 0, -2 }, { 0, -2, 4, 2 } } },
        },
    },
    colorPicker = {
        width = 44, labeledWidth = 188, height = 30, swatchWidth = 38, swatchInset = 5, disabledSwatchAlpha = 0.45,
        color = { r = 1, g = 1, b = 1, a = 1 },
        dialogWidth = 384, dialogHeight = 366, gap = 9, hueHeight = 16, minPlaneHeight = 64,
        captionHeight = 18, fieldHeight = 26, hexWidth = 95, minRGBWidth = 48, previewHeight = 24,
        opacityHeight = 35, markerSize = 10,
        checkerLight = "secondaryText", checkerDark = "darkGunmetal",
        markerOuter = "mainBackground", markerInner = "primaryText",
        title = "Select color", acceptText = "Accept", cancelText = "Cancel", hexText = "Hex",
        opacityText = "Opacity", originalText = "Original", currentText = "Current",
        presets = colorPresets, presetsText = "Presets", presetSize = 16, presetSpacing = 3, presetInset = 3,
        presetTooltipWidth = 210, emptyPresetText = "Empty slot", savePresetText = "Shift-click to save current color.",
        preserveAlphaText = "Keeps current opacity.",
        presetButton = { cornerRadius = 3, states = { selected = { border = "brightMetallicGold" } } },
        editableGlyph = { thickness = 1, segments = { { -2, 0, 2, 0 }, { 0, -2, 0, 2 } } },
        button = { textAlign = "LEFT" },
    },
    tabControl = {
        width = 360, height = 160, orientation = "HORIZONTAL", tabWidth = 108, tabHeight = 32,
        spacing = 4, gap = 8, iconSize = 20,
    },
    collapsibleSection = {
        width = 320, headerHeight = 32, contentHeight = 72, gap = 6, expanded = true, iconSize = 20,
        indicatorSize = 14, indicatorInset = 10, indicatorGap = 6,
        expandedIndicator = "brightMetallicGold", collapsedIndicator = "antiqueGold",
        disabledIndicator = "secondaryText",
        expandedGlyph = { thickness = 1.5, segments = { { -4, 2, 0, -2 }, { 0, -2, 4, 2 } } },
        collapsedGlyph = { thickness = 1.5, segments = { { -2, 4, 2, 0 }, { 2, 0, -2, -4 } } },
        button = { textAlign = "LEFT" },
    },
    radioGroup = {
        orientation = "VERTICAL", width = 240, rowHeight = 32, spacing = 4,
        indicatorSize = 16, indicatorInset = 8, labelGap = 8, indicatorBorderWidth = 1, dotScale = 0.48,
        indicatorBackground = "mainBackground", indicatorBorder = "antiqueGold", indicatorDot = "highlightGold",
        disabledIndicatorBackground = "panelBackground", disabledIndicatorBorder = "darkGunmetal",
        disabledIndicatorDot = "secondaryText",
    },
    numericStepper = {
        width = 156, height = 30, buttonWidth = 30, buttonHeight = 30, fieldHeight = 30, gap = 4, step = 1,
        decrementGlyph = { thickness = 1.5, segments = { { -4, 0, 4, 0 } } },
        incrementGlyph = { thickness = 1.5, segments = { { -4, 0, 4, 0 }, { 0, -4, 0, 4 } } },
    },
    checkbox = {
        width = 210, height = 28, size = 20, radius = 4, borderWidth = 1, gap = 9,
        font = "GameFontHighlight", text = "primaryText", disabledText = "secondaryText",
        border = "antiqueGold", hoverBorder = "highlightGold", disabledBorder = "darkGunmetal",
        off = "darkGunmetal", hoverOff = "buttonHoverBackground", pressedOff = "mainBackground",
        on = "antiqueGold", hoverOn = "highlightGold", pressedOn = "switchOnPressed",
        disabledOn = "switchOnDisabled", disabledOff = "panelBackground",
        mark = { thickness = 2, segments = { { -4, 0, -1, -3 }, { -1, -3, 5, 4 } } },
        markColor = "mainBackground", disabledMark = "primaryText",
    },
    slider = {
        width = 260, height = 42, headerHeight = 19, labelGap = 9,
        valueBoxWidth = 64, valueBoxHeight = 23, valueBoxGap = 4,
        thumbSize = 14, thumbRadius = 5, trackHeight = 5, step = 1, font = "GameFontHighlightSmall",
        track = "darkGunmetal", fill = "antiqueGold", disabledFill = "switchGoldMuted",
        thumb = "switchPaleGold", hoverThumb = "brightMetallicGold", pressedThumb = "highlightGold",
        disabledThumb = "switchAluminiumMuted", text = "primaryText", disabledText = "secondaryText",
    },
    dialog = {
        width = 420, height = 194, headerHeight = 30, footerHeight = 32, padding = 16, messageGap = 8,
        messageFont = "GameFontHighlight", messageColor = "primaryText", modalShade = "dialogShade",
        actionWidth = 96, actionHeight = 28, actionGap = 8,
    },
    tooltip = {
        width = 224, padding = 10, gap = 4, radius = 6, borderWidth = 1, delay = 0.3,
        titleFont = "GameFontNormal", bodyFont = "GameFontHighlightSmall", extraFont = "GameFontHighlightSmall",
        background = "mainBackground", border = "antiqueGold", title = "highlightGold", body = "primaryText",
        extra = "secondaryText", point = "BOTTOMLEFT", relativePoint = "TOPRIGHT", x = 5, y = 4,
    },
    dropdown = {
        width = 220, height = 30, rowHeight = 28, rowRadius = 4, popupHeight = 204, padding = 8, gap = 4,
        radius = 6, borderWidth = 1, background = "mainBackground", border = "antiqueGold",
        placeholder = "Select an option", arrowSize = 12, arrowSpace = 26,
        emptySummary = "None selected", selectionCountFormat = "%d selected",
        checkSize = 18, rowInset = 6, rowFont = "GameFontHighlight",
        previewInset = 4, previewWidth = 66, previewEdgeSize = 8,
        previewOpacity = 0.72, disabledPreviewOpacity = 0.4,
        previewOutline = "OUTLINE", previewPanel = "darkGunmetal",
        previewFontSample = "Aa", previewFontSampleWidth = 44,
        previewFontInk = "primaryText", previewDisabledFontInk = "secondaryText",
        fontPreviewTooltipText = "The quick brown fox\n0123456789 !?%",
        fontPreviewTooltipSize = 18, fontPreviewTooltipDelay = 0.25, fontPreviewTooltipGap = 6,
        previewButtonSide = "RIGHT", previewButtonWidth = 24, previewButtonHeight = 20,
        previewButtonRadius = 4,
        previewButtonGlyph = { thickness = 1.5, segments = {
            { -3, 4, 4, 0 }, { 4, 0, -3, -4 }, { -3, -4, -3, 4 },
        } },
        previewButtonStates = {
            normal = { text = "antiqueGold" }, hover = { text = "brightMetallicGold" },
            pressed = { text = "highlightGold" }, disabled = { text = "secondaryText" },
        },
        arrowColor = "highlightGold", disabledArrow = "secondaryText",
        arrow = { thickness = 2, segments = { { -4, 2, 0, -2 }, { 0, -2, 4, 2 } } },
    },
    editBox = {
        width = 240, height = 30, radius = 5, borderWidth = 1, padding = 9, font = "GameFontHighlight",
        background = "mainBackground", border = "antiqueGold", focusBorder = "brightMetallicGold",
        text = "primaryText", placeholder = "secondaryText", disabledBackground = "panelBackground",
        disabledBorder = "darkGunmetal", disabledText = "secondaryText",
    },
    keybindInput = {
        width = 300, height = 32, labelWidth = 120, labelStyle = "normal", gap = 5, clearSize = 23,
        unboundText = "Unbound", captureText = "Press a key…", mouseCaptureText = "Press a key or button…",
        invalidText = "Unsupported binding", clearText = "Clear binding",
        button = { textAlign = "CENTER" },
        clearButton = { cornerRadius = 4, glyph = { thickness = 1.4, segments = {
            { -4, -4, 4, 4 }, { -4, 4, 4, -4 },
        } } },
    },
    searchBox = {
        width = 260, height = 32, iconWidth = 15, iconHeight = 15, clearSize = 22, inset = 4, gap = 2,
        placeholder = "Search", iconColor = "antiqueGold", disabledIconColor = "secondaryText",
        field = { padding = 5 },
        searchGlyph = { thickness = 1.4, segments = {
            { -.43, .12, -.34, .33 }, { -.34, .33, -.13, .42 }, { -.13, .42, .08, .33 },
            { .08, .33, .17, .12 }, { .17, .12, .08, -.09 }, { .08, -.09, -.13, -.18 },
            { -.13, -.18, -.34, -.09 }, { -.34, -.09, -.43, .12 }, { .08, -.09, .40, -.41 },
        } },
        clearButton = { cornerRadius = 4, glyph = { thickness = 1.4, segments = {
            { -4, -4, 4, 4 }, { -4, 4, 4, -4 },
        } } },
    },
    multilineEditBox = {
        width = 300, height = 112, padding = 8, radius = 5, borderWidth = 1, wrap = true,
        font = "GameFontHighlight", placeholder = "", scrollStep = 24,
        scrollBar = { width = 12, trackWidth = 3, thumbWidth = 3 },
        background = "mainBackground", readOnlyBackground = "panelBackground", disabledBackground = "panelBackground",
        border = "antiqueGold", focusBorder = "brightMetallicGold", disabledBorder = "darkGunmetal",
        text = "primaryText", readOnlyText = "primaryText", placeholderColor = "secondaryText",
        disabledText = "secondaryText",
    },
    switch = {
        width = 72,
        height = 28,
        borderWidth = 1,
        inset = 4,
        surfaceAlpha = 1,
        duration = 0.16,
        labelGap = 2,
        labelFade = 4,
        font = "GameFontHighlightSmall",
        showLabels = true,
        onText = "ON",
        offText = "OFF",
        states = {
            on = {
                track = "antiqueGold", hoverTrack = "highlightGold", pressedTrack = "switchOnPressed",
                border = "antiqueGold", thumb = "switchPaleGold", text = "mainBackground",
                disabledTrack = "switchOnDisabled", disabledBorder = "darkGunmetal",
                disabledThumb = "switchGoldMuted", disabledText = "primaryText",
            },
            off = {
                track = "darkGunmetal", hoverTrack = "switchOffHover", pressedTrack = "mainBackground",
                border = "antiqueGold", thumb = "brushedAluminium", text = "primaryText",
                disabledTrack = "panelBackground", disabledBorder = "darkGunmetal",
                disabledThumb = "switchAluminiumMuted", disabledText = "secondaryText",
            },
        },
    },
    scrollBar = {
        width = 18,
        height = 180,
        trackWidth = 4,
        thumbWidth = 4,
        thumbSize = 32,
        minThumbSize = 18,
        step = 1,
        track = "darkGunmetal",
        thumb = "antiqueGold",
        hoverThumb = "brightMetallicGold",
        pressedThumb = "highlightGold",
        disabledThumb = "switchAluminiumMuted",
    },
    responsiveGrid = {
        minColumns = 1, maxColumns = 4, minItemWidth = 200, maxItemWidth = false, itemHeight = false,
        spacingX = 12, spacingY = 12, alignment = "LEFT", flexibleWidth = true,
    },
    scrollContainer = {
        width = 240, height = 300, gap = 4, scrollStep = 48,
        smoothScroll = false, scrollDuration = 0.16,
    },
    card = {
        width = 230,
        height = 102,
        padding = 12,
        iconGap = 9,
        iconSize = 36,
        titleFont = "GameFontNormal",
        titleColor = "primaryText",
        disabledTitleColor = "secondaryText",
        disabledIconAlpha = 0.45,
        descriptionFont = "GameFontHighlightSmall",
        descriptionColor = "secondaryText",
        descriptionGap = 4,
        descriptionLines = 2,
        switchPosition = { point = "BOTTOMRIGHT", x = -10, y = 9 },
        button = { cornerRadius = 8, surfaceAlpha = 0.55 },
    },
    button = {
        width = 168,
        height = 32,
        cornerRadius = 6,
        borderWidth = 1,
        padding = 8,
        iconGap = 6,
        iconSize = 24,
        iconPlacement = "LEFT",
        font = "GameFontHighlight",
        surfaceAlpha = 0.65,
        states = {
            normal = { background = "darkGunmetal", border = "antiqueGold", text = "primaryText", iconAlpha = 1 },
            hover = {
                background = "buttonHoverBackground", border = "highlightGold", text = "primaryText", iconAlpha = 1,
            },
            pressed = {
                background = "closePressedBackground", border = "antiqueGold", text = "primaryText", iconAlpha = 0.88,
            },
            selected = {
                background = "buttonSelectedBackground", border = "brightMetallicGold",
                text = "primaryText", iconAlpha = 1,
            },
            selectedHover = {
                background = "buttonSelectedHoverBackground", border = "brightMetallicGold",
                text = "primaryText", iconAlpha = 1,
            },
            disabled = {
                background = "panelBackground", border = "darkGunmetal", text = "secondaryText", iconAlpha = 0.45,
            },
        },
    },
    emblem = { duration = 1.5 },
    window = {
        width = 640,
        height = 420,
        padding = 16,
        headerHeight = 64,
        footerHeight = 0,
        emblemSize = 48,
        closeSize = 26,
        cornerRadius = 8,
        borderWidth = 1,
        titleFont = "GameFontNormalLarge",
        titleGap = 8,
        bodyFont = "GameFontHighlight",
        closeFont = "GameFontNormalLarge",
        closeText = "×",
        closeIconKey = "windowControlClose",
        closeIconSize = 16,
        management = {
            controlWidth = 26, controlHeight = 26, controlGap = 4, controlIconSize = 16,
            minimizedWidth = 360, minimizedHeight = 40, minimizedPadding = 6, minimizedEmblemSize = 24,
            screenMargin = 24, doubleClickInterval = 0.3,
            activeText = "brightMetallicGold",
            controls = {
                lock = {
                    iconKey = "windowControlUnlock", activeIconKey = "windowControlLock", selected = true,
                    text = "L", hint = "Lock window", activeHint = "Unlock window",
                },
                pin = {
                    iconKey = "windowControlPin", selected = true,
                    text = "P", hint = "Pin window", activeHint = "Unpin window",
                },
                minimize = {
                    iconKey = "windowControlMinimize", activeIconKey = "windowControlRestoreMinimized",
                    text = "-", activeText = "+", hint = "Minimize window", activeHint = "Restore window",
                },
                maximize = {
                    iconKey = "windowControlMaximize", activeIconKey = "windowControlRestoreMaximized",
                    text = "+", activeText = "=", hint = "Maximize window", activeHint = "Restore normal size",
                },
                close = { iconKey = "windowControlClose", hint = "Close window" },
            },
        },
        closeCornerRadius = 5,
        closeBorderWidth = 1,
        closeColors = {
            normal = { background = "darkGunmetal", border = "antiqueGold", text = "primaryText" },
            hover = { background = "closeHoverBackground", border = "highlightGold", text = "highlightGold" },
            pressed = { background = "closePressedBackground", border = "antiqueGold", text = "antiqueGold" },
            selected = {
                background = "buttonSelectedBackground", border = "brightMetallicGold", text = "brightMetallicGold",
            },
            disabled = { background = "panelBackground", border = "darkGunmetal", text = "secondaryText" },
        },
        resizeGripSize = 16,
        resizeGripInset = 4,
        resizeGripColors = { normal = "antiqueGold", hover = "brightMetallicGold", pressed = "highlightGold" },
    },
})
