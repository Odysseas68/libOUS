local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local owners = setmetatable({}, { __mode = "k" })
local watched = setmetatable({}, { __mode = "k" })
local keys = { "minColumns", "maxColumns", "minItemWidth", "maxItemWidth",
    "itemHeight", "spacingX", "spacingY", "alignment", "flexibleWidth" }

local function finite(value)
    return (not issecretvalue or not issecretvalue(value)) and type(value) == "number"
        and value > -math.huge and value < math.huge
end

local function settings(base, options)
    local result = {}
    for _, key in ipairs(keys) do
        local value = options[key]
        if issecretvalue and issecretvalue(value) then return nil end
        if value == nil then value = base[key] end
        result[key] = value
    end
    local min, max = result.minColumns, result.maxColumns
    if not finite(min) or min < 1 or min % 1 ~= 0 or not finite(max) or max < min or max % 1 ~= 0 then return end
    local preferred, limit = result.minItemWidth, result.maxItemWidth
    if not finite(preferred) or preferred < 1 or (limit ~= false and limit ~= nil
        and (not finite(limit) or limit < preferred)) then return end
    local height = result.itemHeight
    if height ~= false and height ~= nil and (not finite(height) or height <= 0) then return end
    if not finite(result.spacingX) or result.spacingX < 0 or not finite(result.spacingY) or result.spacingY < 0 then
        return
    end
    local alignment = result.alignment
    if alignment ~= "LEFT" and alignment ~= "CENTER" and alignment ~= "RIGHT" then return end
    if type(result.flexibleWidth) ~= "boolean" then return end
    return result
end

local function onVisibility(child)
    local link = owners[child]
    if not link or link.shown == child:IsShown() then return end
    link.shown = child:IsShown()
    link.grid:Refresh()
end

local function onChildSize(child, _, height)
    local link = owners[child]
    if not link or not finite(height) or link.height == height then return end
    link.height = height
    if not link.sizing and not link.fixedHeight and child:IsShown() then link.grid:Refresh() end
end

