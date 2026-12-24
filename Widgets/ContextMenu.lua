local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local openMenus = setmetatable({}, { __mode = "kv" })
local openOwners = {}

function lib.DismissContextMenus(root)
    for menu, owners in pairs(openOwners) do
        if not root or lib.IsFrameWithin(owners[1], root) or lib.IsFrameWithin(owners[2], root) then
            menu:Dismiss()
        end
    end
end

local function isInPinnedWindow(frame)
    while frame do
        if frame.windowControls and frame:IsPinned() then return true end
        frame = frame:GetParent()
    end
    return false
end

local function readEntries(entries)
    assert(type(entries) == "table", "ContextMenu entries must be an array")
    local list, ids = {}, {}
    for key in pairs(entries) do
        assert(type(key) == "number" and key >= 1 and key <= #entries and key % 1 == 0,
            "ContextMenu entries must be an array")
    end
    for index = 1, #entries do
        local entry = entries[index]
        assert(type(entry) == "table", "Invalid context menu entry")
        local kind, id = entry.type or "action", entry.id
        assert(kind == "action" or kind == "heading" or kind == "separator", "Invalid context menu entry type")
        if kind == "action" or id ~= nil then
            assert(type(id) == "string" and id ~= "" and not ids[id],
                "Context menu IDs must be unique nonempty strings")
            ids[id] = true
        end
        assert(kind == "separator" or type(entry.label) == "string", "Context menu entries require a label")
        assert(entry.onClick == nil or type(entry.onClick) == "function", "Invalid context menu action")
        list[index] = {
            type = kind, id = id, label = entry.label,
            enabled = entry.enabled ~= false, checked = entry.checked == true,
            icon = entry.icon, iconKey = entry.iconKey, onClick = entry.onClick,
        }
    end
    return list
end

local function place(popup, anchor, width, height, minHeight, gap, margin)
    local left, right, bottom, top
    local scale = UIParent:GetEffectiveScale()
    local rootLeft, rootBottom = UIParent:GetLeft() or 0, UIParent:GetBottom() or 0
    if anchor then
        local anchorScale = anchor:GetEffectiveScale() / scale
        left, right, bottom, top = anchor:GetLeft(), anchor:GetRight(), anchor:GetBottom(), anchor:GetTop()
        if not (left and right and bottom and top) then return false end
        left, right = left * anchorScale - rootLeft, right * anchorScale - rootLeft
        bottom, top = bottom * anchorScale - rootBottom, top * anchorScale - rootBottom
    else
        local x, y = GetCursorPosition()
        left, bottom = x / scale - rootLeft, y / scale - rootBottom
        right, top = left, bottom
    end

    local screenWidth, screenHeight = UIParent:GetSize()
    local maxRight, maxTop = screenWidth - margin, screenHeight - margin
    if maxRight <= margin or maxTop <= margin then return false end
    width = math.min(width, maxRight - margin)
    height = math.min(height, maxTop - margin)
    local below, above = bottom - gap - margin, maxTop - top - gap
    local down = height <= below or below >= above
    height = math.min(height, math.max(minHeight, down and below or above))
    local x = left + width <= maxRight and left or right - width
    local y = down and bottom - gap or top + gap + height
    popup:SetSize(width, height)
    popup:ClearAllPoints()
    popup:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", math.max(margin, math.min(x, maxRight - width)),
        math.max(height + margin, math.min(y, maxTop)))
    return true
end

