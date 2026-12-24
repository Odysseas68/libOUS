local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods:CreateSeparator(parent, options)
    options = options or {}
    local style, colors = lib.SettingsStyle(self, "separator", options)
    local orientation = options.orientation or style.orientation
    assert(orientation == "HORIZONTAL" or orientation == "VERTICAL", "Invalid separator orientation")
    local vertical = orientation == "VERTICAL"
    local thickness = options.thickness or style.thickness
    local spacing = options.titleSpacing or style.titleSpacing
    local alignment = options.titleAlign or style.titleAlign
    assert(thickness > 0 and spacing >= 0, "Invalid separator thickness or title spacing")
    assert(alignment == "LEFT" or alignment == "CENTER" or alignment == "RIGHT", "Invalid separator title alignment")
    local context = self
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or (vertical and style.verticalWidth or style.width),
        options.height or (vertical and style.verticalHeight or style.height))

    local color = options.color or style.color
    local ink = type(color) == "string" and colors[color] or color
    local alpha = (options.opacity or style.opacity) * (ink.a or 1)
    local function createRule()
        local texture = frame:CreateTexture(nil, "ARTWORK")
        texture:SetColorTexture(ink.r, ink.g, ink.b, alpha)
        return texture
    end
    local first = createRule()
    first:SetPoint("CENTER", frame)
    local title, second

    local function placeRule(rule, offset, length, height)
        rule:ClearAllPoints()
        rule:SetShown(length > 0 and height > 0)
        if length <= 0 or height <= 0 then return end
        rule:SetPoint("LEFT", frame, "LEFT", offset, 0)
        rule:SetSize(length, height)
    end

    local function layout(_, width, height)
        if vertical then
            first:SetShown(width > 0 and height > 0)
            if width > 0 and height > 0 then first:SetSize(math.min(width, thickness), height) end
            return
        end
        local ruleHeight = math.min(height, thickness)
        if not title or title:GetText() == "" or width <= 0 or height <= 0 then
            if title then
                title:Hide()
                second:Hide()
            end
            placeRule(first, 0, width, ruleHeight)
            return
        end
        local titleWidth = math.min(width, math.max(1, math.ceil(title:GetTextWidth())))
        local remaining = width - titleWidth
        local left = alignment == "LEFT" and 0 or alignment == "RIGHT" and remaining or remaining / 2
        title:SetPoint("LEFT", frame, "LEFT", left, 0)
        title:SetSize(titleWidth, height)
        title:Show()
        placeRule(first, 0, left - spacing, ruleHeight)
        placeRule(second, left + titleWidth + spacing, remaining - left - spacing, ruleHeight)
    end

    function frame.SetTitle(separator, text)
        if vertical then return end
        if not title and text and text ~= "" then
            title = context:CreateLabel(separator, { style = style.titleStyle, wrap = false, colors = options.colors })
            second = createRule()
        end
        if title then title:SetText(text) end
        layout(separator, separator:GetSize())
    end

    frame:SetScript("OnSizeChanged", layout)
    frame:SetTitle(options.title)
    if vertical then layout(frame, frame:GetSize()) end
    return frame
end
