local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function number(value)
    local parsed = tonumber(value)
    if parsed and parsed > -math.huge and parsed < math.huge then return parsed end
end

local function clone(source)
    local result = {}
    for key, value in pairs(source or {}) do result[key] = value end
    return result
end

local function readColumns(columns)
    assert(type(columns) == "table" and #columns > 0, "DataTable requires columns")
    local list, lookup = {}, {}
    for index, column in ipairs(columns) do
        local id = column.id
        assert(type(id) == "string" and id ~= "" and not lookup[id], "DataTable column IDs must be unique strings")
        assert(column.width == nil or (number(column.width) == column.width and column.width > 0),
            "Invalid column width")
        local align = column.align or "LEFT"
        assert(align == "LEFT" or align == "CENTER" or align == "RIGHT", "Invalid column alignment")
        assert(column.sort == nil or column.sort == "text" or column.sort == "number", "Invalid column sort type")
        assert(column.compare == nil or type(column.compare) == "function", "Invalid column comparator")
        local item = { id = id, title = column.title or id, width = column.width, align = align,
            sort = column.sort, compare = column.compare }
        list[index], lookup[id] = item, item
    end
    return list, lookup
end

local function cellText(value)
    return (type(value) == "string" or type(value) == "number") and tostring(value) or ""
end

local function orderRows(rows, column, descending)
    if not column then return end
    local key = column.id
    table.sort(rows, function(a, b)
        local left, right = a.row.cells[key], b.row.cells[key]
        local result = 0
        if column.compare then
            result = column.compare(left, right, a.row, b.row)
            assert(type(result) == "number" and result == result, "Column comparator must return a numeric ordering")
        else
            if column.sort == "number" then
                left, right = number(left), number(right)
                if (left == nil) ~= (right == nil) then return right == nil end
            else
                left, right = cellText(left):lower(), cellText(right):lower()
            end
            if left ~= right then result = left < right and -1 or 1 end
        end
        if result == 0 then return a.ordinal < b.ordinal end
        if descending then return result > 0 end
        return result < 0
    end)
end

function lib.contextMethods.CreateDataTable(context, parent, options)
    options = options or {}
    local style = lib.SettingsStyle(context, "dataTable", options)
    local rowHeight = options.rowHeight or style.rowHeight
    assert(number(rowHeight) == rowHeight and rowHeight > 0, "DataTable row height must be positive")
    local striped = options.striped
    if striped == nil then striped = style.striped end
    local headerHeight = options.headers == false and 0 or style.headerHeight
    local columns, columnByID = readColumns(options.columns or {{id = "text", title = "Name"}})
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)
    local scroll = context:CreateScrollContainer(frame, {
        scrollStep = rowHeight * 3, hideWhenFits = true, scrollBar = style.scrollBar,
    })
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -headerHeight)
    scroll:SetPoint("BOTTOMRIGHT", frame)
    local viewport, content = scroll.viewport, scroll.content
    local empty = context:CreateLabel(frame, {
        text = options.emptyText or style.emptyText, style = "secondary", colors = options.colors,
    })
    empty:SetPoint("TOPLEFT", viewport, "TOPLEFT", style.padding, 0)
    empty:SetPoint("TOPRIGHT", viewport, "TOPRIGHT", -style.padding, 0)

    local source, ordered, byID, selection = {}, {}, {}, {}
    local sortID, descending = nil, false
    local pool, headers, widths, offsets = {}, {}, {}, {}
    local lengthsDirty, layoutRevision = true, 0
    local iconSize = options.iconSize or style.iconSize
    local font = _G[style.cellFont] and style.cellFont or "GameFontHighlight"
    local alternate = clone(style.rowButton)
    alternate.states = clone(alternate.states)
    alternate.states.normal = clone(alternate.states.normal)
    alternate.states.normal.background = style.alternateBackground

    local function layoutColumns(width)
        local fixed, flexible = 0, 0
        for _, column in ipairs(columns) do
            if column.width then fixed = fixed + column.width else flexible = flexible + 1 end
        end
        local share = flexible > 0 and math.max(0, width - fixed) / flexible or 0
        local x = 0
        for index, column in ipairs(columns) do
            offsets[index] = x
            widths[index] = math.max(0, math.min(column.width or share, width - x))
            x = x + widths[index]
        end
    end

    local function refreshHeaders()
        if headerHeight <= 0 then return end
        for index, column in ipairs(columns) do
            local slot = index
            local button = headers[slot]
            if not button then
                button = context:CreateButton(frame, {
                    height = headerHeight, style = style.headerButton, colors = options.colors, media = options.media,
                    onClick = function()
                        local id = columns[slot].id
                        frame:SetSort(id, sortID == id and not descending)
                    end,
                })
                headers[slot] = button
            end
            local active = sortID == column.id
            local suffix = active and (descending and style.descendingText or style.ascendingText) or ""
            button:SetLabel(column.title .. suffix)
            button.label:SetJustifyH(column.align)
            button:SetSelected(active)
            button:EnableMouse(column.sort ~= nil or column.compare ~= nil)
            button:SetPoint("TOPLEFT", frame, "TOPLEFT", offsets[index], 0)
            if widths[index] > 0 then button:SetWidth(widths[index]) end
            button:SetShown(widths[index] > 0)
        end
        for index = #columns + 1, #headers do headers[index]:Hide() end
    end

    local function tintCells(view)
        local r, g, b, a = view.button.label:GetTextColor()
        for _, cell in ipairs(view.cells) do cell:SetTextColor(r, g, b, a) end
    end

    local function createRow(slot)
        local view = { cells = {} }
        local button = context:CreateButton(content, {
            height = rowHeight, iconSize = iconSize, style = striped and slot % 2 == 0 and alternate or style.rowButton,
            colors = options.colors, media = options.media,
            onClick = function(_, mouseButton)
                local item = view.item
                if not item or not view.button:IsVisible() then return end
                if mouseButton == "RightButton" then
                    if options.onRightClick then options.onRightClick(frame, item.id, item.row) end
                elseif mouseButton == "LeftButton" then
                    view.clickedID = item.id
                    if item.selectable then
                        local ids = options.multiSelect and frame:GetSelection() or {}
                        if selection[item.id] and options.multiSelect then
                            for index, id in ipairs(ids) do
                                if id == item.id then table.remove(ids, index); break end
                            end
                        else
                            ids[#ids + 1] = item.id
                        end
                        frame:SetSelection(ids, true)
                    end
                end
            end,
        })
        view.button = button
        if options.onRightClick then button:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
        if options.onDoubleClick then
            button:SetScript("OnDoubleClick", function(self, mouseButton)
                local item = view.item
                if mouseButton == "LeftButton" and item and self:IsEnabled() and view.clickedID == item.id then
                    options.onDoubleClick(frame, item.id, item.row)
                end
            end)
            button:HookScript("OnHide", function() view.clickedID = nil end)
        end
        for _, script in ipairs({"OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp"}) do
            button:HookScript(script, function() tintCells(view) end)
        end
        return view
    end

    local function bind(view, item, index, width)
        local button, row = view.button, item.row
        local selected = selection[item.id] == true
        if view.item == item and view.revision == layoutRevision then
            if button:IsSelected() ~= selected then
                button:SetSelected(selected)
                tintCells(view)
            end
            return
        end
        if view.item ~= item then
            button:Hide()
            view.item, view.clickedID = item, nil
        end
        view.revision = layoutRevision
        local icon = row.icon
        if row.iconKey then icon = context:ResolveMedia(row.iconKey, icon) end
        if widths[1] < iconSize + 2 * style.padding then icon = nil end
        button:SetIcon(icon)
        button:SetSize(width, rowHeight)
        button:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(index - 1) * rowHeight)
        button:SetEnabled(row.enabled ~= false)
        button:SetSelected(selected)
        for columnIndex, column in ipairs(columns) do
            local cell = view.cells[columnIndex]
            if not cell then
                cell = button:CreateFontString(nil, "OVERLAY", font)
                cell:SetWordWrap(false)
                view.cells[columnIndex] = cell
            end
            local inset = style.padding + (columnIndex == 1 and icon and iconSize + style.iconGap or 0)
            local length = widths[columnIndex] - inset - style.padding
            cell:SetText(cellText(row.cells[column.id]))
            cell:SetJustifyH(column.align)
            cell:SetPoint("LEFT", button, "LEFT", offsets[columnIndex] + inset, 0)
            if length > 0 then cell:SetWidth(length) end
            cell:SetShown(length > 0)
        end
        for columnIndex = #columns + 1, #view.cells do view.cells[columnIndex]:Hide() end
        tintCells(view)
        button:Show()
    end

    local refreshing
    local function render()
        if refreshing then return end
        local width, height = viewport:GetSize()
        if lengthsDirty or widths.viewport ~= width then
            layoutColumns(width)
            widths.viewport, lengthsDirty = width, false
            layoutRevision = layoutRevision + 1
            refreshHeaders()
        end
        local slots = math.ceil(math.ceil(height / rowHeight + 1) / 2) * 2
        local offset = scroll:GetScroll()
        local first = math.floor(offset / rowHeight) + 1
        local last = width > 0 and height > 0 and math.min(#ordered, math.ceil((offset + height) / rowHeight)) or 0
        local used = {}
        for index = first, last do
            local slot = (index - 1) % slots + 1
            local view = pool[slot] or createRow(slot)
            pool[slot], used[slot] = view, true
            bind(view, ordered[index], index, width)
        end
        for slot, view in pairs(pool) do
            if not used[slot] and view.item then
                view.item, view.clickedID = nil, nil
                view.button:Hide()
            end
        end
        empty:SetShown(#ordered == 0)
    end

    local function rearrange()
        for index, item in ipairs(ordered) do item.index = index end
        lengthsDirty = true
        refreshing = true
        scroll:SetContentHeight(#ordered * rowHeight)
        refreshing = false
        render()
    end

    function frame.GetSelection()
        local ids = {}
        for _, item in ipairs(ordered) do
            if selection[item.id] then ids[#ids + 1] = item.id end
        end
        return ids
    end

    function frame.SetSelection(_, ids, notify)
        assert(type(ids) == "table", "DataTable selection must be an array")
        local nextSelection = {}
        for _, id in ipairs(ids) do
            if byID[id] and byID[id].selectable then
                nextSelection[id] = true
                if not options.multiSelect then break end
            end
        end
        local changed = false
        for id in pairs(selection) do if not nextSelection[id] then changed = true; break end end
        for id in pairs(nextSelection) do if not selection[id] then changed = true; break end end
        if not changed then return false end
        selection = nextSelection
        render()
        if notify and options.onSelectionChanged then options.onSelectionChanged(frame, frame:GetSelection()) end
        return true
    end

    function frame.ClearSelection(_, notify) return frame:SetSelection({}, notify) end

    function frame.SetRows(_, rows)
        assert(type(rows) == "table", "DataTable rows must be an array")
        local list, lookup = {}, {}
        for index, row in ipairs(rows) do
            local id = row.id
            assert((type(id) == "string" and id ~= "") or (type(id) == "number" and number(id)), "Invalid row ID")
            assert(not lookup[id] and type(row.cells) == "table", "DataTable requires unique row IDs and cell tables")
            local item = { row = row, id = id, ordinal = index,
                selectable = row.enabled ~= false and row.selectable ~= false }
            list[index], lookup[id] = item, item
        end
        orderRows(list, columnByID[sortID], descending)
        source, ordered, byID = rows, list, lookup
        for id in pairs(selection) do
            if not byID[id] or not byID[id].selectable then selection[id] = nil end
        end
        rearrange()
    end

    function frame.SetColumns(_, nextColumns)
        columns, columnByID = readColumns(nextColumns)
        local current = columnByID[sortID]
        if not current or not (current.sort or current.compare) then sortID, descending = nil, false end
        frame:Refresh()
    end

    function frame.Refresh() frame:SetRows(source) end

    function frame.SetSort(_, id, reverse)
        local column = columnByID[id]
        if id ~= nil and not (column and (column.sort or column.compare)) then return false end
        local nextDescending = id ~= nil and reverse == true
        if sortID == id and descending == nextDescending then return false end
        sortID, descending = id, nextDescending
        frame:Refresh()
        return true
    end

    function frame.GetSort() return sortID, descending == true end

    function frame.ScrollToRow(_, id)
        local item = byID[id]
        if not item then return false end
        local offset, height = scroll:GetScroll(), viewport:GetHeight()
        local top = (item.index - 1) * rowHeight
        if top < offset then scroll:SetScroll(top)
        elseif top + rowHeight > offset + height then scroll:SetScroll(top + rowHeight - height) end
        return true
    end

    viewport:HookScript("OnVerticalScroll", render)
    viewport:HookScript("OnSizeChanged", render)
    frame:HookScript("OnShow", render)
    frame:SetRows(options.rows or {})
    return frame
end
