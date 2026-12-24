local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local activeCapture
local modifiers = { ALT = true, CTRL = true, SHIFT = true }
local ignored = {
    ALT = true, LALT = true, RALT = true, CTRL = true, LCTRL = true, RCTRL = true,
    SHIFT = true, LSHIFT = true, RSHIFT = true, META = true, LMETA = true, RMETA = true, UNKNOWN = true,
}

local function chord(key, held)
    return (held.ALT and "ALT-" or "") .. (held.CTRL and "CTRL-" or "")
        .. (held.SHIFT and "SHIFT-" or "") .. key
end

local function normalize(value, allowMouse)
    if value == nil then return nil, true end
    if type(value) ~= "string" then return nil, false end
    local key = value:match("^%s*(.-)%s*$"):upper()
    if key == "" then return nil, true end
    local held = {}
    while true do
        local modifier, tail = key:match("^([A-Z]+)%-(.*)$")
        if not modifiers[modifier] then break end
        held[modifier], key = true, tail
    end
    if key == "" or ignored[key] or key == "ESCAPE" or (key ~= "-" and key:find("[%s%-]"))
        or key:find("^PAD") or key:find("^MOUSEWHEEL") then return nil, false end
    local button = key:match("^BUTTON(%d+)$")
    if key:find("^BUTTON") then
        if not button then return nil, false end
        local index = tonumber(button)
        if not allowMouse or index < 3 or index > 31 then return nil, false end
        key = "BUTTON" .. index
    end
    return chord(key, held), true
end

function lib.contextMethods.CreateKeybindInput(context, parent, options)
    options = options or {}
    local style = lib.SettingsStyle(context, "keybindInput", options)
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)
    local allowMouse = options.allowMouse == true
    local enabled = options.enabled ~= false
    local value, listener, rejectedText
    local button, clear

    local function refresh()
        local capturing = activeCapture == frame
        local text
        if capturing then
            text = rejectedText or (allowMouse and style.mouseCaptureText or style.captureText)
        elseif value then
            text = (options.formatValue and options.formatValue(value, frame)) or GetBindingText(value)
            if not text or text == "" then text = value end
        else
            text = options.unboundText or style.unboundText
        end
        button:SetLabel(text)
        button:SetSelected(capturing)
        button:SetEnabled(enabled)
        clear:SetEnabled(enabled and value ~= nil)
    end

    function frame.GetValue() return value end
    function frame.IsEnabled() return enabled end
    function frame.IsCapturing() return activeCapture == frame end

    function frame.CancelCapture()
        if activeCapture ~= frame then return false end
        activeCapture, rejectedText = nil, nil
        -- A hidden listener cannot intercept input, even when combat prevents changing propagation.
        listener:Hide()
        listener:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        listener:UnregisterEvent("PLAYER_REGEN_DISABLED")
        refresh()
        return true
    end

    function frame.SetEnabled(_, nextEnabled)
        enabled = not not nextEnabled
        if not enabled and frame:CancelCapture() then return end
        refresh()
    end

    local function assign(nextValue, notify)
        local normalized, valid = normalize(nextValue, allowMouse)
        if not valid then return false, style.invalidText end
        if normalized ~= value and options.validate then
            local accepted, reason = options.validate(frame, normalized)
            if not accepted then return false, reason or style.invalidText end
        end
        local previous = value
        value = normalized
        if not frame:CancelCapture() then refresh() end
        if value == previous then return false end
        if notify and options.onValueChanged then options.onValueChanged(frame, value) end
        return true
    end

    function frame.SetValue(_, nextValue, notify) return assign(nextValue, notify) end
    function frame.Clear(_, notify) return assign(nil, notify) end

    local function captureKey(key)
        if activeCapture ~= frame then return end
        if InCombatLockdown() or key == "ESCAPE" then frame:CancelCapture(); return end
        if ignored[key] or IsMetaKeyDown() then return end
        local held = { ALT = IsAltKeyDown(), CTRL = IsControlKeyDown(), SHIFT = IsShiftKeyDown() }
        local _, reason = assign(chord(key, held), true)
        if reason and activeCapture == frame then
            rejectedText = reason
            refresh()
        end
    end

    function frame.BeginCapture()
        if not enabled or not frame:IsVisible() or InCombatLockdown() or activeCapture == frame then return false end
        if activeCapture then activeCapture:CancelCapture() end
        local focus = GetCurrentKeyBoardFocus()
        if focus and focus.ClearFocus then focus:ClearFocus() end
        if not enabled or not frame:IsVisible() or InCombatLockdown() or activeCapture then return false end
        if not listener then
            listener = CreateFrame("Frame", nil, frame)
            listener:SetFrameStrata("FULLSCREEN_DIALOG")
            listener:Hide()
            listener:EnableKeyboard(true)
            listener:SetScript("OnKeyDown", function(_, key) captureKey(key) end)
            listener:SetScript("OnEvent", function(_, event)
                local overControl = button:IsMouseOver() or (clear:IsEnabled() and clear:IsMouseOver())
                if event == "PLAYER_REGEN_DISABLED" or not overControl then
                    frame:CancelCapture()
                end
            end)
        end
        activeCapture, rejectedText = frame, nil
        listener:SetPropagateKeyboardInput(false)
        listener:RegisterEvent("GLOBAL_MOUSE_DOWN")
        listener:RegisterEvent("PLAYER_REGEN_DISABLED")
        listener:Show()
        refresh()
        return true
    end

    local title
    if options.label and options.label ~= "" then
        title = context:CreateLabel(frame, {
            text = options.label, style = style.labelStyle, colors = options.colors,
        })
        title:SetPoint("LEFT")
    end
    button = context:CreateButton(frame, {
        style = style.button, colors = options.colors, media = options.media,
        onClick = function(_, mouseButton)
            if mouseButton == "LeftButton" then
                if not frame:CancelCapture() then frame:BeginCapture() end
            elseif allowMouse and frame:IsCapturing() then
                local key = GetConvertedKeyOrButton(mouseButton)
                if key:match("^BUTTON%d+$") and key ~= "BUTTON1" and key ~= "BUTTON2" then captureKey(key) end
            end
        end,
    })
    if allowMouse then button:RegisterForClicks("AnyUp") end
    clear = context:CreateIconButton(frame, {
        icon = false, style = style.clearButton, colors = options.colors, media = options.media,
        tooltip = { body = style.clearText }, onClick = function() frame:Clear(true) end,
    })
    clear:SetPoint("RIGHT")
    local function layout(_, width, height)
        local side = math.max(1, math.min(style.clearSize, height, width / 4))
        local left = title and math.min(options.labelWidth or style.labelWidth, width / 2) or 0
        if title then title:SetSize(math.max(1, left), math.max(1, height)) end
        clear:SetSize(side, side)
        local gap = math.min(style.gap, width / 16)
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", left + (title and gap or 0), 0)
        button:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -side - gap, 0)
    end
    frame:SetScript("OnSizeChanged", layout)
    frame:HookScript("OnHide", function() frame:CancelCapture() end)
    layout(frame, frame:GetSize())
    assign(options.value)
    refresh()
    return frame
end