function lib.contextMethods.CreateResponsiveGrid(context, parent, options)
    parent, options = parent or UIParent, options or {}
    local onLayoutChanged = options.onLayoutChanged
    local theme = context:GetTheme().responsiveGrid or {}
    local defaults = assert(settings(lib:GetTheme().responsiveGrid, theme), "Invalid ResponsiveGrid theme")
    local style = assert(settings(defaults, options), "Invalid ResponsiveGrid options")
    local grid = CreateFrame("Frame", nil, parent)
    local initialWidth = options.width or theme.width or parent:GetWidth()
    grid:SetSize(finite(initialWidth) and math.max(1, initialWidth) or 1, 1)

    local children = {}
    local contentHeight, columnCount, previousWidth = 0, 0, grid:GetWidth()
    local busy, deferred, pending

    local function arrange()
        local width = grid:GetWidth()
        if not finite(width) or width <= 0 then return 0, 0 end
        local items = {}
        for _, child in ipairs(children) do
            if child:GetParent() == grid and child:IsShown() and not child:IsProtected() then
                items[#items + 1] = child
            end
        end
        if #items == 0 then return 0, 0 end

        local gap = style.spacingX
        local fitting = math.max(1, math.floor((width + gap) / (style.minItemWidth + gap)))
        if style.flexibleWidth then
            local positiveSlots = math.max(1, math.floor((width + gap) / (1 + gap)))
            fitting = math.min(math.max(style.minColumns, fitting), positiveSlots)
        end
        local columns = math.min(#items, style.maxColumns, fitting)
        local available = (width - (columns - 1) * gap) / columns
        local target = style.flexibleWidth and (style.maxItemWidth or available) or style.minItemWidth
        local itemWidth = math.min(available, target)

        local y = 0
        for start = 1, #items, columns do
            if start > 1 then y = y + style.spacingY end
            local count = math.min(columns, #items - start + 1)
            local free = math.max(0, width - count * itemWidth - (count - 1) * gap)
            local x = style.alignment == "RIGHT" and free or style.alignment == "CENTER" and free / 2 or 0
            local rowHeight = 0
            for index = start, start + count - 1 do
                local child = items[index]
                local link = owners[child]
                -- A size callback may hide a child. The visibility hook queues a fresh pass.
                if child:GetParent() == grid and not child:IsProtected() then
                    link.fixedHeight = style.itemHeight
                    link.sizing = true
                    local oldWidth, oldHeight = child:GetSize()
                    if finite(oldWidth) and oldWidth ~= itemWidth then child:SetWidth(itemWidth) end
                    if style.itemHeight and finite(oldHeight) and oldHeight ~= style.itemHeight then
                        child:SetHeight(style.itemHeight)
                    end
                    link.sizing = false
                    child:ClearAllPoints()
                    child:SetPoint("TOPLEFT", grid, "TOPLEFT", x, -y)
                    local height = child:GetHeight()
                    if finite(height) then rowHeight = math.max(rowHeight, height) end
                end
                x = x + itemWidth + gap
            end
            y = y + rowHeight
        end
        return y, columns
    end

    function grid.Refresh()
        if grid:IsProtected() then return false, "protected" end
        if busy then
            pending = true
            return false, "busy"
        end
        pending = false
        busy = true
        local height, columns = arrange()
        local changed = height ~= contentHeight or columns ~= columnCount
        contentHeight, columnCount = height, columns
        local ok, issue = true
        if changed and onLayoutChanged then ok, issue = pcall(onLayoutChanged, grid, height, columns) end
        busy = false
        if pending and not deferred then
            deferred = true
            C_Timer.After(0, function()
                deferred = false
                if pending then grid:Refresh() end
            end)
        end
        if not ok then error(issue, 0) end
        return true
    end

    function grid.AddChild(_, child)
        if busy then return false, "busy" end
        local kind = type(child)
        if (issecretvalue and issecretvalue(child)) or (kind ~= "table" and kind ~= "userdata")
            or not child.IsObjectType or not child:IsObjectType("Frame") or child:GetParent() ~= grid then
            return false, "expected direct child frame"
        end
        if grid:IsProtected() or child:IsProtected() then return false, "protected" end
        if owners[child] then return false, "already managed" end
        owners[child] = { grid = grid, shown = child:IsShown(), height = child:GetHeight() }
        children[#children + 1] = child
        if not watched[child] then
            child:HookScript("OnShow", onVisibility)
            child:HookScript("OnHide", onVisibility)
            child:HookScript("OnSizeChanged", onChildSize)
            watched[child] = true
        end
        grid:Refresh()
        return true
    end

    function grid.RemoveChild(_, child)
        if busy then return false, "busy" end
        if issecretvalue and issecretvalue(child) then return false, "not managed" end
        local link = owners[child]
        if not link or link.grid ~= grid then return false, "not managed" end
        for index, item in ipairs(children) do
            if item == child then
                table.remove(children, index)
                break
            end
        end
        owners[child] = nil
        if child:GetParent() == grid and not grid:IsProtected() and not child:IsProtected() then
            child:ClearAllPoints()
        end
        grid:Refresh()
        return true
    end

    function grid.SetLayout(_, patch)
        if busy then return false, "busy" end
        if type(patch) ~= "table" then return false, "invalid options" end
        local nextStyle = settings(style, patch)
        if not nextStyle then return false, "invalid options" end
        if grid:IsProtected() then return false, "protected" end
        style = nextStyle
        return grid:Refresh()
    end

    function grid.GetContentHeight() return contentHeight end
    function grid.GetColumnCount() return columnCount end
    grid:SetScript("OnSizeChanged", function(_, width)
        if finite(width) and width ~= previousWidth then
            previousWidth = width
            grid:Refresh()
        end
    end)
    grid:SetScript("OnShow", function() grid:Refresh() end)
    return grid
end
