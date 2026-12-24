local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function arrayLength(nodes)
    assert(type(nodes) == "table", "TreeView nodes and children must be arrays")
    local count = #nodes
    for key in pairs(nodes) do
        assert(type(key) == "number" and key >= 1 and key <= count and key % 1 == 0,
            "TreeView nodes and children must be arrays")
    end
    return count
end

local function readNodes(roots)
    local ordered, lookup, seen, stack = {}, {}, {}, {}
    local function push(nodes, parent)
        local count = arrayLength(nodes)
        for index = count, 1, -1 do
            local node = nodes[index]
            assert(type(node) == "table", "Invalid TreeView node")
            stack[#stack + 1] = { node = node, parent = parent, continues = index < count }
        end
    end
    push(roots, nil)
    while #stack > 0 do
        local item = table.remove(stack)
        local node, parent = item.node, item.parent
        assert(not seen[node], "TreeView nodes cannot contain cycles or share child nodes")
        seen[node] = true
        local id = node.id
        local validID = type(id) == "string" and id ~= ""
            or type(id) == "number" and id > -math.huge and id < math.huge
        assert(validID and not lookup[id], "TreeView node IDs must be unique nonempty strings or finite numbers")
        assert(type(node.label) == "string", "TreeView nodes require a label")
        item.id, item.depth = id, parent and parent.depth + 1 or 0
        item.branch = node.children ~= nil and arrayLength(node.children) > 0
        item.enabled = node.enabled ~= false
        item.selectable = item.enabled and node.selectable ~= false
        ordered[#ordered + 1], lookup[id] = item, item
        if item.branch then push(node.children, item) end
    end
    return ordered, lookup
end

function lib.contextMethods.CreateTreeView(context, parent, options)
    options = options or {}
    local style, colors = lib.SettingsStyle(context, "treeView", options)
    local rowHeight = options.rowHeight or style.rowHeight
    local indent = options.indent or style.indent
    local iconSize = options.iconSize or style.iconSize
    assert(rowHeight > 0 and indent > 0 and iconSize > 0, "Invalid TreeView dimensions")
    local lines = options.connectionLines
    if lines == nil then lines = style.connectionLines end

    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)
    local scroll = context:CreateScrollContainer(frame, {
        hideWhenFits = true, scrollStep = rowHeight * 3, scrollBar = style.scrollBar,
    })
    scroll:SetAllPoints(frame)
    local viewport, content = scroll.viewport, scroll.content
    local empty = context:CreateLabel(frame, {
        text = options.emptyText or style.emptyText, style = "secondary", colors = options.colors,
    })
    empty:SetPoint("TOPLEFT", viewport, "TOPLEFT", style.padding, 0)
    empty:SetPoint("TOPRIGHT", viewport, "TOPRIGHT", -style.padding, 0)

    local ordered, byID, expanded, visible, visibleIndex, pool = {}, {}, {}, {}, {}, {}
    local selected, refreshing, revision, hasIcons = nil, false, 0, false
    local ink = colors[style.lineColor]

    local function createRow()
        local view = { lines = {} }
        local button = context:CreateButton(content, {
            height = rowHeight, style = style.rowButton, colors = options.colors, media = options.media,
            onClick = function(_, mouseButton)
                local item = view.item
                if not item or not view.button:IsVisible() then return end
                if mouseButton == "RightButton" then
                    if options.onRightClick then options.onRightClick(frame, item.id, item.node) end
                elseif mouseButton == "LeftButton" then
                    view.clickedID = item.id
                    if item.selectable then frame:SetSelection(item.id, true) end
                end
            end,
        })
        view.button = button
        view.icon = button:CreateTexture(nil, "ARTWORK")
        if options.onRightClick then button:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
        if options.onDoubleClick then
            button:SetScript("OnDoubleClick", function(self, mouseButton)
                local item = view.item
                if mouseButton == "LeftButton" and item and self:IsEnabled() and view.clickedID == item.id then
                    options.onDoubleClick(frame, item.id, item.node)
                end
            end)
            button:HookScript("OnHide", function() view.clickedID = nil end)
        end
        view.toggle = context:CreateButton(button, {
            width = style.toggleSize, height = style.toggleSize, style = style.toggleButton,
            colors = options.colors, media = options.media,
            onClick = function()
                local item = view.item
                if item and item.branch and item.enabled and view.button:IsVisible() then
                    frame:SetExpanded(item.id, not expanded[item.id], true)
                end
            end,
        })
        return view
    end

    local function drawLines(view, item, depth, start)
        local count = 0
        local thickness = style.lineWidth
        local function line(x, y, width, height)
            count = count + 1
            local texture = view.lines[count]
            if not texture then
                texture = view.button:CreateTexture(nil, "ARTWORK", nil, -1)
                texture:SetColorTexture(ink.r, ink.g, ink.b, ink.a or 1)
                view.lines[count] = texture
            end
            texture:SetPoint("TOPLEFT", view.button, "TOPLEFT", x, -y)
            texture:SetSize(width, height)
            texture:Show()
        end
        if lines and item.depth > 0 then
            local center = start + style.toggleSize / 2
            line(center, 0, thickness, item.continues and rowHeight or rowHeight / 2)
            line(center, rowHeight / 2, style.toggleSize / 2 + style.iconGap, thickness)
            local ancestor = item.parent
            while ancestor and ancestor.depth > 0 do
                if ancestor.continues and ancestor.depth < depth then
                    line(style.padding + ancestor.depth * indent + style.toggleSize / 2, 0, thickness, rowHeight)
                end
                ancestor = ancestor.parent
            end
        end
        for index = count + 1, #view.lines do view.lines[index]:Hide() end
    end

    local function bind(view, item, index, width)
        local button, node = view.button, item.node
        local active = selected == item.id
        if view.item == item and view.revision == revision and view.width == width then
            if button:IsSelected() ~= active then button:SetSelected(active) end
            return
        end
        if view.item ~= item then
            button:Hide()
            view.item, view.clickedID = item, nil
        end
        view.revision, view.width = revision, width
        local gutter = style.toggleSize + style.iconGap
        local room = width - 2 * style.padding - gutter - style.minLabelWidth
        local iconInset = hasIcons and room >= iconSize + style.iconGap and iconSize + style.iconGap or 0
        local maxDepth = math.max(0, math.floor((room - iconInset) / indent))
        local depth = math.min(item.depth, maxDepth)
        local start = style.padding + depth * indent
        local icon = node.icon
        if node.iconKey then icon = context:ResolveMedia(node.iconKey, icon) end
        if iconInset == 0 then icon = nil end

        button:SetSize(width, rowHeight)
        button:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(index - 1) * rowHeight)
        button:SetLabel(node.label)
        button.label:SetPoint("LEFT", button, "LEFT", start + gutter + iconInset, 0)
        button.label:SetPoint("RIGHT", button, "RIGHT", -style.padding, 0)
        button.label:SetJustifyH("LEFT")
        button.label:SetShown(start + gutter + iconInset + style.padding < width)
        button:SetEnabled(item.enabled)
        button:SetSelected(active)
        view.icon:SetSize(iconSize, iconSize)
        view.icon:SetPoint("LEFT", button, "LEFT", start + gutter, 0)
        view.icon:SetTexture(icon or nil)
        view.icon:SetAlpha(item.enabled and 1 or style.disabledIconAlpha)
        view.icon:SetShown(not not icon)
        view.toggle:SetPoint("LEFT", button, "LEFT", start, 0)
        view.toggle:SetLabel(expanded[item.id] and style.collapseText or style.expandText)
        view.toggle:SetEnabled(item.enabled)
        view.toggle:SetShown(item.branch and start + style.toggleSize <= width)
        drawLines(view, item, depth, start)
        button:Show()
    end

    local function render()
        if refreshing then return end
        local width, height = viewport:GetSize()
        local offset = scroll:GetScroll()
        local slots = math.ceil(height / rowHeight) + 1
        local first = math.floor(offset / rowHeight) + 1
        local last = width > 0 and height > 0 and math.min(#visible, math.ceil((offset + height) / rowHeight)) or 0
        local used = {}
        for index = first, last do
            local slot = (index - 1) % slots + 1
            local view = pool[slot] or createRow()
            pool[slot], used[slot] = view, true
            bind(view, visible[index], index, width)
        end
        for slot, view in pairs(pool) do
            if not used[slot] and view.item then
                view.item, view.clickedID = nil, nil
                view.button:Hide()
            end
        end
        empty:SetShown(#ordered == 0)
    end

    local function rebuild()
        local collapsedDepth
        visible, visibleIndex = {}, {}
        for _, item in ipairs(ordered) do
            if collapsedDepth and item.depth <= collapsedDepth then collapsedDepth = nil end
            if not collapsedDepth then
                visible[#visible + 1] = item
                visibleIndex[item.id] = #visible
                if item.branch and not expanded[item.id] then collapsedDepth = item.depth end
            end
        end
        revision = revision + 1
        refreshing = true
        scroll:SetContentHeight(#visible * rowHeight)
        refreshing = false
        render()
    end

    function frame.SetNodes(_, nodes)
        local nextOrdered, nextLookup = readNodes(nodes)
        local nextExpanded = {}
        local nextHasIcons = false
        for _, item in ipairs(nextOrdered) do
            if item.node.icon or item.node.iconKey then nextHasIcons = true end
            if item.branch then
                local old = byID[item.id]
                if old and old.branch then
                    nextExpanded[item.id] = expanded[item.id]
                elseif item.node.expanded == true then
                    nextExpanded[item.id] = true
                end
            end
        end
        ordered, byID, expanded, hasIcons = nextOrdered, nextLookup, nextExpanded, nextHasIcons
        if selected ~= nil and not (byID[selected] and byID[selected].selectable) then selected = nil end
        rebuild()
    end

    function frame.GetSelection() return selected end

    function frame.SetSelection(_, id, notify)
        local item = byID[id]
        if id == selected or (id ~= nil and not (item and item.selectable)) then return false end
        selected = id
        render()
        if notify and options.onSelectionChanged then
            options.onSelectionChanged(frame, id, item and item.node)
        end
        return true
    end

    function frame.IsExpanded(_, id) return expanded[id] == true end

    function frame.GetExpandedIDs()
        local ids = {}
        for _, item in ipairs(ordered) do if expanded[item.id] then ids[#ids + 1] = item.id end end
        return ids
    end

    function frame.SetExpanded(_, id, value, notify)
        local item = byID[id]
        local nextState = value == true
        if not (item and item.branch) or nextState == (expanded[id] == true) then return false end
        expanded[id] = nextState or nil
        rebuild()
        if notify and options.onExpansionChanged then options.onExpansionChanged(frame, id, nextState) end
        return true
    end

    local function setAll(value, notify)
        local changed = {}
        for _, item in ipairs(ordered) do
            if item.branch and value ~= (expanded[item.id] == true) then
                expanded[item.id] = value or nil
                changed[#changed + 1] = item.id
            end
        end
        if #changed == 0 then return false end
        rebuild()
        if notify and options.onExpansionChanged then
            for _, id in ipairs(changed) do options.onExpansionChanged(frame, id, value) end
        end
        return true
    end

    function frame.ExpandAll(_, notify) return setAll(true, notify) end
    function frame.CollapseAll(_, notify) return setAll(false, notify) end

    function frame.ScrollToNode(_, id)
        local index = visibleIndex[id]
        if not index then return false end
        local offset, height = scroll:GetScroll(), viewport:GetHeight()
        local top = (index - 1) * rowHeight
        if top < offset then scroll:SetScroll(top)
        elseif top + rowHeight > offset + height then scroll:SetScroll(top + rowHeight - height) end
        return true
    end

    viewport:HookScript("OnVerticalScroll", render)
    viewport:HookScript("OnSizeChanged", render)
    frame:HookScript("OnShow", render)
    frame:SetNodes(options.nodes or {})
    frame:SetSelection(options.selected)
    return frame
end
