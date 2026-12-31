local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local shown = {}
local keyboard

local function usesKeyboard(entry)
    return entry and (entry.modal or entry.escape)
end

local function updateKeyboard()
    if not usesKeyboard(shown[#shown]) or InCombatLockdown() then
        if keyboard then keyboard:Hide() end
        return
    end

    if not keyboard then
        -- Only one frame handles Escape, even when several dialogs are displayed.
        keyboard = CreateFrame("Frame", nil, UIParent)
        keyboard:SetFrameStrata("FULLSCREEN")
        keyboard:Hide()
        keyboard:EnableKeyboard(true)
        keyboard:SetScript("OnKeyDown", function(self, key)
            if InCombatLockdown() then return end
            local active = shown[#shown]
            if not active then return end
            local escape = key == "ESCAPE" and active.escape
            self:SetPropagateKeyboardInput(not (escape or active.modal))
            if escape then active.dialog:Dismiss("escape") end
        end)
        keyboard:SetScript("OnEvent", function(self)
            self:Hide()
            local affected = {}
            for index = #shown, 1, -1 do
                if usesKeyboard(shown[index]) then affected[#affected + 1] = shown[index].dialog end
            end
            for _, dialog in ipairs(affected) do dialog:Dismiss("combat") end
        end)
        keyboard:SetScript("OnShow", function(self) self:RegisterEvent("PLAYER_REGEN_DISABLED") end)
        keyboard:SetScript("OnHide", function(self) self:UnregisterEvent("PLAYER_REGEN_DISABLED") end)
    end
    if not keyboard:IsShown() then
        keyboard:SetPropagateKeyboardInput(true)
        keyboard:Show()
    end
end

function lib.contextMethods.CreateDialog(context, parent, options)
    options = options or {}
    parent = parent or UIParent
    local style, colors = lib.SettingsStyle(context, "dialog", options)
    local actions = options.actions or {}
    local modal, escape = options.modal == true, options.closeOnEscape ~= false
    local group = CreateFrame("Frame", nil, UIParent)
    group:SetAllPoints(UIParent)
    group:SetFrameStrata("FULLSCREEN_DIALOG")

    local host
    if modal then
        -- Keep the dialog independently showable while its full-screen input host is hidden.
        host = CreateFrame("Frame", nil, group)
        host:SetAllPoints(group)
        host:SetFrameLevel(group:GetFrameLevel() + 1)
        local ink = colors[style.modalShade]
        local shade = host:CreateTexture(nil, "BACKGROUND")
        shade:SetAllPoints()
        shade:SetColorTexture(ink.r, ink.g, ink.b, ink.a or 1)
        host:SetScript("OnMouseWheel", function() end)
        host:EnableMouse(false)
        host:EnableMouseWheel(false)
        host:Hide()
    end

    local position = options.position or { relativeTo = parent }
    local dialog = context:CreateWindow({
        parent = group,
        position = {
            point = position.point,
            relativeTo = position.relativeTo or parent,
            relativePoint = position.relativePoint,
            x = position.x,
            y = position.y,
        },
        title = options.title,
        width = options.width or style.width,
        height = options.height or style.height,
        headerHeight = style.headerHeight,
        footerHeight = #actions > 0 and style.footerHeight or 0,
        padding = style.padding,
        closeButton = options.closeButton,
        closeIcon = options.closeIcon,
        closeIconSize = options.closeIconSize,
        closeOnEscape = false,
        emblem = false,
        movable = options.movable ~= false,
    })
    dialog:SetFrameStrata("FULLSCREEN_DIALOG")
    dialog:SetFrameLevel((host or group):GetFrameLevel() + 1)

    -- Expose the modal host for input diagnostics without requiring an internal parent layout.
    function dialog.GetModalHost() return host end

    local layout = dialog.content
    local message = layout:CreateFontString(nil, "OVERLAY", style.messageFont)
    local textColor = colors[style.messageColor]
    message:SetTextColor(textColor.r, textColor.g, textColor.b, textColor.a or 1)
    message:SetJustifyH("LEFT")
    message:SetPoint("TOPLEFT")
    message:SetPoint("TOPRIGHT")
    local content = CreateFrame("Frame", nil, layout)
    dialog.content = content
    function dialog.SetMessage(_, text)
        local hasMessage = text ~= nil and text ~= ""
        message:SetText(text or "")
        message:SetShown(hasMessage)
        content:ClearAllPoints()
        content:SetPoint("TOPLEFT", hasMessage and message or layout,
            hasMessage and "BOTTOMLEFT" or "TOPLEFT", 0, hasMessage and -style.messageGap or 0)
        content:SetPoint("BOTTOMRIGHT", layout, "BOTTOMRIGHT")
    end
    dialog:SetMessage(options.message)

    local serial, reason, actionID = 0, nil, nil
    function dialog:Dismiss(why, id)
        if not self:IsShown() then return false end
        reason, actionID = why or "dismiss", id
        self:Hide()
        return true
    end

    dialog.actions = {}
    local previous
    for index = #actions, 1, -1 do
        local action = actions[index]
        local button = context:CreateButton(dialog.footer, {
            text = action.text,
            width = action.width or style.actionWidth,
            height = action.height or style.actionHeight,
            enabled = action.enabled,
            onClick = function()
                local visit = serial
                if action.onClick then action.onClick(dialog) end
                if action.close ~= false and serial == visit then dialog:Dismiss("action", action.id or index) end
            end,
        })
        button:SetPoint("RIGHT", previous or dialog.footer, previous and "LEFT" or "RIGHT",
            previous and -style.actionGap or 0, 0)
        dialog.actions[index] = button
        previous = button
    end
    if dialog.closeButton then
        dialog.closeButton:SetScript("OnClick", function() dialog:Dismiss("close") end)
    end

    local entry = { dialog = dialog, modal = modal, escape = escape }
    local active, savedFocus = false, nil
    dialog:HookScript("OnShow", function()
        if not parent:IsVisible() or (usesKeyboard(entry) and InCombatLockdown()) then
            dialog:Hide()
            return
        end
        serial, active = serial + 1, true
        shown[#shown + 1] = entry
        if modal then
            lib.DismissDropdownPopups()
            lib.DismissContextMenus()
            lib.DismissWindowControlTooltips()
        end
        group:Raise()
        dialog:Raise()
        if modal then
            savedFocus = GetCurrentKeyBoardFocus()
            if savedFocus and savedFocus.ClearFocus then savedFocus:ClearFocus() end
            host:EnableMouse(true)
            host:EnableMouseWheel(true)
            host:Show()
        end
        updateKeyboard()
    end)
    dialog:HookScript("OnHide", function()
        if not active then return end
        local wasTop = shown[#shown] == entry
        active = false
        for index = #shown, 1, -1 do
            if shown[index] == entry then table.remove(shown, index); break end
        end
        if modal then
            host:EnableMouse(false)
            host:EnableMouseWheel(false)
            host:Hide()
            if wasTop and not InCombatLockdown() and savedFocus and savedFocus.SetFocus
                and savedFocus:IsVisible() and (not savedFocus.IsEnabled or savedFocus:IsEnabled())
                and not GetCurrentKeyBoardFocus() then
                savedFocus:SetFocus()
            end
            savedFocus = nil
        end
        updateKeyboard()
        local dismissed, id = reason or "hide", actionID
        reason, actionID = nil, nil
        if options.onDismiss then options.onDismiss(dialog, dismissed, id) end
    end)
    parent:HookScript("OnHide", function() dialog:Dismiss("owner") end)
    return dialog
end
