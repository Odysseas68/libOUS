local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function readEntries(entries)
    assert(type(entries) == "table", "DualListSelector entries must be an array")
    local count, list, lookup = #entries, {}, {}
    for key in pairs(entries) do
        assert(type(key) == "number" and key >= 1 and key <= count and key % 1 == 0,
            "DualListSelector entries must be an array")
    end
    for index = 1, count do
        local entry = entries[index]
        assert(type(entry) == "table" and type(entry.label) == "string", "Dual-list entries require a label")
        local id = entry.id
        local validID = type(id) == "string" and id ~= ""
            or type(id) == "number" and id > -math.huge and id < math.huge
        assert(validID and not lookup[id], "Dual-list IDs must be unique nonempty strings or finite numbers")
        local row = { id = id, cells = { text = entry.label }, icon = entry.icon, iconKey = entry.iconKey,
            enabled = entry.enabled ~= false and entry.locked ~= true }
        list[index], lookup[id] = row, row
    end
    return list, lookup
end

local function membership(ids)
    local result = {}
    for _, id in ipairs(ids) do result[id] = true end
    return result
end

local function visibleTitle(title, count, includeCount)
    return includeCount and ("%s (%d)"):format(title, count) or title
end

function lib.contextMethods.CreateDualListSelector(context, parent, options)
    options = options or {}
    local style = lib.SettingsStyle(context, "dualListSelector", options)
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)
    local entries, byID = {}, {}
    local selected, selectedSet = {}, {}
    local available, chosen, availableTitle, chosenTitle
    local availableRows, chosenRows = {}, {}
    local controls = {}
    local reorder = options.reorder == true
    local onValueChanged = options.onValueChanged
    local counts = options.showCounts
    if counts == nil then counts = style.showCounts end

    function frame.GetSelectedIDs()
        local ids = {}
        for index, id in ipairs(selected) do ids[index] = id end
        return ids
    end

    local function canSwap(order, index, neighbor, marks)
        local id, other = order[index], order[neighbor]
        return id and other and marks[id] and not marks[other] and byID[id].enabled and byID[other].enabled
    end

    local function canReorder(direction, marks)
        for index = 1, #selected do
            if canSwap(selected, index, index + direction, marks) then return true end
        end
        return false
    end

    local function hasEligible(rows)
        for _, row in ipairs(rows) do if row.enabled then return true end end
        return false
    end

    local function refreshButtons()
        local left, right = available:GetSelection(), chosen:GetSelection()
        controls.add:SetEnabled(#left > 0)
        controls.remove:SetEnabled(#right > 0)
        controls.addAll:SetEnabled(hasEligible(availableRows))
        controls.removeAll:SetEnabled(hasEligible(chosenRows))
        if reorder then
            local marks = membership(right)
            controls.up:SetEnabled(canReorder(-1, marks))
            controls.down:SetEnabled(canReorder(1, marks))
        end
    end

    local function refreshLists()
        availableRows, chosenRows = {}, {}
        for _, row in ipairs(entries) do
            if not selectedSet[row.id] then availableRows[#availableRows + 1] = row end
        end
        for _, id in ipairs(selected) do chosenRows[#chosenRows + 1] = byID[id] end
        available:SetRows(availableRows)
        chosen:SetRows(chosenRows)
        availableTitle:SetText(visibleTitle(options.availableTitle or style.availableTitle, #availableRows, counts))
        chosenTitle:SetText(visibleTitle(options.selectedTitle or style.selectedTitle, #chosenRows, counts))
        refreshButtons()
    end

    local function notifyChange(notify)
        if notify and onValueChanged then onValueChanged(frame, frame:GetSelectedIDs()) end
    end

    local function apply(ids)
        local nextIDs, nextSet = {}, {}
        for _, id in ipairs(ids) do
            if byID[id] and not nextSet[id] then
                nextIDs[#nextIDs + 1], nextSet[id] = id, true
            end
        end
        local changed = #nextIDs ~= #selected
        if not changed then
            for index, id in ipairs(nextIDs) do
                if id ~= selected[index] then changed = true; break end
            end
        end
        selected, selectedSet = nextIDs, nextSet
        return changed
    end

    function frame.SetSelectedIDs(_, ids, notify)
        assert(type(ids) == "table", "DualListSelector selected IDs must be an array")
        if not apply(ids) then return false end
        refreshLists()
        notifyChange(notify)
        return true
    end

    function frame.SetEntries(_, nextEntries, notify)
        entries, byID = readEntries(nextEntries)
        local changed = apply(selected)
        refreshLists()
        if changed then notifyChange(notify) end
        return changed
    end

    local function transfer(toSelected, ids)
        local moved = {}
        for _, id in ipairs(ids) do
            local row = byID[id]
            if row and row.enabled and (selectedSet[id] == true) ~= toSelected then moved[#moved + 1] = id end
        end
        if #moved == 0 then return end

        local result = {}
        local removed = not toSelected and membership(moved) or {}
        for _, id in ipairs(selected) do
            if not removed[id] then result[#result + 1] = id end
        end
        if toSelected then
            for _, id in ipairs(moved) do result[#result + 1] = id end
        end
        apply(result)
        refreshLists()
        local destination = toSelected and chosen or available
        destination:SetSelection(moved)
        destination:ScrollToRow(moved[1])
        refreshButtons()
        notifyChange(true)
    end

    local function transferAll(toSelected)
        local ids = {}
        for _, row in ipairs(toSelected and availableRows or chosenRows) do ids[#ids + 1] = row.id end
        transfer(toSelected, ids)
    end

    local function move(direction)
        local ids = frame:GetSelectedIDs()
        local highlights = chosen:GetSelection()
        local marks = membership(highlights)
        local first, last = 2, #ids
        if direction == 1 then first, last = #ids - 1, 1 end
        for index = first, last, -direction do
            local neighbor = index + direction
            if canSwap(ids, index, neighbor, marks) then ids[index], ids[neighbor] = ids[neighbor], ids[index] end
        end
        if not apply(ids) then return end
        refreshLists()
        chosen:ScrollToRow(highlights[1])
        notifyChange(true)
    end

    local function createList(toSelected)
        local doubleClick
        if options.doubleClickTransfer == true then
            doubleClick = function(_, id) transfer(toSelected, {id}) end
        end
        return context:CreateDataTable(frame, {
            headers = false, multiSelect = options.multiSelect == true, style = style.list,
            colors = options.colors, media = options.media,
            emptyText = toSelected and (options.availableEmptyText or style.availableEmptyText)
                or (options.selectedEmptyText or style.selectedEmptyText),
            onSelectionChanged = refreshButtons,
            onDoubleClick = doubleClick,
        })
    end
    available, chosen = createList(true), createList(false)
    availableTitle = context:CreateLabel(frame, { style = style.titleStyle, colors = options.colors })
    chosenTitle = context:CreateLabel(frame, { style = style.titleStyle, colors = options.colors })

    local order = { "add", "addAll", "remove", "removeAll" }
    local actions = {
        add = function() transfer(true, available:GetSelection()) end,
        addAll = function() transferAll(true) end,
        remove = function() transfer(false, chosen:GetSelection()) end,
        removeAll = function() transferAll(false) end,
        up = function() move(-1) end,
        down = function() move(1) end,
    }
    if reorder then order[#order + 1], order[#order + 2] = "up", "down" end
    for _, key in ipairs(order) do
        local buttonStyle = {}
        for field, value in pairs(style.button or {}) do buttonStyle[field] = value end
        buttonStyle.glyph = style.arrows[key]
        controls[key] = context:CreateIconButton(frame, {
            icon = false, style = buttonStyle, colors = options.colors, media = options.media,
            tooltip = { body = style.actionText[key] }, onClick = actions[key],
        })
    end

    local function layout(_, width, height)
        local titleHeight = math.min(style.titleHeight, math.max(1, height / 3))
        local listHeight = math.max(1, height - titleHeight)
        local gap = math.min(style.gap, width / 8)
        local buttonGap = math.min(style.buttonGap, listHeight / (2 * #order))
        local size = math.max(1, math.min(style.buttonSize, width / 4,
            (listHeight - (#order - 1) * buttonGap) / #order))
        local listWidth = math.max(1, (width - size - 2 * gap) / 2)
        availableTitle:SetSize(listWidth, titleHeight)
        chosenTitle:SetSize(listWidth, titleHeight)
        availableTitle:SetPoint("TOPLEFT", frame)
        chosenTitle:SetPoint("TOPRIGHT", frame)
        available:SetSize(listWidth, listHeight)
        chosen:SetSize(listWidth, listHeight)
        available:SetPoint("TOPLEFT", availableTitle, "BOTTOMLEFT")
        chosen:SetPoint("TOPRIGHT", chosenTitle, "BOTTOMRIGHT")
        local y = -titleHeight - (listHeight - #order * size - (#order - 1) * buttonGap) / 2
        for _, key in ipairs(order) do
            local button = controls[key]
            button:SetSize(size, size)
            button:SetPoint("TOP", frame, "TOP", 0, y)
            y = y - size - buttonGap
        end
    end

    frame:SetScript("OnSizeChanged", layout)
    layout(frame, frame:GetSize())
    entries, byID = readEntries(options.entries or {})
    apply(options.selectedIDs or {})
    refreshLists()
    return frame
end
