local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function isKnownFile(path)
    local ok, known = pcall(C_UIFileAsset.IsKnownFile, path)
    return ok and known
end

local function knownAsset(path)
    if type(path) == "string" and path ~= "" then
        if isKnownFile(path) then return path end
        -- Blizzard and LibSharedMedia also use extensionless paths for shipped textures.
        if not path:match("%.[^\\/]+$") and isKnownFile(path .. ".blp") then return path .. ".blp" end
    elseif type(path) == "number" and path > 0 and path % 1 == 0 and isKnownFile(path) then
        return path
    end
end

local function outlineFlags(flags, outline)
    if not outline or flags:find("OUTLINE", 1, true) then return flags end
    return flags == "" and outline or flags .. "," .. outline
end

local function fontTooltipPosition(popup, row, width, gap, overrides)
    local scale = popup:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local rowScale = row:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local left, right = popup:GetLeft(), popup:GetRight()
    local rowLeft, rowRight = row:GetLeft(), row:GetRight()
    local position = { point = "TOPLEFT", relativeTo = row, relativePoint = "TOPRIGHT", x = gap, y = 0 }
    if left and right and rowLeft and rowRight then
        left, right = left * scale, right * scale
        local leftSpace = left - (UIParent:GetLeft() or 0) - gap
        local rightSpace = (UIParent:GetRight() or UIParent:GetWidth()) - right - gap
        if width > rightSpace and (width <= leftSpace or leftSpace > rightSpace) then
            position.point, position.relativePoint = "TOPRIGHT", "TOPLEFT"
            position.x = left - rowLeft * rowScale - gap
        else
            position.x = right - rowRight * rowScale + gap
        end
    end
    for key, value in pairs(overrides or {}) do position[key] = value end
    return position
end

local function createFontTooltipHover(context, popup, options, style)
    local tooltip, sample, timer, hovered
    local text = options.fontPreviewTooltipText or style.fontPreviewTooltipText
    text = text:gsub("\r\n?", "\n")
    local first, second = text:match("^([^\n]*)\n?([^\n]*)$")
    assert(first and text ~= "", "Font preview tooltip requires one or two lines")
    local size = options.fontPreviewTooltipSize or style.fontPreviewTooltipSize
    local delay = options.fontPreviewTooltipDelay or style.fontPreviewTooltipDelay
    local maxWidth = options.fontPreviewTooltipWidth
    assert(size > 0 and delay >= 0 and (not maxWidth or maxWidth > 0),
        "Invalid font preview tooltip dimensions or delay")
    local tooltipOptions = { colors = options.colors, media = options.media, wrap = false }
    local tooltipStyle, colors = lib.SettingsStyle(context, "tooltip", tooltipOptions)

    local function hide(row)
        if row and row ~= hovered then return end
        hovered = nil
        if timer then
            timer:Cancel()
            timer = nil
        end
        if tooltip then tooltip:HideTooltip() end
    end

    local function show(row, font)
        if hovered ~= row or not popup:IsVisible() or not row:IsVisible() or not row:IsMouseOver() then return end
        if not tooltip then
            tooltip = context:CreateTooltip(popup, tooltipOptions)
            sample = tooltip.content:CreateFontString(nil, "OVERLAY", tooltipStyle.bodyFont)
            sample:SetPoint("TOPLEFT")
            sample:SetJustifyH("LEFT")
            sample:SetJustifyV("TOP")
            sample:SetWordWrap(false)
            sample:SetMaxLines(2)
            local ink = colors[tooltipStyle.body]
            sample:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
        end
        local ok, applied = pcall(sample.SetFont, sample, font, size, "")
        if not ok or not applied then return end
        local measured, width = pcall(function()
            return math.max(sample:GetUnboundedStringWidthForText(first), sample:GetUnboundedStringWidthForText(second))
        end)
        if not measured or width <= 0 then return end

        sample:SetText(text)
        local available = UIParent:GetWidth()
        local padding = 2 * tooltipStyle.padding
        local fitted = math.min(math.ceil(width) + padding, maxWidth or available, available)
        if fitted <= padding then return end
        sample:SetWidth(fitted - padding)
        tooltip:SetWidth(fitted)
        local lineCount = second == "" and 1 or 2
        tooltip:SetContentHeight(math.max(lineCount * size, sample:GetStringHeight()))
        tooltip:ShowTooltip(fontTooltipPosition(popup, row, fitted,
            style.fontPreviewTooltipGap, options.fontPreviewTooltipPosition))
    end

    local function enter(row, font)
        hide()
        if not font then return end
        hovered = row
        if delay == 0 then
            show(row, font)
        else
            local scheduled
            scheduled = C_Timer.NewTimer(delay, function()
                if timer ~= scheduled then return end
                timer = nil
                show(row, font)
            end)
            timer = scheduled
        end
    end

    return enter, hide
