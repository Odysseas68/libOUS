local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local groups = { "LEFT", "CENTER", "RIGHT" }
local solid = "Interface\\Buttons\\WHITE8X8"
local function number(value) return lib.BrokerBarNumber(value) end
local function public(value) return lib.BrokerBarPublic(value) end

local function hasAtlas(name)
    if not C_Texture or not C_Texture.GetAtlasInfo or name == "" then return false end
    local ok, info = pcall(C_Texture.GetAtlasInfo, name)
    return ok and type(info) == "table"
end

function lib.contextMethods.FormatBrokerBarAtlas(_, name, width, height)
    if not public(name) or type(name) ~= "string" or name:find("[:|%c]") or not hasAtlas(name) then
        return nil, "Atlas is unavailable or invalid."
    end
    if not public(width) or not public(height) then return nil, "Atlas dimensions must be positive integers." end
    if width == nil then width = 12 end
    if height == nil then height = width end
    if not number(width) or not number(height) or width < 1 or height < 1
        or width > 2147483647 or height > 2147483647 or width % 1 ~= 0 or height % 1 ~= 0 then
        return nil, "Atlas dimensions must be positive integers."
    end
    return CreateAtlasMarkup(name, width, height)
end

local function removeMissingAtlases(text)
    local result = text:gsub("(|+)(A:([^:|]*)[^|]*|a)", function(pipes, markup, name)
        if #pipes % 2 == 0 or hasAtlas(name) then return pipes .. markup end
        return pipes:sub(2)
    end)
    return result
end

local function display(value)
    if not public(value) then return "" end
    if type(value) == "string" then return value end
    if number(value) or type(value) == "boolean" then return tostring(value) end
    return ""
end

local function choose(override, fallback)
    if public(override) and override ~= nil then return override end
    return fallback
end

local function media(value)
    if not public(value) then return nil end
    if value == false or type(value) == "string" or (number(value) and value > 0) then return value end
    if type(value) == "table" and public(value.lsm) and type(value.lsm) == "string"
        and public(value.name) and type(value.name) == "string" then return value end
end

local function ink(value, colors, fallback)
    if public(value) and type(value) == "string" then value = colors[value] end
    if public(value) and type(value) == "table" and number(value.r) and number(value.g) and number(value.b)
        and (number(value.a) or (public(value.a) and value.a == nil)) then
        return value
    end
    return fallback
end

local function setFont(label, native, asset, size, flags)
    label:SetFontObject(native)
    local path = label:GetFont()
    if not path then return end
    local ok, applied = pcall(label.SetFont, label, asset or path, size, flags)
    if not ok or not applied then
        label:SetFontObject(native)
        ok, applied = pcall(label.SetFont, label, path, size, flags)
        if not ok or not applied then label:SetFontObject(native) end
    end
end

