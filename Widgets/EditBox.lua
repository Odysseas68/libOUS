local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods.CreateEditBox(context, parent, options)
    options = options or {}
    local style, colors, corner = lib.SettingsStyle(context, "editBox", options)
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)
    local fill, border = lib.SettingsSurface(frame, corner, style.radius, style.borderWidth,
        colors[style.background], colors[style.border])

    local edit = CreateFrame("EditBox", nil, frame)
    edit:SetAllPoints()
    edit:SetAutoFocus(false)
    edit:SetFontObject(_G[style.font])
    edit:SetTextInsets(style.padding, style.padding, 0, 0)
    if options.maxLetters ~= nil then edit:SetMaxLetters(options.maxLetters) end
    frame.input = edit

    local placeholder = edit:CreateFontString(nil, "OVERLAY", style.font)
    placeholder:SetPoint("LEFT", edit, "LEFT", style.padding, 0)
    placeholder:SetPoint("RIGHT", edit, "RIGHT", -style.padding, 0)
    placeholder:SetJustifyH("LEFT")
    placeholder:SetWordWrap(false)
    placeholder:SetText(options.placeholder or "")
    local focused, writing = false, false
    local last = edit:GetText() or ""
    local onValueChanged, onEnter, onEscape = options.onValueChanged, options.onEnter, options.onEscape
    local focusLossReason
    local function clearFocus(reason)
        focusLossReason = reason
        edit:ClearFocus()
        focusLossReason = nil
    end

    local function refresh()
        local enabled = edit:IsEnabled()
        fill(colors[enabled and style.background or style.disabledBackground])
        border(colors[not enabled and style.disabledBorder or focused and style.focusBorder or style.border])
        local ink = colors[enabled and style.text or style.disabledText]
        edit:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
        local hint = colors[enabled and style.placeholder or style.disabledText]
        placeholder:SetTextColor(hint.r, hint.g, hint.b, hint.a or 1)
        placeholder:SetShown(last == "" and not focused)
    end

    function frame.GetValue() return edit:GetText() or "" end
    function frame.SetValue(_, value, notify)
        assert(type(value) == "string", "EditBox value must be a string")
        local previous = last
        if value == previous then return false end
        writing = true
        edit:SetText(value)
        writing = false
        last = frame:GetValue()
        refresh()
        if last == previous then return false end
        if notify and onValueChanged then onValueChanged(frame, last) end
        return true
    end

    function frame.IsEnabled() return edit:IsEnabled() end
    function frame.SetEnabled(_, enabled)
        if not enabled then clearFocus("disable") end
        edit:SetEnabled(not not enabled)
        refresh()
    end

    edit:SetScript("OnTextChanged", function(_, userInput)
        if writing then return end
        local previous = last
        last = frame:GetValue()
        refresh()
        if userInput and last ~= previous and onValueChanged then onValueChanged(frame, last) end
    end)
    edit:SetScript("OnEditFocusGained", function() focused = true; refresh() end)
    edit:SetScript("OnEditFocusLost", function()
        focused = false
        refresh()
        if options.onFocusLost then options.onFocusLost(frame, focusLossReason) end
    end)
    edit:SetScript("OnHide", function() clearFocus("hide") end)
    edit:SetScript("OnEnterPressed", function()
        local value = frame:GetValue()
        clearFocus("enter")
        if onEnter then onEnter(frame, value) end
    end)
    edit:SetScript("OnEscapePressed", function()
        local value = frame:GetValue()
        clearFocus("escape")
        if onEscape then onEscape(frame, value) end
    end)
    frame:SetValue(options.value or "")
    if options.enabled == false then frame:SetEnabled(false) else refresh() end
    return frame
end
