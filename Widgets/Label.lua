local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function applyFont(label, path, size, flags)
    local ok, applied = pcall(label.SetFont, label, path, size, flags)
    return ok and applied
end

function lib.contextMethods:CreateLabel(parent, options)
    options = options or {}
    local style, colors = lib.SettingsStyle(self, "label", { colors = options.colors })
    local key = options.style or "normal"
    local defaultPreset = lib:GetTheme().label.styles[key] or lib:GetTheme().label.styles.normal
    local preset = style.styles[key] or {}
    local context = self
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)

    local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetAllPoints(frame)
    local nativeFont = label:GetFontObject()
    local text

    function frame.SetText(_, value)
        text = value or ""
        if label:GetFont() then label:SetText(text) end
    end

    function frame.GetText()
        return text
    end

    function frame.GetTextWidth()
        return label:GetFont() and label:GetUnboundedStringWidth() or 0
    end

    function frame.SetAppearance(_, appearance)
        appearance = appearance or {}
        local fontObject = preset.font or defaultPreset.font
        local fallback = _G[fontObject] and fontObject or nativeFont
        if fallback then label:SetFontObject(fallback) end
        local path, size, flags = label:GetFont()
        if path then
            local requested = context:ResolveMedia("labelFont", appearance.font)
            local fontPath = type(requested) == "string" and requested or path
            local fontSize = appearance.fontSize or preset.fontSize or defaultPreset.fontSize or size
            local fontFlags = appearance.fontFlags or preset.fontFlags or defaultPreset.fontFlags or flags
            if (fontPath ~= path or fontSize ~= size or fontFlags ~= flags)
                and not applyFont(label, fontPath, fontSize, fontFlags) then
                if fallback then label:SetFontObject(fallback) end
                if fontPath ~= path and label:GetFont() and (fontSize ~= size or fontFlags ~= flags)
                    and not applyFont(label, path, fontSize or size, fontFlags) and fallback then
                    label:SetFontObject(fallback)
                end
            end
        end
        local color = appearance.color or preset.color or defaultPreset.color
        local ink = type(color) == "string" and colors[color] or color
        label:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
        label:SetJustifyH(appearance.justifyH or style.justifyH)
        label:SetJustifyV(appearance.justifyV or style.justifyV)
        local wrap = appearance.wrap
        if wrap == nil then wrap = style.wrap end
        label:SetWordWrap(wrap)
        label:SetShown(not not label:GetFont())
        if text ~= nil and label:GetFont() then label:SetText(text) end
    end

    frame:SetAppearance(options)
    frame:SetText(options.text)
    return frame
end
