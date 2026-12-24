local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.IsFrameWithin(frame, ancestor)
    while frame do
        if frame == ancestor then return true end
        frame = frame:GetParent()
    end
    return false
end

function lib.HideContent(frame)
    frame:Hide()
    -- Let descendants handle OnHide before releasing any remaining keyboard focus.
    local focus = GetCurrentKeyBoardFocus()
    if lib.IsFrameWithin(focus, frame) then focus:ClearFocus() end
end

local function decimalPlaces(value)
    local text = ("%.12g"):format(value)
    local fraction = text:match("%.(%d+)") or ""
    local exponent = tonumber(text:match("e([+-]%d+)")) or 0
    return math.max(0, #fraction - exponent)
end

function lib.NumberDisplay(component, minimum, maximum, step, precision)
    if precision ~= nil then
        assert(type(precision) == "number" and precision >= 0 and precision <= 12 and precision % 1 == 0,
            component .. " decimalPrecision must be an integer from 0 to 12")
    elseif step > 0 then
        local places = math.max(decimalPlaces(step), decimalPlaces(minimum), decimalPlaces(maximum))
        if places <= 12 then precision = places end
    end
    local numberFormat = precision and ("%." .. precision .. "f") or "%.7g"
    return function(value)
        local text = numberFormat:format(value)
        if precision and precision > 0 then text = text:gsub("(%..-)0+$", "%1"):gsub("%.$", "") end
        return text == "-0" and "0" or text
    end
end

function lib.PaintSurface(frame, cornerPath, radius, inset, color, layer)
    local textures = {}
    local function addTexture()
        local texture = frame:CreateTexture(nil, "BACKGROUND", nil, layer)
        textures[#textures + 1] = texture
        return texture
    end

    local function tint(value)
        for _, texture in ipairs(textures) do
            texture:SetVertexColor(value.r, value.g, value.b, value.a or 1)
        end
    end

    local function fill()
        local texture = addTexture()
        texture:SetColorTexture(1, 1, 1)
        return texture
    end

    if not cornerPath or radius <= 0 then
        local texture = fill()
        texture:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
        texture:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
        tint(color)
        return tint
    end

    -- Mirror one quarter-circle texture and fill the rectangular spans between corners.
    local function corner(point, x, y, left, right, top, bottom)
        local texture = addTexture()
        texture:SetTexture(cornerPath)
        texture:SetTexCoord(left, right, top, bottom)
        texture:SetSize(radius, radius)
        texture:SetPoint(point, frame, point, x, y)
        return texture
    end

    local topLeft = corner("TOPLEFT", inset, -inset, 0, 1, 0, 1)
    local topRight = corner("TOPRIGHT", -inset, -inset, 1, 0, 0, 1)
    local bottomLeft = corner("BOTTOMLEFT", inset, inset, 0, 1, 1, 0)
    local bottomRight = corner("BOTTOMRIGHT", -inset, inset, 1, 0, 1, 0)
    local top, middle, bottom = fill(), fill(), fill()
    top:SetPoint("TOPLEFT", topLeft, "TOPRIGHT")
    top:SetPoint("BOTTOMRIGHT", topRight, "BOTTOMLEFT")
    middle:SetPoint("TOPLEFT", topLeft, "BOTTOMLEFT")
    middle:SetPoint("BOTTOMRIGHT", bottomRight, "TOPRIGHT")
    bottom:SetPoint("TOPLEFT", bottomLeft, "TOPRIGHT")
    bottom:SetPoint("BOTTOMRIGHT", bottomRight, "BOTTOMLEFT")
    tint(color)

    local function resizeCorners(size)
        topLeft:SetSize(size, size)
        topRight:SetSize(size, size)
        bottomLeft:SetSize(size, size)
        bottomRight:SetSize(size, size)
    end

    return tint, resizeCorners
end

local function overlay(target, source)
    for key, value in pairs(source or {}) do target[key] = value end
    return target
end

function lib.SettingsStyle(context, key, options)
    local theme, default = context:GetTheme(), lib:GetTheme()
    local style = overlay(overlay(overlay({}, default[key]), theme[key]), options.style)
    local colors = overlay(overlay(overlay({}, default.colors), theme.colors), options.colors)
    local corner = context:ResolveMedia("settingsCorner", options.media and options.media.settingsCorner)
    return style, colors, corner
end

function lib.SettingsSurface(frame, corner, radius, borderWidth, fill, border)
    local tintBorder, resizeBorder = lib.PaintSurface(frame, corner, radius, 0, border, -2)
    local innerRadius = math.max(0, radius - borderWidth)
    local tintFill, resizeFill = lib.PaintSurface(frame, corner, innerRadius, borderWidth, fill, -1)

    local function layout(_, width, height)
        local outer = math.max(0, math.min(radius, width / 2, height / 2))
        if resizeBorder then resizeBorder(outer) end
        if resizeFill then resizeFill(math.max(0, outer - borderWidth)) end
    end

    frame:HookScript("OnSizeChanged", layout)
    layout(frame, frame:GetSize())
    return tintFill, tintBorder
end

-- Each segment uses offsets from the frame center in UI units.
function lib.SettingsGlyph(frame, style)
    local lines = {}
    for index = 1, #style.segments do lines[index] = frame:CreateLine(nil, "OVERLAY") end
    local function layout(_, width, height)
        local scale = style.relative and math.min(width, height) or 1
        local thickness = style.relative and math.min(style.thickness, scale / 6) or style.thickness
        for index, segment in ipairs(style.segments) do
            local line = lines[index]
            line:SetStartPoint("CENTER", frame, segment[1] * scale, segment[2] * scale)
            line:SetEndPoint("CENTER", frame, segment[3] * scale, segment[4] * scale)
            line:SetThickness(thickness)
        end
    end
    if style.relative then frame:HookScript("OnSizeChanged", layout) end
    layout(frame, frame:GetSize())
    return function(color)
        for _, line in ipairs(lines) do
            line:SetShown(color ~= nil)
            if color then line:SetColorTexture(color.r, color.g, color.b, color.a or 1) end
        end
    end
end
