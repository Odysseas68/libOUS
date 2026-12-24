local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function setFont(region, path, size, flags)
    local ok, applied = pcall(region.SetFont, region, path, size, flags)
    return ok and applied
end

function lib.contextMethods.CreateMultilineEditBox(context, parent, options)
    options = options or {}
    local style, colors, corner = lib.SettingsStyle(context, "multilineEditBox", options)
    local wrap = options.wrap
    if wrap == nil then wrap = style.wrap end
    local readOnly = options.readOnly == true
    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(options.width or style.width, options.height or style.height)
    local fill, border = lib.SettingsSurface(frame, corner, style.radius, style.borderWidth,
        colors[style.background], colors[style.border])
    local scroll = context:CreateScrollContainer(frame, {
        hideWhenFits = true, smoothScroll = false, scrollStep = options.scrollStep or style.scrollStep,
        scrollBar = options.scrollBar or style.scrollBar,
    })
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", style.padding, -style.padding)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -style.padding, style.padding)
    local viewport, content = scroll.viewport, scroll.content

    local edit = CreateFrame("EditBox", nil, content)
    edit:SetPoint("TOPLEFT", content)
    edit:SetSize(1, 1)
    edit:SetAutoFocus(false)
    edit:SetMultiLine(true)
    edit:SetCountInvisibleLetters(true)
    if options.maxLetters ~= nil then edit:SetMaxLetters(options.maxLetters) end

    local fallback = _G[style.font] and style.font or "GameFontHighlight"
    edit:SetFontObject(fallback)
    local basePath, baseSize, baseFlags = edit:GetFont()
    local requested = context:ResolveMedia("multilineFont", options.font)
    local path = type(requested) == "string" and requested or basePath
    local size = options.fontSize or style.fontSize or baseSize
    if path and (path ~= basePath or size ~= baseSize) and not setFont(edit, path, size, baseFlags) then
        edit:SetFontObject(fallback)
        if path ~= basePath and size ~= baseSize and basePath and not setFont(edit, basePath, size, baseFlags) then
            edit:SetFontObject(fallback)
        end
    end

    local hint = edit:CreateFontString(nil, "OVERLAY", fallback)
    hint:SetPoint("TOPLEFT", edit)
    hint:SetJustifyH("LEFT")
    hint:SetJustifyV("TOP")
    hint:SetWordWrap(wrap)
    local livePath, liveSize, liveFlags = edit:GetFont()
    local hintPath, hintSize, hintFlags = hint:GetFont()
    if livePath and (hintPath ~= livePath or hintSize ~= liveSize or hintFlags ~= liveFlags)
        and not setFont(hint, livePath, liveSize, liveFlags) then
        hint:SetFontObject(fallback)
    end
    local placeholder = options.placeholder or style.placeholder
    local last, writing, focused = "", false, false
    local cursorX, cursorY, cursorWidth, cursorHeight, cursorPosition = 0, 0, 1, 0, 0
    local sizing

    local function revealCursor()
        if writing or sizing or not focused or not frame:IsVisible() then return end
        local width, height = viewport:GetSize()
        if width <= 0 or height <= 0 then return end
        local top = -cursorY
        local offset = scroll:GetScroll()
        if top < offset then
            scroll:SetScroll(top)
        elseif top + cursorHeight > offset + height then
            scroll:SetScroll(top + cursorHeight - height)
        end
        if not wrap then
            local left = viewport:GetHorizontalScroll()
            if cursorX < left then
                viewport:SetHorizontalScroll(math.max(0, cursorX))
            elseif cursorX + cursorWidth > left + width then
                local offsetX = math.min(viewport:GetHorizontalScrollRange(), cursorX + cursorWidth - width)
                viewport:SetHorizontalScroll(offsetX)
            end
        end
    end

    local function layout()
        if sizing then return end
        sizing = true
        local width = math.max(1, viewport:GetWidth())
        local editWidth = width
        if hint:GetFont() then
            if not wrap and last ~= "" then
                hint:SetText(last)
                editWidth = math.max(width, math.ceil(hint:GetUnboundedStringWidth()) + 2)
            end
            hint:SetText(placeholder)
        end
        hint:SetWidth(width)
        hint:SetShown(last == "" and not focused and not not hint:GetFont())
        if edit:GetWidth() ~= editWidth then edit:SetWidth(editWidth) end
        -- Native multiline EditBox adjusts its height as the wrapped text changes.
        content:SetSize(editWidth, math.max(1, viewport:GetHeight(), edit:GetHeight()))
        if not wrap then
            local horizontal = math.min(viewport:GetHorizontalScroll(), viewport:GetHorizontalScrollRange())
            if horizontal ~= viewport:GetHorizontalScroll() then viewport:SetHorizontalScroll(horizontal) end
        end
        sizing = false
        revealCursor()
    end

    local function refresh()
        local enabled = edit:IsEnabled()
        local background = not enabled and style.disabledBackground
            or readOnly and style.readOnlyBackground or style.background
        fill(colors[background])
        border(colors[not enabled and style.disabledBorder or focused and style.focusBorder or style.border])
        local ink = colors[not enabled and style.disabledText or readOnly and style.readOnlyText or style.text]
        edit:SetTextColor(ink.r, ink.g, ink.b, ink.a or 1)
        local hintInk = colors[enabled and style.placeholderColor or style.disabledText]
        hint:SetTextColor(hintInk.r, hintInk.g, hintInk.b, hintInk.a or 1)
    end

    local onTextChanged = options.onTextChanged
    function frame.GetText() return last end
    function frame.IsEnabled() return edit:IsEnabled() end
    function frame.SetEnabled(_, enabled)
        if not enabled then edit:ClearFocus() end
        edit:SetEnabled(not not enabled)
        scroll:SetEnabled(enabled)
        refresh()
    end

    function frame.SetText(_, text, notify)
        assert(type(text) == "string", "Multiline EditBox text must be a string")
        local previous = last
        if not livePath or text == previous then return false end
        writing = true
        edit:SetText(text)
        writing = false
        last = edit:GetText() or ""
        cursorPosition = edit:GetCursorPosition()
        layout()
        if last == previous then return false end
        if notify and onTextChanged then onTextChanged(frame, last) end
        return true
    end

    function frame.Clear(_, notify) return frame:SetText("", notify) end

    edit:SetScript("OnTextChanged", function(_, userInput)
        if writing then return end
        local text = edit:GetText() or ""
        if text == last then return end
        if readOnly or not edit:IsEnabled() then
            -- Keep native focus, selection and copy usable. Revert edit gestures without notifying the consumer.
            writing = true
            edit:SetText(last)
            edit:SetCursorPosition(math.min(cursorPosition, #last))
            writing = false
            layout()
            return
        end
        last = text
        cursorPosition = edit:GetCursorPosition()
        layout()
        if userInput and onTextChanged then onTextChanged(frame, last) end
    end)
    edit:SetScript("OnCursorChanged", function(_, x, y, width, height)
        cursorX, cursorY, cursorWidth, cursorHeight = x, y, math.max(1, width), height
        if not writing and edit:GetText() == last then cursorPosition = edit:GetCursorPosition() end
        revealCursor()
    end)
    edit:SetScript("OnSizeChanged", layout)
    edit:SetScript("OnEditFocusGained", function() focused = true; refresh(); layout() end)
    edit:SetScript("OnEditFocusLost", function()
        focused = false
        edit:HighlightText(0, 0)
        refresh()
        layout()
    end)
    edit:SetScript("OnEnterPressed", function()
        if not readOnly and edit:IsEnabled() then
            -- Insert uses the native cursor and replaces any selected text.
            local previous = last
            writing = true
            edit:Insert("\n")
            writing = false
            last = edit:GetText() or ""
            cursorPosition = edit:GetCursorPosition()
            layout()
            if last ~= previous and onTextChanged then onTextChanged(frame, last) end
        end
    end)
    edit:SetScript("OnEscapePressed", function() edit:ClearFocus() end)
    edit:SetScript("OnHide", function() edit:ClearFocus() end)
    edit:HookScript("OnMouseUp", revealCursor)
    viewport:EnableMouse(true)
    viewport:HookScript("OnMouseDown", function(_, button)
        if button == "LeftButton" and edit:IsEnabled() then edit:SetFocus() end
    end)
    viewport:HookScript("OnSizeChanged", layout)
    if livePath then frame:SetText(options.text or "") end
    frame:SetEnabled(livePath ~= nil and options.enabled ~= false)
    layout()
    return frame
end
