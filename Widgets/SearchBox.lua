local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods.CreateSearchBox(context, parent, options)
    options = options or {}
    local style, colors = lib.SettingsStyle(context, "searchBox", options)
    local iconWidth = options.iconWidth or options.iconSize or style.iconWidth
    local iconHeight = options.iconHeight or options.iconSize or style.iconHeight
    local clearSize = options.clearSize or style.clearSize
    assert(iconWidth > 0 and iconHeight > 0 and clearSize > 0, "Invalid search box icon dimensions")
    local clearButton, refresh
    local box = context:CreateEditBox(parent, {
        width = options.width or style.width, height = options.height or style.height,
        value = options.text, enabled = options.enabled, maxLetters = options.maxLetters,
        placeholder = options.placeholder or style.placeholder,
        style = options.fieldStyle or style.field, colors = options.colors, media = options.media,
        onValueChanged = function(frame, text)
            refresh()
            if options.onTextChanged then options.onTextChanged(frame, text) end
        end,
        onEnter = options.onEnter, onEscape = options.onEscape,
    })
    local input = box.input
    input:ClearAllPoints()

    local icon = CreateFrame("Frame", nil, box)
    icon:SetPoint("LEFT", box, "LEFT", style.inset, 0)
    local texture, glyphLines
    local path = context:ResolveMedia("searchIcon", options.icon)
    if path then
        texture = icon:CreateTexture(nil, "ARTWORK")
        texture:SetAllPoints()
        texture:SetTexture(path)
    elseif path ~= false then
        glyphLines = {}
        for index = 1, #style.searchGlyph.segments do
            local line = icon:CreateLine(nil, "ARTWORK")
            line:SetThickness(style.searchGlyph.thickness)
            glyphLines[index] = line
        end
    end

    local setValue, setEnabled = box.SetValue, box.SetEnabled
    box.GetText = box.GetValue
    function box.SetText(frame, text, notify)
        local changed = setValue(frame, text, notify)
        refresh()
        return changed
    end

    function box.Clear(frame, notify)
        return frame:SetText("", notify)
    end

    function box.SetEnabled(frame, enabled)
        setEnabled(frame, enabled)
        refresh()
    end

    clearButton = context:CreateIconButton(box, {
        icon = false, media = options.media, colors = options.colors,
        style = style.clearButton,
        onClick = function()
            if not box:IsEnabled() then return end
            box:Clear(true)
            if box:IsEnabled() and box:IsVisible() then input:SetFocus() end
        end,
    })
    clearButton:SetPoint("RIGHT", box, "RIGHT", -style.inset, 0)

    refresh = function()
        local enabled = box:IsEnabled()
        local ink = colors[enabled and style.iconColor or style.disabledIconColor]
        if texture then texture:SetVertexColor(ink.r, ink.g, ink.b, ink.a or 1) end
        if glyphLines then
            for _, line in ipairs(glyphLines) do line:SetColorTexture(ink.r, ink.g, ink.b, ink.a or 1) end
        end
        clearButton:SetEnabled(enabled)
        clearButton:SetShown(box:GetText() ~= "")
    end

    local function layout(_, width, height)
        local side = math.max(1, math.min(clearSize, height - 2 * style.inset))
        local w, h = math.min(iconWidth, width / 4), math.min(iconHeight, height)
        icon:SetSize(w, h)
        if glyphLines then
            for index, segment in ipairs(style.searchGlyph.segments) do
                glyphLines[index]:SetStartPoint("CENTER", icon, segment[1] * w, segment[2] * h)
                glyphLines[index]:SetEndPoint("CENTER", icon, segment[3] * w, segment[4] * h)
            end
        end
        local left = style.inset + (path == false and 0 or w + style.gap)
        local right = style.inset + side + style.gap
        input:SetPoint("TOPLEFT", box, "TOPLEFT", left, 0)
        input:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -right, 0)
        clearButton:SetSize(side, side)
    end

    box:HookScript("OnSizeChanged", layout)
    layout(box, box:GetSize())
    refresh()
    return box
end