end

local function createRowPreview(row, style, colors, multiSelect, createPlayButton, fontPreviewInLabel)
    local label = row.label
    local nativeFont, nativeSize, nativeFlags = label:GetFont()
    local nativeFontObject = label:GetFontObject()
    local previewFontObject = fontPreviewInLabel and style.previewFontTemplate and _G[style.previewFontTemplate]
        or nativeFontObject
    nativeFlags = nativeFlags or ""
    local left, right = { label:GetPoint(1) }, { label:GetPoint(2) }
    local inset = style.previewInset
    local texture, panel, borderPath, edgeSize
    local appliedPath, appliedEdge
    local play, hasSound, sound, playSound
    local specimen, specimenReady

    local function resetFont(region, height, flags)
        local ok, applied = pcall(region.SetFont, region, nativeFont, height, flags)
        if ok and applied then return true end
        local r, g, b, a = region:GetTextColor()
        local restored = pcall(region.SetFontObject, region, nativeFontObject)
        if not restored or not region:GetFont() then return false end
        region:SetFontHeight(height)
        region:SetTextColor(r, g, b, a)
        return true
    end

    -- Adapted from OUS2 OpenMediaDropdown: reset the font object, apply the file, then write the name.
    local function populateFontName(font, height, flags, text)
        local r, g, b, a = label:GetTextColor()
        local initialized = pcall(label.SetFontObject, label, previewFontObject)
        local ok
        if initialized and font then
            ok = pcall(label.SetFont, label, font, height, flags)
        end

        -- OUS2 falls back on a thrown assignment, not a false return. Also guard a missing font before SetText.
        local activeFont = initialized and ok ~= false and label:GetFont() or nil
        if not activeFont then
            local path = style.previewFontFallback or nativeFont
            pcall(label.SetFont, label, path, height, flags)
            activeFont = label:GetFont()
        end
        if activeFont then row:SetLabel(text) else label:ClearText() end
        label:SetTextColor(r, g, b, a)
    end

    local function layout()
        if not play and not panel and not specimen then return end
        local rowWidth, rowHeight = row:GetSize()
        local checkWidth = multiSelect and style.checkSize or 0
        local playWidth = math.min(style.previewButtonWidth, (rowWidth - checkWidth - 2 * inset) / 2)
        local playHeight = math.min(style.previewButtonHeight, rowHeight - 2 * inset)
        local showPlay = hasSound and playWidth > 0 and playHeight > 0
        local playOnRight = showPlay and style.previewButtonSide == "RIGHT"
        label:SetPoint(unpack(left, 1, 5))
        label:SetPoint(unpack(right, 1, 5))
        if play then
            play:SetShown(showPlay == true)
            if showPlay then
                play:SetSize(playWidth, playHeight)
                if playOnRight then
                    label:SetPoint("RIGHT", play, "LEFT", -inset, 0)
                else
                    label:SetPoint("LEFT", play, "RIGHT", inset, 0)
                end
            end
        end
        local rightTarget, rightPoint = row, "RIGHT"
        local remainingWidth = rowWidth - checkWidth - (showPlay and playWidth + inset or 0)
        if playOnRight then rightTarget, rightPoint = play, "LEFT" end
        local width = math.min(style.previewWidth, (rowWidth - (showPlay and playWidth + inset or 0)) / 3)
        local height = rowHeight - 2 * inset
        local edge = math.min(edgeSize or 0, (width - 1) / 2, (height - 1) / 2)
        if panel then
            local showBorder = borderPath ~= nil and edge >= 1
            if showBorder then
                panel:SetPoint("RIGHT", rightTarget, rightPoint, -inset, 0)
                panel:SetSize(width, height)
                if appliedPath ~= borderPath or appliedEdge ~= edge then
                    local backdrop = { edgeFile = borderPath, edgeSize = edge, tileEdge = true }
                    showBorder = pcall(panel.SetBackdrop, panel, backdrop)
                    if showBorder then appliedPath, appliedEdge = borderPath, edge end
                end
                if showBorder then
                    label:SetPoint("RIGHT", panel, "LEFT", -inset, 0)
                    rightTarget, rightPoint = panel, "LEFT"
                    remainingWidth = remainingWidth - width - inset
                end
            end
            panel:SetShown(showBorder)
        end
        if specimen then
            local sampleWidth = math.min(style.previewFontSampleWidth, remainingWidth / 4)
            local showSpecimen = specimenReady and sampleWidth > 0
            specimen:SetShown(showSpecimen)
            if showSpecimen then
                specimen:SetWidth(sampleWidth)
                specimen:SetPoint("RIGHT", rightTarget, rightPoint, -inset, 0)
                label:SetPoint("RIGHT", specimen, "LEFT", -inset, 0)
            end
        end
    end

    row:HookScript("OnSizeChanged", layout)
    return function(font, size, texturePath, border, edge, wantsSound, soundAsset, soundPlayer, text)
        hasSound, sound, playSound = wantsSound, soundAsset, soundPlayer
        if hasSound and not play then
            play = createPlayButton(row, function() return sound, playSound end)
            local side = style.previewButtonSide
            local offset = side == "RIGHT" and -inset or inset + (multiSelect and style.checkSize or 0)
            play:SetPoint(side, row, side, offset, 0)
        end
        if play then play:SetEnabled(sound ~= nil and row:IsEnabled()) end
        if texturePath and not texture then
            texture = row:CreateTexture(nil, "BACKGROUND", nil, 1)
            local textureInset = multiSelect and (style.checkSize + inset) or inset
            texture:SetPoint("TOPLEFT", row, "TOPLEFT", textureInset, -inset)
            texture:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -inset, inset)
        end
        if texture then
            texture:SetTexture(texturePath)
            texture:SetAlpha(row:IsEnabled() and style.previewOpacity or style.disabledPreviewOpacity)
            texture:SetShown(texturePath ~= nil)
        end
        local flags = texturePath and outlineFlags(nativeFlags, style.previewOutline) or nativeFlags
        local previewFlags = style.previewFontFlags or flags
        local height = nativeSize
        if font or size then
            height = math.max(1, math.min(size or style.previewFontSize or nativeSize, row:GetHeight()))
        end
        if fontPreviewInLabel then
            populateFontName(font, height, previewFlags, text)
        else
            resetFont(label, height, flags)
        end
        if font and not fontPreviewInLabel and not specimen then
            specimen = row:CreateFontString(nil, "OVERLAY")
            specimen:SetJustifyH("CENTER")
            specimen:SetWordWrap(false)
        end
        specimenReady = false
        if specimen then
            local initialized = resetFont(specimen, height, flags)
            if initialized and font then
                specimen:SetText(style.previewFontSample)
                local ok, applied = pcall(specimen.SetFont, specimen, font, height, previewFlags)
                -- Width can reject an empty sample. Positive metrics do not prove that pixels were drawn.
                if ok and applied then
                    local measured, width = pcall(specimen.GetUnboundedStringWidthForText,
                        specimen, style.previewFontSample)
                    specimenReady = measured and width > 0
                end
                if not specimenReady then resetFont(specimen, height, flags) end
            end
            local ink = colors[row:IsEnabled() and style.previewFontInk or style.previewDisabledFontInk]
            specimen:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
        end

        if border and not panel then
            panel = CreateFrame("Frame", nil, row, "BackdropTemplate")
            panel:SetPoint("RIGHT", row, "RIGHT", -inset, 0)
            local fill = panel:CreateTexture(nil, "BACKGROUND", nil, -1)
            fill:SetAllPoints()
            local ink = colors[style.previewPanel]
            fill:SetColorTexture(ink.r, ink.g, ink.b, ink.a or 1)
        end
        borderPath, edgeSize = border, edge
        layout()
    end