function lib.contextMethods.CreateContextMenu(context, parent, options)
    options = options or {}
    parent = parent or UIParent
    local style, colors, corner = lib.SettingsStyle(context, "contextMenu", options)
    local width, rowHeight = options.width or style.width, options.rowHeight or style.rowHeight
    local spacing, maxHeight = options.spacing or style.spacing, options.maxHeight or style.maxHeight
    local iconSize = options.iconSize or style.iconSize
    local iconWidth, iconHeight = options.iconWidth or iconSize, options.iconHeight or iconSize
    assert(width > 0 and rowHeight > 0 and spacing >= 0 and maxHeight > 2 * style.padding
        and iconWidth > 0 and iconHeight > 0, "Invalid context menu dimensions")
    local entries = readEntries(options.entries or {})
    local menu, popup, scroll = {}, nil, nil
    local rows = { action = {}, separator = {}, heading = {} }
    local anchor

    local function usable(frame)
        return frame:IsVisible() and (not frame.IsEnabled or frame:IsEnabled())
    end

    function menu.IsOpen() return popup ~= nil and popup:IsShown() end

    function menu.Dismiss()
        if not menu:IsOpen() then return false end
        popup:Hide()
        return true
    end

    function menu.SetEntries(_, nextEntries)
        local list = readEntries(nextEntries)
        menu:Dismiss()
        entries = list
    end

    local function ensurePopup()
        if popup then return end
        -- Like the Dropdown popup, this sibling of the owner escapes scroll clipping.
        popup = CreateFrame("Frame", nil, UIParent)
        popup:SetFrameStrata("FULLSCREEN_DIALOG")
        popup:SetClampedToScreen(true)
        popup:EnableMouse(true)
        popup:Hide()
        lib.SettingsSurface(popup, corner, style.radius, style.borderWidth,
            colors[style.background], colors[style.border])
        scroll = context:CreateScrollContainer(popup, {
            hideWhenFits = true, scrollStep = rowHeight + spacing, scrollBar = style.scrollBar,
        })
        scroll:SetPoint("TOPLEFT", popup, "TOPLEFT", style.padding, -style.padding)
        scroll:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -style.padding, style.padding)
        popup:SetScript("OnEvent", function(self, event)
            if event == "PLAYER_REGEN_DISABLED" or not self:IsMouseOver() then menu:Dismiss() end
        end)
        popup:SetScript("OnKeyDown", function(self, key)
            if InCombatLockdown() then return end
            self:SetPropagateKeyboardInput(key ~= "ESCAPE")
            if key == "ESCAPE" then menu:Dismiss() end
        end)
        popup:SetScript("OnHide", function(self)
            if openMenus[context] == menu then openMenus[context] = nil end
            openOwners[menu] = nil
            anchor = nil
            self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
            self:UnregisterEvent("PLAYER_REGEN_DISABLED")
        end)
    end

    local function createAction()
        local row = { height = rowHeight }
        local button = context:CreateButton(scroll.content, {
            height = rowHeight, iconWidth = iconWidth, iconHeight = iconHeight, iconPlacement = "LEFT",
            style = style.button, colors = options.colors, media = options.media,
            onClick = function()
                local entry = row.entry
                if not menu:IsOpen() or not row.widget:IsVisible() or not entry.enabled then return end
                if not usable(parent) or (anchor and not usable(anchor)) or InCombatLockdown() then
                    menu:Dismiss()
                    return
                end
                menu:Dismiss()
                local action = entry.onClick or options.onSelect
                if action then action(menu, entry.id) end
            end,
        })
        local mark = CreateFrame("Frame", nil, button)
        mark:SetPoint("RIGHT", button, "RIGHT", -style.checkInset, 0)
        mark:SetSize(style.checkSize, style.checkSize)
        row.widget, row.drawCheck = button, lib.SettingsGlyph(mark, style.check)
        return row
    end

    local function createRow(kind)
        if kind == "action" then return createAction() end
        if kind == "heading" then
            return { height = style.headingHeight, widget = context:CreateLabel(scroll.content, {
                style = style.headingStyle, color = style.headingColor, colors = options.colors,
            }) }
        end
        return { height = style.separatorHeight, widget = context:CreateSeparator(scroll.content, {
            style = style.separator, colors = options.colors,
        }) }
    end

    local function layout()
        local count, y = { action = 0, heading = 0, separator = 0 }, 0
        for _, entry in ipairs(entries) do
            local kind = entry.type
            local index = count[kind] + 1
            count[kind] = index
            local row = rows[kind][index] or createRow(kind)
            rows[kind][index] = row
            local widget = row.widget
            if kind == "action" then
                row.entry = entry
                local icon = entry.icon
                if entry.iconKey then icon = context:ResolveMedia(entry.iconKey, icon) end
                widget:SetIcon(icon)
                widget:SetLabel(entry.label)
                widget:SetEnabled(entry.enabled)
                widget:SetSelected(entry.checked)
                widget.label:SetPoint("RIGHT", widget, "RIGHT", -style.checkSize - 2 * style.checkInset, 0)
                local checkInk = colors[entry.enabled and style.checkColor or style.disabledCheckColor]
                row.drawCheck(entry.checked and checkInk or nil)
            elseif kind == "heading" then
                widget:SetText(entry.label)
            end
            widget:SetPoint("TOPLEFT", scroll.content, "TOPLEFT", 0, -y)
            widget:SetPoint("TOPRIGHT", scroll.content, "TOPRIGHT", 0, -y)
            widget:SetHeight(row.height)
            widget:Show()
            y = y + row.height + spacing
        end
        for kind, pool in pairs(rows) do
            for index = count[kind] + 1, #pool do pool[index].widget:Hide() end
        end
        return y - spacing
    end

    local function watch(frame)
        frame:HookScript("OnHide", function()
            if anchor == frame or frame == parent then menu:Dismiss() end
        end)
        if frame:HasScript("OnDisable") then
            frame:HookScript("OnDisable", function()
                if anchor == frame or frame == parent then menu:Dismiss() end
            end)
        end
    end

    local watched = setmetatable({ [parent] = true }, { __mode = "k" })
    watch(parent)
    function menu.Open(_, relativeTo)
        if #entries == 0 or not usable(parent) or InCombatLockdown() or (relativeTo and not usable(relativeTo)) then
            return false
        end
        local focus = GetCurrentKeyBoardFocus()
        if focus and focus.ClearFocus then focus:ClearFocus() end
        if #entries == 0 or not usable(parent) or InCombatLockdown() or (relativeTo and not usable(relativeTo)) then
            return false
        end
        menu:Dismiss()
        ensurePopup()
        local contentHeight = layout()
        local height = math.min(maxHeight, contentHeight + 2 * style.padding)
        local minHeight = rowHeight + 2 * style.padding
        if not place(popup, relativeTo, width, height, minHeight, style.gap, style.screenMargin) then
            return false
        end
        scroll:SetContentHeight(contentHeight)
        scroll:SetScroll(0)
        local previous = openMenus[context]
        if previous then previous:Dismiss() end
        if relativeTo and not watched[relativeTo] then
            watch(relativeTo)
            watched[relativeTo] = true
        end
        openMenus[context], anchor = menu, relativeTo
        openOwners[menu] = { parent, relativeTo }
        local pinned = isInPinnedWindow(parent) or isInPinnedWindow(relativeTo)
        popup:SetFrameStrata(pinned and "FULLSCREEN" or "FULLSCREEN_DIALOG")
        popup:SetFrameLevel(math.max(popup:GetFrameLevel(), parent:GetFrameLevel() + 1))
        popup:EnableKeyboard(true)
        popup:SetPropagateKeyboardInput(true)
        popup:RegisterEvent("GLOBAL_MOUSE_DOWN")
        popup:RegisterEvent("PLAYER_REGEN_DISABLED")
        popup:Show()
        return true
    end
    return menu
end
