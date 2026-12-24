local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local kinds = { LINE = true, BAR = true, PIE = true }
local tau = 2 * math.pi

local function public(value)
    return not issecretvalue or not issecretvalue(value)
end

local function finite(value)
    return public(value) and type(value) == "number" and value > -math.huge and value < math.huge
end

local function enabled(value)
    return public(value) and value == true
end

local positiveSettings = { "width", "height", "labelHeight", "ticks", "lineThickness", "markerSize" }
local insetSettings = { "padding", "axisInset" }

local function normalizeDimensions(settings, defaults)
    for _, key in ipairs(positiveSettings) do
        if not finite(settings[key]) or settings[key] <= 0 then settings[key] = defaults[key] end
    end
    for _, key in ipairs(insetSettings) do
        if not finite(settings[key]) or settings[key] < 0 then settings[key] = defaults[key] end
    end
end

local function array(value)
    if public(value) and type(value) == "table" then return value end
    return {}
end

local function text(value, fallback)
    if public(value) and type(value) == "string" then return value end
    return fallback
end

local function readData(data, kind)
    data = array(data)
    local categories = array(data.categories)
    local groups, columns, low, high = {}, #categories, math.huge, -math.huge
    local sources = kind == "PIE" and array(data.segments) or array(data.series)
    for index, source in ipairs(sources) do
        if public(source) and type(source) == "table" then
            local label = text(source.label, tostring(index))
            local group = { label = label, color = source.color, points = {} }
            if kind == "PIE" then
                local value = source.value
                if finite(value) and value > 0 then
                    group.value = value
                    high = math.max(high, value)
                    groups[#groups + 1] = group
                end
            else
                for column, value in pairs(array(source.values)) do
                    if finite(column) and column >= 1 and column % 1 == 0 and finite(value) then
                        group.points[#group.points + 1] = { column = column, value = value }
                        columns = math.max(columns, column)
                        low, high = math.min(low, value), math.max(high, value)
                    end
                end
                table.sort(group.points, function(a, b) return a.column < b.column end)
                groups[#groups + 1] = group
            end
        end
    end
    return groups, categories, columns, low, high
end

local function range(settings, low, high)
    local a, b = settings.yMin, settings.yMax
    if finite(a) and finite(b) and a < b then return a, b end
    if settings.type == "BAR" then low, high = math.min(0, low), math.max(0, high) end
    if low == high then
        local pad = math.max(1, math.abs(low) / 10)
        if finite(low - pad) then low = low - pad end
        if finite(high + pad) then high = high + pad end
    end
    return low, high
end

local function fraction(value, low, high)
    if value <= low then return 0 end
    if value >= high then return 1 end
    local span = high - low
    if span < math.huge then return (value - low) / span end
    return (value / 2 - low / 2) / (high / 2 - low / 2)
end

local function rgba(value, colors, fallback)
    if public(value) and type(value) == "string" then value = colors[value] end
    if public(value) and type(value) == "table" and finite(value.r) and finite(value.g) and finite(value.b)
        and value.r >= 0 and value.r <= 1 and value.g >= 0 and value.g <= 1 and value.b >= 0 and value.b <= 1
        and ((finite(value.a) and value.a >= 0 and value.a <= 1) or (public(value.a) and value.a == nil)) then
        return value
    end
    return fallback
end

local function tint(region, color)
    region:SetColorTexture(color.r, color.g, color.b, color.a or 1)
end

function lib.contextMethods:CreateChart(parent, options)
    options = options or {}
    local settings, colors = lib.SettingsStyle(self, "chart", options)
    for key, value in pairs(options) do
        if key ~= "colors" and key ~= "style" and key ~= "data" then settings[key] = value end
    end
    assert(public(settings.type) and kinds[settings.type], "Unknown chart type")
    local defaults = lib:GetTheme().chart
    normalizeDimensions(settings, defaults)
    local chart = CreateFrame("Frame", nil, parent or UIParent)
    chart:EnableMouse(false)
    chart:SetSize(settings.width, settings.height)
    local data = options.data
    local fallback = rgba(colors.primaryText, colors, lib:GetTheme().colors.primaryText)
    local background = chart:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(chart)

    local pools = { line = {}, grid = {}, block = {}, wedge = {}, label = {}, title = {} }
    local used, hits, pie = {}, {}, nil
    local tooltip, hovered
    local elapsed = 0
    local resizing

    local function take(kind)
        local index = (used[kind] or 0) + 1
        used[kind] = index
        local pool = pools[kind]
        if not pool[index] then
            if kind == "line" or kind == "grid" then
                pool[index] = chart:CreateLine(nil, kind == "line" and "ARTWORK" or "BORDER", nil, 1)
            elseif kind == "label" or kind == "title" then
                pool[index] = self:CreateLabel(chart, {
                    style = kind == "title" and settings.titleStyle or settings.labelStyle, colors = colors,
                    height = settings.labelHeight,
                })
                pool[index]:SetFrameLevel(chart:GetFrameLevel() + 1)
            else
                pool[index] = chart:CreateTexture(nil, "ARTWORK", nil, 0)
            end
        end
        local region = pool[index]
        region:Show()
        return region
    end

    local function block(kind, x, y, width, height, ink)
        local region = take(kind)
        region:SetPoint("BOTTOMLEFT", chart, "BOTTOMLEFT", x, y)
        region:SetSize(width, height)
        tint(region, ink)
        return region
    end

    local function line(x, y, x2, y2, ink, thickness, kind)
        if x == x2 and y == y2 then return end
        local region = take(kind or "line")
        region:SetStartPoint("BOTTOMLEFT", chart, x, y)
        region:SetEndPoint("BOTTOMLEFT", chart, x2, y2)
        region:SetThickness(thickness)
        tint(region, ink)
    end

    local function label(value, x, y, width, align, title)
        if value == "" or width < 1 then return end
        local region = take(title and "title" or "label")
        region:SetPoint("BOTTOMLEFT", chart, "BOTTOMLEFT", x, y)
        region:SetSize(width, settings.labelHeight)
        local size, color = settings.labelSize, settings.labelColor
        if title then size, color = settings.titleSize, settings.titleColor end
        region:SetAppearance({
            justifyH = align, color = rgba(color, colors, fallback),
            fontSize = finite(size) and size > 0 and size or nil,
        })
        region:SetText(value)
    end

    local function seriesColor(group, index)
        local palette = array(settings.seriesColors)
        local base = #palette > 0 and palette[(index - 1) % #palette + 1] or nil
        return rgba(group.color, colors, rgba(base, colors, fallback))
    end

    local function drawLegend(groups, width, pad)
        local rows = math.min(#groups, math.max(1, math.floor((width - 2 * pad) / 90)))
        local cell = (width - 2 * pad) / rows
        for index = 1, rows do
            local x = pad + (index - 1) * cell
            if rows > 1 and index == rows and #groups > rows then
                label(("+%d"):format(#groups - rows + 1), x, pad, cell, "LEFT")
            else
                block("block", x, pad + (settings.labelHeight - 8) / 2, 8, 8,
                    seriesColor(groups[index], index))
                label(groups[index].label, x + 12, pad, cell - 14, "LEFT")
            end
        end
    end

    local function drawPie(groups, peak, left, bottom, width, height)
        local radius = math.min(width, height) / 2
        local cx, cy = left + width / 2, bottom + height / 2
        local total = 0
        for _, group in ipairs(groups) do total = total + group.value / peak end
        pie = { x = cx, y = cy, radius = radius, sectors = {} }
        local start = 0
        for index, group in ipairs(groups) do
            local share = group.value / peak / total
            local finish = index == #groups and tau or math.min(tau, start + share * tau)
            local count = math.ceil((finish - start) / (tau / 48))
            local ink = seriesColor(group, index)
            for step = 1, count do
                local a = start + (finish - start) * (step - 1) / count
                local b = start + (finish - start) * step / count
                local part = block("wedge", cx - radius, cy - radius, 2 * radius, 2 * radius, ink)
                -- Collapse the upper vertices to the center of the quad to form a triangle.
                part:SetVertexOffset(1, radius, -radius)
                part:SetVertexOffset(2, radius * (1 + math.sin(b)), radius * (1 + math.cos(b)))
                part:SetVertexOffset(3, -radius, -radius)
                part:SetVertexOffset(4, radius * (math.sin(a) - 1), radius * (1 + math.cos(a)))
            end
            local percent = ("%.0f%%"):format(share * 100)
            pie.sectors[#pie.sectors + 1] = {
                finish = finish, value = group.value, label = group.label, detail = percent,
            }
            if enabled(settings.percentages) and radius * (finish - start) >= 26 then
                local middle = (start + finish) / 2
                label(percent, cx + math.sin(middle) * radius * 0.65 - 22,
                    cy + math.cos(middle) * radius * 0.65 - settings.labelHeight / 2, 44, "CENTER")
            end
            start = finish
        end
    end

    local function drawCartesian(groups, categories, columns, left, bottom, width, height, low, high)
        local bar = settings.type == "BAR"
        local axisInk = rgba(settings.axisColor, colors, fallback)
        local gridInk = rgba(settings.gridColor, colors, fallback)
        local ticks = math.max(1, math.min(10, math.floor(settings.ticks)))
        local fullWidth = chart:GetWidth()
        for tick = 0, ticks do
            local ratio = tick / ticks
            local y = bottom + height * ratio
            if enabled(settings.grid) then line(left, y, left + width, y, gridInk, 1, "grid") end
            local number = low * (1 - ratio) + high * ratio
            label(("%.4g"):format(number), settings.padding, y - settings.labelHeight / 2,
                left - settings.padding - 5, "RIGHT")
        end
        local baseline = bottom + height * fraction(0, low, high)
        line(left, bottom, left, bottom + height, axisInk, 1)
        line(left, bar and baseline or bottom, left + width, bar and baseline or bottom, axisInk, 1)

        local slot = width / columns
        local spacing = bar and slot or width / math.max(1, columns - 1)
        local function xAt(column)
            if bar or columns == 1 then return left + (column - 0.5) * slot end
            return left + (column - 1) * spacing
        end
        local function category(column) return text(categories[column], tostring(column)) end
        local labelCount = math.min(columns, math.max(1, math.min(6, math.floor(width / 52))))
        local labelWidth = math.min(86, width / labelCount)
        for index = 1, labelCount do
            local column = 1 + math.floor((columns - 1) * ((index - 1) / math.max(1, labelCount - 1)))
            local x = math.min(fullWidth - labelWidth, math.max(0, xAt(column) - labelWidth / 2))
            label(category(column), x, bottom - settings.labelHeight - 1, labelWidth, "CENTER")
        end

        local barWidth = slot * 0.78 / #groups
        for series, group in ipairs(groups) do
            local ink = seriesColor(group, series)
            local last
            for _, point in ipairs(group.points) do
                local x = xAt(point.column)
                local y = bottom + height * fraction(point.value, low, high)
                local hit = { value = point.value, label = group.label, detail = category(point.column) }
                if bar then
                    x = x + (series - (#groups + 1) / 2) * barWidth
                    local lower = math.min(y, baseline)
                    local size = math.max(1, math.abs(baseline - y))
                    if barWidth >= 0.1 then
                        block("block", x - barWidth * 0.44, lower, barWidth * 0.88, size, ink)
                        hit.left, hit.right = x - barWidth / 2, x + barWidth / 2
                        hit.bottom, hit.top = lower, lower + size
                        hits[#hits + 1] = hit
                    end
                else
                    if last and point.column == last.column + 1 then
                        line(last.x, last.y, x, y, ink, settings.lineThickness)
                    end
                    local radius = settings.markerSize / 2
                    if enabled(settings.markers) or #group.points == 1 then
                        block("block", x - radius, y - radius, 2 * radius, 2 * radius, ink)
                    end
                    hit.x, hit.y = x, y
                    hits[#hits + 1] = hit
                    last = { column = point.column, x = x, y = y }
                end
            end
        end
    end

    local function findHit(x, y)
        if pie then
            local dx, dy = x - pie.x, y - pie.y
            if dx * dx + dy * dy > pie.radius * pie.radius then return end
            local angle = math.atan2(dx, dy) % tau
            for _, sector in ipairs(pie.sectors) do
                if angle < sector.finish then return sector end
            end
        else
            local best, distance = nil, 81
            for _, hit in ipairs(hits) do
                if hit.x then
                    local delta = (hit.x - x)^2 + (hit.y - y)^2
                    if delta < distance then best, distance = hit, delta end
                elseif x >= hit.left and x < hit.right and y >= hit.bottom and y <= hit.top then
                    return hit
                end
            end
            return best
        end
    end

    local function clearHover()
        hovered = nil
        if tooltip then tooltip:HideTooltip() end
    end

    local function updateHover(_, delta)
        elapsed = elapsed + delta
        if elapsed < 0.06 then return end
        elapsed = 0
        local left, bottom = chart:GetLeft(), chart:GetBottom()
        if not left or not bottom then clearHover(); return end
        local x, y = GetCursorPosition()
        local scale = chart:GetEffectiveScale()
        local hit = findHit(x / scale - left, y / scale - bottom)
        if hit == hovered then return end
        clearHover()
        if not hit then return end
        hovered = hit
        local formatted
        if type(settings.formatValue) == "function" then
            local ok, result = pcall(settings.formatValue, hit.value, hit.label, hit.detail)
            if ok then formatted = text(result) end
        end
        if hovered ~= hit or not chart:IsVisible() then return end
        tooltip = tooltip or self:CreateTooltip(chart, {})
        tooltip:SetContent(hit.label, (formatted or ("%.4g"):format(hit.value)) .. "  |  " .. hit.detail)
        tooltip:ShowTooltip()
    end

    local function stopHover()
        chart:SetScript("OnUpdate", nil)
        clearHover()
    end

    local function startHover()
        if not enabled(settings.tooltips) or not (pie or #hits > 0) then return end
        chart:SetScript("OnUpdate", updateHover)
        updateHover(chart, 0.06)
    end

    function chart.Refresh()
        stopHover()
        used, hits, pie = {}, {}, nil
        local width, height = chart:GetSize()
        local pad, labelHeight = settings.padding, settings.labelHeight
        tint(background, rgba(settings.background, colors, fallback))
        local groups, categories, columns, low, high = readData(data, settings.type)
        local isPie = settings.type == "PIE"
        local hasData = high > -math.huge
        local legend = enabled(settings.legend) and hasData and width >= 2 * pad + 50
        local title = text(settings.title, "")
        local left = isPie and pad or settings.axisInset
        local bottom = pad + (legend and labelHeight or 0)
        local top = height - pad
        if title ~= "" then
            top = top - labelHeight
            label(title, pad, top, width - 2 * pad, "LEFT", true)
        end
        if not isPie and hasData then
            local xLabel, yLabel = text(settings.xLabel, ""), text(settings.yLabel, "")
            if xLabel ~= "" then
                label(xLabel, left, bottom, width - left - pad, "CENTER")
                bottom = bottom + labelHeight
            end
            if yLabel ~= "" then
                top = top - labelHeight
                label(yLabel, left, top, width - left - pad, "LEFT")
            end
            bottom, top = bottom + labelHeight + 3, top - labelHeight / 2
        end
        local plotWidth, plotHeight = width - left - pad, top - bottom
        if plotWidth >= 16 and plotHeight >= 16 and hasData then
            if isPie then drawPie(groups, high, left, bottom, plotWidth, plotHeight)
            else
                low, high = range(settings, low, high)
                drawCartesian(groups, categories, columns, left, bottom, plotWidth, plotHeight, low, high)
            end
            if legend then drawLegend(groups, width, pad) end
        elseif not hasData and height >= labelHeight then
            label(text(settings.emptyText, defaults.emptyText), pad,
                (height - labelHeight) / 2, width - 2 * pad, "CENTER")
        end
        for kind, pool in pairs(pools) do
            for index = (used[kind] or 0) + 1, #pool do pool[index]:Hide() end
        end
        chart:SetMouseMotionEnabled(enabled(settings.tooltips))
        if chart:IsVisible() and chart:IsMouseOver() then startHover() end
    end

    function chart.SetData(_, value)
        data = value
        chart:Refresh()
    end

    function chart.SetOptions(_, changes)
        assert(public(changes.type) and (changes.type == nil or kinds[changes.type]), "Unknown chart type")
        local changed = false
        for key, value in pairs(changes) do
            if public(value) and key ~= "data" and key ~= "style" and key ~= "colors"
                and value ~= settings[key] then
                settings[key], changed = value, true
            end
        end
        for key, value in pairs(array(changes.colors)) do
            if public(value) and value ~= colors[key] then colors[key], changed = value, true end
        end
        normalizeDimensions(settings, defaults)
        local width, height = changes.width, changes.height
        width = finite(width) and width > 0 and width or chart:GetWidth()
        height = finite(height) and height > 0 and height or chart:GetHeight()
        if width ~= chart:GetWidth() or height ~= chart:GetHeight() then
            resizing = true
            chart:SetSize(width, height)
            resizing = false
            changed = true
        end
        if changed then chart:Refresh() end
        return changed
    end

    chart.SetAppearance = chart.SetOptions
    chart:SetScript("OnSizeChanged", function() if not resizing then chart:Refresh() end end)
    chart:SetScript("OnEnter", startHover)
    chart:SetScript("OnLeave", stopHover)
    chart:SetScript("OnHide", stopHover)
    chart:Refresh()
    return chart
end
