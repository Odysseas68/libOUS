local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function unit(value)
    return type(value) == "number" and value >= 0 and value <= 1
end

local function copy(color)
    return { r = color.r, g = color.g, b = color.b, a = color.a }
end

local function normalize(color, alpha)
    if type(color) ~= "table" or not unit(color.r) or not unit(color.g) or not unit(color.b)
        or (color.a ~= nil and not unit(color.a)) then return nil end
    return { r = color.r, g = color.g, b = color.b, a = alpha and color.a or 1 }
end

local function same(a, b)
    local epsilon = 1e-9
    return math.abs(a.r - b.r) <= epsilon and math.abs(a.g - b.g) <= epsilon
        and math.abs(a.b - b.b) <= epsilon and math.abs(a.a - b.a) <= epsilon
end

local function toHSV(color, priorHue)
    local r, g, b = color.r, color.g, color.b
    local value, low = math.max(r, g, b), math.min(r, g, b)
    local delta = value - low
    if delta == 0 then return priorHue, 0, value end
    local sector = value == r and (g - b) / delta
        or value == g and 2 + (b - r) / delta or 4 + (r - g) / delta
    return (sector / 6) % 1, delta / value, value
end

local function fromHSV(hue, saturation, value)
    local function channel(offset)
        local position = (offset + hue * 6) % 6
        return value * (1 - saturation * math.max(0, math.min(position, 4 - position, 1)))
    end
    return channel(5), channel(3), channel(1)
end

local function byte(value) return math.floor(value * 255 + 0.5) end

local function toHex(color, alpha)
    local text = ("#%02X%02X%02X"):format(byte(color.r), byte(color.g), byte(color.b))
    return alpha and text .. ("%02X"):format(byte(color.a)) or text
end