end

local openPopups = {}

function lib.DismissDropdownPopups(root)
    for popup, owner in pairs(openPopups) do
        if not root or lib.IsFrameWithin(owner, root) then popup:Hide() end
    end
end

local function getPopupOwner(button)
    local owner = button
    local parent = owner:GetParent()
    while parent and parent ~= UIParent and parent:GetParent() do
        owner, parent = parent, parent:GetParent()
    end
    return owner
end

local function highestFrameLevel(frame, strata)
    if not frame:IsVisible() then return 0 end
    local level, frameStrata = frame:GetFrameLevel(), frame:GetFrameStrata()
    if (issecretvalue and (issecretvalue(level) or issecretvalue(frameStrata))) or frameStrata ~= strata then
        level = 0
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        level = math.max(level, highestFrameLevel(child, strata))
    end
    return level
end

function lib.contextMethods.CreateDropdown(context, parent, options)
    options = options or {}
    local style, colors, corner = lib.SettingsStyle(context, "dropdown", options)
    style.rowHeight = options.rowHeight or style.rowHeight
    style.previewFontSize = options.previewFontSize or style.previewFontSize
    style.previewFontFlags = options.previewFontFlags or style.previewFontFlags
    style.previewEdgeSize = options.previewEdgeSize or style.previewEdgeSize
    style.previewWidth = options.previewWidth or style.previewWidth
    style.previewButtonWidth = options.previewButtonWidth or style.previewButtonWidth
    style.previewButtonHeight = options.previewButtonHeight or style.previewButtonHeight
    style.previewButtonSide = options.previewButtonSide or style.previewButtonSide
    local soundPreview = options.soundPreview == true
    local soundChannel = options.soundChannel or "Master"
    if soundPreview then
        assert(style.previewButtonSide == "LEFT" or style.previewButtonSide == "RIGHT", "Invalid Play button side")
    end
    local entries, byValue, rows = {}, {}, {}
    local previews = {}
    local value, button, popup, scroll
    local hoverFontTooltip, hideFontTooltip
    local onValueChanged = options.onValueChanged
    local multiSelect = options.multiSelect == true
    local fontPreviewInLabel = options.fontPreviewInLabel == true
    local selected = {}
    local soundHandle

    local function playKit(id)
        return PlaySound(id)
    end

    local function stopPreview()
        local handle = soundHandle
        soundHandle = nil
        if handle and StopSound then pcall(StopSound, handle) end
    end

    local function createPlayButton(row, getSound)
        local play = context:CreateButton(row, {
            width = style.previewButtonWidth, height = style.previewButtonHeight,
            colors = options.colors, media = options.media,
            style = { cornerRadius = style.previewButtonRadius, glyph = style.previewButtonGlyph,
                states = style.previewButtonStates },
            onClick = function()
                local asset, playSound = getSound()
                if not asset or not row:IsEnabled() or not row:IsVisible() or not popup:IsShown() then return end
                stopPreview()
                local ok, played, handle = pcall(playSound, asset, soundChannel)
                if ok and played and type(handle) == "number" and handle > 0 then soundHandle = handle end
            end,
        })
        play:SetPropagateMouseClicks(false)
        return play
    end

    local function previewAsset(key, explicit)
        if explicit ~= nil then return knownAsset(context:ResolveMedia(key, explicit)) end
    end

    local function getSelectedValues()
        local values = {}
        for _, entry in ipairs(entries) do
            if selected[entry.value] then values[#values + 1] = entry.value end
        end
        return values
    end

    local function summary()
        local values = getSelectedValues()
        local labels = {}
        for index, id in ipairs(values) do labels[index] = byValue[id].label end
        local fallback = #labels == 0 and style.emptySummary
            or #labels == 1 and labels[1] or style.selectionCountFormat:format(#labels)
        if options.formatSummary then return options.formatSummary(values, labels) or fallback end
        return fallback
    end

    local function close()
        if popup then popup:Hide() end
    end

    local function refresh()
        local entry = byValue[value]
        button:SetLabel(multiSelect and summary() or entry and entry.label or options.placeholder or style.placeholder)
        for index, row in ipairs(rows) do
            local item = entries[index]
            if multiSelect then
                row:SetValue(item ~= nil and selected[item.value] == true)
            else
                row:SetSelected(item ~= nil and item.value == value)
            end
        end
    end

    local function selectionChanged(notify)
        refresh()
        if notify and onValueChanged then onValueChanged(button, getSelectedValues()) end
        return true
    end

    local function setSelected(_, id, checked, notify)
        assert(type(checked) == "boolean", "Dropdown selection state must be boolean")
        local entry = byValue[id]
        if not entry or entry.disabled or (selected[id] == true) == checked then return false end
        selected[id] = checked or nil
        return selectionChanged(notify)
    end

    local function setSelectedValues(_, values, notify)
        assert(type(values) == "table", "Dropdown selected values must be a list")
        local nextSelected = {}
        for _, id in ipairs(values) do
            local entry = byValue[id]
            if entry and not entry.disabled then nextSelected[id] = true end
        end
        for _, entry in ipairs(entries) do
            if selected[entry.value] ~= nextSelected[entry.value] then
                selected = nextSelected
                return selectionChanged(notify)
            end
        end
        return false
    end

    local function choose(nextValue, notify)
        if nextValue ~= nil and (not byValue[nextValue] or byValue[nextValue].disabled) then return false end
        if value == nextValue then return false end
        value = nextValue
        refresh()
        if notify and onValueChanged then onValueChanged(button, value) end
        return true
    end

    local function ensurePopup(popupParent)
        if popup then return end
        popup = CreateFrame("Frame", nil, popupParent)
        popup:SetClampedToScreen(true)
        popup:EnableMouse(true)
        popup:EnableKeyboard(true)
        popup:Hide()
        lib.SettingsSurface(popup, corner, style.radius, style.borderWidth,
            colors[style.background], colors[style.border])
        local scrollOptions = { hideWhenFits = true, scrollStep = style.rowHeight }
        for key, setting in pairs(options.scroll or {}) do scrollOptions[key] = setting end
        scroll = context:CreateScrollContainer(popup, scrollOptions)
        scroll:SetPoint("TOPLEFT", popup, "TOPLEFT", style.padding, -style.padding)
        scroll:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -style.padding, style.padding)
        if options.fontPreviewTooltip == true then
            hoverFontTooltip, hideFontTooltip = createFontTooltipHover(context, popup, options, style)
            scroll.viewport:HookScript("OnMouseWheel", function() hideFontTooltip() end)
            scroll.viewport:HookScript("OnVerticalScroll", function() hideFontTooltip() end)
        end

        popup:SetScript("OnEvent", function(self, event)
            if event == "PLAYER_REGEN_DISABLED" or (not self:IsMouseOver() and not button:IsMouseOver()) then
                close()
            end
        end)
        popup:SetScript("OnHide", function(self)
            openPopups[self] = nil
            if hideFontTooltip then hideFontTooltip() end
            stopPreview()
            self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
            self:UnregisterEvent("PLAYER_REGEN_DISABLED")
        end)
        popup:SetScript("OnKeyDown", function(self, key)
            if key == "ESCAPE" and not InCombatLockdown() then
                self:SetPropagateKeyboardInput(false)
                close()
            end
        end)
    end

    local function open()
        -- The popup owns Escape through restricted keyboard APIs. Native menu hooks are unnecessary here.
        if not button:IsVisible() or not button:IsEnabled() or InCombatLockdown() then return end
        if options.onOpen then options.onOpen(button) end
        if #entries == 0 or not button:IsVisible() or not button:IsEnabled() or InCombatLockdown() then return end
        local owner = getPopupOwner(button)
        -- Use the top-level owner so the popup escapes nested scroll viewports but stays with its dialog.
        local popupParent = (owner:IsObjectType("ScrollFrame") or owner:DoesClipChildren()) and UIParent or owner
        ensurePopup(popupParent)
        if popup:GetParent() ~= popupParent then popup:SetParent(popupParent) end
        local strata = button:GetFrameStrata()
        popup:SetFrameStrata(strata)
        popup:SetFrameLevel(highestFrameLevel(owner, strata) + 1)
        popup:SetScale(UIParent:GetEffectiveScale() / popupParent:GetEffectiveScale())
        local focus = GetCurrentKeyBoardFocus()
        if focus and focus.ClearFocus then focus:ClearFocus() end
        local scale = button:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local screenHeight = UIParent:GetHeight()
        local below = (button:GetBottom() or 0) * scale - style.gap
        local above = screenHeight - (button:GetTop() or 0) * scale - style.gap
        local fullHeight = #entries * style.rowHeight + 2 * style.padding
        local desired = math.min(options.popupHeight or style.popupHeight, fullHeight)
        local opensDown = desired <= below or below >= above
        local available = opensDown and below or above
        local height = math.min(desired, math.max(style.rowHeight + 2 * style.padding, available))
        local width = math.min(UIParent:GetWidth(), (options.popupWidth or button:GetWidth()) * scale)
        popup:ClearAllPoints()
        if opensDown then
            popup:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -style.gap)
        else
            popup:SetPoint("BOTTOMLEFT", button, "TOPLEFT", 0, style.gap)
        end
        popup:SetSize(width, height)

        if fontPreviewInLabel then
            for _, row in ipairs(rows) do row:Hide() end
        end
        for index, entry in ipairs(entries) do
            local row = rows[index]
            local reused = row ~= nil
            if not row then
                local slot = index
                if multiSelect then
                    row = context:CreateCheckbox(scroll.content, {
                        height = style.rowHeight, size = style.checkSize,
                        style = { font = fontPreviewInLabel and style.previewFontTemplate or style.rowFont },
                        deferLabel = fontPreviewInLabel,
                        colors = options.colors, media = options.media,
                        onValueChanged = function(_, checked)
                            local item = entries[slot]
                            if item then setSelected(button, item.value, checked, true) end
                        end,
                    })
                else
                    row = context:CreateButton(scroll.content, {
                        height = style.rowHeight,
                        style = { textAlign = "LEFT", cornerRadius = style.rowRadius,
                            font = fontPreviewInLabel and style.previewFontTemplate or nil },
                        deferLabel = fontPreviewInLabel,
                        onClick = function()
                            local item = entries[slot]
                            if item then
                                close()
                                choose(item.value, true)
                            end
                        end,
                    })
                end
                if hoverFontTooltip then
                    row:HookScript("OnEnter", function()
                        local item = entries[slot]
                        hoverFontTooltip(row, item and previewAsset("dropdownFont", item.font))
                    end)
                    row:HookScript("OnLeave", hideFontTooltip)
                    row:HookScript("OnHide", hideFontTooltip)
                end
                rows[index] = row
            end
            if not reused or fontPreviewInLabel then
                local inset = multiSelect and style.rowInset or 0
                if fontPreviewInLabel then row:ClearAllPoints() end
                row:SetPoint("TOPLEFT", scroll.content, "TOPLEFT", inset, -(index - 1) * style.rowHeight)
                row:SetPoint("TOPRIGHT", scroll.content, "TOPRIGHT", -inset, -(index - 1) * style.rowHeight)
            end
            if not fontPreviewInLabel then row:SetLabel(entry.label) end
            row:SetEnabled(not entry.disabled)
            local font
            if fontPreviewInLabel and entry.font ~= nil then
                local resolvedFont = context:ResolveMedia("dropdownFont", entry.font)
                if type(resolvedFont) == "string" or type(resolvedFont) == "number" then font = resolvedFont end
            else
                font = previewAsset("dropdownFont", entry.font)
            end
            local texture = previewAsset("dropdownStatusbar", entry.texture)
                or previewAsset("dropdownBackground", entry.background)
            local border = previewAsset("dropdownBorder", entry.border)
            local wantsSound = soundPreview and (entry.soundKit ~= nil
                or (entry.sound ~= nil and entry.sound ~= false))
            local sound, soundPlayer
            if wantsSound then
                local kit = entry.soundKit
                if kit == nil then
                    local path = context:ResolveMedia("dropdownSound", entry.sound)
                    if PlaySoundFile and (type(path) == "string" or type(path) == "number") and isKnownFile(path) then
                        sound, soundPlayer = path, PlaySoundFile
                    end
                elseif PlaySound and type(kit) == "number" and kit > 0 and kit % 1 == 0 then
                    sound, soundPlayer = kit, playKit
                end
            end
            if (fontPreviewInLabel or font or texture or border or entry.fontSize or wantsSound)
                and not previews[index] then
                previews[index] = createRowPreview(row, style, colors, multiSelect,
                    createPlayButton, fontPreviewInLabel)
            end
            if previews[index] then
                previews[index](font, entry.fontSize, texture, border, entry.edgeSize or style.previewEdgeSize,
                    wantsSound, sound, soundPlayer, entry.label)
            end
            row:Show()
        end
        for index = #entries + 1, #rows do rows[index]:Hide() end
        refresh()
        scroll:SetContentHeight(#entries * style.rowHeight)
        popup:SetPropagateKeyboardInput(true)
        popup:RegisterEvent("GLOBAL_MOUSE_DOWN")
        popup:RegisterEvent("PLAYER_REGEN_DISABLED")
        openPopups[popup] = button
        popup:Show()
        local first = byValue[value]
        if multiSelect then first = byValue[getSelectedValues()[1]] end
        scroll:SetScroll(first and (first.index - 1) * style.rowHeight or 0)
    end

    button = context:CreateButton(parent, {
        width = options.width or style.width,
        height = options.height or style.height,
        enabled = options.enabled,
        style = { textAlign = "LEFT", textRightInset = style.arrowSpace },
        colors = options.colors,
        media = options.media,
        onClick = function()
            if popup and popup:IsShown() then close() else open() end
        end,
    })
    local arrow = CreateFrame("Frame", nil, button)
    arrow:SetSize(style.arrowSize, style.arrowSize)
    arrow:SetPoint("RIGHT", button, "RIGHT", -style.padding, 0)
    local drawArrow = lib.SettingsGlyph(arrow, style.arrow)
    local function refreshArrow()
        drawArrow(colors[button:IsEnabled() and style.arrowColor or style.disabledArrow])
    end
    button:HookScript("OnEnable", refreshArrow)
    button:HookScript("OnDisable", function() close(); refreshArrow() end)
    button:HookScript("OnHide", close)
    button:HookScript("OnSizeChanged", close)
    refreshArrow()

    if multiSelect then
        button.GetValue, button.SetValue = getSelectedValues, setSelectedValues
        button.GetSelectedValues, button.SetSelectedValues = getSelectedValues, setSelectedValues
        button.SetSelected = setSelected
    else
        function button.GetValue() return value end
        function button.SetValue(_, nextValue, notify) return choose(nextValue, notify) end
    end
    function button.SetEntries(_, list)
        local nextEntries, lookup = {}, {}
        for index, item in ipairs(list) do
            local kind = type(item.value)
            assert((kind == "string" or kind == "boolean" or kind == "number") and item.value == item.value,
                "Dropdown values must be strings, numbers, or booleans")
            assert(not lookup[item.value], "Duplicate dropdown value: " .. tostring(item.value))
            local entry = { index = index, value = item.value, label = item.label or tostring(item.value),
                disabled = item.disabled == true, font = item.font, fontSize = item.fontSize,
                texture = item.texture, background = item.background, border = item.border, edgeSize = item.edgeSize,
                sound = item.sound, soundKit = item.soundKit }
            nextEntries[index], lookup[item.value] = entry, entry
        end
        close()
        entries, byValue = nextEntries, lookup
        if multiSelect then
            for id in pairs(selected) do
                if not byValue[id] or byValue[id].disabled then selected[id] = nil end
            end
        elseif not byValue[value] or byValue[value].disabled then
            value = nil
        end
        refresh()
    end

    button:SetEntries(options.entries or {})
    if multiSelect then
        button:SetSelectedValues(options.selectedValues or {})
    else
        button:SetValue(options.value)
    end
    return button
end
