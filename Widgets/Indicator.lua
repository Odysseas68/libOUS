local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function atlasInfo(name)
    if type(name) ~= "string" or name == "" or not C_Texture or not C_Texture.GetAtlasInfo then return end
    local ok, info = pcall(C_Texture.GetAtlasInfo, name)
    if ok and type(info) == "table" and info.width and info.height and info.width > 0 and info.height > 0 then
        return info
    end
end

function lib.contextMethods:CreateIndicator(parent, options)
    options = options or {}
    parent = parent or UIParent
    local style, colors = lib.SettingsStyle(self, "indicator", options)
    local default = lib:GetTheme().indicator
    local theme = self:GetTheme().indicator or {}
    local overrides = options.style or {}
    local atlasWidth = overrides.atlasWidth or overrides.width or theme.atlasWidth or theme.width or default.atlasWidth
    local atlasHeight = overrides.atlasHeight or overrides.height
        or theme.atlasHeight or theme.height or default.atlasHeight
    local fixedWidth, fixedHeight = options.width or options.size, options.height or options.size
    local lastWidth, lastHeight
    local indicator = CreateFrame("Frame", nil, parent)
    indicator:EnableMouse(false)

    local image = indicator:CreateTexture(nil, "ARTWORK")
    image:SetPoint("CENTER")
    local label = self:CreateLabel(indicator, {})
    label:SetAllPoints()
    local ratio
    local function layout(_, width, height)
        if ratio then
            local fittedWidth = math.min(width, height * ratio)
            image:SetSize(fittedWidth, fittedWidth / ratio)
        end
    end
    indicator:SetScript("OnSizeChanged", layout)

    function indicator.SetAppearance(_, appearance)
        appearance = appearance or {}
        local key = appearance.preset
        local base = default.presets[key] or {}
        local preset = style.presets[key] or {}
        local function value(field)
            if appearance[field] ~= nil then return appearance[field] end
            if preset[field] ~= nil then return preset[field] end
            return base[field]
        end

        local atlas, texture, textureKey = value("atlas"), value("texture"), value("textureKey")
        if appearance.atlas == nil
            and (appearance.texture ~= nil or appearance.textureKey ~= nil or appearance.text ~= nil) then
            atlas = nil
        end
        if appearance.texture == nil and appearance.textureKey == nil
            and (appearance.atlas ~= nil or appearance.text ~= nil) then
            texture, textureKey = nil, nil
        end
        if textureKey then texture = self:ResolveMedia(textureKey, texture) end
        local text = value("text") or ""

        ratio = nil
        image:SetTexture(nil)
        image:SetTexCoord(0, 1, 0, 1)
        local info = atlasInfo(atlas)
        if info and pcall(image.SetAtlas, image, atlas, false) and image:GetAtlas() == atlas then
            ratio = info.width / info.height
        elseif not atlas and texture then
            if image:SetTexture(texture) ~= false then
                ratio = value("aspectRatio") or 1
                assert(type(ratio) == "number" and ratio > 0 and ratio < math.huge,
                    "Indicator texture aspect ratio must be positive and finite")
            end
        end
        local tint = value("tint")
        if tint then
            image:SetVertexColor(tint.r, tint.g, tint.b, tint.a or 1)
        else
            image:SetVertexColor(1, 1, 1, 1)
        end
        image:SetShown(ratio ~= nil)
        label:SetShown(not ratio and text ~= "")
        local ink = value("color") or style.color
        label:SetAppearance({
            font = value("font"), fontSize = value("fontSize") or style.fontSize,
            fontFlags = value("fontFlags") or style.fontFlags,
            color = type(ink) == "string" and colors[ink] or ink, justifyH = "CENTER", wrap = false,
        })
        label:SetText(text)
        local currentWidth, currentHeight = indicator:GetSize()
        -- Preserve native size overrides made between appearance updates.
        if lastWidth and currentWidth ~= lastWidth then fixedWidth = currentWidth end
        if lastHeight and currentHeight ~= lastHeight then fixedHeight = currentHeight end
        local width, height = style.width, style.height
        if info and ratio then
            width, height = atlasWidth, atlasHeight
        elseif not ratio then
            width = math.ceil(math.max(style.minTextWidth or 0, label:GetTextWidth() + 2 * style.textPadding))
        end
        indicator:SetSize(fixedWidth or width, fixedHeight or height)
        lastWidth, lastHeight = indicator:GetSize()
        layout(indicator, lastWidth, lastHeight)
    end

    local position = options.position or {}
    local point = position.point or "CENTER"
    indicator:SetPoint(point, parent, position.relativePoint or point, position.x or 0, position.y or 0)
    if options.tooltip then
        local tooltip = {}
        for key, value in pairs(options.tooltip) do tooltip[key] = value end
        tooltip.hover = true
        indicator:SetMouseClickEnabled(false)
        indicator:SetMouseMotionEnabled(true)
        indicator:SetPropagateMouseMotion(true)
        self:CreateTooltip(indicator, tooltip)
    end
    indicator:SetAppearance(options)
    indicator:SetShown(options.visible ~= false)
    return indicator
end

function lib.AttachIndicator(context, owner, options, attachment)
    local base = lib:GetTheme().indicator[attachment]
    local theme = context:GetTheme().indicator
    local defaults = theme and theme[attachment]
    local settings = {}
    for key, value in pairs(options) do settings[key] = value end
    local style = {}
    for key, value in pairs(base) do style[key] = value end
    for key, value in pairs(defaults or {}) do style[key] = value end
    for key, value in pairs(options.style or {}) do style[key] = value end
    settings.position = options.position or style.position
    settings.style = style
    return context:CreateIndicator(owner, settings)
end