function lib.CreateBrokerBarPresentation(context, bar, style, colors)
    local pool, separators = {}, {}
    local tooltip, hovered, brokerLeave
    local fallbackInk = lib:GetTheme().colors.primaryText
    local labelStyle = context:GetTheme().label
    local secondary = labelStyle and labelStyle.styles and labelStyle.styles.secondary
    local fallbackFont = lib:GetTheme().label.styles.secondary.font
    local separatorFontObject = secondary and secondary.font or fallbackFont

    local function dismiss(view)
        if not view or hovered ~= view then return end
        local leave = brokerLeave
        hovered, brokerLeave = nil, nil
        if tooltip then tooltip:HideTooltip() end
        if leave then leave(view.button) end
        if GameTooltip:IsOwned(view.button) then GameTooltip:Hide() end
    end

    local function hover(view)
        local entry, broker = view.entry, view.broker
        if not entry or not view.button:IsEnabled() then return end
        dismiss(hovered)
        hovered = view
        local info = entry.data.tooltip
        if type(info) == "table" then
            tooltip = tooltip or context:CreateTooltip(bar, {})
            local lines = {}
            for index, value in ipairs(type(info.lines) == "table" and info.lines or {}) do
                lines[index] = display(value)
            end
            tooltip:SetContent(display(info.title), display(info.body), lines)
            local position = { relativeTo = view.button }
            for _, key in ipairs({ "point", "relativePoint", "x", "y" }) do
                if type(info.position) == "table" then position[key] = info.position[key] end
            end
            tooltip:ShowTooltip(position)
        elseif broker then
            if type(broker.OnLeave) == "function" then brokerLeave = broker.OnLeave end
            if type(broker.OnEnter) == "function" then
                broker.OnEnter(view.button)
            elseif type(broker.OnTooltipShow) == "function" then
                GameTooltip:SetOwner(view.button, "ANCHOR_TOP")
                broker.OnTooltipShow(GameTooltip)
                if hovered == view and GameTooltip:IsOwned(view.button) then GameTooltip:Show() end
            end
        end
    end

    local function newView()
        local view = {}
        local button, texture, setSurfaceVisibility = lib.CreateIconButton(context, bar, {
            icon = false, style = style.entry, colors = colors,
            onClick = function(frame, mouseButton)
                local entry, broker = view.entry, view.broker
                if not entry or not frame:IsVisible() then return end
                local callback = mouseButton == "LeftButton" and entry.data.onLeftClick
                    or mouseButton == "RightButton" and entry.data.onRightClick
                if type(callback) == "function" then callback(bar, entry.data.id, frame)
                elseif broker and type(broker.OnClick) == "function" then broker.OnClick(frame, mouseButton) end
            end,
        })
        button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        button:SetClipsChildren(true)
        view.button, view.texture, view.label = button, texture, button.label
        view.setSurfaceVisibility = setSurfaceVisibility
        view.nativeFont = view.label:GetFontObject() or "GameFontNormal"
        local function applyInk()
            if button:IsEnabled() and view.textInk then
                local color = view.textInk
                view.label:SetTextColor(color.r, color.g, color.b, color.a or 1)
            end
        end
        for _, event in ipairs({ "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp", "OnEnable" }) do
            button:HookScript(event, applyInk)
        end
        button:HookScript("OnEnter", function() hover(view) end)
        for _, event in ipairs({ "OnLeave", "OnHide", "OnDisable" }) do
            button:HookScript(event, function() dismiss(view) end)
        end
        view.applyInk = applyInk
        button:Hide()
        return view
    end

    local function release(entry)
        if not entry.view then return end
        local view = entry.view
        view.entry, view.broker, entry.view = nil, nil, nil
        dismiss(view)
        view.button:Hide()
        pool[#pool + 1] = view
    end

    local function prepare(entry, broker, horizontal, cross)
        local data = entry.data
        if data.shown == false or (data.broker and not broker) then return end
        local appearance = type(data.appearance) == "table" and data.appearance or {}
        local showIcon = choose(appearance.showIcon, style.showIcon)
        local showLabel = choose(appearance.showLabel, style.showLabel)
        local showText = choose(appearance.showText, style.showText)
        local icon = choose(media(data.icon), media(broker and broker.icon))
        if showIcon ~= false then icon = media(context:ResolveMedia("brokerBarIcon", icon)) end
        if showIcon == false then icon = nil end
        local caption = showLabel ~= false and data.label ~= false and display(choose(data.label,
            broker and choose(broker.label, data.broker))) or ""
        local value = showText ~= false and display(choose(data.text, choose(data.value,
            broker and choose(broker.text, broker.value)))) or ""
        local text = caption ~= "" and value ~= "" and caption .. " " .. value or caption .. value
        if not icon and text == "" then return end
        local view = entry.view or table.remove(pool) or newView()
        entry.view, view.entry, view.broker = view, entry, broker
        view.button:SetEnabled(data.enabled ~= false)
        view.button:SetSelected(false)
        view.setSurfaceVisibility(choose(appearance.showBackground, style.showEntryBackground) ~= false,
            choose(appearance.showHover, style.showEntryHover) ~= false)
        local size = number(appearance.fontSize) and appearance.fontSize > 0 and appearance.fontSize or style.fontSize
        local font = media(context:ResolveMedia("brokerBarFont", media(choose(appearance.font, style.font))))
        local flags = type(appearance.fontFlags) == "string" and appearance.fontFlags or style.fontFlags
        if view.font ~= font or view.fontSize ~= size or view.fontFlags ~= flags then
            setFont(view.label, view.nativeFont, font, size, flags)
            view.font, view.fontSize, view.fontFlags = font, size, flags
        end
        view.textInk = ink(choose(appearance.color, style.color), colors)
        view.applyInk()
        if view.label:GetFont() then view.label:SetText(text) end
        view.label:SetShown(text ~= "")
        view.texture:SetTexture(icon or nil)
        view.texture:SetShown(not not icon)
        local coords = data.icon == nil and broker and broker.iconCoords
        if public(coords) and type(coords) == "table" and #coords == 4
            and number(coords[1]) and number(coords[2]) and number(coords[3]) and number(coords[4]) then
            view.texture:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
        else view.texture:SetTexCoord(0, 1, 0, 1) end
        local r, g, b
        if data.icon == nil and broker then r, g, b = broker.iconR, broker.iconG, broker.iconB end
        view.texture:SetVertexColor(number(r) and r or 1, number(g) and g or 1, number(b) and b or 1)
        local desaturated = data.icon == nil and broker and broker.iconDesaturated
        view.texture:SetDesaturated(public(desaturated) and desaturated == true)

        local iconSize = appearance.iconSize
        local iconWidth = choose(appearance.iconWidth, choose(iconSize, style.iconWidth or style.iconSize))
        local iconHeight = choose(appearance.iconHeight, choose(iconSize, style.iconHeight or style.iconSize))
        local pad = style.entryPadding
        local maxIcon = math.max(1, cross - (horizontal and 0 or 2 * pad))
        iconWidth = icon and math.max(1, math.min(number(iconWidth) and iconWidth or style.iconSize, maxIcon)) or 0
        iconHeight = icon and math.max(1, math.min(number(iconHeight) and iconHeight or style.iconSize, maxIcon)) or 0
        local textWidth = text ~= "" and view.label:GetFont() and view.label:GetUnboundedStringWidth() or 0
        local width = 2 * pad + iconWidth + (icon and text ~= "" and style.iconGap or 0) + textWidth
        local height = math.max(iconHeight, text ~= "" and size + 2 or 0) + 2
        if number(appearance.width) and appearance.width > 0 then width = appearance.width end
        if number(appearance.height) and appearance.height > 0 then height = appearance.height end
        return {
            view = view, extent = horizontal and width or height,
            width = horizontal and width or math.min(width, cross),
            height = horizontal and math.min(height, cross) or height,
            iconWidth = iconWidth, iconHeight = iconHeight, text = text ~= "",
        }
    end

    local function place(item, x, y)
        local view, button = item.view, item.view.button
        button:SetSize(item.width, item.height)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", bar, "TOPLEFT", x, -y)
        view.texture:ClearAllPoints()
        view.label:ClearAllPoints()
        local iconWidth = math.min(math.max(1, item.width - 2 * style.entryPadding), item.iconWidth)
        if iconWidth > 0 then
            view.texture:SetSize(iconWidth, math.min(item.iconHeight, item.height))
            if item.text then view.texture:SetPoint("LEFT", button, "LEFT", style.entryPadding, 0)
            else view.texture:SetPoint("CENTER", button) end
        end
        local left = style.entryPadding + iconWidth + (iconWidth > 0 and style.iconGap or 0)
        view.label:SetPoint("LEFT", button, "LEFT", left, 0)
        view.label:SetPoint("RIGHT", button, "RIGHT", -style.entryPadding, 0)
        view.label:SetJustifyH("LEFT")
        view.label:SetWordWrap(false)
        view.label:SetShown(item.text and left + style.entryPadding < item.width)
        button:Show()
    end

    local function separator(index, value)
        local view = separators[index]
        if not view then
            local divider = bar:CreateFontString(nil, "OVERLAY", _G[separatorFontObject] and separatorFontObject
                or fallbackFont)
            divider:SetJustifyH("CENTER")
            divider:SetJustifyV("MIDDLE")
            divider:SetWordWrap(false)
            view = { label = divider, fontObject = divider:GetFontObject() or fallbackFont }
            separators[index] = view
        end
        local divider = view.label
        local tint = ink(style.separatorColor, colors, fallbackInk)
        local font = media(context:ResolveMedia("labelFont", media(style.separatorFont)))
        setFont(divider, view.fontObject, font, style.separatorFontSize, "")
        divider:SetTextColor(tint.r, tint.g, tint.b, 1)
        divider:SetAlpha((tint.a or 1) * style.separatorOpacity)
        if divider:GetFont() then divider:SetText(value) end
        return divider
    end

    local function fit(items, space, gap)
        local count, used = 0, 0
        for index, item in ipairs(items) do
            local total = used + (index > 1 and gap or 0) + item.extent
            if total > space then break end
            count, used = index, total
        end
        return count, used
    end

    local function draw(entries, resolve)
        local horizontal = style.orientation == "HORIZONTAL"
        local width, height = bar:GetSize()
        local pad = style.padding
        local length = math.max(0, (horizontal and width or height) - 2 * pad)
        local cross = math.max(0, (horizontal and height or width) - 2 * pad)
        local items = { LEFT = {}, CENTER = {}, RIGHT = {} }
        for _, group in ipairs(groups) do
            for _, entry in ipairs(entries[group]) do
                local broker = entry.data.broker and resolve(entry.data.broker)
                local item = cross >= 1 and prepare(entry, broker, horizontal, cross)
                if item then items[group][#items[group] + 1] = item end
            end
        end

        local sepText = removeMissingAtlases(style.separator)
        local sepSize, gap, sepCount = 0, style.spacing, 0
        if sepText ~= "" then
            local sample = separator(1, sepText)
            -- Clear the previous layout's dimensions before measuring the native inline run.
            sample:SetSize(0, 0)
            local renderedWidth = sample:GetUnboundedStringWidth()
            if renderedWidth > 0 then
                sepSize = horizontal and math.ceil(renderedWidth)
                    or math.ceil(math.max(sample:GetStringHeight(), style.separatorFontSize + 2))
                gap = sepSize + 2 * style.separatorSpacing
            end
        end
        local centerCount, centerExtent = fit(items.CENTER, length, gap)
        local side = math.max(0, (length - centerExtent) / 2 - (centerCount > 0 and style.spacing or 0))
        local leftSpace = centerCount == 0 and #items.RIGHT == 0 and length or side
        local rightSpace = centerCount == 0 and #items.LEFT == 0 and length or side
        local leftCount = fit(items.LEFT, leftSpace, gap)
        local rightCount, rightExtent = fit(items.RIGHT, rightSpace, gap)
        local counts = { LEFT = leftCount, CENTER = centerCount, RIGHT = rightCount }
        local offsets = { LEFT = 0, CENTER = (length - centerExtent) / 2, RIGHT = length - rightExtent }
        local shown, visible = {}, {}
        for _, group in ipairs(groups) do
            local offset = offsets[group] + pad
            for index = 1, counts[group] do
                local item = items[group][index]
                if index > 1 then
                    if sepSize > 0 then
                        sepCount = sepCount + 1
                        local divider = separator(sepCount, sepText)
                        local at = offset + style.separatorSpacing
                        local dividerWidth = horizontal and sepSize or cross
                        divider:SetSize(dividerWidth, horizontal and cross or sepSize)
                        divider:ClearAllPoints()
                        divider:SetPoint("TOPLEFT", bar, "TOPLEFT",
                            horizontal and at or pad, horizontal and -pad or -at)
                        divider:Show()
                    end
                    offset = offset + gap
                end
                place(item, horizontal and offset or (width - item.width) / 2,
                    horizontal and (height - item.height) / 2 or offset)
                offset = offset + item.extent
                shown[item.view.entry] = true
                visible[#visible + 1] = item.view.entry.data.id
            end
        end
        for _, group in ipairs(groups) do
            for _, entry in ipairs(entries[group]) do
                if entry.view and not shown[entry] then
                    local view = entry.view
                    view.broker = nil
                    view.button:Hide()
                end
            end
        end
        for index = sepCount + 1, #separators do separators[index].label:Hide() end
        return visible
    end

    local function appearance()
        local background = ink(style.backgroundColor, colors, fallbackInk)
        local border = ink(style.borderColor, colors, fallbackInk)
        local edge = style.borderThickness
        local info = {
            bgFile = media(context:ResolveMedia("brokerBarBackground", media(style.background))) or solid,
            edgeFile = edge > 0 and (media(context:ResolveMedia("brokerBarBorder", media(style.border)))
                or solid) or nil,
            edgeSize = edge,
        }
        local ok = pcall(bar.SetBackdrop, bar, info)
        if not ok then
            info.bgFile, info.edgeFile = solid, edge > 0 and solid or nil
            bar:SetBackdrop(info)
        end
        bar:SetBackdropColor(background.r, background.g, background.b, background.a or 1)
        bar:SetBackdropBorderColor(border.r, border.g, border.b, border.a or 1)
        bar:SetAlpha(style.opacity)
    end

    bar:HookScript("OnHide", function() dismiss(hovered) end)
    return draw, appearance, release
end
