local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function isPublic(value)
    return not issecretvalue or not issecretvalue(value)
end

local function isNumber(value)
    return isPublic(value) and type(value) == "number" and value > -math.huge and value < math.huge
end

local function validID(value)
    if isNumber(value) and value > 0 and value <= 2147483647 and value % 1 == 0 then return value end
end

local function parseItem(value)
    if not isPublic(value) then return end
    if type(value) ~= "string" then
        local id = validID(value)
        return id, id
    end
    local link = value:match("^|c%x%x%x%x%x%x%x%x(.*)|r$") or value:match("^|cn[%w_]+:(.*)|r$") or value
    local payload = link:match("^|H(item:[%d:%-]+)|h%[[^|\r\n]*%]|h$") or link
    local digits, fields = payload:match("^item:(%d+)([%d:%-]*)$")
    if not digits or (fields ~= "" and fields:sub(1, 1) ~= ":") then return end
    local id = validID(tonumber(digits))
    if id then return id, payload end
end

local function knownTexture(asset)
    if not isPublic(asset) then return end
    if (validID(asset) or (type(asset) == "string" and asset ~= "")) and C_UIFileAsset.IsKnownFile(asset) then
        return asset
    end
end

local counterAnchors = {
    TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}

local function formatRemaining(seconds)
    if seconds >= 3600 then return ("%.0fh"):format(math.ceil(seconds / 3600)) end
    if seconds >= 60 then return ("%.0fm"):format(math.ceil(seconds / 60)) end
    return ("%.0f"):format(math.ceil(seconds))
end

local function applyFont(label, path, size, flags)
    local ok, applied = pcall(label.SetFont, label, path, size, flags)
    return ok and applied
end