local function parseHex(text, alpha, opacity)
    local digits = text:match("^%s*#?(%x+)%s*$")
    if not digits or (#digits ~= 6 and not (alpha and #digits == 8)) then return nil end
    local function read(index) return tonumber(digits:sub(index, index + 1), 16) / 255 end
    return { r = read(1), g = read(3), b = read(5), a = #digits == 8 and read(7) or opacity }
end

local function readPresets(entries)
    if type(entries) ~= "table" then return nil end
    local length = #entries
    for key in pairs(entries) do
        if type(key) ~= "number" or key < 1 or key > length or key % 1 ~= 0 then return nil end
    end
    local result = {}
    for index = 1, length do
        local entry = entries[index]
        if type(entry) ~= "table" or type(entry.label) ~= "string" or entry.label == "" then return nil end
        local color = normalize(entry.color, true)
        if not color and (entry.color ~= nil or entry.editable ~= true) then return nil end
        if color then color.a = entry.color.a end
        result[index] = { label = entry.label, color = color, editable = entry.editable == true }
    end
    return result
end

local function classPresets()
    local entries = {}
    local colors = RAID_CLASS_COLORS or {}
    local function add(label, color)
        if color and unit(color.r) and unit(color.g) and unit(color.b) then
            entries[#entries + 1] = { label = label, color = { r = color.r, g = color.g, b = color.b } }
        end
    end
    if GetNumClasses and C_CreatureInfo and C_CreatureInfo.GetClassInfo then
        for id = 1, GetNumClasses() do
            local class = C_CreatureInfo.GetClassInfo(id)
            if class then add(class.className, colors[class.classFile]) end
        end
    else
        for token, color in pairs(colors) do add(token, color) end
    end
    table.sort(entries, function(a, b) return a.label < b.label end)
    return entries
end

local function paint(texture, color)
    texture:SetColorTexture(color.r, color.g, color.b, color.a or 1)
end

local function sample(parent, light, dark)
    local frame = CreateFrame("Frame", nil, parent)
    local corners = { { "TOPLEFT", "CENTER" }, { "TOP", "RIGHT" }, { "LEFT", "BOTTOM" }, { "CENTER", "BOTTOMRIGHT" } }
    for index, pair in ipairs(corners) do
        local tile = frame:CreateTexture(nil, "BACKGROUND")
        tile:SetPoint("TOPLEFT", frame, pair[1])
        tile:SetPoint("BOTTOMRIGHT", frame, pair[2])
        paint(tile, (index == 1 or index == 4) and light or dark)
    end
    local ink = frame:CreateTexture(nil, "ARTWORK")
    ink:SetAllPoints()
    return frame, ink
end

local function gradient(frame, orientation, low, high, layer)
    local texture = frame:CreateTexture(nil, layer)
    texture:SetAllPoints()
    texture:SetColorTexture(1, 1, 1)
    texture:SetGradient(orientation, low, high)
end

local function trackPointer(frame, change)
    local dragging = false
    local lastX, lastY
    local function update()
        local left, bottom = frame:GetLeft(), frame:GetBottom()
        local width, height = frame:GetSize()
        if not left or not bottom or width <= 0 or height <= 0 then return end
        local x, y = GetCursorPosition()
        local scale = frame:GetEffectiveScale()
        x = math.max(0, math.min(1, (x / scale - left) / width))
        y = math.max(0, math.min(1, (y / scale - bottom) / height))
        if x == lastX and y == lastY then return end
        lastX, lastY = x, y
        change(x, y)
    end
    local function stop()
        dragging = false
        frame:SetScript("OnUpdate", nil)
    end
    frame:EnableMouse(true)
    frame:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        lastX, lastY = nil, nil
        dragging = true
        update()
        if dragging and frame:IsVisible() then
            frame:SetScript("OnUpdate", function()
                if IsMouseButtonDown("LeftButton") then update() else stop() end
            end)
        end
    end)
    frame:SetScript("OnMouseUp", function(_, button)
        if not dragging or button ~= "LeftButton" then return end
        stop()
        update()
    end)
    frame:SetScript("OnHide", stop)
end

function lib.contextMethods.CreateColorPicker(context, parent, options)
    options = options or {}
    local style, colors = lib.SettingsStyle(context, "colorPicker", options)
    local dialogStyle = lib.SettingsStyle(context, "dialog", {})
    local alpha = options.alpha == true
    local committed = assert(normalize(options.color or style.color, alpha), "Invalid initial color")
    local dialogWidth = options.dialogWidth or style.dialogWidth
    local dialogHeight = options.dialogHeight or style.dialogHeight
    local gap = style.gap
    local bodyWidth = dialogWidth - 2 * dialogStyle.padding
    local hexWidth = math.max(style.hexWidth, bodyWidth / 4)
    local rgbWidth = (bodyWidth - hexWidth - 3 * gap) / 3
    local bodyHeight = dialogHeight - 2 * dialogStyle.padding - dialogStyle.headerHeight - dialogStyle.footerHeight
    local planeHeight = bodyHeight - style.hueHeight - style.fieldHeight - style.previewHeight
        - 2 * style.captionHeight - 3 * gap - (alpha and style.opacityHeight + gap or 0)
    assert(rgbWidth >= style.minRGBWidth and planeHeight >= style.minPlaneHeight, "Color picker dialog is too small")
    local defaultPresets = style.presets
    local initialPresets = options.presets == nil and defaultPresets or options.presets
    local presets = assert(readPresets(initialPresets), "Invalid color presets")
    local classes = options.classColors == true and classPresets() or {}
    local presetSize = options.presetSize or style.presetSize
    local presetSpacing = options.presetSpacing or style.presetSpacing
    assert(presetSize > 2 * style.presetInset and presetSize <= bodyWidth and presetSpacing >= 0,
        "Invalid color preset dimensions")
    local columns = math.floor((bodyWidth + presetSpacing) / (presetSize + presetSpacing))
    local preserveAlpha = options.preservePresetAlpha ~= false

    local label = options.label or ""
    local buttonStyle = {}
    for key, setting in pairs(style.button or {}) do buttonStyle[key] = setting end
    buttonStyle.textRightInset = style.swatchWidth + 2 * style.swatchInset
    local picker = context:CreateButton(parent, {
        width = options.width or (label == "" and style.width or style.labeledWidth),
        height = options.height or style.height, text = label, enabled = options.enabled,
        style = buttonStyle, colors = options.colors, media = options.media,
        onClick = function(button) button:Open() end,
    })
    local light, dark = colors[style.checkerLight], colors[style.checkerDark]
    local swatch, swatchInk = sample(picker, light, dark)
    local inset = style.swatchInset
    swatch:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -inset, -inset)
    swatch:SetPoint("BOTTOMRIGHT", picker, "BOTTOMRIGHT", -inset, inset)
    if label == "" then swatch:SetPoint("LEFT", picker, "LEFT", inset, 0) else swatch:SetWidth(style.swatchWidth) end
    local onColorChanged, onPreview = options.onColorChanged, options.onPreview
    local dialog, original, draft, lastPreview, hue, saturation, brightness
    local refresh, originalInk, layoutPresets

    local function preview(color)
        if onPreview then onPreview(picker, copy(color)) end
    end

    local function update(color, fromControls)
        if not draft then return end
        draft = color
        if not fromControls then hue, saturation, brightness = toHSV(color, hue) end
        refresh()
        if onPreview and not same(lastPreview or original, color) then
            lastPreview = color
            preview(color)
        end
    end

    local function dismiss(_, reason, action)
        if not draft then return end
        local before, after, applied = original, draft, lastPreview
        original, draft, lastPreview = nil, nil, nil
        if reason == "action" and action == "accept" and not same(before, after) then
            committed = after
            paint(swatchInk, committed)
            if onColorChanged then onColorChanged(picker, copy(committed)) end
        elseif applied and not same(before, applied) then
            preview(before)
        end
    end

    local function presetColor(entry)
        if not entry.color then return nil end
        local color = copy(entry.color)
        color.a = alpha and (color.a or (preserveAlpha and draft.a or 1)) or 1
        return color
    end

    local function choosePreset(index)
        if not draft then return end
        local entry = presets[index] or classes[index - #presets]
        if not entry then return end
        if IsShiftKeyDown() and entry.editable then
            entry.color = copy(draft)
            layoutPresets()
            if options.onPresetsChanged then options.onPresetsChanged(picker, picker:GetPresets(), index) end
        else
            local color = presetColor(entry)
            if color then update(color, false) end
        end
    end

    local function createDialog()
        local finishInput
        dialog = context:CreateDialog(picker, {
            title = options.title or style.title, width = dialogWidth, height = dialogHeight,
            modal = true, movable = options.movable,
            position = options.position or { relativeTo = UIParent }, colors = options.colors,
            actions = {
                { id = "cancel", text = style.cancelText },
                { id = "accept", text = style.acceptText, onClick = function() finishInput() end },
            },
            onDismiss = dismiss,
        })
        local body = dialog.content
        local plane = CreateFrame("Frame", nil, body)
        plane:SetSize(bodyWidth, planeHeight)
        plane:SetPoint("TOPLEFT", body)
        local base = plane:CreateTexture(nil, "BACKGROUND")
        base:SetAllPoints()
        gradient(plane, "HORIZONTAL", CreateColor(1, 1, 1, 1), CreateColor(1, 1, 1, 0), "BORDER")
        gradient(plane, "VERTICAL", CreateColor(0, 0, 0, 1), CreateColor(0, 0, 0, 0), "ARTWORK")

        local hueBar = CreateFrame("Frame", nil, body)
        hueBar:SetSize(bodyWidth, style.hueHeight)
        hueBar:SetPoint("TOPLEFT", plane, "BOTTOMLEFT", 0, -gap)
        for index = 0, 5 do
            local strip = CreateFrame("Frame", nil, hueBar)
            strip:SetSize(bodyWidth / 6, style.hueHeight)
            strip:SetPoint("LEFT", hueBar, "LEFT", index * bodyWidth / 6, 0)
            local r1, g1, b1 = fromHSV(index / 6, 1, 1)
            local r2, g2, b2 = fromHSV((index + 1) / 6, 1, 1)
            gradient(strip, "HORIZONTAL", CreateColor(r1, g1, b1, 1), CreateColor(r2, g2, b2, 1), "ARTWORK")
        end

        local function marker(parentFrame, width, height)
            local edge = parentFrame:CreateTexture(nil, "OVERLAY", nil, 1)
            edge:SetSize(width, height)
            paint(edge, colors[style.markerOuter])
            local center = parentFrame:CreateTexture(nil, "OVERLAY", nil, 2)
            center:SetPoint("TOPLEFT", edge, "TOPLEFT", 1, -1)
            center:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT", -1, 1)
            paint(center, colors[style.markerInner])
            return edge
        end
        local planeMarker = marker(plane, style.markerSize, style.markerSize)
        local hueMarker = marker(hueBar, style.markerSize / 2, style.hueHeight + 4)

        local function changeHSV()
            local r, g, b = fromHSV(hue, saturation, brightness)
            update({ r = r, g = g, b = b, a = draft.a }, true)
        end
        trackPointer(plane, function(x, y)
            if not draft then return end
            saturation, brightness = x, y
            changeHSV()
        end)
        trackPointer(hueBar, function(x)
            if not draft then return end
            hue = x
            changeHSV()
        end)

        local function caption(text, width, relativeTo, point, x, y)
            local widget = context:CreateLabel(body, {
                text = text, width = width, height = style.captionHeight, style = "secondary", colors = options.colors,
            })
            widget:SetPoint("TOPLEFT", relativeTo, point, x, y)
            return widget
        end

        local fields = {}
        local function commit(field)
            if not draft then return end
            local text = field.box:GetValue()
            if text == field.displayed then return end
            local nextColor
            if field.channel == "hex" then
                nextColor = parseHex(text, alpha, draft.a)
            else
                local value = tonumber(text:match("^%s*(%d+)%s*$"))
                if value and value <= 255 then
                    nextColor = copy(draft)
                    nextColor[field.channel] = value / 255
                end
            end
            if nextColor then update(nextColor) else field.box:SetValue(field.displayed) end
        end
        local rowEnd
        for index, channel in ipairs({ "r", "g", "b", "hex" }) do
            local field = { channel = channel }
            local width = channel == "hex" and hexWidth or rgbWidth
            local heading = caption(channel == "hex" and style.hexText or channel:upper(), width,
                hueBar, "BOTTOMLEFT", (index - 1) * (rgbWidth + gap), -gap)
            field.box = context:CreateEditBox(body, {
                width = width, height = style.fieldHeight, colors = options.colors, media = options.media,
                onEnter = function() commit(field) end,
                onEscape = function() picker:Cancel() end,
                onFocusLost = function(_, reason)
                    if reason == nil and dialog:IsVisible() then commit(field) end
                end,
            })
            field.box:SetPoint("TOPLEFT", heading, "BOTTOMLEFT")
            fields[#fields + 1] = field
            rowEnd = rowEnd or field.box
        end
        finishInput = function()
            for _, field in ipairs(fields) do commit(field) end
        end

        local opacity
        if alpha then
            opacity = context:CreateSlider(body, {
                width = bodyWidth, height = style.opacityHeight, text = style.opacityText,
                min = 0, max = 1, step = 0, decimalPrecision = 3, colors = options.colors, media = options.media,
                onValueChanged = function(_, value)
                    if not draft then return end
                    local nextColor = copy(draft)
                    nextColor.a = value
                    update(nextColor, true)
                end,
            })
            opacity:SetPoint("TOPLEFT", rowEnd, "BOTTOMLEFT", 0, -gap)
            rowEnd = opacity
        end

        local previewWidth = (bodyWidth - gap) / 2
        local first = caption(style.originalText, previewWidth, rowEnd, "BOTTOMLEFT", 0, -gap)
        local second = caption(style.currentText, previewWidth, rowEnd, "BOTTOMLEFT", previewWidth + gap, -gap)
        local originalSample, firstInk = sample(body, light, dark)
        local currentSample, currentInk = sample(body, light, dark)
        originalInk = firstInk
        originalSample:SetSize(previewWidth, style.previewHeight)
        currentSample:SetSize(previewWidth, style.previewHeight)
        originalSample:SetPoint("TOPLEFT", first, "BOTTOMLEFT")
        currentSample:SetPoint("TOPLEFT", second, "BOTTOMLEFT")
        if options.movable ~= false then
            originalSample:SetMouseClickEnabled(true)
            currentSample:SetMouseClickEnabled(true)
        end

        local presetTitle = caption(style.presetsText, bodyWidth, originalSample, "BOTTOMLEFT", 0, -gap)
        local buttons = {}
        local currentPlaneHeight = planeHeight
        local function createPreset(index)
            local button = context:CreateIconButton(body, {
                width = presetSize, height = presetSize, icon = false, style = style.presetButton,
                colors = options.colors, media = options.media, onClick = function() choosePreset(index) end,
            })
            local surface, ink = sample(button, light, dark)
            local padding = style.presetInset
            surface:SetPoint("TOPLEFT", button, "TOPLEFT", padding, -padding)
            surface:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -padding, padding)
            local markerFrame = CreateFrame("Frame", nil, button)
            markerFrame:SetSize(8, 8)
            markerFrame:SetPoint("TOPRIGHT")
            local background = markerFrame:CreateTexture(nil, "BACKGROUND")
            background:SetAllPoints()
            paint(background, colors[style.markerOuter])
            lib.SettingsGlyph(markerFrame, style.editableGlyph)(colors[style.markerInner])
            return { button = button, surface = surface, ink = ink, marker = markerFrame,
                tooltip = context:CreateTooltip(button, { hover = true, width = style.presetTooltipWidth }) }
        end

        local function selectSwatches()
            for index = 1, #presets + #classes do
                local entry = presets[index] or classes[index - #presets]
                local color
                if draft then color = presetColor(entry) end
                local button = buttons[index].button
                local selected = color ~= nil and same(draft, color)
                if selected ~= button:IsSelected() then button:SetSelected(selected) end
            end
        end

        layoutPresets = function()
            local count = #presets + #classes
            local rows = math.ceil(count / columns)
            local height = rows > 0 and gap + style.captionHeight + rows * presetSize + (rows - 1) * presetSpacing or 0
            currentPlaneHeight = math.max(style.minPlaneHeight, planeHeight - height)
            dialog:SetHeight(dialogHeight + currentPlaneHeight - planeHeight + height)
            plane:SetHeight(currentPlaneHeight)
            presetTitle:SetShown(count > 0)
            local stride = presetSize + presetSpacing
            for index = 1, count do
                local entry = presets[index] or classes[index - #presets]
                local item = buttons[index] or createPreset(index)
                buttons[index] = item
                item.button:SetPoint("TOPLEFT", presetTitle, "BOTTOMLEFT",
                    ((index - 1) % columns) * stride, -math.floor((index - 1) / columns) * stride)
                item.marker:SetShown(entry.editable == true)
                item.surface:SetShown(entry.color ~= nil)
                if entry.color then paint(item.ink, entry.color) end
                local summary = entry.color and toHex(entry.color, alpha and entry.color.a ~= nil)
                    or style.emptyPresetText
                if alpha and preserveAlpha and entry.color and entry.color.a == nil then
                    summary = summary .. "\n" .. style.preserveAlphaText
                end
                if entry.editable then summary = summary .. "\n" .. style.savePresetText end
                item.tooltip:SetContent(entry.label, summary)
                item.button:Show()
            end
            for index = count + 1, #buttons do buttons[index].button:Hide() end
            if draft then refresh() end
        end

        refresh = function()
            base:SetColorTexture(fromHSV(hue, 1, 1))
            planeMarker:SetPoint("CENTER", plane, "BOTTOMLEFT", bodyWidth * saturation, currentPlaneHeight * brightness)
            hueMarker:SetPoint("CENTER", hueBar, "LEFT", bodyWidth * hue, 0)
            paint(currentInk, draft)
            for _, field in ipairs(fields) do
                field.displayed = field.channel == "hex" and toHex(draft, alpha) or tostring(byte(draft[field.channel]))
                field.box:SetValue(field.displayed)
            end
            if opacity then opacity:SetValue(draft.a) end
            selectSwatches()
        end
        layoutPresets()
    end

    function picker.GetColor() return copy(committed) end
    function picker.IsOpen() return draft ~= nil end

    function picker.GetPresets() return readPresets(presets) end

    function picker.SetPresets(_, entries)
        local nextPresets = readPresets(entries == nil and defaultPresets or entries)
        if not nextPresets then return false end
        presets = nextPresets
        if layoutPresets then layoutPresets() end
        return true
    end

    function picker.Open(button)
        if draft or not button:IsEnabled() or not button:IsVisible() or InCombatLockdown() then return false end
        if not dialog then createDialog() end
        original, draft = committed, copy(committed)
        hue, saturation, brightness = toHSV(draft, 0)
        paint(originalInk, original)
        refresh()
        dialog:Show()
        if dialog:IsShown() then return true end
        original, draft = nil, nil
        return false
    end

    function picker.Cancel()
        return draft ~= nil and dialog:Dismiss("cancel")
    end

    function picker.SetColor(button, color, notify)
        local nextColor = normalize(color, alpha)
        if not nextColor then return false end
        button:Cancel()
        if same(committed, nextColor) then return false end
        committed = nextColor
        paint(swatchInk, committed)
        if notify and onColorChanged then onColorChanged(button, copy(committed)) end
        return true
    end

    local function refreshEnabled(button)
        swatch:SetAlpha(button:IsEnabled() and 1 or style.disabledSwatchAlpha)
        if not button:IsEnabled() then button:Cancel() end
    end
    picker:HookScript("OnEnable", refreshEnabled)
    picker:HookScript("OnDisable", refreshEnabled)
    paint(swatchInk, committed)
    refreshEnabled(picker)
    return picker
end