function lib.contextMethods:CreateItemSpellIcon(parent, options)
    options = options or {}
    local style, colors = lib.SettingsStyle(self, "itemSpellIcon", options)
    local media = options.media or {}
    local button, artwork = lib.CreateIconButton(self, parent, {
        width = options.width or options.size or style.width or style.size,
        height = options.height or options.size or style.height or style.size,
        icon = false, enabled = options.enabled, selected = options.selected,
        style = style.button, colors = options.colors, media = media,
    })
    local kind, id, identifier, pending
    local texture, nativeTexture, itemQuality, ready
    local count, cooldown
    local qualityBorder, wantsTooltip = options.qualityBorder == true, options.tooltip == true
    local highlighted = options.highlighted == true

    local edges = {}
    for index = 1, 4 do
        edges[index] = button:CreateTexture(nil, "ARTWORK", nil, -1)
        edges[index]:Hide()
    end
    local top, bottom, left, right = unpack(edges)
    local function layout(_, width, height)
        local inset = math.min(style.inset, math.max(0, (math.min(width, height) - 1) / 2))
        local iconWidth = options.iconWidth or options.iconSize or style.iconWidth or style.iconSize or width
        local iconHeight = options.iconHeight or options.iconSize or style.iconHeight or style.iconSize or height
        artwork:SetSize(math.max(1, math.min(iconWidth, width - 2 * inset)),
            math.max(1, math.min(iconHeight, height - 2 * inset)))
        local edge = math.min(style.qualityBorderWidth, inset)
        top:SetPoint("BOTTOMLEFT", artwork, "TOPLEFT", -edge, 0)
        top:SetPoint("BOTTOMRIGHT", artwork, "TOPRIGHT", edge, 0)
        top:SetHeight(edge)
        bottom:SetPoint("TOPLEFT", artwork, "BOTTOMLEFT", -edge, 0)
        bottom:SetPoint("TOPRIGHT", artwork, "BOTTOMRIGHT", edge, 0)
        bottom:SetHeight(edge)
        left:SetPoint("TOPRIGHT", artwork, "TOPLEFT")
        left:SetPoint("BOTTOMRIGHT", artwork, "BOTTOMLEFT")
        left:SetWidth(edge)
        right:SetPoint("TOPLEFT", artwork, "TOPRIGHT")
        right:SetPoint("BOTTOMLEFT", artwork, "BOTTOMRIGHT")
        right:SetWidth(edge)
    end
    button:HookScript("OnSizeChanged", layout)
    layout(button, button:GetSize())

    local glow = button:CreateTexture(nil, "ARTWORK", nil, 1)
    glow:SetAllPoints(artwork)
    local glowColor = colors[style.highlightColor]
    glow:SetColorTexture(glowColor.r, glowColor.g, glowColor.b, style.highlightAlpha)

    local function updateAppearance()
        local enabled = button:IsEnabled()
        glow:SetShown(enabled and highlighted)
        if count then
            local color = colors[enabled and style.countColor or style.countDisabledColor]
            count:SetTextColor(color.r, color.g, color.b, color.a or 1)
        end
        local r, g, b
        if qualityBorder and itemQuality and itemQuality >= 0 then r, g, b = C_Item.GetItemQualityColor(itemQuality) end
        for _, edge in ipairs(edges) do
            edge:SetShown(not not r)
            if r then edge:SetColorTexture(r, g, b, style.qualityBorderAlpha) end
        end
    end

    local function hideTooltip()
        if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
    end

    local function showTooltip()
        if not wantsTooltip or not ready or not button:IsEnabled() or not button:IsVisible() then return end
        GameTooltip:SetOwner(button, style.tooltipAnchor)
        local ok
        if kind == "spell" then
            ok = pcall(GameTooltip.SetSpellByID, GameTooltip, id)
        elseif type(identifier) == "string" then
            ok = pcall(GameTooltip.SetHyperlink, GameTooltip, identifier)
        else
            ok = pcall(GameTooltip.SetItemByID, GameTooltip, id)
        end
        if ok then GameTooltip:Show() else hideTooltip() end
    end

    button:HookScript("OnEnter", showTooltip)
    button:HookScript("OnLeave", hideTooltip)
    button:HookScript("OnHide", hideTooltip)
    button:HookScript("OnEnable", updateAppearance)
    button:HookScript("OnDisable", hideTooltip)
    button:HookScript("OnDisable", updateAppearance)

    local function renderTexture()
        local override = self:ResolveMedia("itemSpellTexture", texture)
        local fallback = self:ResolveMedia("itemSpellPlaceholder", media.itemSpellPlaceholder)
        button:SetIcon(knownTexture(override) or knownTexture(nativeTexture) or knownTexture(fallback)
            or lib:GetTheme().media.itemSpellPlaceholder)
    end

    local function readSource()
        nativeTexture, itemQuality, ready = nil, nil, false
        if kind == "item" and id then
            nativeTexture = C_Item.GetItemIconByID(id)
            if C_Item.IsItemDataCachedByID(id) then
                local ok, name, _, quality, _, _, _, _, _, _, cachedTexture = pcall(C_Item.GetItemInfo, identifier)
                if ok then
                    itemQuality, ready = quality, name ~= nil
                    nativeTexture = nativeTexture or cachedTexture
                end
            end
        elseif kind == "spell" and id then
            ready = C_Spell.DoesSpellExist(id)
            if ready then nativeTexture = C_Spell.GetSpellTexture(id) end
        end
        renderTexture()
        updateAppearance()
    end

    local function stopRequest()
        if not pending then return end
        pending = nil
        button:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
    end

    button:SetScript("OnEvent", function(_, _, loadedID, success)
        if not pending or loadedID ~= pending then return end
        stopRequest()
        -- Re-read the current identifier so another link for the same ID keeps its own data.
        if success then
            readSource()
            if button:IsMouseOver() and not GameTooltip:IsShown() then showTooltip() end
        end
    end)

    local function setSource(nextKind, nextID, nextIdentifier)
        hideTooltip()
        kind, id, identifier = nextKind, nextID, nextIdentifier
        if id and kind == "item" and not C_Item.DoesItemExistByID(id) then id = nil end
        if kind ~= "item" or pending ~= id then stopRequest() end
        readSource()
        if kind == "item" and id and not ready and not pending and not C_Item.IsItemDataCachedByID(id) then
            pending = id
            button:RegisterEvent("ITEM_DATA_LOAD_RESULT")
            C_Item.RequestLoadItemDataByID(id)
        end
    end

    function button.SetItem(_, item)
        local itemID, itemIdentifier = parseItem(item)
        setSource("item", itemID, itemIdentifier)
    end

    function button.SetSpell(_, spell)
        local spellID = validID(spell)
        setSource("spell", spellID, spellID)
    end

    function button.GetSource() return kind, identifier end

    function button.SetTexture(_, value)
        if not isPublic(value) then return end
        texture = value
        renderTexture()
    end

    function button.SetQualityBorder(_, value)
        qualityBorder = value == true
        updateAppearance()
    end

    function button.SetHighlighted(_, value)
        highlighted = value == true
        updateAppearance()
    end

    function button.SetDesaturated(_, value) artwork:SetDesaturated(value == true) end

    function button.SetTooltipEnabled(_, value)
        wantsTooltip = value == true
        if not wantsTooltip then hideTooltip() end
    end

    function button.SetCount(_, value)
        if isNumber(value) and value >= 1 then
            if not count then
                local overlay = CreateFrame("Frame", nil, button)
                overlay:SetAllPoints(artwork)
                overlay:SetFrameLevel(button:GetFrameLevel() + 3)
                count = overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                if _G[style.countFont] then count:SetFontObject(style.countFont) end
                count:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", -style.countInset, style.countInset)
            end
            if count:GetFont() then
                count:SetText(("%d"):format(math.min(math.floor(value), 2147483647)))
                count:Show()
            end
            updateAppearance()
        elseif count then
            count:Hide()
        end
    end

    local defaultText = lib:GetTheme().itemSpellIcon.cooldownText
    local textSettings = {}
    for key, value in pairs(defaultText) do textSettings[key] = value end
    for key, value in pairs(style.cooldownText) do textSettings[key] = value end
    local counter, nativeFont, counterTimer
    local counterGeneration = 0
    local drawSwipe = options.cooldownSwipe ~= false

    local function stopCounter()
        counterGeneration = counterGeneration + 1
        if counterTimer then
            counterTimer:Cancel()
            counterTimer = nil
        end
        if counter then counter:Hide() end
    end

    local function refreshCounter()
        stopCounter()
        if not textSettings.enabled or not cooldown or not cooldown:IsShown() or not button:IsVisible() then return end
        -- Use the native frame's start and duration in milliseconds for the supplied timer.
        local start, duration = cooldown:GetCooldownTimes()
        if not isNumber(start) or not isNumber(duration) or duration <= 0 then return end
        local finish = (start + duration) / 1000
        start = start / 1000
        if not isNumber(finish) or finish <= GetTime() then return end

        if not counter then
            local overlay = CreateFrame("Frame", nil, button)
            overlay:SetAllPoints(artwork)
            overlay:SetFrameLevel(button:GetFrameLevel() + 2)
            counter = overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            nativeFont = counter:GetFontObject()
        end
        local anchor = counterAnchors[textSettings.anchor] and textSettings.anchor or defaultText.anchor
        counter:ClearAllPoints()
        counter:SetPoint(anchor, artwork, anchor, textSettings.offsetX, textSettings.offsetY)
        local fallback = _G[textSettings.fontObject] or nativeFont
        counter:SetFontObject(fallback)
        local fallbackPath = counter:GetFont()
        local font = self:ResolveMedia("itemSpellCooldownFont", textSettings.font) or fallbackPath
        if not applyFont(counter, font, textSettings.fontSize, textSettings.fontFlags) then
            counter:SetFontObject(fallback)
            if font ~= fallbackPath
                and not applyFont(counter, fallbackPath, textSettings.fontSize, textSettings.fontFlags) then
                counter:SetFontObject(fallback)
            end
        end
        local color = textSettings.color
        local ink = type(color) == "string" and colors[color] or color
        if type(ink) ~= "table" then ink = defaultText.color end
        counter:SetTextColor(ink.r, ink.g, ink.b, (ink.a or 1) * textSettings.opacity)
        if not counter:GetFont() then return end

        local generation = counterGeneration
        local function tick()
            if generation ~= counterGeneration then return end
            counterTimer = nil
            local now = GetTime()
            local remaining = finish - now
            if remaining <= 0 or not button:IsVisible() then stopCounter(); return end
            if now < start then
                counter:Hide()
                counterTimer = C_Timer.NewTimer(start - now, tick)
                return
            end
            local formatter = textSettings.format
            local label
            if type(formatter) == "function" then
                local ok, result = pcall(formatter, remaining, button)
                if ok and isPublic(result) and type(result) == "string" then label = result end
            end
            if generation ~= counterGeneration then return end
            counter:SetText(label or formatRemaining(remaining))
            counter:Show()
            local interval = type(formatter) == "function" and 0.1 or 1
            counterTimer = C_Timer.NewTimer(math.min(remaining, interval), tick)
        end
        tick()
    end

    function button.SetCooldownText(_, settings)
        if type(settings) == "table" then
            for key, value in pairs(settings) do textSettings[key] = value end
        elseif type(settings) == "boolean" then
            textSettings.enabled = settings
        end
        refreshCounter()
    end

    function button.SetCooldownSwipe(_, value)
        drawSwipe = value == true
        if cooldown then cooldown:SetDrawSwipe(drawSwipe) end
    end

    button:HookScript("OnHide", stopCounter)
    button:HookScript("OnShow", refreshCounter)

    function button.ClearCooldown()
        stopCounter()
        if cooldown then cooldown:Clear(); cooldown:Hide() end
    end

    function button.SetCooldown(_, startTime, duration, modRate)
        -- Addon code cannot pass secret numbers to this native API.
        if not isNumber(startTime) or not isNumber(duration) or not isPublic(modRate) then return false end
        if modRate == nil then modRate = 1 end
        if not isNumber(modRate) or startTime < 0 or duration < 0 or modRate <= 0 then return false end
        if duration == 0 then button:ClearCooldown(); return true end
        if not cooldown then
            cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
            cooldown:ClearAllPoints()
            cooldown:SetAllPoints(artwork)
            cooldown:SetFrameLevel(button:GetFrameLevel() + 1)
            cooldown:EnableMouse(false)
            cooldown:SetDrawEdge(false)
            cooldown:SetDrawBling(false)
            cooldown:SetDrawSwipe(drawSwipe)
            cooldown:SetHideCountdownNumbers(true)
            local color = colors[style.cooldownColor]
            cooldown:SetSwipeColor(color.r, color.g, color.b, style.cooldownAlpha)
        end
        cooldown:SetCooldown(startTime, duration, modRate)
        cooldown:Show()
        refreshCounter()
        return true
    end

    if options.onClick then
        button:SetScript("OnClick", function(_, mouseButton)
            if button:IsEnabled() then options.onClick(button, mouseButton, kind, identifier) end
        end)
    end
    if isPublic(options.texture) then texture = options.texture end
    if isPublic(options.item) and options.item ~= nil then button:SetItem(options.item)
    elseif isPublic(options.spell) and options.spell ~= nil then button:SetSpell(options.spell)
    else renderTexture() end
    button:SetDesaturated(options.desaturated)
    button:SetCount(options.count)
    button:SetCooldownText(options.cooldownText)
    updateAppearance()
    return button
end
