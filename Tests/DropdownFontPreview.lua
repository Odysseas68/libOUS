-- Run from the project root with lua5.1 Tests/DropdownFontPreview.lua.
_G.strmatch = string.match
local addon = {}
local manifest = assert(io.open("libOUS.xml"))
local scripts = manifest:read("*a")
manifest:close()
for path in scripts:gmatch('<Script file="([^"]+)"') do
    assert(loadfile((path:gsub("\\", "/"))))("libOUS_Demo", addon)
end

local frames, Widget = {}, {}
local keyboardFocus
local noop = function() end
Widget.__index = function(_, key)
    if Widget[key] then return Widget[key] end
    if key:match("^Set") or key:match("^Register") or key:match("^Enable") then return noop end
end

function CreateFrame(kind, name, parent)
    local frame = setmetatable({ kind = kind, parent = parent, shown = true, enabled = true, children = {},
        points = {}, scripts = {}, events = {}, width = 0, height = 0 }, Widget)
    frames[#frames + 1] = frame
    if parent then parent.children[#parent.children + 1] = frame end
    if name then _G[name] = frame end
    return frame
end

function hooksecurefunc(object, method, hook)
    local original = assert(object[method])
    object[method] = function(...)
        local first, second = original(...)
        hook(...)
        return first, second
    end
end

function Widget:SetScript(key, fn)
    self.scripts[key] = fn
    if key == "OnMouseWheel" and fn then self.wheelEnabled = true end
end
function Widget:EnableMouseWheel(enabled) self.wheelEnabled = enabled end
function Widget:GetScript(key) return self.scripts[key] end
function Widget:HasScript(key) return key ~= "OnDisable" or self.kind == "Button" or self.kind == "EditBox" end
function Widget:SetPropagateKeyboardInput(enabled) self.propagatesKeys = enabled end
function Widget:EnableKeyboard(enabled) self.keyboardEnabled = enabled end
function Widget:RegisterForDrag(...) self.dragButtons = {...} end
function Widget:HookScript(key, fn)
    local previous = self.scripts[key]
    self.scripts[key] = previous and function(...) previous(...) fn(...) end or fn
end
function Widget:Fire(key, ...) if self.scripts[key] then self.scripts[key](self, ...) end end
function Widget:RegisterEvent(event) self.events[event] = true end
function Widget:UnregisterEvent(event) self.events[event] = nil end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Widget:Show()
    if self.shown then return end
    self.shown = true
    self:Fire("OnShow")
end
function Widget:Hide()
    local wasVisible = self:IsVisible()
    self.shown = false
    self:Fire("OnHide")
    if not wasVisible then return end
    local function hideChildren(parent)
        for _, child in ipairs(parent.children) do
            if child:IsShown() then
                child:Fire("OnHide")
                hideChildren(child)
            end
        end
    end
    hideChildren(self)
end
function Widget:SetShown(value) if value then self:Show() else self:Hide() end end
function Widget:IsEnabled() return self.enabled end
function Widget:SetEnabled(value)
    if self.enabled == value then return end
    self.enabled = value
    self:Fire(value and "OnEnable" or "OnDisable")
end
function Widget:Disable() self:SetEnabled(false) end
function Widget:SetSize(width, height)
    if self.width == width and self.height == height then return end
    self.width, self.height = width, height
    self:Fire("OnSizeChanged", width, height)
end
function Widget:SetWidth(width) self:SetSize(width, self.height) end
function Widget:SetHeight(height) self:SetSize(self.width, height) end
function Widget:GetWidth() return self.width end
function Widget:GetHeight() return self.height end
function Widget:GetSize() return self.width, self.height end
function Widget:GetParent() return self.parent end
function Widget:SetParent(parent)
    if self.parent then
        for index, child in ipairs(self.parent.children) do
            if child == self then table.remove(self.parent.children, index); break end
        end
    end
    self.parent = parent
    if parent then parent.children[#parent.children + 1] = self end
end
function Widget:GetChildren()
    local children = {}
    for _, child in ipairs(self.children) do
        if child.kind ~= "FontString" and child.kind ~= "Texture" and child.kind ~= "Line" then
            children[#children + 1] = child
        end
    end
    return unpack(children)
end
function Widget:GetRegions()
    local regions = {}
    for _, child in ipairs(self.children) do
        if child.kind == "FontString" or child.kind == "Texture" or child.kind == "Line" then
            regions[#regions + 1] = child
        end
    end
    return unpack(regions)
end
function Widget:IsObjectType(kind) return self.kind == kind end
function Widget:SetClipsChildren(value) self.clipsChildren = value end
function Widget:DoesClipChildren() return self.clipsChildren == true end
function Widget:SetPoint(point, ...)
    for index, anchor in ipairs(self.points) do
        if anchor[1] == point then self.points[index] = {point, ...}; return end
    end
    self.points[#self.points + 1] = {point, ...}
end
function Widget:GetPoint(index) return unpack(self.points[index], 1, 5) end
function Widget:GetNumPoints() return #self.points end
function Widget:ClearAllPoints() self.points = {} end
function Widget:GetFrameLevel() return self.level or (self.parent and self.parent:GetFrameLevel() + 1 or 1) end
function Widget:SetFrameLevel(level) self.level = level end
function Widget.Raise() end
function Widget:StartMoving() self.moving = true end
function Widget:StartSizing(point) self.sizing = point end
function Widget:StopMovingOrSizing() self.moving, self.sizing = false, nil end
function Widget:IsProtected() return self.protected == true end
function Widget:IsForbidden() return self.forbidden == true end
function Widget:CanChangeProtectedState() return not self.restricted and not self.protected end
function Widget:SetDontSavePosition(value) self.dontSavePosition = value end
function Widget:GetTop()
    local point = self.points[1]
    if self.parent == UIParent and point and point[1] == "TOPLEFT"
        and point[2] == UIParent and point[3] == "TOPLEFT" then
        return UIParent:GetTop() * UIParent:GetEffectiveScale() / self:GetEffectiveScale() + point[5]
    end
    return self.top or 460
end
function Widget:GetBottom() return self.bottom or 430 end
function Widget:GetCenter() return self.centerX, self.centerY end
function Widget:GetEffectiveScale()
    return self.scale or (self.localScale or 1) * (self.parent and self.parent:GetEffectiveScale() or 1)
end
function Widget:SetScale(scale) self.localScale = scale end
function Widget:GetScale() return self.localScale or 1 end
function Widget:GetLeft()
    local point = self.points[1]
    if self.parent == UIParent and point and point[1] == "TOPLEFT"
        and point[2] == UIParent and point[3] == "TOPLEFT" then
        return UIParent:GetLeft() * UIParent:GetEffectiveScale() / self:GetEffectiveScale() + point[4]
    end
    return self.left or 0
end
function Widget:GetRight() return self.right end
function Widget:IsMouseOver() return self.mouseOver == true end
function Widget:SetFrameStrata(strata) self.strata = strata end
function Widget:GetFrameStrata() return self.strata or (self.parent and self.parent:GetFrameStrata() or "MEDIUM") end
function Widget:EnableMouse(enabled) self.mouseEnabled = enabled end
function Widget:SetMouseClickEnabled(enabled) self.mouseClickEnabled = enabled end
function Widget:SetClampedToScreen(clamped) self.clamped = clamped end
function Widget:GetStringWidth() return #(self.text or "") * 6 end
function Widget:GetUnboundedStringWidth() return self:GetStringWidth() * (self.textScale or 1) end
function Widget:SetJustifyH(value) self.justifyH = value end
function Widget:SetJustifyV(value) self.justifyV = value end
function Widget:SetWordWrap(value) self.wrap = value end
function Widget:CanWordWrap() return self.wrap ~= false end
function Widget:SetMaxLines(lines) self.maxLines = lines end
function Widget:GetMaxLines() return self.maxLines or 0 end
function Widget:SetTextScale(scale) self.textScale = scale end
function Widget:SetVertexColor(...) self.tint = {...} end
function Widget:SetVertexOffset(index, x, y)
    self.vertices = self.vertices or {}
    self.vertices[index] = { x, y }
end
function Widget:SetStartPoint(...) self.startPoint = {...} end
function Widget:SetEndPoint(...) self.endPoint = {...} end
function Widget:SetThickness(value) self.thickness = value end
function Widget:SetMouseMotionEnabled(value) self.mouseMotionEnabled = value end
function Widget:SetColorTexture(...) self.color = {...} end
function Widget:SetBackdrop(backdrop) self.backdrop = backdrop end
function Widget:SetTexture(texture) self.texture = texture end
function Widget:SetAlpha(alpha) self.alpha = alpha end
function Widget:SetDesaturated(value) self.desaturated = value end
function Widget:SetCooldown(...) self.cooldownArgs = { ... } end
function Widget:Clear() self.cooldownArgs = nil end
function Widget:GetCooldownTimes()
    if self.nativeCooldownTimes then return unpack(self.nativeCooldownTimes) end
    return self.cooldownArgs[1] * 1000, self.cooldownArgs[2] * 1000
end
function Widget:SetDrawSwipe(value) self.drawSwipe = value end
function Widget:SetHideCountdownNumbers(value) self.hideNumbers = value end
function Widget:SetTextColor(...) self.textColor = { ... } end
function Widget:SetOrientation(orientation) self.orientation = orientation end
function Widget:SetReverseFill(reversed) self.reversed = reversed end
function Widget:SetStatusBarColor(...) self.fillColor = {...} end
function Widget:SetStatusBarTexture(asset)
    if asset == "RejectedStatusBar" then return false end
    self.fillTexture = asset
    return true
end
function Widget:SetGradient(...) self.gradient = {...} end
function Widget:SetMultiLine(value) self.multiline = value end
function Widget:SetMaxLetters(value) self.maxLetters = value end
function Widget:GetCursorPosition() return self.cursor or #(self.text or "") end
function Widget:SetCursorPosition(value) self.cursor = value end
function Widget:HighlightText(first, last) self.selection = { first, last } end
function Widget:Insert(text)
    local cursor = self:GetCursorPosition()
    local value = self:GetText()
    self:SetText(value:sub(1, cursor) .. text .. value:sub(cursor + 1), true)
    self:SetCursorPosition(cursor + #text)
end
function Widget.GetStringHeight() return 12 end
function Widget:HasFocus() return self.focused == true end
function Widget:SetFocus()
    if keyboardFocus and keyboardFocus ~= self then keyboardFocus:ClearFocus() end
    keyboardFocus = self
    self.focused = true
    self:Fire("OnEditFocusGained")
end
function Widget:ClearFocus()
    if not self:HasFocus() then return end
    if keyboardFocus == self then keyboardFocus = nil end
    self.focused = false
    self:Fire("OnEditFocusLost")
end
function Widget:CreateLine() return CreateFrame("Line", nil, self) end
function Widget:CreateTexture() return CreateFrame("Texture", nil, self) end
function Widget:SetThumbTexture() self.thumb = self:CreateTexture() end
function Widget:GetThumbTexture() return self.thumb end
function Widget:SetMinMaxValues(low, high) self.low, self.high = low, high; self:SetValue(low) end
function Widget:SetValue(value)
    value = math.max(self.low, math.min(self.high, value))
    if value ~= self.value then self.value = value; self:Fire("OnValueChanged", value) end
end
function Widget:GetValue() return self.value end
function Widget:SetScrollChild(child) self.scrollChild = child end
function Widget:GetVerticalScrollRange() return math.max(0, self.scrollChild.height - self.height) end
function Widget:GetHorizontalScrollRange() return math.max(0, self.scrollChild.width - self.width) end
function Widget:GetHorizontalScroll() return self.horizontal or 0 end
function Widget:SetHorizontalScroll(offset) self.horizontal = offset end
function Widget:GetVerticalScroll() return self.offset or 0 end
function Widget:SetVerticalScroll(offset)
    self.offset = offset
    self:Fire("OnVerticalScroll", offset)
end
function Widget:UpdateScrollChildRect() self:Fire("OnScrollRangeChanged", 0, self:GetVerticalScrollRange()) end

local fallback, rejectFallback, rejectObject = "Fonts/Theme.ttf", false, false
local coldFailure
function Widget:CreateFontString(_, _, template)
    local label = CreateFrame("FontString", nil, self)
    label.template = template
    if template then label.font = fallback end
    return label
end
function Widget:GetFont() return self.font, self.fontSize or 12, self.fontFlags or "" end
function Widget.GetFontObject() return fallback end
function Widget:SetFontObject(font)
    self.objectWrites = (self.objectWrites or 0) + 1
    if rejectObject and self ~= self.parent.label then return end
    self.font = font == "GameFontHighlight" and fallback or font
end
function Widget:SetFont(path, size, flags)
    if path == "Cold.ttf" and coldFailure then
        self.font, coldFailure = path, false
        return false
    end
    if path == "Thrown.ttf" then error("rejected by native font loader") end
    if path == "Rejected.ttf" or (path == fallback and rejectFallback and self ~= self.parent.label) then
        self.font = nil
        return false
    end
    self.font = path
    self.fontSize = size
    self.fontFlags = flags
    return path ~= nil
end
function Widget.GetTextColor() return 1, 1, 1, 1 end
function Widget:SetText(text, userInput)
    if self.kind == "FontString" then
        assert(self.font, "FontString:SetText(): Font not set")
        self.fontAtText = self.font
        self.textWrites = (self.textWrites or 0) + 1
    end
    self.text = self.maxLetters and self.maxLetters > 0 and text:sub(1, self.maxLetters) or text
    self:Fire("OnTextChanged", userInput)
end
function Widget:GetText() return self.text end
function Widget:SetFormattedText(format, ...) self:SetText(format:format(...)) end
function Widget:ClearText() self.text = "" end
function Widget:GetUnboundedStringWidthForText(text) return self.font and #text * 6 or 0 end

UIParent = CreateFrame("Frame")
UIParent:SetSize(1280, 720)
UIParent.left = 0
UIParent.left, UIParent.right = 0, 1280
UISpecialFrames, SlashCmdList = {}, {}
C_UIFileAsset = { IsKnownFile = function(path) return path ~= "Missing.ttf" and path ~= "Missing.tga" end }
SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 856, IG_CHARACTER_INFO_OPEN = 839 }
local playedSounds, stoppedSounds = {}, {}
function PlaySound(id, ...)
    assert(select("#", ...) == 0)
    playedSounds[#playedSounds + 1] = { "kit", id }
    return true, #playedSounds
end
function PlaySoundFile(path, channel)
    playedSounds[#playedSounds + 1] = { "file", path, channel }
    return true, #playedSounds
end
function StopSound(handle) stoppedSounds[#stoppedSounds + 1] = handle end
local itemData = {
    [117] = { texture = 1117, quality = 1, cached = true },
    [6948] = { texture = 16948, quality = 1, cached = true },
    [101] = { quality = 3 },
    [102] = { texture = 1102, quality = 2 },
}
local itemRequests, lastItemLookup = {}, nil
C_Item = {
    DoesItemExistByID = function(id) return itemData[id] ~= nil end,
    IsItemDataCachedByID = function(id) return itemData[id].cached == true end,
    GetItemIconByID = function(id) return itemData[id].texture end,
    GetItemInfo = function(identifier)
        lastItemLookup = identifier
        local id = type(identifier) == "number" and identifier or tonumber(identifier:match("^item:(%d+)"))
        local data = itemData[id]
        if data and data.cached then
            return "Item", nil, data.quality, nil, nil, nil, nil, nil, nil, data.cachedTexture
        end
    end,
    GetItemQualityColor = function(quality) return 0.1, quality / 4, 0.8 end,
    RequestLoadItemDataByID = function(id) itemRequests[#itemRequests + 1] = id end,
}
C_Spell = {
    DoesSpellExist = function(id) return id == 133 or id == 116 end,
    GetSpellTexture = function(id) return 2000 + id end,
}
GameTooltip = CreateFrame("GameTooltip", nil, UIParent)
GameTooltip:Hide()
function GameTooltip:SetOwner(owner, anchor) self.owner, self.anchor = owner, anchor end
function GameTooltip:IsOwned(owner) return self.owner == owner end
function GameTooltip:SetItemByID(id) self.payload = id end
function GameTooltip:SetSpellByID(id) self.payload = id end
function GameTooltip:SetHyperlink(link) self.payload = link end
local secretValue = 123.125
function issecretvalue(value) return rawequal(value, secretValue) end
local mockTime = 500
function GetTime() return mockTime end
local hoverTimer
C_Timer = {
    NewTimer = function(delay, callback)
        hoverTimer = { delay = delay, callback = callback, Cancel = function(self) self.cancelled = true end }
        return hoverTimer
    end,
}
local combat, cursorX, cursorY, mouseDown = false, 0, 0, false
local shiftDown, altDown, ctrlDown, metaDown = false, false, false, false
function InCombatLockdown() return combat end
function IsShiftKeyDown() return shiftDown end
function IsAltKeyDown() return altDown end
function IsControlKeyDown() return ctrlDown end
function IsMetaKeyDown() return metaDown end
function GetBindingText(binding) return binding == "F8" and "Localized F8" or "" end
function GetConvertedKeyOrButton(button)
    local buttons = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3" }
    return buttons[button] or (button:gsub("^Button", "BUTTON"))
end
function GetCursorPosition() return cursorX, cursorY end
function IsMouseButtonDown(button) return button == "LeftButton" and mouseDown end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a or 1 } end
function GetCurrentKeyBoardFocus() return keyboardFocus end

local function find(list, predicate)
    for _, widget in ipairs(list) do
        if predicate(widget) then return widget end
    end
end
local function click(control) control:Fire("OnClick", "LeftButton") end
local function open(control)
    click(control)
    local popup = assert(find(frames, function(frame) return frame.events.GLOBAL_MOUSE_DOWN end))
    local scroll = assert(find(popup.children, function(frame) return frame.viewport end))
    scroll.viewport:SetSize(220, 100)
    for _, row in ipairs(scroll.content.children) do row:SetWidth(200) end
    return popup, scroll.content.children, scroll.viewport
end

local uninitialized = UIParent:CreateFontString(nil, "OVERLAY")
local ok, failure = pcall(uninitialized.SetText, uninitialized, "Aa")
assert(not ok and failure:find("Font not set", 1, true))
local context = addon.libOUS:CreateContext("Font hotfix test")
local changes = 0
local dropdown = context:CreateDropdown(UIParent, {
    entries = {{value = "Preview", font = "Preview.ttf"}, {value = "Missing", font = "Missing.ttf"}},
    onValueChanged = function(_, value) assert(value == "Preview"); changes = changes + 1 end,
})
local popup, rows = open(dropdown)
local first = rows[1]
local specimen = assert(find(first.children, function(child) return child.text == "Aa" end))
assert(specimen.fontAtText == fallback and specimen.font == "Preview.ttf" and specimen:IsShown())
assert(specimen.fontSize == 12 and specimen.fontFlags == "")
assert(first.label.text == "Preview" and first.label.font == fallback and rows[2].label.text == "Missing")
first.mouseOver = true
first:Fire("OnEnter")
assert(not hoverTimer)
click(first)
assert(changes == 1 and dropdown:GetValue() == "Preview" and not popup:IsShown())

dropdown:SetEntries({{value = "Preview", font = "Rejected.ttf"}})
popup, rows = open(dropdown)
assert(rows[1] == first and specimen.font == fallback and not specimen:IsShown() and changes == 1)
popup:Hide()
dropdown:SetEntries({{value = "Preview"}})
popup, rows = open(dropdown)
assert(rows[1] == first and specimen.font == fallback and not specimen:IsShown())
popup:Hide()

rejectFallback, rejectObject = true, true
local unavailable = context:CreateDropdown(UIParent, {entries = {{value = "Visible", font = "Preview.ttf"}}})
popup, rows = open(unavailable)
assert(rows[1].label.text == "Visible" and rows[1].label.font == fallback)
assert(not find(rows[1].children, function(child) return child.text == "Aa" end))
popup:Hide()
rejectObject = false
popup, rows = open(unavailable)
specimen = assert(find(rows[1].children, function(child) return child.text == "Aa" end))
assert(specimen.fontAtText == fallback and specimen.font == "Preview.ttf")
popup:Hide()
rejectFallback = false

local fontTooltipText = "Preview text\n456 !?"
local hoverChanges = 0
local hoverDropdown = context:CreateDropdown(UIParent, {
    fontPreviewTooltip = true, fontPreviewTooltipDelay = 0.3, fontPreviewTooltipSize = 21,
    fontPreviewTooltipWidth = 75, fontPreviewTooltipText = fontTooltipText,
    scroll = { smoothScroll = true },
    entries = {{value = "Preview", font = "Preview.ttf"}, {value = "None"}},
    onValueChanged = function() hoverChanges = hoverChanges + 1 end,
})
local viewport
popup, rows, viewport = open(hoverDropdown)
first = rows[1]
popup.left, popup.right, first.left, first.right = 100, 330, 108, 310
local function enter(row)
    row.mouseOver = true
    row:Fire("OnEnter")
end
local function tooltipFrame()
    return find(frames, function(frame) return frame.strata == "TOOLTIP" end)
end
enter(first)
assert(hoverTimer.delay == 0.3 and not tooltipFrame())
local cancelledTimer = hoverTimer
first.mouseOver = false
first:Fire("OnLeave")
assert(hoverTimer.cancelled)
enter(first)
cancelledTimer.callback()
assert(not tooltipFrame())
hoverTimer.callback()
local tip = assert(tooltipFrame())
local tipSample = assert(find(tip.content.children, function(child) return child.text == fontTooltipText end))
assert(tipSample.fontAtText == "Preview.ttf" and tipSample.fontSize == 21)
assert(tip:IsShown() and tip.parent == UIParent and tip.clamped and tip.mouseEnabled == false)
assert(tip.width == 75 and select(2, tip:GetPoint(1)) == first)
assert(tip:GetPoint(1) == "TOPLEFT" and select(4, tip:GetPoint(1)) == 26)
assert(hoverChanges == 0 and hoverDropdown:GetValue() == nil)
viewport:Fire("OnVerticalScroll", 4)
assert(not tip:IsShown())
popup.left, popup.right, first.left, first.right = 1000, 1270, 1008, 1250
enter(first)
hoverTimer.callback()
assert(tip:IsShown() and tip:GetPoint(1) == "TOPRIGHT" and select(4, tip:GetPoint(1)) == -14)
enter(first)
viewport:Fire("OnMouseWheel", -1)
assert(hoverTimer.cancelled and not tip:IsShown())
enter(first)
hoverDropdown:SetEntries({{value = "Different", font = "Different.ttf"}})
assert(hoverTimer.cancelled and not tip:IsShown() and not popup:IsShown())
popup, rows = open(hoverDropdown)
assert(rows[1] == first)
enter(first)
hoverTimer.callback()
assert(tip:IsShown() and tipSample.fontAtText == "Different.ttf")
hoverDropdown:Disable()
assert(not tip:IsShown() and not popup:IsShown())
hoverDropdown:SetEnabled(true)
popup, rows = open(hoverDropdown)
enter(rows[1])
hoverDropdown:Hide()
assert(hoverTimer.cancelled and not tip:IsShown() and not popup:IsShown())
hoverDropdown:Show()
hoverDropdown:SetEntries({{value = "Rejected", font = "Rejected.ttf"}, {value = "No font"}})
popup, rows = open(hoverDropdown)
local textWrites = tipSample.textWrites
enter(rows[1])
hoverTimer.callback()
assert(not tip:IsShown() and tipSample.textWrites == textWrites)
local previousTimer = hoverTimer
enter(rows[2])
assert(hoverTimer == previousTimer)
popup:Hide()

local immediate = context:CreateDropdown(UIParent, {
    fontPreviewTooltip = true, fontPreviewTooltipDelay = 0,
    fontPreviewTooltipPosition = { point = "BOTTOMLEFT", relativePoint = "TOPLEFT", x = 5, y = 8 },
    entries = {{value = "Immediate", font = "Preview.ttf"}},
})
popup, rows = open(immediate)
enter(rows[1])
local instantTip = assert(find(frames, function(frame) return frame ~= tip and frame.strata == "TOOLTIP" end))
assert(instantTip:IsShown() and instantTip:GetPoint(1) == "BOTTOMLEFT")
assert(select(4, instantTip:GetPoint(1)) == 5 and select(5, instantTip:GetPoint(1)) == 8)
local defaultText = "The quick brown fox\n0123456789 !?%"
assert(find(instantTip.content.children, function(child) return child.text == defaultText end))
assert(instantTip.width == 19 * 6 + 2 * context:GetTheme().tooltip.padding)
popup:Fire("OnKeyDown", "ESCAPE")
assert(not instantTip:IsShown() and not popup:IsShown())

assert(loadfile("Demo/libOUS_Demo/Demo.lua"))("libOUS_Demo", addon)
SlashCmdList.LIBOUSDEMO()
local general = assert(find(frames, function(frame) return frame.kind == "FontString" and frame.text == "General" end))
click(general.parent)
local function demoCategory(name)
    local tab = assert(find(frames, function(frame)
        return frame.text == name and frame.kind == "FontString" and frame.parent:GetWidth() == 72 and frame:IsVisible()
    end)).parent
    click(tab)
    return tab.parent.parent:GetPage(name), tab.parent.parent
end
demoCategory("Media")
local caption = "Discipline. Clarity. Adventure."
local demoCaption = assert(find(frames, function(frame)
    return frame.kind == "FontString" and frame.text == caption and frame.parent.height == 62
end))
local demoSpecimen = assert(find(demoCaption.parent.children, function(frame)
    return frame.kind == "FontString" and frame ~= demoCaption
end))
assert(demoCaption.fontAtText == fallback and demoCaption:IsShown() and demoSpecimen.font == fallback)
assert(not demoSpecimen:IsShown())

local sharedMedia = LibStub:NewLibrary("LibSharedMedia-3.0", 1)
function sharedMedia.List(_, category)
    if category == "font" then return {"Preview", "Rejected"} end
end
function sharedMedia.HashTable(_, category)
    if category == "font" then return {Preview = "Preview.ttf", Rejected = "Rejected.ttf"} end
end
local fontDropdown = assert(find(frames, function(frame)
    return frame.kind == "FontString" and frame.text == "Registered font"
end)).parent
popup, rows = open(fontDropdown)
assert(rows[1].label.fontAtText == "Preview.ttf" and rows[1].label.font == "Preview.ttf")
assert(rows[1].label.fontSize == 11 and rows[1].label.fontFlags == "OUTLINE")
local ousFallback = "Fonts\\FRIZQT__.TTF"
assert(rows[2].label.fontAtText == ousFallback and rows[2].label.text == "Rejected")
assert(rows[2].label.fontFlags == "OUTLINE" and rows[1]:GetHeight() == 32)
assert(rows[1].label.template == "GameFontNormalSmall" and rows[1].label.textWrites == 1)
assert(rows[1].label.objectWrites == 1)
local firstLabel = rows[1].label
for _, row in ipairs(rows) do
    assert(not find(row.children, function(child) return child.text == "Aa" end))
end
enter(rows[1])
assert(hoverTimer.delay == 0.25)
hoverTimer.callback()
local demoTooltip = assert(find(frames, function(frame) return frame.strata == "TOOLTIP" and frame:IsShown() end))
local demoHoverSample = assert(find(demoTooltip.content.children, function(frame)
    return frame.text == "The quick brown fox\n0123456789 !?%"
end))
assert(demoHoverSample.fontAtText == "Preview.ttf" and demoHoverSample.fontSize == 18)
assert(demoHoverSample.fontFlags == "")
click(rows[1])
assert(not popup:IsShown() and not demoTooltip:IsShown() and demoSpecimen:IsShown())
assert(demoSpecimen.fontAtText == fallback and demoSpecimen.font == "Preview.ttf")
popup, rows = open(fontDropdown)
assert(rows[1].label == firstLabel and firstLabel.objectWrites == 2 and firstLabel.textWrites == 2)
click(rows[2])
assert(not popup:IsShown() and not demoSpecimen:IsShown())
assert(demoSpecimen.font == fallback and demoCaption:IsShown())
local writes = demoSpecimen.textWrites
rejectFallback, rejectObject = true, true
fontDropdown:SetValue("Preview", true)
assert(not demoSpecimen:IsShown() and demoSpecimen.textWrites == writes and demoCaption:IsShown())

rejectFallback, rejectObject = false, false
function sharedMedia.List(_, category)
    if category == "font" then return {"Cold", "Thrown"} end
end
function sharedMedia.HashTable(_, category)
    if category == "font" then return { Cold = "Cold.ttf", Thrown = "Thrown.ttf" } end
end
coldFailure = true
popup, rows = open(fontDropdown)
local coldLabel = rows[1].label
assert(coldLabel == firstLabel and not coldFailure)
assert(coldLabel.font == "Cold.ttf" and coldLabel.text == "Cold" and coldLabel.fontAtText == "Cold.ttf")
assert(rows[2].label.fontAtText == ousFallback and rows[2].label.text == "Thrown")
popup:Hide()
popup, rows = open(fontDropdown)
assert(rows[1].label == coldLabel and coldLabel.fontAtText == "Cold.ttf" and coldLabel.text == "Cold")
assert(coldLabel.fontSize == 11 and coldLabel.fontFlags == "OUTLINE")
popup:Hide()

local multiPreview = context:CreateDropdown(UIParent, {
    multiSelect = true, fontPreviewInLabel = true,
    entries = {{value = "Preview", font = "Preview.ttf"}, {value = "Second", font = "Different.ttf"}},
})
popup, rows = open(multiPreview)
assert(rows[1].label.fontAtText == "Preview.ttf" and rows[1].label.textWrites == 1)
click(rows[1])
click(rows[2])
assert(popup:IsShown() and #multiPreview:GetSelectedValues() == 2)
popup:Hide()
print("Dropdown font initialization, OUS2 population, fallback and hover tooltip regressions passed.")

local label = context:CreateLabel(UIParent, {
    text = "Wrapped label", style = "heading", width = 145, height = 37, wrap = true,
    justifyH = "RIGHT", justifyV = "TOP", font = { lsm = "font", name = "Cold" }, fontSize = 17,
})
local ink = label.children[1]
assert(label:GetWidth() == 145 and label:GetHeight() == 37 and label:GetText() == "Wrapped label")
assert(ink.fontAtText == "Cold.ttf" and ink.fontSize == 17 and ink.wrap)
assert(ink.justifyH == "RIGHT" and ink.justifyV == "TOP")
label:SetAppearance({ font = "Rejected.ttf", fontSize = 15, color = {r = 1, g = 1, b = 1} })
assert(ink.fontAtText == fallback and ink.fontSize == 15 and not ink.wrap)
label:SetAppearance({ font = { lsm = "font", name = "Unregistered" } })
label:SetText("New label")
assert(ink.fontAtText == fallback and ink.text == "New label" and label:GetTextWidth() == 54)
label:SetSize(250, 48)
assert(label:GetWidth() == 250 and label:GetHeight() == 48)

local rule = context:CreateSeparator(UIParent, { width = 200, title = "Title", titleSpacing = 5, opacity = 0.5 })
local leftRule, titleFrame, rightRule = unpack(rule.children)
assert(leftRule.width == 80 and rightRule.width == 80 and leftRule.color[4] == 0.5)
assert(titleFrame:GetText() == "Title")
rule:SetWidth(160)
assert(leftRule.width == 60 and rightRule.width == 60)
rule:SetWidth(20)
assert(titleFrame.width == 20 and not leftRule:IsShown() and not rightRule:IsShown())
rule:SetTitle(nil)
assert(leftRule:IsShown() and leftRule.width == 20 and not titleFrame:IsShown())
local vertical = context:CreateSeparator(UIParent, { orientation = "VERTICAL", thickness = 3, title = "Ignored" })
vertical:SetSize(2, 60)
assert(#vertical.children == 1 and vertical.children[1].width == 2 and vertical.children[1].height == 60)

local clicks = 0
local iconButton = context:CreateIconButton(UIParent, {
    width = 52, height = 40, iconWidth = 28, iconHeight = 24, icon = 12345,
    iconKey = "icon.Help", iconTint = { r = 1, g = 0.8, b = 0.4 },
    tooltip = { body = "Icon test", delay = 0 },
    onClick = function(button, mouseButton)
        assert(button:GetWidth() == 52 and mouseButton == "LeftButton")
        clicks = clicks + 1
    end,
})
local icon = assert(find(iconButton.children, function(child) return child.texture == 12345 end))
assert(icon.width == 28 and icon.height == 24 and icon.tint[2] == 0.8 and icon:GetPoint(1) == "CENTER")
iconButton:Fire("OnEnter")
local iconTooltip = assert(find(frames, function(frame)
    return frame.strata == "TOOLTIP" and frame:IsShown() and select(2, frame:GetPoint(1)) == iconButton
end))
iconButton:Fire("OnMouseDown", "LeftButton")
assert(icon.alpha == context:GetTheme().button.states.pressed.iconAlpha)
iconButton:Fire("OnMouseUp", "LeftButton")
click(iconButton)
iconButton:SetSelected(true)
assert(clicks == 1 and iconButton:IsSelected())
iconButton:SetEnabled(false)
click(iconButton)
assert(clicks == 1 and icon.alpha == context:GetTheme().button.states.disabled.iconAlpha)
iconButton:SetEnabled(true)
iconButton:SetIcon(false)
assert(not icon:IsShown())
iconButton:SetIcon(nil)
assert(icon:IsShown() and icon.texture == context:ResolveMedia("icon.Help"))
iconButton:Hide()
assert(not iconTooltip:IsShown())

local testColor = { r = 0.1, g = 0.2, b = 0.3 }
LibStub("libOUS-1.0"):RegisterTheme("ComponentsTest", {
    label = { width = 300, styles = { heading = { fontSize = 21 } } },
    separator = { color = "testInk", opacity = 0.4 },
    iconButton = {
        width = 44, height = 37, iconTint = testColor, states = { selected = { iconAlpha = 0.7 } },
    },
    colors = { testInk = testColor },
})
local themed = LibStub("libOUS-1.0"):CreateContext("ComponentsTest", { theme = "ComponentsTest" })
local themedLabel = themed:CreateLabel(UIParent, { width = 180, style = "heading", text = "Theme" })
assert(themedLabel.width == 180 and themedLabel.height == 24 and themedLabel.children[1].fontSize == 21)
local themedRule = themed:CreateSeparator(UIParent, { title = "Right", titleAlign = "RIGHT" })
assert(themedRule.children[1].color[1] == testColor.r and themedRule.children[1].color[4] == 0.4)
assert(themedRule.children[1]:IsShown() and not themedRule.children[3]:IsShown())
local themedButton = themed:CreateIconButton(UIParent, { width = 54, icon = "Icon.tga", selected = true })
local themedIcon = assert(find(themedButton.children, function(child) return child.texture == "Icon.tga" end))
assert(themedButton.width == 54 and themedButton.height == 37 and themedIcon.width == 24)
assert(themedIcon.tint[1] == testColor.r and themedIcon.alpha == 0.7)

local components = assert(find(frames, function(frame) return frame.text == "Components" end))
click(components.parent)
local showcaseCategory = demoCategory
local feedback = assert(find(frames, function(frame)
    return frame.text == "Click an icon button or hover for a tooltip."
end))
local demoIcon = assert(find(frames, function(frame)
    return frame.kind == "Button" and frame:GetWidth() == 36 and frame:IsEnabled() and frame:IsVisible()
end))
click(demoIcon)
assert(feedback.text == "Help selected." and feedback:IsVisible())
click(general.parent)
assert(not feedback:IsVisible())
print("Label, separator, icon button and Components demo regressions passed.")

local radioEvents = {}
local radio = context:CreateRadioGroup(UIParent, {
    width = 270, orientation = "HORIZONTAL", spacing = 6,
    entries = {
        { value = "plain", label = "Plain" }, { value = false, label = "Custom" },
        { value = "locked", label = "Locked", enabled = false },
    },
    onValueChanged = function(_, value) table.insert(radioEvents, { value = value }) end,
})
local plain, custom, locked = unpack(radio.children)
assert(radio:GetValue() == "plain" and plain:IsSelected() and #radioEvents == 0)
assert(plain.width == 86 and select(4, custom:GetPoint(1)) == 92)
radio:SetSize(300, 36)
assert(custom.width == 96 and custom.height == 36 and select(4, custom:GetPoint(1)) == 102)
click(locked)
assert(not locked:IsEnabled() and radio:GetValue() == "plain" and #radioEvents == 0)
click(custom)
click(custom)
assert(custom:IsSelected() and not plain:IsSelected() and radio:GetValue() == false)
assert(#radioEvents == 1 and radioEvents[1].value == false)
radio:SetEnabled(false)
click(plain)
assert(not radio:IsEnabled() and not custom:IsEnabled() and custom:IsSelected())
assert(radio:GetValue() == false and #radioEvents == 1)
assert(radio:SetValue("plain") and #radioEvents == 1)
radio:SetEnabled(true)
assert(plain:IsEnabled() and custom:IsEnabled() and not locked:IsEnabled())
assert(not radio:SetEntries({{value = "plain", label = "Renamed"}, {value = false, label = "Custom"}}, true))
assert(plain.label.text == "Renamed" and not locked:IsShown() and #radioEvents == 1)
assert(radio:SetEntries({{value = false, label = "Only option"}}, true) and radio:GetValue() == false)
assert(#radioEvents == 2 and not custom:IsShown() and plain:IsSelected())
assert(not pcall(radio.SetEntries, radio, {{value = 1, label = "A"}, {value = 1, label = "B"}}))
assert(radio:GetValue() == false and plain.label.text == "Only option")
assert(radio:SetEntries({}, true) and radio:GetValue() == nil and #radioEvents == 3)
local verticalRadio = context:CreateRadioGroup(UIParent, {
    rowHeight = 28, spacing = 5, entries = {{value = 1, label = "One"}, {value = 2, label = "Two"}},
})
assert(verticalRadio.height == 61 and select(5, verticalRadio.children[2]:GetPoint(1)) == -33)

local stepEvents = {}
local stepper = context:CreateNumericStepper(UIParent, {
    min = 0, max = 1, step = 0.3, value = 0.6, decimalPrecision = 2, commitOnFocusLost = true,
    buttonWidth = 28, fieldWidth = 80, fieldHeight = 24,
    onValueChanged = function(_, value) stepEvents[#stepEvents + 1] = value end,
})
local field, minusButton, plusButton = unpack(stepper.children)
local input = field.input
local function typeValue(text, event)
    input:SetFocus()
    input:SetText(text)
    if event then input:Fire(event) else input:ClearFocus() end
end
assert(input:GetText() == "0.6" and field.width == 80 and field.height == 24 and #stepEvents == 0)
click(plusButton)
click(plusButton)
click(plusButton)
assert(stepper:GetValue() == 1 and #stepEvents == 2 and not plusButton:IsEnabled())
click(minusButton)
assert(stepper:GetValue() == 0.9 and #stepEvents == 3)
typeValue("0.32", "OnEnterPressed")
assert(stepper:GetValue() == 0.3 and input:GetText() == "0.3" and #stepEvents == 4)
typeValue("invalid", "OnEnterPressed")
typeValue("1", "OnEscapePressed")
assert(stepper:GetValue() == 0.3 and input:GetText() == "0.3" and #stepEvents == 4)
typeValue("-9")
assert(stepper:GetValue() == 0 and not minusButton:IsEnabled() and #stepEvents == 5)
stepper:SetValue(1)
input:SetFocus()
input:SetText("0.6")
stepper:SetEnabled(false)
click(minusButton)
assert(input:GetText() == "1" and stepper:GetValue() == 1 and #stepEvents == 5)
assert(not field:IsEnabled() and not minusButton:IsEnabled() and not plusButton:IsEnabled())
assert(stepper:SetValue(0.61, true) and stepper:GetValue() == 0.6 and #stepEvents == 6)
stepper:SetEnabled(true)
input:SetFocus()
input:SetText("0")
input:Hide()
assert(stepper:GetValue() == 0.6 and input:GetText() == "0.6" and #stepEvents == 6)
input:Show()
stepper:SetSize(72, 22)
assert(field.height == 22 and field.width + minusButton.width + plusButton.width + 8 == 72)

local integer = context:CreateNumericStepper(UIParent, { min = -1, max = 2, value = 0 })
local integerField = integer.children[1].input
integerField:SetFocus()
integerField:SetText("2")
integerField:ClearFocus()
assert(integer:GetValue() == 0 and integerField:GetText() == "0")
local editedSlider = context:CreateSlider(UIParent, {
    min = 0, max = 1, step = 0.001, value = 0.126, editableValue = true, decimalPrecision = 2,
})
assert(editedSlider.valueBox:GetValue() == "0.13")
editedSlider.valueBox.input:Fire("OnEnterPressed")
assert(editedSlider:GetValue() == 0.126)
editedSlider:SetValue(0.5)
assert(editedSlider.valueBox:GetValue() == "0.5")

click(components.parent)
showcaseCategory("Inputs")
local demoRadioLabel = assert(find(frames, function(frame) return frame.text == "Expanded" and frame:IsVisible() end))
click(demoRadioLabel.parent)
assert(find(frames, function(frame) return frame.text == "Layout: Expanded" and frame:IsVisible() end))
local demoStepperInput = assert(find(frames, function(frame)
    return frame.kind == "EditBox" and frame:GetText() == "1.25" and frame:IsVisible()
end))
demoStepperInput:SetText("1.5")
demoStepperInput:Fire("OnEnterPressed")
assert(find(frames, function(frame) return frame.text == "Committed value: 1.5" and frame:IsVisible() end))
print("Radio group, numeric stepper, slider formatting and Components demo regressions passed.")

local queries, keys = {}, {}
local search = context:CreateSearchBox(UIParent, {
    width = 270, height = 35, iconWidth = 19, iconHeight = 17, maxLetters = 10,
    onTextChanged = function(_, text) queries[#queries + 1] = text end,
    onEnter = function(_, text) keys[#keys + 1] = "Enter: " .. text end,
    onEscape = function(_, text) keys[#keys + 1] = "Escape: " .. text end,
})
local searchInput = search.input
local clearButton = assert(find(search.children, function(child) return child.kind == "Button" end))
local searchIcon = assert(find(search.children, function(child) return child.width == 19 and child.height == 17 end))
assert(searchIcon and not clearButton:IsShown() and searchInput.maxLetters == 10)
assert(search:SetText("First") and #queries == 0 and clearButton:IsShown())
searchInput:SetFocus()
searchInput:SetText("Input", true)
searchInput:Fire("OnEnterPressed")
assert(search:GetText() == "Input" and queries[1] == "Input" and keys[1] == "Enter: Input")
assert(not searchInput:HasFocus())
searchInput:SetFocus()
searchInput:Fire("OnEscapePressed")
assert(keys[2] == "Escape: Input" and not searchInput:HasFocus())
click(clearButton)
assert(#queries == 2 and queries[2] == "" and not clearButton:IsShown() and searchInput:HasFocus())
search:SetText("Keep")
search:SetEnabled(false)
click(clearButton)
assert(search:GetText() == "Keep" and not searchInput:HasFocus() and not clearButton:IsEnabled())
assert(search:Clear() and #queries == 2 and not clearButton:IsShown())

local function multilineParts(frame)
    local scroll = assert(find(frame.children, function(child) return child.viewport end))
    local edit = assert(find(scroll.content.children, function(child) return child.kind == "EditBox" end))
    scroll.viewport:SetSize(112, 42)
    return edit, scroll
end

local noteEvents = {}
local notes = context:CreateMultilineEditBox(UIParent, {
    placeholder = "Write notes", font = { lsm = "font", name = "Cold" }, fontSize = 15, maxLetters = 32,
    onTextChanged = function(_, text) noteEvents[#noteEvents + 1] = text end,
})
local noteInput, noteScroll = multilineParts(notes)
assert(noteInput.multiline and noteInput.font == "Cold.ttf" and noteInput.fontSize == 15)
assert(noteInput.children[1]:IsShown() and noteInput.children[1].text == "Write notes")
noteInput:SetFocus()
assert(not noteInput.children[1]:IsShown())
noteInput:SetText("First", true)
noteInput:Fire("OnEnterPressed")
assert(notes:GetText() == "First\n" and #noteEvents == 2 and noteInput:HasFocus())
noteInput:SetText("First\nPasted text\nAnother line", true)
noteInput:SetHeight(130)
noteInput:Fire("OnCursorChanged", 0, -88, 1, 15)
assert(noteScroll:GetScroll() == 61 and noteScroll.scrollBar:GetValue() == 61)
noteScroll:SetScroll(12)
assert(noteScroll:GetScroll() == 12)
noteInput:Fire("OnCursorChanged", 0, -3, 1, 15)
assert(noteScroll:GetScroll() == 3)
noteInput:Fire("OnEscapePressed")
assert(not noteInput:HasFocus())
assert(notes:SetText(string.rep("a", 40)) and #notes:GetText() == 32 and #noteEvents == 3)
notes:SetEnabled(false)
assert(not noteInput:IsEnabled() and not noteScroll:IsEnabled())
assert(notes:Clear() and #noteEvents == 3)

local mutations = 0
local readonly = context:CreateMultilineEditBox(UIParent, {
    text = "Copy this record without changing its text", readOnly = true, wrap = false, font = "Rejected.ttf",
    fontSize = 18, onTextChanged = function() mutations = mutations + 1 end,
})
local readInput, readScroll = multilineParts(readonly)
assert(readInput:IsEnabled() and readInput.font == fallback and readInput.fontSize == 18)
assert(readScroll.content.width > readScroll.viewport.width)
readInput:SetFocus()
readInput:HighlightText(0, 4)
assert(readInput.selection[2] == 4 and mutations == 0)
readInput:SetCursorPosition(31)
readInput:Fire("OnCursorChanged", 190, 0, 1, 18)
assert(readScroll.viewport:GetHorizontalScroll() == 79)
readInput:SetText("Attempt to overwrite", true)
readInput:Fire("OnEnterPressed")
assert(readonly:GetText() == "Copy this record without changing its text" and readInput:GetText() == readonly:GetText())
assert(readInput:GetCursorPosition() == 31 and readInput:HasFocus() and mutations == 0)
assert(readonly:SetText("Updated externally", true) and mutations == 1)
readInput:Hide()
assert(not readInput:HasFocus())

showcaseCategory("Text")
local demoSearch = assert(find(frames, function(child)
    return child.kind == "FontString" and child.text == "Filter the example items" and child:IsVisible()
end)).parent
demoSearch:SetText("xyz", true)
assert(find(frames, function(child) return child.text == "No matching items." and child:IsVisible() end))
demoSearch:SetText("map", true)
assert(find(frames, function(child) return child.text == "Flight map" and child:IsVisible() end))
print("Search box, multiline editing and Components demo regressions passed.")

local builds, tabEvents = 0, {}
local rememberedInput
local tabs = context:CreateTabControl(UIParent, {
    lazy = true, width = 340, height = 125, tabWidth = 100, tabHeight = 28, spacing = 7,
    entries = {
        { id = "edit", text = "Editor", iconKey = "icon.General", createPage = function(page, id)
            assert(id == "edit" and not page:IsShown())
            builds = builds + 1
            rememberedInput = context:CreateEditBox(page)
        end },
        { id = "later", text = "Readme", createPage = function() builds = builds + 1 end },
        { id = "locked", text = "Locked", enabled = false },
    },
    onSelect = function(id, previous, control)
        assert(control:GetSelected() == id and control:GetPage(id):IsVisible())
        tabEvents[#tabEvents + 1] = { id, previous }
    end,
})
local editPage = tabs:GetPage("edit")
assert(tabs:GetSelected() == "edit" and editPage:IsVisible() and #tabEvents == 0)
assert(not tabs:GetPage("later") and not tabs:GetPage("locked") and builds == 1)
assert(select(4, tabs.tabBar.children[2]:GetPoint(1)) == 107)
assert(not tabs:Select("locked") and not tabs:Select("unknown") and not tabs:Select("edit"))
rememberedInput:SetValue("Preserved contents")
rememberedInput.input:SetFocus()
click(tabs.tabBar.children[2])
assert(tabs:GetSelected() == "later" and tabs:GetPage("later"):IsVisible() and builds == 2)
assert(not editPage:IsVisible() and not rememberedInput.input:HasFocus())
assert(#tabEvents == 1 and tabEvents[1][1] == "later" and tabEvents[1][2] == "edit")
assert(tabs:Select("edit") and #tabEvents == 1 and builds == 2)
assert(tabs:GetPage("edit") == editPage and rememberedInput:GetValue() == "Preserved contents")
assert(tabs:Select("later", true) and #tabEvents == 2 and builds == 2)
local verticalTabs = context:CreateTabControl(UIParent, {
    orientation = "VERTICAL", selected = "second", tabHeight = 29, spacing = 3,
    entries = {{id = "first"}, {id = "second"}},
})
assert(verticalTabs:GetSelected() == "second" and select(5, verticalTabs.tabBar.children[2]:GetPoint(1)) == -32)
assert(not verticalTabs:GetPage("first"):IsVisible() and verticalTabs:GetPage("second"):IsVisible())
assert(not pcall(context.CreateTabControl, context, UIParent, { entries = {{id = "a"}, {id = "a"}} }))

local sectionEvents = 0
local section = context:CreateCollapsibleSection(UIParent, {
    title = "Independent", width = 280, headerWidth = 260, contentWidth = 245,
    headerHeight = 28, contentHeight = 61, gap = 4, expanded = false,
    onExpandedChanged = function(control, expanded)
        assert(control:IsExpanded() == expanded and control.content:IsVisible() == expanded)
        sectionEvents = sectionEvents + 1
    end,
})
local fieldInSection = context:CreateEditBox(section.content)
assert(section:GetHeight() == 28 and section.header:GetWidth() == 260 and section.content:GetWidth() == 245)
assert(not section.content:IsVisible() and not fieldInSection.input:IsVisible())
click(section.header)
assert(section:GetHeight() == 93 and section.content:IsVisible() and sectionEvents == 1)
fieldInSection:SetValue("Section draft")
fieldInSection.input:SetFocus()
assert(section:SetExpanded(false) and sectionEvents == 1 and section:GetHeight() == 28)
assert(not fieldInSection.input:HasFocus() and not fieldInSection.input:IsVisible())
section:SetContentHeight(70)
section:SetHeaderHeight(31)
assert(section:GetHeight() == 31 and select(5, section.content:GetPoint(1)) == -35)
section:SetEnabled(false)
click(section.header)
assert(not section:IsExpanded() and not section:IsEnabled() and sectionEvents == 1)
assert(section:SetExpanded(true, true) and section:GetHeight() == 105 and sectionEvents == 2)
assert(fieldInSection:GetValue() == "Section draft")

local token = {}
local firstSection = context:CreateCollapsibleSection(UIParent, { accordion = token, expanded = true })
local secondSection = context:CreateCollapsibleSection(UIParent, { accordion = token, expanded = false })
click(secondSection.header)
assert(not firstSection:IsExpanded() and not firstSection.content:IsVisible() and secondSection:IsExpanded())
secondSection:SetExpanded(false)
assert(not firstSection:IsExpanded() and not secondSection:IsExpanded())

showcaseCategory("Layout")
local demoHeader = assert(find(frames, function(child)
    return child.kind == "FontString" and child.text == "Independent details" and child:IsVisible()
end)).parent
local demoSection = demoHeader.parent
local demoContent = demoSection.parent
local demoScroll = demoContent.parent.parent
demoScroll.viewport:SetSize(400, 460)
local closedRange = demoScroll:GetScrollRange()
local demoAccordion = assert(find(frames, function(child)
    return child.kind == "FontString" and child.text == "Details" and child:IsVisible()
end)).parent.parent
local closedY = select(5, demoAccordion:GetPoint(1))
click(demoHeader)
assert(demoSection:IsExpanded() and demoScroll:GetScrollRange() == closedRange + 48)
assert(select(5, demoAccordion:GetPoint(1)) == closedY - 48)
click(demoAccordion.header)
assert(demoScroll:GetScrollRange() == closedRange + 78)
demoScroll:SetScroll(demoScroll:GetScrollRange())
click(demoHeader)
assert(demoScroll:GetScrollRange() == closedRange + 30)
assert(demoScroll:GetScroll() == demoScroll:GetScrollRange())
print("Tab selection, page state, section focus, accordion and demo scroll-range regressions passed.")

local function testColorPicker()
    local previews, commits = {}, {}
    local picker = context:CreateColorPicker(UIParent, {
        alpha = true, label = "Mock color", title = "Mock color dialog", width = 215, height = 37,
        color = { r = 1, g = 0, b = 0, a = 0.5 }, dialogWidth = 405, dialogHeight = 382,
        onPreview = function(_, color) previews[#previews + 1] = color end,
        onColorChanged = function(_, color) commits[#commits + 1] = color end,
    })
    local function expect(color, r, g, b, a)
        local function equal(left, right) return math.abs(left - right) < 1e-8 end
        assert(equal(color.r, r) and equal(color.g, g) and equal(color.b, b) and equal(color.a, a))
    end
    local function latest() return previews[#previews] end
    local function locate(title)
        return assert(find(frames, function(frame)
            return frame.actions and frame.title.text == title and frame:IsShown()
        end))
    end
    local function fieldsOf(dialog)
        local fields = {}
        for _, child in ipairs(dialog.content.children) do
            if child.input then fields[#fields + 1] = child.input end
        end
        return unpack(fields)
    end
    local function edit(colorInput, text)
        colorInput:SetFocus()
        colorInput:SetText(text, true)
        colorInput:Fire("OnEnterPressed")
    end
    local function press(region, x, y)
        region.left = 10
        cursorX = region.left + x * region:GetWidth()
        cursorY = region:GetBottom() + y * region:GetHeight()
        region:Fire("OnMouseDown", "LeftButton")
        region:Fire("OnMouseUp", "LeftButton")
        assert(not region.scripts.OnUpdate)
    end
    local function escape()
        local modalKeys = assert(find(frames, function(frame)
            return frame.keyboardEnabled and frame.events.PLAYER_REGEN_DISABLED
        end))
        modalKeys:Fire("OnKeyDown", "ESCAPE")
    end

    assert(picker:GetWidth() == 215 and picker:GetHeight() == 37 and not picker:IsOpen())
    local private = picker:GetColor()
    private.r = 0
    expect(picker:GetColor(), 1, 0, 0, 0.5)
    click(picker)
    local dialog = locate("Mock color dialog")
    assert(dialog:GetWidth() == 405 and dialog:GetHeight() == 382)
    assert(picker:IsOpen() and not picker:Open() and #previews == 0)
    local red, green, blue, hex = fieldsOf(dialog)
    assert(hex:GetText() == "#FF000080" and red:GetText() == "255")
    edit(red, "256")
    edit(green, "-1")
    edit(blue, "3.4")
    edit(hex, "#XYZ123")
    assert(#previews == 0 and hex:GetText() == "#FF000080" and green:GetText() == "0")
    edit(hex, "  #12345680  ")
    expect(latest(), 18 / 255, 52 / 255, 86 / 255, 128 / 255)
    assert(red:GetText() == "18" and green:GetText() == "52" and blue:GetText() == "86" and #previews == 1)
    edit(hex, "445566")
    expect(latest(), 68 / 255, 85 / 255, 102 / 255, 128 / 255)
    expect(picker:GetColor(), 1, 0, 0, 0.5)
    click(dialog.actions[1])
    expect(latest(), 1, 0, 0, 0.5)
    assert(not picker:IsOpen() and #commits == 0)

    assert(picker:Open() and locate("Mock color dialog") == dialog)
    local plane, hue = unpack(dialog.content.children)
    assert(plane.children[2].gradient[1] == "HORIZONTAL" and plane.children[3].gradient[1] == "VERTICAL")
    for index, rgb in ipairs({ {1, 1, 0}, {0, 1, 0}, {0, 1, 1}, {0, 0, 1}, {1, 0, 1}, {1, 0, 0} }) do
        press(hue, index / 6, 0.5)
        expect(latest(), rgb[1], rgb[2], rgb[3], 0.5)
    end
    press(plane, 1, 0)
    expect(latest(), 0, 0, 0, 0.5)
    press(plane, 0, 1)
    expect(latest(), 1, 1, 1, 0.5)
    press(plane, 0, 0.5)
    expect(latest(), 0.5, 0.5, 0.5, 0.5)
    local previous = #previews
    press(hue, 2 / 3, 0.5)
    assert(#previews == previous)
    press(plane, 1, 0.5)
    expect(latest(), 0, 0, 0.5, 0.5)
    mouseDown = true
    plane:Fire("OnMouseDown", "LeftButton")
    cursorY = plane:GetBottom() + plane:GetHeight() * 0.75
    plane:Fire("OnUpdate")
    expect(latest(), 0, 0, 0.75, 0.5)
    mouseDown = false
    plane:Fire("OnUpdate")
    assert(not plane.scripts.OnUpdate)
    press(plane, 1, 0.5)

    local opacity = assert(find(dialog.content.children, function(child)
        return child.children[1] and child.children[1].kind == "Slider"
    end)).children[1]
    opacity:SetValue(0.25)
    expect(latest(), 0, 0, 0.5, 0.25)
    assert(hex:GetText() == "#00008040")
    red:SetFocus()
    red:SetText("64", true)
    click(dialog.actions[2])
    assert(#commits == 1 and not picker:IsOpen())
    expect(commits[1], 64 / 255, 0, 0.5, 0.25)
    assert(picker:Open())
    click(dialog.actions[2])
    assert(#commits == 1 and not picker:IsOpen())

    assert(picker:Open())
    edit(green, "100")
    escape()
    expect(latest(), 64 / 255, 0, 0.5, 0.25)
    assert(#commits == 1 and not picker:IsOpen())
    assert(picker:Open())
    edit(blue, "10")
    hex:SetFocus()
    hex:Fire("OnEscapePressed")
    assert(not picker:IsOpen() and #commits == 1)
    assert(picker:Open())
    edit(blue, "50")
    picker:Hide()
    expect(latest(), 64 / 255, 0, 0.5, 0.25)
    assert(not picker:IsOpen())
    picker:Show()
    assert(picker:Open())
    edit(red, "0")
    picker:SetEnabled(false)
    assert(not picker:IsOpen() and not picker:Open())
    expect(latest(), 64 / 255, 0, 0.5, 0.25)
    picker:SetEnabled(true)
    assert(picker:Open())
    edit(blue, "50")
    assert(picker:SetColor({ r = 0, g = 1, b = 0, a = 0 }))
    assert(not picker:IsOpen() and #commits == 1)
    expect(picker:GetColor(), 0, 1, 0, 0)
    assert(not picker:SetColor({ r = -1, g = 1, b = 0 }, true))
    assert(picker:SetColor({ r = 1, g = 1, b = 1 }, true) and #commits == 2)
    assert(picker:Open())
    local modalKeys = assert(find(frames, function(frame)
        return frame.keyboardEnabled and frame.events.PLAYER_REGEN_DISABLED
    end))
    combat = true
    modalKeys:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    assert(not picker:IsOpen() and not picker:Open())
    combat = false

    local rgb = context:CreateColorPicker(UIParent, { title = "RGB only", color = { r = 0, g = 0, b = 0, a = 0 } })
    expect(rgb:GetColor(), 0, 0, 0, 1)
    assert(rgb:Open())
    local rgbDialog = locate("RGB only")
    local _, _, _, rgbHex = fieldsOf(rgbDialog)
    edit(rgbHex, "#FFFFFF33")
    assert(rgbHex:GetText() == "#000000")
    edit(rgbHex, "ffffff")
    click(rgbDialog.actions[2])
    expect(rgb:GetColor(), 1, 1, 1, 1)

    showcaseCategory("Inputs")
    local demoPicker = assert(find(frames, function(frame)
        return frame.label and frame.label.text == "Overlay color (RGBA)" and frame:IsVisible()
    end))
    click(demoPicker)
    assert(demoPicker:IsOpen() and demoPicker:Cancel())
end

testColorPicker()
print("Color picker conversion, validation, interaction, preview rollback and lifecycle regressions passed.")

local function testColorPresets()
    local function opened(title)
        return assert(find(frames, function(frame)
            return frame.actions and frame.title.text == title and frame:IsShown()
        end))
    end
    local function palette(dialog)
        local buttons = {}
        for _, child in ipairs(dialog.content.children) do
            if child.kind == "Button" and child:IsShown() then buttons[#buttons + 1] = child end
        end
        return buttons
    end
    local live, commits, saved = nil, 0, 0
    local picker = context:CreateColorPicker(UIParent, {
        title = "Preset test", alpha = true, color = { r = 1, g = 1, b = 1, a = 0.6 },
        presets = {
            { label = "Red", color = { r = 1, g = 0, b = 0 } },
            { label = "Blue overlay", color = { r = 0, g = 0, b = 1, a = 0.25 } },
            { label = "Saved", editable = true },
        },
        onPreview = function(_, color) live = color end,
        onColorChanged = function() commits = commits + 1 end,
        onPresetsChanged = function(_, entries, index)
            assert(index == 3 and entries[index].color.a == 0.25)
            entries[index].color.a = 0
            saved = saved + 1
        end,
    })
    assert(picker:Open())
    local dialog = opened("Preset test")
    assert(dialog.clamped and dialog.header.scripts.OnDragStart and not dialog.content.scripts.OnDragStart)
    assert(#dialog.dragButtons == 1 and dialog.dragButtons[1] == "LeftButton")
    assert(dialog:GetScript("OnDragStart") == dialog.header:GetScript("OnDragStart"))
    assert(dialog:GetScript("OnDragStop") == dialog.header:GetScript("OnDragStop"))
    local protectedSamples = 0
    for _, child in ipairs(dialog.content.children) do
        assert(not child:GetScript("OnDragStart") and not child.dragButtons)
        if child.mouseClickEnabled then protectedSamples = protectedSamples + 1 end
    end
    assert(protectedSamples == 2)
    dialog.header:Fire("OnDragStart")
    assert(dialog.moving)
    dialog.header:Fire("OnDragStop")
    assert(not dialog.moving)
    dialog:Fire("OnDragStart")
    assert(dialog.moving)
    dialog:ClearAllPoints()
    dialog:SetPoint("CENTER", UIParent, "CENTER", 42, -26)
    dialog:Fire("OnDragStop")
    assert(not dialog.moving and not live and commits == 0)
    local buttons = palette(dialog)
    assert(#buttons == 3 and not buttons[1]:IsSelected())
    click(buttons[1])
    assert(live.r == 1 and live.g == 0 and live.a == 0.6 and buttons[1]:IsSelected() and commits == 0)
    click(buttons[2])
    assert(live.b == 1 and live.a == 0.25 and buttons[2]:IsSelected() and not buttons[1]:IsSelected())
    shiftDown = true
    click(buttons[3])
    shiftDown = false
    assert(saved == 1 and picker:GetPresets()[3].color.a == 0.25 and buttons[3]:IsSelected())
    assert(picker:Cancel() and live.g == 1 and live.a == 0.6 and commits == 0)

    assert(picker:Open() and opened("Preset test") == dialog)
    assert(select(4, dialog:GetPoint(1)) == 42 and select(5, dialog:GetPoint(1)) == -26)
    click(buttons[3])
    assert(live.b == 1 and live.a == 0.25)
    assert(not picker:SetPresets({ { label = "Invalid", color = { r = -1, g = 0, b = 1 } } }))
    assert(#palette(dialog) == 3 and #picker:GetPresets() == 3)
    assert(picker:SetPresets({ { label = "Green", color = { r = 0, g = 1, b = 0 } } }))
    assert(#palette(dialog) == 1 and not buttons[2]:IsShown() and commits == 0 and saved == 1)
    click(buttons[1])
    assert(live.g == 1 and live.a == 0.25)
    click(dialog.actions[2])
    assert(commits == 1 and picker:GetColor().g == 1 and picker:GetColor().a == 0.25)
    assert(picker:SetPresets() and #picker:GetPresets() == 18)
    assert(picker:Open() and #palette(dialog) == 18)
    dialog:Fire("OnDragStart")
    assert(dialog.moving and picker:Cancel() and not dialog.moving)

    _G.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.75, b = 1 }, UNAVAILABLE = { r = 1, g = 1, b = 1 } }
    _G.GetNumClasses = function() return 1 end
    _G.C_CreatureInfo = { GetClassInfo = function() return { classFile = "MAGE", className = "Mage" } end }
    local classPicker = context:CreateColorPicker(UIParent, {
        title = "Class presets", movable = false, classColors = true, presets = {},
        alpha = true, preservePresetAlpha = false, color = { r = 0, g = 0, b = 0, a = 0.45 },
        onPreview = function(_, color) live = color end,
    })
    _G.RAID_CLASS_COLORS, _G.GetNumClasses, _G.C_CreatureInfo = nil, nil, nil
    assert(classPicker:Open())
    local classDialog = opened("Class presets")
    assert(not classDialog.header.scripts.OnDragStart and #palette(classDialog) == 1)
    assert(not classDialog:GetScript("OnDragStart") and not classDialog.dragButtons)
    click(palette(classDialog)[1])
    assert(live.r == 0.25 and live.g == 0.75 and live.a == 1 and #classPicker:GetPresets() == 0)
    assert(classPicker:Cancel() and live.a == 0.45)
    local ordinary = context:CreateDialog(UIParent, { title = "Ordinary dialog" })
    assert(ordinary:GetScript("OnDragStart") and ordinary.header:GetScript("OnDragStart"))
end

testColorPresets()
print("Color preset selection, replacement, alpha, saving, rollback and movement regressions passed.")

local function testStatusBarAndShowcase()
    local fontAndMedia = sharedMedia.HashTable
    local previousList = sharedMedia.List
    function sharedMedia.HashTable(media, category)
        if category == "statusbar" then return { TestFill = "ExampleStatusBar.tga" } end
        return fontAndMedia(media, category)
    end
    function sharedMedia.List(media, category)
        if category == "statusbar" then return {"TestFill"} end
        return previousList(media, category)
    end
    local mediaContext = LibStub("libOUS-1.0"):CreateContext("StatusBarTest", {
        media = { statusBarTexture = 123456 },
    })
    local formatted
    local status = mediaContext:CreateStatusBar(UIParent, {
        min = -10, max = 10, value = 99, orientation = "VERTICAL", reverseFill = true,
        texture = { lsm = "statusbar", name = "TestFill" }, fontSize = 16, justifyH = "RIGHT",
        fillColor = { r = 0.3, g = 0.6, b = 0.8, a = 0.5 }, fillOpacity = 0.6,
        duration = 0.4, smooth = true,
        formatValue = function(value, low, high)
            formatted = {value, low, high}
            return tostring(value)
        end,
    })
    local native = status.children[1]
    assert(native.kind == "StatusBar" and native.orientation == "VERTICAL" and native.reversed)
    assert(native.fillTexture == "ExampleStatusBar.tga" and native.fillColor[4] == 0.3)
    assert(status:GetValue() == 10 and status:GetDisplayedValue() == 10 and formatted[1] == 10)
    assert(formatted[2] == -10 and formatted[3] == 10 and not status:GetScript("OnUpdate"))
    local overlay = assert(find(status.children, function(child) return child.kind == "Frame" end)).children[1]
    assert(overlay.fontSize == 16 and overlay.justifyH == "RIGHT")
    assert(status:SetFillTexture({ lsm = "statusbar", name = "Absent" }) and native.fillTexture == 123456)
    assert(not status:SetFillTexture("RejectedStatusBar") and native.fillTexture == 123456)
    status:SetFillColor("antiqueGold", 0.25)
    status:SetBackground({ r = 1, g = 0, b = 0, a = 0.4 }, 0.5)
    assert(native.fillColor[4] == 0.25 and status.children[3].color[4] == 0.2)
    status:SetText("Paused")
    assert(overlay.text == "Paused")
    status:SetText(true)
    assert(overlay.text == "10")
    status:SetText(false)
    assert(not overlay:IsVisible())
    assert(not status:SetRange(4, 3) and not status:SetRange(0, math.huge) and not status:SetValue(0 / 0))
    assert(status:SetValue(-30) and status:GetValue() == -10 and status:GetDisplayedValue() == 10)
    status:Fire("OnUpdate", 0.1)
    local intermediate = status:GetDisplayedValue()
    assert(intermediate > -10 and intermediate < 10)
    assert(status:SetValue(4) and status:GetDisplayedValue() == intermediate)
    status:Fire("OnUpdate", 0.4)
    assert(status:GetDisplayedValue() == 4 and not status:GetScript("OnUpdate"))
    assert(status:SetValue(8) and status:GetScript("OnUpdate"))
    status:Hide()
    assert(status:GetDisplayedValue() == 8 and not status:GetScript("OnUpdate"))
    assert(status:SetValue(9) and status:GetDisplayedValue() == 9 and not status:GetScript("OnUpdate"))
    status:Show()
    assert(status:SetRange(2, 2) and status:GetValue() == 2 and native:GetValue() == 0)
    assert(native.low == 0 and native.high == 1 and not status:SetValue(99))
    assert(status:SetRange(0, 100) and status:SetValue(42, false) and native:GetValue() == 42)
    local stock = context:CreateStatusBar(UIParent, { border = false, value = 20 })
    assert(stock:SetValue(150) and stock:GetDisplayedValue() == 100 and not stock:GetScript("OnUpdate"))

    local inputs, showcase = showcaseCategory("Inputs")
    assert(#showcase.tabBar.children == 6 and select(4, showcase.tabBar.children[6]:GetPoint(1)) + 72 == 457)
    local inputScroll = inputs.children[1]
    inputScroll.viewport:SetSize(400, 200)
    inputScroll:SetScroll(120)
    local demoDropdown = assert(find(frames, function(child)
        return child.text == "Select a display mode" and child:IsVisible()
    end)).parent
    local demoPopup = open(demoDropdown)
    assert(demoPopup:IsShown())
    showcaseCategory("Text")
    assert(not demoPopup:IsShown())
    demoSearch:SetFocus()
    local data = showcaseCategory("Data")
    assert(not demoSearch:HasFocus() and demoSearch:GetText() == "map")
    local dataScroll = data.children[1]
    dataScroll.viewport:SetSize(400, 150)
    dataScroll:SetScroll(34)
    local progress = dataScroll.content.children[1]
    local textureChoice = assert(find(frames, function(child)
        return child.text == "Registered statusbar texture" and child:IsVisible()
    end)).parent
    textureChoice:Fire("OnClick", "LeftButton")
    assert(textureChoice:SetValue("TestFill", true) and progress.children[1].fillTexture == "ExampleStatusBar.tga")
    local control = assert(find(dataScroll.content.children, function(child)
        return child.children[1] and child.children[1].kind == "Slider"
    end))
    control:SetValue(73, true)
    assert(progress:GetValue() == 73 and progress:GetDisplayedValue() == 73)
    local smoothBar = dataScroll.content.children[2]
    assert(smoothBar:GetValue() == 73 and smoothBar:GetDisplayedValue() == 55 and smoothBar:GetScript("OnUpdate"))
    showcaseCategory("Inputs")
    assert(smoothBar:GetDisplayedValue() == 73 and not smoothBar:GetScript("OnUpdate"))
    assert(inputScroll:GetScroll() == 120 and demoStepperInput:GetText() == "1.5")
    assert(showcaseCategory("Data") == data and dataScroll:GetScroll() == 34)
    assert(textureChoice:GetValue() == "TestFill" and progress:GetValue() == 73)
    showcaseCategory("Text")
    local multiline = assert(find(frames, function(child)
        return child.text == "Open multiline examples" and child:IsVisible()
    end)).parent
    click(multiline)
    assert(find(frames, function(child) return child.text == "Editable notes" and child:IsVisible() end))
    showcaseCategory("Frames")
    assert(not find(frames, function(child) return child.text == "Editable notes" and child:IsVisible() end))
    local windowButton = assert(find(frames, function(child)
        return child.text == "Open sample window" and child:IsVisible()
    end)).parent
    click(windowButton)
    assert(find(frames, function(child) return child.text == "Sample window" and child:IsVisible() end))
    showcaseCategory("Basic")
    assert(not find(frames, function(child) return child.text == "Sample window" and child:IsVisible() end))
    sharedMedia.HashTable, sharedMedia.List = fontAndMedia, previousList
end

testStatusBarAndShowcase()
print("StatusBar range, texture, animation, and Showcase focus and retained-state regressions passed.")

local function testContextMenu()
    local oldBottom = UIParent.bottom
    UIParent.bottom = 0
    local function opened()
        return assert(find(frames, function(frame) return frame:IsShown() and frame.events.GLOBAL_MOUSE_DOWN end))
    end
    local function findRow(actionPopup, text)
        local scroll = assert(find(actionPopup.children, function(frame) return frame.viewport end))
        return assert(find(scroll.content.children, function(row)
            return row.label and row.label.text == text and row:IsShown()
        end)), scroll
    end
    local owner = context:CreateButton(UIParent, { text = "Context menu owner" })
    local actions = {}
    local entries = {
        { type = "heading", label = "Actions" },
        { id = "checked", label = "Pinned", checked = true, iconKey = "icon.General" },
        { type = "separator" },
        { id = "disabled", label = "Unavailable", enabled = false },
        { id = "custom", label = "Custom action", onClick = function(controller, id)
            assert(not controller:IsOpen())
            actions[#actions + 1] = "custom: " .. id
        end },
    }
    for index = 1, 12 do entries[#entries + 1] = { id = "item-" .. index, label = "Item " .. index } end
    local menu = context:CreateContextMenu(owner, {
        width = 210, rowHeight = 24, iconWidth = 19, iconHeight = 15, maxHeight = 140, entries = entries,
        onSelect = function(controller, id)
            assert(not controller:IsOpen())
            actions[#actions + 1] = id
        end,
    })
    cursorX, cursorY = 1265, 22
    assert(menu:Open())
    local actionPopup = opened()
    local point, parent, relativePoint, x, y = actionPopup:GetPoint(1)
    assert(point == "TOPLEFT" and parent == UIParent and relativePoint == "BOTTOMLEFT")
    assert(x == 1055 and y == 166 and actionPopup.clamped)
    assert(actionPopup:GetWidth() == 210 and actionPopup:GetHeight() == 140)
    local pinned, scroll = findRow(actionPopup, "Pinned")
    local menuIcon = assert(find(pinned.children, function(region)
        return region.texture == context:ResolveMedia("icon.General")
    end))
    assert(menuIcon:GetWidth() == 19 and menuIcon:GetHeight() == 15 and pinned:IsSelected())
    local inertRow = findRow(actionPopup, "Unavailable")
    click(inertRow)
    assert(not inertRow:IsEnabled() and menu:IsOpen() and #actions == 0)
    scroll.viewport:SetSize(185, 128)
    assert(scroll:GetScrollRange() > 0)
    scroll:SetScroll(70)
    actionPopup.mouseOver = true
    actionPopup:Fire("OnEvent", "GLOBAL_MOUSE_DOWN")
    assert(menu:IsOpen() and scroll:GetScroll() == 70)
    click(pinned)
    assert(not menu:IsOpen() and actions[1] == "checked" and not actionPopup.events.GLOBAL_MOUSE_DOWN)

    owner.left, owner.right, owner.bottom, owner.top = 1230, 1275, 24, 44
    assert(menu:Open(owner))
    assert(select(4, actionPopup:GetPoint(1)) == 1065 and select(5, actionPopup:GetPoint(1)) == 188)
    assert(scroll:GetScroll() == 0 and opened() == actionPopup)
    assert(not pcall(menu.SetEntries, menu, {{id = "same", label = "A"}, {id = "same", label = "B"}}))
    assert(menu:IsOpen())
    click(findRow(actionPopup, "Custom action"))
    assert(actions[2] == "custom: custom" and not menu:IsOpen())
    assert(menu:Open(owner))
    menu:SetEntries({{ id = "new", label = "Replacement" }})
    assert(not menu:IsOpen() and menu:Open(owner) and actionPopup:GetHeight() == 36)
    assert(findRow(actionPopup, "Replacement") == pinned and not inertRow:IsShown())
    actionPopup:Fire("OnKeyDown", "A")
    assert(menu:IsOpen() and actionPopup.propagatesKeys)
    actionPopup:Fire("OnKeyDown", "ESCAPE")
    assert(not menu:IsOpen() and not actionPopup.propagatesKeys)

    assert(menu:Open())
    actionPopup.mouseOver = false
    actionPopup:Fire("OnEvent", "GLOBAL_MOUSE_DOWN")
    assert(not menu:IsOpen() and menu:Open())
    owner:Disable()
    assert(not menu:IsOpen() and not menu:Open())
    owner:SetEnabled(true)
    local anchor = context:CreateButton(UIParent, { text = "Other anchor" })
    anchor.left, anchor.right = 50, 120
    assert(menu:Open(anchor))
    anchor:Hide()
    assert(not menu:IsOpen() and not menu:Open(anchor))
    assert(menu:Open())
    local other = context:CreateContextMenu(owner, { entries = {{ id = "other", label = "Other" }} })
    assert(other:Open() and not menu:IsOpen())
    owner:Hide()
    assert(not other:IsOpen() and not other:Open())
    owner:Show()
    assert(menu:Open())
    combat = true
    actionPopup:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    assert(not menu:IsOpen() and not menu:Open() and not actionPopup.events.PLAYER_REGEN_DISABLED)
    combat = false
    assert(menu:Open() and menu:Dismiss() and not menu:Dismiss() and #actions == 2)

    local _, showcase = showcaseCategory("Basic")
    local divider = assert(find(showcase.children, function(child)
        return child:GetHeight() == 5 and child ~= showcase.tabBar
    end))
    assert(select(2, divider:GetPoint(1)) == showcase.tabBar and select(5, divider:GetPoint(1)) == -4)
    assert(select(5, showcase.content:GetPoint(1)) == -14)
    local rightClick = assert(find(frames, function(child)
        return child.text == "Right-click for actions" and child:IsVisible()
    end)).parent
    rightClick:Fire("OnMouseUp", "RightButton")
    local demoPopup = opened()
    click(findRow(demoPopup, "Compact"))
    assert(find(frames, function(child) return child.text == "Selected: compact" and child:IsVisible() end))
    local edgeButton = assert(find(frames, function(child)
        return child.text == "Open long menu at screen edge" and child:IsVisible()
    end)).parent
    local basic = showcase:GetPage("Basic")
    local edge = assert(find(basic.children, function(child) return child:GetWidth() == 1 end))
    edge.left, edge.right, edge.bottom, edge.top = 1279, 1280, 0, 1
    click(edgeButton)
    local edgeMenu = opened()
    local _, edgeScroll = findRow(edgeMenu, "Example 1")
    edgeScroll.viewport:SetSize(216, 193)
    assert(edgeScroll:GetScrollRange() > 0 and select(4, edgeMenu:GetPoint(1)) <= 1032)
    rightClick:Fire("OnMouseUp", "RightButton")
    assert(not edgeMenu:IsShown() and demoPopup:IsShown())
    showcaseCategory("Text")
    assert(not demoPopup:IsShown() and divider:IsVisible())
    UIParent.bottom = oldBottom
end

testContextMenu()
print("Context menu entry, callback, placement, dismissal, and fixed Showcase separator regressions passed.")

local function testDataTable()
    local function visibleRows(content)
        local visibleButtons = {}
        for _, widget in ipairs(content.children) do
            if widget.kind == "Button" and widget:IsVisible() then visibleButtons[#visibleButtons + 1] = widget end
        end
        table.sort(visibleButtons, function(a, b) return select(5, a:GetPoint(1)) > select(5, b:GetPoint(1)) end)
        return visibleButtons
    end
    local function cell(button, index)
        for _, region in ipairs(button.children) do
            if region.kind == "FontString" and region ~= button.label then
                if index == 1 then return region end
                index = index - 1
            end
        end
    end
    local records = {
        { id = "a", cells = { name = "Zulu", count = 10 }, iconKey = "icon.General" },
        { id = "b", cells = { name = "alpha", count = 2 } },
        { id = "c", cells = { name = "Alpha", count = "2" } },
        { id = "d", cells = { name = "Disabled", count = 40 }, enabled = false },
        { id = "e", cells = { name = "Nonselectable", count = 41 }, selectable = false },
        { id = "f", cells = { name = "Missing", count = "n/a" } },
    }
    local columns = {{ id = "name", sort = "text" }, { id = "count", width = 72, align = "RIGHT", sort = "number" }}
    local notifications, doubleID, rightID = 0
    local dataTable = context:CreateDataTable(UIParent, {
        rows = records, columns = columns, rowHeight = 24,
        multiSelect = true, striped = true, emptyText = "Empty table",
        onSelectionChanged = function() notifications = notifications + 1 end,
        onDoubleClick = function(_, id) doubleID = id end,
        onRightClick = function(_, id) rightID = id end,
    })
    local view = dataTable.children[1]
    view.viewport:SetSize(280, 144)
    local visible = visibleRows(view.content)
    assert(#visible == 6 and cell(visible[1], 1).text == "Zulu" and cell(visible[1], 2).justifyH == "RIGHT")
    click(visible[4])
    click(visible[5])
    assert(not visible[4]:IsEnabled() and #dataTable:GetSelection() == 0 and notifications == 0)
    click(visible[2])
    visible[2]:Fire("OnDoubleClick", "LeftButton")
    visible[2]:Fire("OnClick", "RightButton")
    assert(doubleID == "b" and rightID == "b" and notifications == 1)
    click(visible[2])
    assert(#dataTable:GetSelection() == 0 and notifications == 2)
    assert(dataTable:SetSelection({"a", "b", "c", "d", "e"}) and notifications == 2)
    local countHeader = assert(find(dataTable.children, function(child)
        return child.label and child.label.text == "count"
    end))
    click(countHeader)
    visible = visibleRows(view.content)
    assert(cell(visible[1], 1).text == "alpha" and cell(visible[2], 1).text == "Alpha")
    assert(cell(visible[3], 2).text == "10" and cell(visible[6], 2).text == "n/a")
    assert(countHeader.label.text == "count ^" and table.concat(dataTable:GetSelection(), ",") == "b,c,a")
    click(countHeader)
    visible = visibleRows(view.content)
    assert(countHeader.label.text == "count v" and cell(visible[6], 2).text == "n/a")
    assert(table.concat(dataTable:GetSelection(), ",") == "a,b,c" and records[1].id == "a" and notifications == 2)
    assert(dataTable:SetSort("name"))
    visible = visibleRows(view.content)
    assert(cell(visible[1], 1).text == "alpha" and cell(visible[2], 1).text == "Alpha")
    assert(not pcall(dataTable.SetRows, dataTable, { records[1], records[1] }))
    assert(#dataTable:GetSelection() == 3)
    dataTable:SetRows({records[2], records[3], records[6]})
    assert(table.concat(dataTable:GetSelection(), ",") == "b,c" and notifications == 2)
    dataTable:SetColumns({{ id = "name", compare = function(a, b) return #a - #b end }})
    visible = visibleRows(view.content)
    assert(cell(visible[1], 1).text == "alpha" and not cell(visible[1], 2):IsShown())
    assert(dataTable:ClearSelection(true) and notifications == 3)
    dataTable:SetRows({})
    assert(#visibleRows(view.content) == 0 and view:GetScrollRange() == 0)
    assert(dataTable.children[2].children[1].text == "Empty table" and dataTable.children[2]:IsShown())

    local large = {}
    for index = 1, 200 do
        large[index] = { id = index, cells = { name = "Row " .. index }, iconKey = index == 1 and "icon.Help" or nil }
    end
    view.viewport:SetSize(280, 53)
    dataTable:SetRows(large)
    dataTable:SetSort(nil)
    local allocated = #view.content.children
    local headerX, headerY = select(4, countHeader:GetPoint(1))
    assert(dataTable:ScrollToRow(200) and view:GetScroll() == view:GetScrollRange())
    visible = visibleRows(view.content)
    assert(cell(visible[#visible], 1).text == "Row 200" and #view.content.children == allocated)
    assert(select(4, countHeader:GetPoint(1)) == headerX and select(5, countHeader:GetPoint(1)) == headerY)
    assert(dataTable:ScrollToRow(1) and view:GetScroll() == 0)
    assert(cell(visibleRows(view.content)[1], 1).text == "Row 1")
    large[1].cells.name = "Updated"
    large[1].iconKey = nil
    dataTable:Refresh()
    local recycled = visibleRows(view.content)[1]
    assert(cell(recycled, 1).text == "Updated")
    assert(not find(recycled.children, function(child) return child.texture == context:ResolveMedia("icon.Help") end))

    showcaseCategory("Data")
    local launch = assert(find(frames, function(child)
        return child.text == "Open data table examples" and child:IsVisible()
    end)).parent
    click(launch)
    local modal = assert(find(frames, function(widget)
        return widget.title and widget.title.text == "Simulated data tables" and widget:IsVisible()
    end))
    local tables = {}
    for _, widget in ipairs(modal.content.children) do
        if rawget(widget, "SetRows") then tables[#tables + 1] = widget end
    end
    assert(#tables == 2 and tables[1]:GetSelection()[1] == "north")
    tables[1]:SetSelection({"south", "west"})
    assert(#tables[1]:GetSelection() == 1 and tables[1]:GetSelection()[1] == "south")
    local grid = tables[2].children[1]
    grid.viewport:SetSize(352, 185)
    visibleRows(grid.content)[1]:Fire("OnClick", "RightButton")
    local rowMenu = assert(find(frames, function(widget)
        return widget:IsVisible() and widget.events.GLOBAL_MOUSE_DOWN
    end))
    local menuScroll = assert(find(rowMenu.children, function(widget) return widget.viewport end))
    local inspect = assert(find(menuScroll.content.children, function(widget)
        return widget.label and widget.label.text == "Inspect supply run"
    end))
    click(inspect)
    assert(not rowMenu:IsShown())
    assert(find(frames, function(widget) return widget.text == "Supply run 001: inspected" and widget:IsVisible() end))
    local filter = assert(find(frames, function(widget)
        return widget.text == "Filter supply runs or regions" and widget:IsVisible()
    end)).parent
    filter:SetText("nonexistent", true)
    assert(#visibleRows(grid.content) == 0 and grid:GetScrollRange() == 0)
    filter:SetText("North", true)
    assert(#visibleRows(grid.content) > 0 and grid:GetScrollRange() > 0)
    modal:Dismiss()
end

testDataTable()
print("Data table sorting, selection, row reuse, scrolling, and Context Menu integration regressions passed.")

local function testDefaultMovement()
    local window = context:CreateWindow({ title = "Movement policy", closeOnEscape = false })
    window:Show()
    assert(window.clamped and window.dontSavePosition)
    assert(#window.dragButtons == 1 and window.dragButtons[1] == "LeftButton")
    assert(window:GetScript("OnDragStart") == window.header:GetScript("OnDragStart"))
    assert(window.emblemWidget.mouseClickEnabled and window.emblemWidget:GetScript("OnDragStart"))
    assert(not window.title:GetScript("OnDragStart"))
    assert(not window.closeButton:GetScript("OnDragStart"))
    local interactive = context:CreateEditBox(window.content, { value = "Unchanged" })
    assert(not interactive.input:GetScript("OnDragStart") and not interactive.input.dragButtons)
    window.header:Fire("OnDragStart")
    assert(window.moving)
    window.header:Fire("OnDragStop")
    assert(not window.moving)
    window:Fire("OnDragStart")
    local listener = assert(find(window.children, function(child) return child.events.PLAYER_REGEN_DISABLED end))
    combat = true
    listener:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    assert(not window.moving and not listener.events.PLAYER_REGEN_DISABLED)
    window:Fire("OnDragStart")
    assert(not window.moving)
    combat = false
    window.protected = true
    window:Fire("OnDragStart")
    assert(not window.moving)
    window.protected = false
    window:Fire("OnDragStart")
    assert(window.moving)
    window:ClearAllPoints()
    window:SetPoint("CENTER", UIParent, "CENTER", 42, -18)
    window:Hide()
    window:Show()
    assert(not window.moving and select(4, window:GetPoint(1)) == 42 and interactive:GetValue() == "Unchanged")
    local fixed = context:CreateWindow({ movable = false, closeOnEscape = false })
    assert(not fixed.dragButtons and not fixed.header.dragButtons)
    local fixedDialog = context:CreateDialog(UIParent, { movable = false })
    assert(not fixedDialog.dragButtons and not fixedDialog.header.dragButtons)

    for _, example in ipairs({
        { "Data", "Open data table examples", "Simulated data tables" },
        { "Text", "Open multiline examples", "Multiline text" },
        { "Layout", "Compare scrollbar styles", "Scrollbar styles" },
        { "Frames", "Open sample dialog", "Sample dialog" },
    }) do
        showcaseCategory(example[1])
        local launch = assert(find(frames, function(child) return child.text == example[2] and child:IsVisible() end))
        click(launch.parent)
        local modal = assert(find(frames, function(widget)
            return widget.title and widget.title.text == example[3] and widget:IsVisible()
        end))
        if example[3] == "Scrollbar styles" then
            local panes = {}
            for _, child in ipairs(modal.content.children) do
                if child.scrollBar then panes[#panes + 1] = child end
            end
            assert(#panes == 2)
            local _, slimThumb = panes[1].scrollBar.children[1]:GetChildren()
            local _, gripThumb = panes[2].scrollBar.children[1]:GetChildren()
            assert(slimThumb:GetWidth() == 4 and gripThumb:GetWidth() == 10)
            for _, pane in ipairs(panes) do
                pane.viewport:SetSize(144, 145)
                pane.scrollBar:SetHeight(145)
                assert(pane.scrollBar:GetThumbMode() == "fixed")
                assert(pane.scrollBar.children[1]:GetThumbTexture():GetHeight() == 32)
            end
            panes[1].viewport:Fire("OnMouseWheel", -1)
            panes[1]:Fire("OnUpdate", 0.20)
            assert(panes[1]:GetScroll() > 0 and panes[2]:GetScroll() == 0)
        end
        assert(modal.dragButtons[1] == "LeftButton" and modal.header.dragButtons[1] == "LeftButton")
        assert(not modal.actions[1].dragButtons and not modal.actions[1]:GetScript("OnDragStart"))
        modal:Fire("OnDragStart")
        assert(modal.moving and modal:Dismiss() and not modal.moving)
    end
end

testDefaultMovement()
print("Shared window and dialog movement, isolation, opt-out and cleanup regressions passed.")

local function testTreeView()
    local function visibleNodes(scroller)
        local buttons = {}
        for _, widget in ipairs(scroller.content.children) do
            if widget.kind == "Button" and widget:IsVisible() then buttons[#buttons + 1] = widget end
        end
        table.sort(buttons, function(a, b) return select(5, a:GetPoint(1)) > select(5, b:GetPoint(1)) end)
        return buttons
    end
    local function branchButton(row)
        return assert(find(row.children, function(child) return child.kind == "Button" end))
    end
    local rootNodes = {
        { id = "root", label = "Root", expanded = true, children = {
            { id = "branch", label = "Branch", iconKey = "icon.General", children = {
                { id = "leaf", label = "Leaf" }, { id = 19, label = "Disabled", enabled = false },
                { id = "note", label = "Notes", selectable = false },
            } },
            { id = "last", label = "Last" },
        } },
    }
    local selections, expansions, doubleNode, rightNode = 0, 0
    local tree = context:CreateTreeView(UIParent, {
        width = 300, height = 180, rowHeight = 24, nodes = rootNodes, connectionLines = true,
        onSelectionChanged = function() selections = selections + 1 end,
        onExpansionChanged = function() expansions = expansions + 1 end,
        onDoubleClick = function(_, id) doubleNode = id end,
        onRightClick = function(_, id) rightNode = id end,
    })
    local scroller = tree.children[1]
    scroller.viewport:SetSize(280, 160)
    local visibleButtons = visibleNodes(scroller)
    assert(#visibleButtons == 3 and visibleButtons[2].label.text == "Branch" and tree:IsExpanded("root"))
    assert(tree:GetExpandedIDs()[1] == "root" and not tree:ScrollToNode("leaf"))
    click(branchButton(visibleButtons[2]))
    visibleButtons = visibleNodes(scroller)
    assert(#visibleButtons == 6 and tree:IsExpanded("branch") and expansions == 1 and tree:GetSelection() == nil)
    assert(select(4, visibleButtons[3].label:GetPoint(1)) > select(4, visibleButtons[2].label:GetPoint(1)))
    assert(select(5, visibleButtons[3]:GetPoint(1)) == -48)
    click(visibleButtons[3])
    visibleButtons[3]:Fire("OnDoubleClick", "LeftButton")
    visibleButtons[3]:Fire("OnClick", "RightButton")
    click(visibleButtons[4])
    click(visibleButtons[5])
    assert(tree:GetSelection() == "leaf" and selections == 1 and doubleNode == "leaf" and rightNode == "leaf")
    assert(not tree:SetSelection(19) and not tree:SetSelection("note"))
    assert(tree:CollapseAll() and not tree:CollapseAll() and expansions == 1)
    assert(tree:GetSelection() == "leaf" and #visibleNodes(scroller) == 1 and not tree:ScrollToNode("leaf"))
    tree:SetNodes(rootNodes)
    assert(not tree:IsExpanded("root") and tree:GetSelection() == "leaf")
    assert(tree:ExpandAll(true) and expansions == 3 and tree:IsExpanded("branch"))
    assert(tree:ScrollToNode("leaf") and tree:SetSelection(nil) and selections == 1)

    local cyclic = { id = "cycle", label = "Cycle" }
    cyclic.children = {cyclic}
    assert(not pcall(tree.SetNodes, tree, {cyclic}))
    assert(not pcall(tree.SetNodes, tree, {rootNodes[1], {id = "root", label = "Duplicate"}}))
    assert(tree:IsExpanded("root") and #visibleNodes(scroller) == 6)
    tree:SetNodes({})
    assert(#visibleNodes(scroller) == 0 and tree.children[2].children[1].text == "No nodes to display.")

    local many = {{ id = "parent", label = "Parent", expanded = true, children = {} }}
    for index = 1, 200 do
        many[1].children[index] = { id = index, label = "Node " .. index, iconKey = index == 1 and "icon.Help" or nil }
    end
    scroller.viewport:SetSize(280, 55)
    tree:SetNodes(many)
    local allocated = #scroller.content.children
    assert(tree:ScrollToNode(200) and scroller:GetScroll() == scroller:GetScrollRange())
    visibleButtons = visibleNodes(scroller)
    local recycled = visibleButtons[#visibleButtons]
    assert(recycled.label.text == "Node 200" and #scroller.content.children == allocated)
    assert(not find(recycled.children, function(child) return child.texture == context:ResolveMedia("icon.Help") end))
    assert(not branchButton(recycled):IsShown())
    click(recycled)
    assert(tree:GetSelection() == 200 and selections == 2)

    showcaseCategory("Data")
    local launch = assert(find(frames, function(child)
        return child.text == "Open tree view examples" and child:IsVisible()
    end)).parent
    click(launch)
    local modal = assert(find(frames, function(widget)
        return widget.title and widget.title.text == "Simulated route tree" and widget:IsVisible()
    end))
    local demoTree = assert(find(modal.content.children, function(child) return rawget(child, "SetNodes") end))
    local demoViewport = demoTree.children[1]
    demoViewport.viewport:SetSize(350, 234)
    visibleNodes(demoViewport)[1]:Fire("OnClick", "RightButton")
    local rowMenu = assert(find(frames, function(widget)
        return widget:IsVisible() and widget.events.GLOBAL_MOUSE_DOWN
    end))
    local menuScroll = assert(find(rowMenu.children, function(widget) return widget.viewport end))
    local inspect = assert(find(menuScroll.content.children, function(widget)
        return widget.label and widget.label.text == "Inspect node"
    end))
    click(inspect)
    assert(not rowMenu:IsShown())
    assert(find(frames, function(widget)
        return widget.text == "Inspected: Simulated routes" and widget:IsVisible()
    end))
    modal:Dismiss()
end

testTreeView()
print("Tree hierarchy, expansion, retained selection, row reuse and Context Menu regressions passed.")

local function testDualListSelector()
    local function parts(selector)
        local lists, controls = {}, {}
        for _, child in ipairs(selector.children) do
            if rawget(child, "SetRows") then lists[#lists + 1] = child end
            if child.kind == "Button" then controls[#controls + 1] = child end
        end
        return lists[1], lists[2], controls
    end

    local transfers = {}
    local catalogue = {
        { id = "a", label = "A", iconKey = "icon.Toolbox" }, { id = "b", label = "B" },
        { id = "c", label = "C" }, { id = "left", label = "Locked available", locked = true },
        { id = "x", label = "X" }, { id = "fixed", label = "Locked selected", locked = true },
        { id = "y", label = "Y" }, { id = "z", label = "Z" }, { id = "d", label = "Disabled", enabled = false },
    }
    local selector = context:CreateDualListSelector(UIParent, {
        entries = catalogue, selectedIDs = {"x", "fixed", "y", "z"}, multiSelect = true, reorder = true,
        showCounts = true, width = 460, height = 190,
        onValueChanged = function(_, ids)
            transfers[#transfers + 1] = table.concat(ids, ",")
            ids[1] = "mutated callback snapshot"
        end,
    })
    local available, chosen, controls = parts(selector)
    local add, addAll, remove, removeAll, up, down = unpack(controls)
    local function selectedOrder() return table.concat(selector:GetSelectedIDs(), ",") end
    assert(#transfers == 0 and not add:IsEnabled() and addAll:IsEnabled())
    assert(not remove:IsEnabled() and removeAll:IsEnabled() and not up:IsEnabled() and not down:IsEnabled())
    assert(not selector:GetScript("OnDragStart"))
    assert(find(selector.children, function(child)
        return child.children[1] and child.children[1].text == "Available (5)"
    end))
    assert(available:SetSelection({"a", "b", "left", "d"}, true) and #available:GetSelection() == 2)
    assert(add:IsEnabled() and #transfers == 0)
    click(add)
    assert(selectedOrder() == "x,fixed,y,z,a,b" and #transfers == 1 and transfers[1] == selectedOrder())
    assert(#available:GetSelection() == 0 and table.concat(chosen:GetSelection(), ",") == "a,b")
    assert(not available:SetSelection({"a", "b"}, true))
    click(up)
    assert(selectedOrder() == "x,fixed,y,a,b,z" and #transfers == 2 and down:IsEnabled())
    click(down)
    assert(selectedOrder() == "x,fixed,y,z,a,b" and #transfers == 3 and not down:IsEnabled())
    chosen:SetSelection({"y"}, true)
    assert(not up:IsEnabled())
    click(up)
    assert(#transfers == 3 and selectedOrder() == "x,fixed,y,z,a,b")
    chosen:SetSelection({"a", "b", "fixed"}, true)
    click(remove)
    assert(selectedOrder() == "x,fixed,y,z" and #transfers == 4)
    assert(table.concat(available:GetSelection(), ",") == "a,b")
    click(removeAll)
    assert(selectedOrder() == "fixed" and #transfers == 5 and not removeAll:IsEnabled())
    click(addAll)
    assert(selectedOrder() == "fixed,a,b,c,x,y,z" and #transfers == 6 and not addAll:IsEnabled())
    assert(not add:IsEnabled() and not available:SetSelection({"left", "d"}, true))

    assert(selector:SetSelectedIDs({"b", "b", "unknown", "a", "fixed"}))
    assert(selectedOrder() == "b,a,fixed" and #transfers == 6)
    assert(not selector:SetSelectedIDs({"b", "a", "fixed"}, true) and #transfers == 6)
    chosen:SetSelection({"b", "a"}, true)
    assert(not pcall(selector.SetEntries, selector, {catalogue[1], catalogue[1]}))
    assert(selectedOrder() == "b,a,fixed" and #transfers == 6)
    assert(selector:SetEntries({catalogue[2], catalogue[6], catalogue[3]}, true))
    assert(selectedOrder() == "b,fixed" and #transfers == 7 and chosen:GetSelection()[1] == "b")
    assert(catalogue[1].id == "a" and catalogue[1].label == "A" and #catalogue == 9)

    local large, starting = {}, {}
    for index = 1, 50 do
        large[index] = { id = index, label = "Item " .. index }
        if index % 2 == 0 then starting[#starting + 1] = index end
    end
    selector:SetEntries(large)
    selector:SetSelectedIDs(starting)
    local leftScroll, rightScroll = available.children[1], chosen.children[1]
    leftScroll.viewport:SetSize(186, 120)
    rightScroll.viewport:SetSize(186, 120)
    leftScroll:SetScroll(70)
    rightScroll:SetScroll(175)
    selector:SetSize(520, 195)
    assert(leftScroll:GetScroll() == 70 and rightScroll:GetScroll() == 175)
    assert(available:GetWidth() > 200 and available:GetWidth() == chosen:GetWidth() and #transfers == 7)

    local single = context:CreateDualListSelector(UIParent, {
        entries = catalogue, doubleClickTransfer = true,
        onValueChanged = function(_, ids) transfers[#transfers + 1] = table.concat(ids, ",") end,
    })
    local singleAvailable, _, singleControls = parts(single)
    local singleScroll = singleAvailable.children[1]
    singleScroll.viewport:SetSize(200, 125)
    assert(#singleControls == 4 and singleAvailable:SetSelection({"a", "b"}, true))
    assert(#singleAvailable:GetSelection() == 1)
    local firstRow = singleScroll.content.children[1]
    click(firstRow)
    firstRow:Fire("OnDoubleClick", "LeftButton")
    assert(single:GetSelectedIDs()[1] == "a" and #single:GetSelectedIDs() == 1 and transfers[8] == "a")

    showcaseCategory("Data")
    local launch = assert(find(frames, function(child)
        return child.text == "Open dual-list examples" and child:IsVisible()
    end)).parent
    click(launch)
    local dialog = assert(find(frames, function(widget)
        return widget.title and widget.title.text == "Simulated list selections" and widget:IsVisible()
    end))
    assert(dialog.dragButtons[1] == "LeftButton" and dialog.header.dragButtons[1] == "LeftButton")
    local demoSelector = assert(find(dialog.content.children, function(child)
        return rawget(child, "GetSelectedIDs")
    end))
    assert(demoSelector:GetSelectedIDs()[1] == "pace")
    demoSelector:SetSelectedIDs({"stops"})
    local reset = assert(find(dialog.content.children, function(child)
        return child.label and child.label.text == "Reset both lists"
    end))
    click(reset)
    assert(demoSelector:GetSelectedIDs()[1] == "pace")
    dialog:Dismiss()
end

testDualListSelector()
print("Dual-list transfer, locked entries, ordering, replacement, independent scrolling and demo regressions passed.")

local function testKeybindInput()
    local events, count = {}, 0
    local owner = CreateFrame("Frame", nil, UIParent)
    local keybind = context:CreateKeybindInput(owner, {
        label = "Shortcut", value = "f8", allowMouse = true, width = 300,
        formatValue = function(value) return value == "F9" and "Custom F9" or nil end,
        validate = function(_, value) return value ~= "F10", "F10 is reserved" end,
        onValueChanged = function(self, value)
            assert(self:GetValue() == value and not self:IsCapturing())
            count = count + 1
            events[count] = value
        end,
    })
    local button, clear = keybind.children[2], keybind.children[3]
    assert(keybind:GetValue() == "F8" and button.label.text == "Localized F8" and count == 0)
    keybind:SetSize(170, 20)
    assert(clear:GetWidth() == 20 and not button.dragButtons)
    assert(keybind:SetValue("shift-ctrl-alt-ctrl-k"))
    assert(keybind:GetValue() == "ALT-CTRL-SHIFT-K" and count == 0)
    assert(not keybind:SetValue("ALT-CTRL-SHIFT-K", true))
    assert(keybind:SetValue("CTRL--") and keybind:GetValue() == "CTRL--")
    assert(not keybind:SetValue("ALT-LCTRL") and not keybind:SetValue("BUTTON32") and not keybind:SetValue("BUTTONX"))
    assert(keybind:SetValue("F9") and button.label.text == "Custom F9")

    click(button)
    local listener = keybind.children[4]
    assert(keybind:IsCapturing() and listener:IsVisible() and listener.keyboardEnabled and not listener.propagatesKeys)
    listener:Fire("OnKeyDown", "LSHIFT")
    metaDown = true
    listener:Fire("OnKeyDown", "A")
    metaDown = false
    assert(keybind:IsCapturing() and keybind:GetValue() == "F9" and count == 0)
    listener:Fire("OnKeyDown", "F10")
    assert(keybind:IsCapturing() and button.label.text == "F10 is reserved" and count == 0)
    listener:Fire("OnKeyDown", "ESCAPE")
    assert(not keybind:IsCapturing() and not listener:IsShown() and keybind:GetValue() == "F9")
    assert(not next(listener.events) and not listener:GetScript("OnUpdate"))

    assert(keybind:BeginCapture())
    ctrlDown, altDown, shiftDown = true, true, true
    listener:Fire("OnKeyDown", "K")
    ctrlDown, altDown, shiftDown = false, false, false
    assert(count == 1 and events[1] == "ALT-CTRL-SHIFT-K" and not listener:IsShown())
    assert(keybind:BeginCapture())
    button:Fire("OnClick", "RightButton")
    assert(keybind:IsCapturing())
    button:Fire("OnClick", "Button4")
    assert(count == 2 and events[2] == "BUTTON4")
    click(clear)
    assert(count == 3 and not keybind:GetValue() and button.label.text == "Unbound" and not clear:IsEnabled())
    click(clear)
    assert(count == 3)

    local nextInput = context:CreateKeybindInput(owner)
    assert(not nextInput:SetValue("BUTTON4") and keybind:BeginCapture() and nextInput:BeginCapture())
    assert(not keybind:IsCapturing() and nextInput:IsCapturing())
    nextInput:CancelCapture()
    assert(keybind:BeginCapture())
    button.mouseOver = true
    listener:Fire("OnEvent", "GLOBAL_MOUSE_DOWN")
    assert(keybind:IsCapturing())
    button.mouseOver = false
    listener:Fire("OnEvent", "GLOBAL_MOUSE_DOWN")
    assert(not keybind:IsCapturing())
    assert(keybind:BeginCapture())
    keybind:SetEnabled(false)
    assert(not keybind:BeginCapture() and not keybind:IsCapturing() and not button:IsEnabled())
    keybind:SetEnabled(true)
    assert(keybind:BeginCapture())
    owner:Hide()
    assert(not keybind:IsCapturing() and not keybind:BeginCapture())
    owner:Show()
    assert(keybind:BeginCapture())
    combat = true
    listener:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    assert(not keybind:IsCapturing() and not keybind:BeginCapture() and not next(listener.events))
    combat = false
    assert(keybind:SetValue("CTRL-K", true) and events[4] == "CTRL-K")
    assert(keybind:Clear() and count == 4)

    local inputs = showcaseCategory("Inputs")
    local example = assert(find(inputs.children[1].content.children, function(child)
        return rawget(child, "BeginCapture")
    end))
    assert(example:GetValue() == "F8" and example:BeginCapture())
    showcaseCategory("Text")
    assert(not example:IsCapturing())
end

local function testGeneralTabs()
    click(general.parent)
    local settings, generalTabs = demoCategory("Settings")
    assert(#generalTabs.tabBar.children == 5 and select(4, generalTabs.tabBar.children[5]:GetPoint(1)) + 72 == 380)
    local divider = assert(find(generalTabs.children, function(child) return child:GetPoint(1) == "TOPLEFT"
        and select(2, child:GetPoint(1)) == generalTabs.tabBar end))
    local scroll = settings.children[1]
    scroll.viewport:SetSize(400, 110)
    scroll:SetScroll(70)
    local note = assert(find(scroll.content.children, function(child) return child.width == 326 end))
    note:SetValue("Tab state")
    note.input:SetFocus()
    local appearance = demoCategory("Appearance")
    assert(not note.input:HasFocus() and divider:IsVisible())
    local appearanceScroll = appearance.children[1]
    appearanceScroll.viewport:SetSize(400, 110)
    appearanceScroll:SetScroll(29)
    local preset = assert(find(appearanceScroll.content.children, function(child)
        return child.label and child.label.text == "Balanced"
    end))
    assert(preset:SetValue("Compact", true))
    local presetPopup = open(preset)
    local media = demoCategory("Media")
    assert(not presetPopup:IsShown() and fontDropdown:IsVisible() and media.children[1] ~= appearanceScroll)
    assert(demoCategory("Themes") and demoCategory("Profiles"))
    assert(demoCategory("Settings") == settings and scroll:GetScroll() == 70 and note:GetValue() == "Tab state")
    assert(demoCategory("Appearance") == appearance and appearanceScroll:GetScroll() == 29)
    assert(preset:GetValue() == "Compact" and divider:IsVisible())
end

testKeybindInput()
testGeneralTabs()
print("Keybind capture, callback, cleanup and General tab state regressions passed.")

local function testItemSpellIcon()
    local owner = CreateFrame("Frame", nil, UIParent)
    local iconClicks = {}
    local itemIcon = context:CreateItemSpellIcon(owner, {
        item = 101, count = 4, size = 48, iconWidth = 28, qualityBorder = true, tooltip = true,
        onClick = function(_, mouseButton, kind, value) iconClicks[#iconClicks + 1] = { mouseButton, kind, value } end,
    })
    local art = assert(find(itemIcon.children, function(region) return region.texture == 134400 end))
    local function qualityEdges(green)
        local visible = 0
        for _, child in ipairs(itemIcon.children) do
            if child.color and child.color[1] == 0.1 and child.color[2] == green and child:IsShown() then
                visible = visible + 1
            end
        end
        return visible
    end
    local countFrame = assert(find(itemIcon.children, function(child) return child.kind == "Frame" end))
    local stack = countFrame.children[1]
    assert(itemIcon:GetWidth() == 48 and art:GetWidth() == 28 and stack:GetText() == "4")
    assert(itemIcon.events.ITEM_DATA_LOAD_RESULT and itemRequests[#itemRequests] == 101)
    assert(qualityEdges(0.75) == 0 and not itemIcon:GetScript("OnUpdate"))
    itemIcon:Fire("OnEnter")
    assert(not GameTooltip:IsShown())
    itemIcon:SetItem(102)
    assert(art.texture == 1102 and itemRequests[#itemRequests] == 102)
    itemIcon:Fire("OnEvent", "ITEM_DATA_LOAD_RESULT", 101, true)
    assert(art.texture == 1102 and itemIcon.events.ITEM_DATA_LOAD_RESULT)
    local link = "item:102:0:1"
    local requests = #itemRequests
    itemIcon:SetItem("|cnIQ2:|H" .. link .. "|h[An item]|h|r")
    assert(#itemRequests == requests)
    itemData[102].cached = true
    itemIcon.mouseOver = true
    itemIcon:Fire("OnEvent", "ITEM_DATA_LOAD_RESULT", 102, true)
    assert(not itemIcon.events.ITEM_DATA_LOAD_RESULT and lastItemLookup == link and qualityEdges(0.5) == 4)
    assert(GameTooltip:IsShown() and GameTooltip:IsOwned(itemIcon) and GameTooltip.payload == link)
    click(itemIcon)
    assert(#iconClicks == 1 and iconClicks[1][1] == "LeftButton")
    assert(iconClicks[1][2] == "item" and iconClicks[1][3] == link)
    itemIcon:SetQualityBorder(false)
    assert(qualityEdges(0.5) == 0)
    itemIcon:SetQualityBorder(true)
    assert(qualityEdges(0.5) == 4)
    itemIcon:SetSpell(133)
    assert(art.texture == 2133 and qualityEdges(0.5) == 0 and not GameTooltip:IsShown())
    itemIcon:Fire("OnEnter")
    assert(GameTooltip:IsShown() and GameTooltip.payload == 133)
    itemIcon:SetEnabled(false)
    itemIcon:Fire("OnEnter")
    click(itemIcon)
    assert(not GameTooltip:IsShown() and #iconClicks == 1)
    itemIcon:SetDesaturated(true)
    assert(art.desaturated)
    itemIcon:SetEnabled(true)
    itemIcon:SetSelected(true)
    itemIcon:SetHighlighted(true)
    assert(itemIcon:IsSelected())
    itemIcon:SetTexture("Override.tga")
    assert(art.texture == "Override.tga")
    itemIcon:SetSpell(999)
    assert(art.texture == "Override.tga")
    itemIcon:SetTexture("Missing.tga")
    assert(art.texture == 134400)
    itemIcon:SetTexture(nil)
    itemIcon:SetItem(999)
    assert(art.texture == 134400 and not itemIcon.events.ITEM_DATA_LOAD_RESULT)
    itemIcon:SetItem("spell:133")
    assert(art.texture == 134400 and select(2, itemIcon:GetSource()) == nil)
    itemIcon:SetItem(101)
    itemIcon:Fire("OnEvent", "ITEM_DATA_LOAD_RESULT", 101, false)
    assert(art.texture == 134400 and not itemIcon.events.ITEM_DATA_LOAD_RESULT)
    itemIcon:SetItem(101)
    itemIcon:SetSpell(116)
    itemIcon:Fire("OnEvent", "ITEM_DATA_LOAD_RESULT", 101, true)
    assert(art.texture == 2116 and not itemIcon.events.ITEM_DATA_LOAD_RESULT)
    itemIcon:Fire("OnEnter")
    assert(GameTooltip:IsShown())
    owner:Hide()
    assert(not GameTooltip:IsShown())
    owner:Show()
    GameTooltip:SetOwner(owner)
    GameTooltip:Show()
    itemIcon:Fire("OnLeave")
    assert(GameTooltip:IsShown() and GameTooltip:IsOwned(owner))
    itemIcon:SetItem(101)
    itemData[101].cached, itemData[101].cachedTexture = true, 1101
    itemIcon:Fire("OnEvent", "ITEM_DATA_LOAD_RESULT", 101, true)
    assert(art.texture == 1101 and qualityEdges(0.75) == 4 and not itemIcon.events.ITEM_DATA_LOAD_RESULT)
    assert(GameTooltip:IsShown() and GameTooltip:IsOwned(owner))
    GameTooltip:Hide()
    itemIcon:SetCount(10.9)
    assert(stack:GetText() == "10")
    itemIcon:SetCount(0)
    assert(not stack:IsShown())
    itemIcon:SetSize(22, 20)
    assert(art:GetWidth() == 12 and art:GetHeight() == 10)

    assert(itemIcon:SetCooldown(500, 7, 0.5))
    local swipe = assert(find(itemIcon.children, function(child) return child.kind == "Cooldown" end))
    assert(swipe:IsShown() and swipe.mouseEnabled == false and swipe.cooldownArgs[2] == 7)
    assert(not itemIcon:SetCooldown(secretValue, 8) and not itemIcon:SetCooldown(500, secretValue)
        and not itemIcon:SetCooldown(500, 8, secretValue) and not itemIcon:SetCooldown(500, math.huge))
    assert(swipe.cooldownArgs[2] == 7 and swipe.cooldownArgs[3] == 0.5)
    assert(itemIcon:SetCooldown(500, 0) and not swipe:IsShown() and swipe.cooldownArgs == nil)

    click(components.parent)
    local basic = demoCategory("Basic")
    local swap = assert(find(frames, function(child)
        return child.text == "Swap icon and show cooldown" and child:IsVisible()
    end)).parent
    local row = assert(find(basic.children[1].content.children, function(child)
        return child.children[1] and rawget(child.children[1], "GetSource")
    end))
    assert(select(5, row:GetPoint(1)) - select(5, swap:GetPoint(1)) == row:GetHeight() + 6)
    click(swap)
    assert(find(frames, function(child)
        return child.kind == "Cooldown" and child:IsVisible() and child.cooldownArgs[2] == 5
    end))
end

testItemSpellIcon()
print("Item and spell icon data, replacement, appearance, tooltip ownership and cooldown regressions passed.")

local function testCooldownText()
    local owner = CreateFrame("Frame", nil, UIParent)
    local display = context:CreateItemSpellIcon(owner, { spell = 133, count = 4 })
    local function findCounter()
        for _, layer in ipairs(display.children) do
            for _, region in ipairs(layer.children) do
                if region.kind == "FontString" and region.text ~= "4" then return region end
            end
        end
    end
    assert(display:SetCooldown(mockTime, 7200) and not findCounter())
    local native = assert(find(display.children, function(child) return child.kind == "Cooldown" end))
    assert(native.drawSwipe and native.hideNumbers and not display:GetScript("OnUpdate"))
    display:SetCooldownText(true)
    local counter = assert(findCounter())
    assert(counter.text == "2h" and counter.fontSize == 14 and counter.fontFlags == "OUTLINE" and counter:IsShown())
    assert(native:IsShown())
    display:SetCooldownSwipe(false)
    assert(not native.drawSwipe and counter:IsShown())
    display:SetCooldownSwipe(true)
    assert(native.drawSwipe and counter:IsShown())

    for _, anchor in ipairs({
        "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT",
    }) do
        display:SetCooldownText({ anchor = anchor, offsetX = 3, offsetY = -7 })
        local ownPoint, region, relativePoint, x, y = counter:GetPoint(1)
        assert(ownPoint == anchor and region.texture == 2133 and relativePoint == anchor and x == 3 and y == -7)
    end
    display:SetCooldownText({
        font = { lsm = "font", name = "Cold" }, fontSize = 17, fontFlags = "THICKOUTLINE",
        color = { r = 0.3, g = 0.5, b = 0.7, a = 0.5 }, opacity = 0.6,
    })
    assert(counter.font == "Cold.ttf" and counter.fontSize == 17 and counter.fontFlags == "THICKOUTLINE")
    assert(counter.textColor[1] == 0.3 and counter.textColor[4] == 0.3)
    display:SetCooldownText({ font = { lsm = "font", name = "Thrown" }, fontFlags = "" })
    assert(counter.font ~= "Thrown.ttf" and counter.fontAtText and counter.fontSize == 17 and counter.fontFlags == "")

    local oldTimer = hoverTimer
    assert(display:SetCooldown(mockTime, 60) and counter.text == "1m" and oldTimer.cancelled)
    local currentTimer = hoverTimer
    oldTimer.callback()
    assert(counter.text == "1m" and hoverTimer == currentTimer)
    mockTime = 501
    currentTimer.callback()
    assert(counter.text == "59")
    display:SetCooldownText({ format = function(remaining, widget)
        assert(widget == display)
        return ("%.1f seconds"):format(remaining)
    end })
    assert(counter.text == "59.0 seconds" and hoverTimer.delay == 0.1)
    assert(not display:SetCooldown(secretValue, 7) and not display:SetCooldown(501, secretValue)
        and not display:SetCooldown(501, 7, secretValue))
    assert(counter.text == "59.0 seconds" and not hoverTimer.cancelled)
    display:SetCooldownText({ format = false })
    local beforeHide = hoverTimer
    display:Hide()
    assert(beforeHide.cancelled and not counter:IsShown())
    mockTime = 557
    display:Show()
    assert(counter.text == "3" and counter:IsShown())
    owner:Hide()
    assert(hoverTimer.cancelled and not counter:IsShown())
    owner:Show()
    display:Fire("OnShow") -- Native frames also receive OnShow when an ancestor is shown.
    assert(counter.text == "3" and counter:IsShown())
    mockTime = 560
    local lastTimer = hoverTimer
    lastTimer.callback()
    assert(not counter:IsShown() and hoverTimer == lastTimer)

    native.nativeCooldownTimes = { 560000, 15000 }
    assert(display:SetCooldown(560, 30, 2) and counter.text == "15")
    display:SetCooldownText(false)
    assert(hoverTimer.cancelled and native:IsShown() and not counter:IsShown())
    display:SetCooldownText(true)
    assert(counter.text == "15" and counter:IsShown())
    display:ClearCooldown()
    assert(hoverTimer.cancelled and not native:IsShown() and not counter:IsShown())
    native.nativeCooldownTimes = { secretValue, 15000 }
    assert(display:SetCooldown(560, 30) and not counter:IsShown())
    native.nativeCooldownTimes = nil
    display:ClearCooldown()
    mockTime = 500

    local basic = demoCategory("Basic")
    local launch = assert(find(basic.children[1].content.children, function(child)
        return child.label and child.label.text == "Cooldown appearance"
    end))
    click(launch)
    local dialog = assert(find(frames, function(child)
        return child.title and child.title.text == "Cooldown appearance" and child:IsVisible()
    end))
    assert(dialog.dragButtons[1] == "LeftButton")
    local body = dialog.content
    local toggle = assert(find(body.children, function(child) return child.kind == "Button"
        and rawget(child, "SetValue") end))
    toggle:SetValue(true, true)
    local start = assert(find(body.children, function(child)
        return child.label and child.label.text == "Start 75-second cooldown"
    end))
    click(start)
    assert(find(frames, function(child)
        return child.kind == "FontString" and child.text == "2m" and child:IsVisible()
    end))
    local previewIcon = assert(find(body.children, function(child) return rawget(child, "SetCooldownText") end))
    local previewSwipe = assert(find(previewIcon.children, function(child) return child.kind == "Cooldown" end))
    local grid = assert(find(body.children, function(child)
        return child.kind == "Frame" and rawget(child, "SetValue")
    end))
    mockTime = 511
    grid:SetValue("TOPRIGHT", true)
    assert(previewSwipe.cooldownArgs[1] == 500)
    local scroll = assert(find(body.children, function(child) return child.viewport end))
    local advanced = assert(find(scroll.content.children, function(child) return rawget(child, "SetExpanded") end))
    click(advanced.header)
    local fontChoice = assert(find(advanced.content.children, function(child)
        return child.label and child.label.text == "Theme default"
    end))
    local fontPopup, fontRows = open(fontChoice)
    local nativeRow = assert(find(fontRows, function(child) return child.label.text == "Friz Quadrata (built-in)" end))
    assert(nativeRow.label.fontAtText == "Fonts\\FRIZQT__.TTF")
    click(nativeRow)
    assert(not fontPopup:IsShown() and previewSwipe.cooldownArgs[1] == 500)
    local reset = assert(find(body.children, function(child)
        return child.label and child.label.text == "Reset appearance"
    end))
    click(reset)
    assert(grid:GetValue() == "CENTER" and not toggle:GetValue() and previewSwipe:IsShown())
    toggle:SetValue(true, true)
    assert(previewSwipe.cooldownArgs[1] == 500)
    demoCategory("Inputs")
    assert(hoverTimer.cancelled)
    mockTime = 500
end

testCooldownText()
print("Cooldown counter formatting, anchors, appearance, demo, timing and lifecycle regressions passed.")

local function testAnchorsAndMedia()
    local values = {
        "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT",
    }
    local updates = {}
    local selector = context:CreateAnchorSelector(UIParent, {
        showLabel = true, tooltips = true, buttonSize = 32, spacing = 5, width = 126, height = 128,
        value = "LEFT", onValueChanged = function(widget, value)
            assert(widget:GetValue() == value)
            updates[#updates + 1] = value
        end,
    })
    local order = {}
    for _, child in ipairs(selector.children) do
        if child.kind == "Button" then order[#order + 1] = child end
    end
    assert(#order == 9 and selector:GetValue() == "LEFT" and order[4]:IsSelected() and #updates == 0)
    for index, value in ipairs(values) do
        click(order[index])
        assert(selector:GetValue() == value and order[index]:IsSelected() and updates[index] == value)
    end
    click(order[9])
    assert(#updates == 9 and not selector:SetValue("INVALID"))
    assert(selector:SetValue("TOP") and #updates == 9 and not order[9]:IsSelected())
    selector:SetEnabled(false)
    click(order[7])
    assert(selector:GetValue() == "TOP" and not order[7]:IsEnabled())
    assert(selector:SetValue("CENTER", true) and updates[10] == "CENTER")
    selector:SetSize(62, 52)
    assert(order[1]:GetWidth() < 32 and order[1]:GetWidth() == order[9]:GetHeight())
    assert(select(4, order[3]:GetPoint(1)) > select(4, order[2]:GetPoint(1)))
    assert(select(5, order[9]:GetPoint(1)) < select(5, order[3]:GetPoint(1)))
    selector:SetSize(1, 1)
    assert(not order[1]:IsShown())
    selector:SetSize(126, 128)
    assert(order[1]:IsShown() and order[5]:IsSelected() and order[1]:GetWidth() == 32)

    click(general.parent)
    demoCategory("Media")
    local function openMedia(captionText)
        local trigger = assert(find(frames, function(widget)
            return widget.text == captionText and widget:IsVisible()
        end))
        return open(trigger.parent)
    end
    local mediaPopup, mediaRows = openMedia("Registered statusbar texture")
    assert(find(mediaRows[1].children, function(child)
        return child.texture == context:GetTheme().media.statusBarTexture
    end))
    mediaPopup:Hide()
    mediaPopup, mediaRows = openMedia("Registered background")
    assert(find(mediaRows[1].children, function(child)
        return child.texture == "Interface\\Tooltips\\UI-Tooltip-Background"
    end))
    mediaPopup:Hide()
    mediaPopup, mediaRows = openMedia("Registered border")
    assert(find(mediaRows[1].children, function(child)
        return child.backdrop and child.backdrop.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border"
    end))
    mediaPopup:Hide()
    mediaPopup, mediaRows = openMedia("Registered sound")
    local leftPlay = assert(find(mediaRows[1].children, function(child) return child.kind == "Button" end))
    assert(leftPlay:GetPoint(1) == "LEFT")
    click(leftPlay)
    assert(playedSounds[1][1] == "kit" and playedSounds[1][2] == SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    mediaPopup:Hide()
    assert(stoppedSounds[1] == 1)

    local previousHashTable = sharedMedia.HashTable
    function sharedMedia.HashTable(_, category)
        if category == "sound" then return { Bell = "Test.ogg" } end
        return previousHashTable(sharedMedia, category)
    end
    local rightSound = context:CreateDropdown(UIParent, {
        soundPreview = true, previewButtonSide = "RIGHT", soundChannel = "SFX",
        entries = {{ value = "file", sound = { lsm = "sound", name = "Bell" } }, { value = "kit", soundKit = 839 }},
    })
    mediaPopup, mediaRows = open(rightSound)
    local playFile = assert(find(mediaRows[1].children, function(child) return child.kind == "Button" end))
    local playNative = assert(find(mediaRows[2].children, function(child) return child.kind == "Button" end))
    assert(playFile:GetPoint(1) == "RIGHT")
    click(playFile)
    assert(playedSounds[2][1] == "file" and playedSounds[2][2] == "Test.ogg" and playedSounds[2][3] == "SFX")
    assert(not rightSound:GetValue())
    click(playNative)
    assert(playedSounds[3][1] == "kit" and stoppedSounds[2] == 2)
    rightSound:SetEntries({{ value = "next", soundKit = 839 }})
    assert(stoppedSounds[3] == 3 and not mediaPopup:IsShown())
    sharedMedia.HashTable = previousHashTable
end

testAnchorsAndMedia()
print("Anchor Selector sizing and selection, native media previews, and shared sound lifecycle regressions passed.")

local function testCharts()
    local source = {
        categories = { "One", "Two", "Three" },
        series = {
            { label = "Planned", values = { -5, 0, 5 } },
            { label = "Actual", color = { r = 0.1, g = 0.6, b = 0.9 }, values = { [1] = 4, [3] = 2 } },
        },
        segments = {
            { label = "First", value = 2 }, { label = "Second", value = 6 },
            { label = "Negative", value = -6 }, { label = "Restricted", value = secretValue },
        },
    }
    local chart = context:CreateChart(UIParent, {
        data = source, width = 400, height = 220, yMin = -10, yMax = 10, legend = false, tooltips = true,
        formatValue = function(value) return ("%g units"):format(value) end,
    })
    chart.left, chart.bottom = 100, 100
    local function regions(predicate)
        local list = {}
        for _, child in ipairs(chart.children) do
            if child:IsShown() and predicate(child) then list[#list + 1] = child end
        end
        return list
    end
    local function dataLines()
        return regions(function(child) return child.kind == "Line" and child.thickness == 2 end)
    end
    local function named(value)
        return find(chart.children, function(child)
            return child:IsShown() and rawget(child, "GetText") and child:GetText() == value
        end)
    end
    local lines = dataLines()
    assert(#lines == 2 and lines[1].startPoint[4] < lines[1].endPoint[4] and chart.mouseMotionEnabled)
    assert(lines[1].startPoint[3] < lines[1].endPoint[3] and not chart:GetScript("OnUpdate"))
    assert(named("-10") and named("10"))
    cursorX = chart.left + lines[1].startPoint[3]
    cursorY = chart.bottom + lines[1].startPoint[4]
    chart:Fire("OnEnter")
    local chartTip = assert(find(frames, function(child) return child.strata == "TOOLTIP" and child:IsVisible() end))
    assert(find(chartTip.children, function(child) return child.text == "-5 units  |  One" end))
    chart:Fire("OnLeave")
    assert(not chartTip:IsShown() and not chart:GetScript("OnUpdate"))
    chart:Fire("OnEnter")
    chart:Hide()
    assert(not chartTip:IsShown() and not chart:GetScript("OnUpdate"))
    chart:Show()
    local oldWidth = lines[1].endPoint[3]
    local objectCount = #chart.children
    chart:SetSize(460, 220)
    chart:Refresh()
    assert(lines[1] == dataLines()[1] and lines[1].endPoint[3] > oldWidth and #chart.children == objectCount)

    chart:SetOptions({ type = "BAR", yMin = 10, yMax = -10, grid = false })
    local bars = regions(function(child)
        return child.color and child.kind == "Texture" and child.points[1] and select(2, child:GetPoint(1)) == chart
    end)
    assert(#bars == 5 and not lines[1]:IsShown())
    local x1, y1 = select(4, bars[1]:GetPoint(1))
    local x2, y2 = select(4, bars[4]:GetPoint(1))
    assert(x1 < x2 and y1 < y2 and bars[1]:GetHeight() > 1)
    assert(bars[2]:GetHeight() == 1 and bars[4].color[1] == 0.1)
    chart:SetData({ series = {{ values = { 7, 7, 7 } }} })
    local objects = #chart.children
    chart:Refresh()
    assert(#chart.children == objects)
    chart:SetOptions({ type = "LINE", yMin = false, yMax = false })
    assert(#dataLines() == 2 and dataLines()[1].startPoint[4] == dataLines()[1].endPoint[4])

    chart:SetData(source)
    chart:SetOptions({ type = "PIE", percentages = true })
    local wedges = regions(function(child) return child.vertices ~= nil end)
    assert(#wedges == 48 and named("25%") and named("75%"))
    local firstWedge = wedges[1]
    local radius = firstWedge:GetWidth() / 2
    local verts = firstWedge.vertices
    assert(verts[1][1] == radius and verts[3][1] == -radius)
    local a, b = { verts[2][1] - radius, verts[2][2] - radius },
        { verts[4][1] + radius, verts[4][2] - radius }
    assert(a[1] > 0 and math.abs(b[1]) < 0.001 and math.abs(b[2] - radius) < 0.001)
    assert(a[1] * b[2] - a[2] * b[1] > 0)
    local pieX, pieY = select(4, firstWedge:GetPoint(1))
    cursorX, cursorY = chart.left + pieX + radius * 1.5, chart.bottom + pieY + radius * 1.5
    chart:Fire("OnEnter")
    assert(find(chartTip.children, function(child) return child.text == "2 units  |  25%" end) and chartTip:IsShown())
    chart:SetData({ segments = {{ value = 0 }, { value = -1 }, { value = math.huge }} })
    assert(named("No data to display.") and not firstWedge:IsShown() and not chartTip:IsShown())
    chart:SetData(source)
    assert(firstWedge:IsShown() and #regions(function(child) return child.vertices ~= nil end) == 48)
    assert(source.segments[3].value == -6 and source.series[2].values[2] == nil)

    chart:SetOptions({ type = "LINE", yMin = secretValue, yMax = math.huge, width = secretValue, ticks = secretValue })
    chart:SetData({ categories = { "Single", "Gap", "Invalid", "Restricted" },
        series = {{ values = { 6, 0 / 0, math.huge, secretValue } }} })
    assert(chart:GetWidth() == 460 and not named("No data to display.") and #dataLines() == 0)
    chart:SetData({ series = {{ values = { math.huge, -math.huge, 0 / 0, secretValue } }} })
    assert(named("No data to display.") and not chart:GetScript("OnUpdate"))

    click(components.parent)
    local page = demoCategory("Data")
    local launch = assert(find(page.children[1].content.children, function(child)
        return child.label and child.label.text == "Open chart examples"
    end))
    click(launch)
    local dialog = assert(find(frames, function(child)
        return child.title and child.title.text == "Chart examples" and child:IsVisible()
    end))
    assert(dialog.dragButtons[1] == "LeftButton")
    local example = assert(find(dialog.content.children, function(child) return rawget(child, "SetData") end))
    assert(example:GetWidth() == 486)
    local compact = assert(find(dialog.content.children, function(child) return find(child.children, function(region)
        return region.text == "Compact"
    end) end))
    compact:SetValue(true, true)
    assert(example:GetWidth() == 330)
    local chartChoice = assert(find(dialog.content.children, function(child)
        return child.label and child.label.text == "Line chart"
    end))
    local replacement = assert(find(dialog.content.children, function(child)
        return child.label and child.label.text == "Replace samples"
    end))
    dialog:GetParent():SetScale(1.25)
    replacement:SetFrameLevel(dialog:GetFrameLevel() + 12)
    local chartPopup = open(chartChoice)
    assert(chartPopup:GetParent() == dialog:GetParent() and chartPopup:GetFrameStrata() == dialog:GetFrameStrata())
    assert(chartPopup:GetFrameLevel() == replacement:GetFrameLevel() + 1)
    assert(chartPopup:GetEffectiveScale() == UIParent:GetEffectiveScale())
    assert(chartPopup:GetWidth() == chartChoice:GetWidth() * 1.25)
    chartPopup:Fire("OnKeyDown", "ESCAPE")
    assert(not chartPopup:IsShown() and dialog:IsShown())
    replacement:SetFrameLevel(replacement:GetFrameLevel() + 3)
    assert(open(chartChoice) == chartPopup and chartPopup:GetFrameLevel() == replacement:GetFrameLevel() + 1)

    local modal = context:CreateDialog(dialog, { modal = true })
    local modalChoice = context:CreateDropdown(modal.content, {
        entries = {{ value = "Sample", font = "Preview.ttf" }},
        fontPreviewTooltip = true, fontPreviewTooltipDelay = 0,
    })
    modal:Show()
    assert(modal:IsShown() and dialog:IsShown() and not chartPopup:IsShown())
    assert(not chartPopup.events.GLOBAL_MOUSE_DOWN)
    local modalPopup, modalRows = open(modalChoice)
    assert(modalPopup:GetParent() == modal:GetParent() and modalPopup:GetFrameStrata() == modal:GetFrameStrata())
    enter(modalRows[1])
    local fontTip = assert(find(frames, function(child)
        return child:IsVisible() and child:GetFrameStrata() == "TOOLTIP"
    end))
    assert(fontTip:GetParent() == UIParent)
    modal:Dismiss()
    assert(not modalPopup:IsShown() and not fontTip:IsShown() and dialog:IsShown())
    dialog:Dismiss()

    local scrollOwner = CreateFrame("ScrollFrame", nil, UIParent)
    scrollOwner:SetScale(1.25)
    local clipped = context:CreateDropdown(scrollOwner, { width = 100, entries = {{ value = "Choice" }} })
    local detached = open(clipped)
    assert(detached:GetParent() == UIParent and detached:GetFrameLevel() > clipped:GetFrameLevel())
    assert(detached:GetWidth() == 125 and detached:GetEffectiveScale() == UIParent:GetEffectiveScale())
    scrollOwner:Hide()
    assert(not detached:IsShown())
end

testCharts()
print("Chart geometry, safe data, sizing, tooltip lifecycle, object reuse and demo regressions passed.")
print("Dropdown ownership, chart dialog layering, stacked modal dismissal and tooltip strata regressions passed.")

local function testMinimapBackends()
    Minimap = CreateFrame("Frame", nil, UIParent)
    Minimap:SetSize(200, 160)
    Minimap:SetScale(2)
    Minimap.centerX, Minimap.centerY = 100, 150
    local shape = "ROUND"
    function GetMinimapShape() return shape end

    local positionEvents, mouseEvents = {}, {}
    local function onClick(_, mouseButton) mouseEvents[#mouseEvents + 1] = mouseButton end
    local function onPosition(_, angle) positionEvents[#positionEvents + 1] = angle end
    local native = assert(context:CreateMinimapButton({
        width = 38, height = 32, position = 0, onClick = onClick, onPositionChanged = onPosition,
        tooltip = { title = "Independent minimap test" },
    }))
    local button = native:GetFrame()
    assert(native:GetBackend() == "native" and not native:GetBroker() and button:GetParent() == Minimap)
    assert(button:GetWidth() == 38 and button:GetHeight() == 32 and select(4, button:GetPoint(1)) == 105)
    local denied, reason = context:CreateMinimapButton({ backend = "ldb" })
    assert(not denied and reason == "missing-ldb")
    local fallbackButton = assert(context:CreateMinimapButton({
        backend = "dbicon", fallback = "native", shown = false,
    }))
    assert(fallbackButton:GetBackend() == "native" and not fallbackButton:IsShown())
    assert(not context:IsMinimapButtonBackendAvailable("dbicon"))

    native:SetPosition(45)
    local roundedX = select(4, button:GetPoint(1))
    shape = "SQUARE"
    native:RefreshPosition()
    assert(roundedX < 105 and select(4, button:GetPoint(1)) == 105)
    assert(math.abs(select(5, button:GetPoint(1)) - 85) < 0.001)
    shape = "CORNER-TOPRIGHT"
    native:RefreshPosition()
    assert(select(4, button:GetPoint(1)) == roundedX)
    assert(native:SetPosition(-10, true) and positionEvents[1] == 350)

    button:Fire("OnEnter")
    local miniTip = assert(find(frames, function(child)
        return child:IsVisible() and child:GetFrameStrata() == "TOOLTIP"
    end))
    assert(find(miniTip.children, function(child) return child.text == "Independent minimap test" end))
    button:Fire("OnClick", "RightButton")
    assert(mouseEvents[1] == "RightButton")
    button:Fire("OnMouseDown", "LeftButton")
    mouseDown, cursorX, cursorY = true, 200, 430
    button:Fire("OnDragStart")
    assert(button:GetScript("OnUpdate") and not miniTip:IsShown())
    assert(native:GetPosition() == 90)
    mouseDown = false
    button:Fire("OnUpdate")
    assert(not button:GetScript("OnUpdate") and positionEvents[2] == 90)
    button:Fire("OnClick", "LeftButton")
    assert(#mouseEvents == 1)
    native:SetLocked(true)
    mouseDown = true
    button:Fire("OnDragStart")
    assert(native:IsLocked() and not button:GetScript("OnUpdate"))
    native:SetLocked(false)
    native:SetEnabled(false)
    button:Fire("OnClick", "RightButton")
    assert(not native:IsEnabled() and #mouseEvents == 1)
    native:SetEnabled(true)
    button:Fire("OnDragStart")
    native:Hide()
    assert(not native:IsShown() and not button:GetScript("OnUpdate") and not miniTip:IsShown())
    mouseDown = false
    native:Show()
    assert(native:SetIcon("Updated.tga"))
    assert(find(button.children, function(child) return child.texture == "Updated.tga" end))

    local brokerLib = LibStub:NewLibrary("LibDataBroker-1.1", 4)
    local registered, names, created = {}, {}, 0
    function brokerLib.GetDataObjectByName(_, name) return registered[name] end
    function brokerLib.GetNameByDataObject(_, object) return names[object] end
    function brokerLib.NewDataObject(_, name, attributes)
        assert(not registered[name])
        registered[name], names[attributes], created = attributes, name, created + 1
        return attributes
    end
    assert(native:GetBackend() == "native" and fallbackButton:GetBackend() == "native")
    local noIcon, dbReason = context:CreateMinimapButton({
        backend = "dbicon", registerLauncher = true, name = "Pending",
    })
    assert(not noIcon and dbReason == "missing-dbicon" and created == 0)
    local owned = assert(context:CreateMinimapButton({
        backend = "ldb", registerLauncher = true, name = "Launcher", onClick = onClick, shown = false,
    }))
    local broker = owned:GetBroker()
    assert(broker.type == "launcher" and created == 1)
    broker.OnClick(button, "LeftButton")
    assert(mouseEvents[2] == "LeftButton")
    local adopted = assert(context:CreateMinimapButton({ backend = "ldb", broker = broker, name = "Launcher" }))
    assert(adopted:GetBroker() == broker and created == 1)
    local originalIcon, originalClick = broker.icon, broker.OnClick
    adopted:SetIcon("Local.tga")
    assert(broker.icon == originalIcon and broker.OnClick == originalClick)
    owned:SetIcon("Published.tga")
    assert(broker.icon == "Published.tga" and broker.OnClick == originalClick)
    local sourceBroker = { type = "data source", icon = 124, text = "42", OnClick = originalClick }
    local copied = assert(context:CreateMinimapButton({
        backend = "ldb", name = "Copied", broker = sourceBroker, registerLauncher = true,
    }))
    assert(copied:GetBroker() ~= sourceBroker and copied:GetBroker().text == sourceBroker.text
        and copied:GetBroker().OnClick == originalClick and created == 2)

    local dbIcon = LibStub:NewLibrary("LibDBIcon-1.0", 56)
    local icons, iconSettings, registeredIcons = {}, {}, 0
    function dbIcon.IsRegistered(_, name) return icons[name] ~= nil end
    function dbIcon.GetMinimapButton(_, name) return icons[name] end
    function dbIcon.Register(_, name, object, settings)
        assert(not icons[name] and object.icon)
        icons[name], iconSettings[name] = CreateFrame("Button", nil, Minimap), settings
        registeredIcons = registeredIcons + 1
    end
    function dbIcon.Refresh(_, name, settings)
        assert(settings == iconSettings[name])
        icons[name]:SetShown(not settings.hide)
    end
    function dbIcon.Show(_, name) icons[name]:Show() end
    function dbIcon.Hide(_, name) icons[name]:Hide() end
    function dbIcon.Lock(_, name) iconSettings[name].lock = true end
    function dbIcon.Unlock(_, name) iconSettings[name].lock = nil end
    function dbIcon.SetButtonSize(_, name, size) icons[name]:SetSize(size, size) end
    function dbIcon.SetButtonIcon(_, name, asset) icons[name].previewAsset = asset end
    local settings = { minimapPos = -90, hide = true, other = "owned" }
    local db = assert(context:CreateMinimapButton({
        backend = "dbicon", broker = broker, settings = settings, size = 27,
    }))
    assert(db:GetBackend() == "dbicon" and db:GetBroker() == broker and db:GetFrame():GetWidth() == 27)
    assert(iconSettings.Launcher == settings and settings.minimapPos == -90 and db:GetPosition() == 270)
    assert(not db:IsShown())
    db:Show()
    db:SetLocked(true)
    assert(db:IsShown() and not settings.hide and settings.lock)
    assert(db:SetPosition(420) and settings.minimapPos == 60 and db:GetPosition() == 60)
    assert(db:SetIcon("DBIcon.tga") and db:GetFrame().previewAsset == "DBIcon.tga" and broker.icon == "Published.tga")
    local didEnable, limitation = db:SetEnabled(false)
    assert(not didEnable and limitation == "unsupported" and not db:IsEnabled())
    db:Hide()
    assert(settings.hide and settings.other == "owned")
    local duplicate, duplicateReason = context:CreateMinimapButton({ backend = "dbicon", name = "Launcher" })
    assert(not duplicate and duplicateReason == "duplicate-dbicon" and registeredIcons == 1 and created == 2)

    local page = demoCategory("Frames")
    local content = page.children[1].content
    local function demoAction(captionText)
        return assert(find(content.children, function(child)
            return child.label and child.label.text == captionText
        end))
    end
    local launch = demoAction("Create or show minimap button")
    click(launch)
    local count = #Minimap.children
    click(launch)
    assert(#Minimap.children == count)
    click(demoAction("Hide all demo minimap buttons"))
    assert(not Minimap.children[count]:IsShown())
end

local function testBrokerBars()
    local oldTexture, oldCreateAtlasMarkup = C_Texture, CreateAtlasMarkup
    local gold = "Professions-ChatIcon-Quality-Tier5"
    local cap = gold .. "-Cap"
    local atlases = { [gold] = true, [cap] = true }
    C_Texture = { GetAtlasInfo = function(name) return atlases[name] and { width = 64, height = 64 } or nil end }
    function CreateAtlasMarkup(name, width, height)
        return ("|A:%s:%d:%d:0:0|a"):format(name, height, width)
    end
    local getWidth, getHeight = Widget.GetUnboundedStringWidth, Widget.GetStringHeight
    function Widget:GetUnboundedStringWidth()
        local inline = 0
        local trailing = (self.text or ""):gsub("|A:([^:|]+):%d+:(%d+)[^|]*|a", function(name, width)
            if atlases[name] then inline = inline + tonumber(width) end
            return ""
        end)
        return #trailing * 6 + inline
    end
    function Widget:GetStringHeight()
        local height = getHeight(self)
        for value in (self.text or ""):gmatch("|A:[^:|]+:(%d+):") do height = math.max(height, tonumber(value)) end
        return height
    end
    local function row(bar, text)
        return find(bar.children, function(child)
            return child.kind == "Button" and child:IsVisible() and child.label.text == text
        end)
    end
    local clicks = {}
    local otherContext = addon.libOUS:CreateContext("Broker isolation")
    local bar = assert(context:CreateBrokerBar(UIParent, {
        id = "shared", width = 300, height = 40, separator = "|",
        entries = {
            { id = "one", label = "One", icon = 100, alignment = "LEFT",
                tooltip = { title = "One" }, onLeftClick = function(_, id) clicks[#clicks + 1] = id end,
                onRightClick = function() clicks[#clicks + 1] = "right" end },
            { id = "middle", label = "Center", alignment = "CENTER" },
            { id = "last", label = "Right", alignment = "RIGHT" },
        },
    }))
    assert(context:GetBrokerBar("shared") == bar and otherContext:GetBrokerBar("shared") == nil)
    assert(otherContext:CreateBrokerBar(UIParent, { id = "shared", movable = false }).dragButtons == nil)
    local duplicate, reason = context:CreateBrokerBar(UIParent, { id = "shared" })
    assert(not duplicate and reason == "duplicate bar ID")
    assert(context:CreateBrokerBar(UIParent, { id = "second" }):AddEntry({ id = "one", value = 17 }))
    local one = assert(row(bar, "One"))
    assert(bar:InsertEntry(1, { id = 2, label = "Two" }))
    assert(not bar:AddEntry({ id = 2, text = "Overwrite" }) and bar:GetEntry(2).label == "Two")
    assert(table.concat(bar:GetOrder("LEFT"), ",") == "2,one")
    local function visibleSeparators()
        local count = 0
        for _, child in ipairs(bar.children) do
            if child:GetText() == "|" and child:IsVisible() then count = count + 1 end
        end
        return count
    end
    assert(visibleSeparators() == 1)
    assert(bar:SetEntryShown(2, false) and visibleSeparators() == 0)
    assert(bar:SetEntryShown(2, true) and visibleSeparators() == 1)
    assert(bar:MoveEntry("one", "LEFT", 1) and bar:GetOrder("LEFT")[1] == "one")
    assert(bar:MoveEntry(2, "RIGHT", 1) and bar:GetOrder("RIGHT")[1] == 2)
    local center = assert(row(bar, "Center"))
    local _, _, _, x = center:GetPoint(1)
    assert(x + center:GetWidth() / 2 == bar:GetWidth() / 2)
    bar:SetWidth(70)
    assert(#bar:GetVisibleEntries() == 1 and bar:GetVisibleEntries()[1] == "middle")
    assert(#bar:GetOrder() == 4 and visibleSeparators() == 0)
    bar:SetWidth(300)
    assert(row(bar, "One") == one and #bar:GetVisibleEntries() == 4)
    local surface = assert(find(one.children, function(child) return child.kind == "Texture" end))
    assert(surface.tint[4] > 0)
    bar:SetAppearance({ showEntryBackground = false })
    assert(surface.tint[4] == 0)
    one:Fire("OnEnter")
    assert(surface.tint[4] > 0)
    bar:SetAppearance({ showEntryHover = false })
    assert(surface.tint[4] == 0)
    assert(bar:UpdateEntry("one", { appearance = { showHover = true } }))
    assert(surface.tint[4] > 0)
    one:Fire("OnLeave")
    assert(surface.tint[4] == 0)
    assert(bar:UpdateEntry(2, { appearance = { showBackground = true } }))
    local two = assert(row(bar, "Two"))
    assert(two.children[1].tint[4] > 0)
    click(one)
    one:Fire("OnClick", "RightButton")
    assert(table.concat(clicks, ",") == "one,right")
    assert(bar:UpdateEntry("one", { appearance = { showHover = false } }))
    one:Fire("OnEnter")
    assert(surface.tint[4] == 0)
    local tooltip = assert(find(frames, function(frame)
        return frame:IsShown() and frame:GetFrameStrata() == "TOOLTIP" and frame.points[1]
            and frame.points[1][2] == one
    end))
    assert(bar:UpdateEntry("one", { enabled = false }) and not tooltip:IsShown())
    click(one)
    assert(#clicks == 2)
    assert(bar:RemoveEntry("one") and not one:IsShown())
    assert(bar:AddEntry({ id = "reused", text = "Reused", value = secretValue }))
    assert(row(bar, "Reused") == one and one:IsEnabled())
    bar:SetAppearance({ orientation = "VERTICAL", width = 90, height = 140, opacity = 0.7 })
    local _, _, _, _, y = center:GetPoint(1)
    assert(-y + center:GetHeight() / 2 == bar:GetHeight() / 2 and bar.alpha == 0.7)
    bar:Fire("OnDragStart")
    assert(bar.moving and not one.dragButtons)
    bar:SetLocked(true)
    assert(not bar.moving and bar:IsLocked())
    bar:SetLocked(false)
    bar:Fire("OnDragStart")
    bar:Hide()
    assert(not bar.moving)
    bar:Show()
    bar:ClearEntries()
    assert(#bar:GetOrder() == 0 and not one:IsShown())

    assert(#context:ListBrokers() == 0 and bar:AddBroker("Late", { id = "adopted" }))
    assert(bar.events.ADDON_LOADED and #bar:GetVisibleEntries() == 0)
    local ldb = LibStub:NewLibrary("LibDataBroker-1.1", 1)
    local objects, subscriptions, added, removed = {}, {}, 0, 0
    function ldb.DataObjectIterator() return pairs(objects) end
    function ldb.GetDataObjectByName(_, name) return objects[name] end
    function ldb.RegisterCallback(receiver, event, callback)
        subscriptions[event] = subscriptions[event] or {}
        assert(not subscriptions[event][receiver])
        subscriptions[event][receiver] = callback
        added = added + 1
    end
    function ldb.UnregisterCallback(receiver, event)
        assert(subscriptions[event][receiver])
        subscriptions[event][receiver] = nil
        removed = removed + 1
    end
    local function emit(event, ...)
        for _, callback in pairs(subscriptions[event]) do callback(event, ...) end
    end
    bar:Fire("OnEvent", "ADDON_LOADED")
    assert(added == 2 and not bar.events.ADDON_LOADED)
    local object = { type = "data source", label = "Late", text = "10", icon = 101 }
    object.OnClick = function(_, mouseButton) clicks[#clicks + 1] = mouseButton end
    object.OnTooltipShow = function(owner) owner.payload = "Late payload" end
    objects.Late = object
    emit("LibDataBroker_DataObjectCreated", "Late", object)
    assert(context:ListBrokers()[1] == "Late")
    local late = assert(row(bar, "Late 10"))
    object.text = "20"
    emit("LibDataBroker_AttributeChanged", "Late", "text", "20", object)
    assert(row(bar, "Late 20") == late and added == 2 and object.text == "20")
    click(late)
    assert(clicks[#clicks] == "LeftButton")
    late:Fire("OnEnter")
    assert(GameTooltip:IsShown() and GameTooltip:IsOwned(late) and GameTooltip.payload == "Late payload")
    bar:Hide()
    assert(not GameTooltip:IsShown() and removed == 2)
    object.text = secretValue
    bar:Show()
    assert(added == 4 and row(bar, "Late") == late)
    assert(bar:RemoveEntry("adopted") and removed == 4 and not late:IsShown())

    local markup = assert(context:FormatBrokerBarAtlas(gold, 24, 21))
    assert(markup == "|A:" .. gold .. ":21:24:0:0|a")
    assert(context:FormatBrokerBarAtlas(cap) == "|A:" .. cap .. ":12:12:0:0|a")
    assert(not context:FormatBrokerBarAtlas("missing") and not context:FormatBrokerBarAtlas(gold, 0))
    assert(not context:FormatBrokerBarAtlas(gold, "12") and not context:FormatBrokerBarAtlas(gold, 1.5))
    local atlasBar = assert(context:CreateBrokerBar(UIParent, {
        width = 69, separator = markup, separatorOpacity = 0.4,
        entries = {{ id = "a", label = "A" }, { id = "b", label = "B" }},
    }))
    assert(#atlasBar:GetVisibleEntries() == 1)
    atlasBar:SetWidth(70)
    local atlasRegion = assert(find(atlasBar.children, function(child)
        return child:IsShown() and child:GetText() == markup
    end))
    assert(#atlasBar:GetVisibleEntries() == 2 and atlasRegion:GetWidth() == 24 and atlasRegion.alpha == 0.4)
    local _, _, _, atlasOffset = atlasRegion:GetPoint(1)
    assert(atlasOffset == 4 + 16 + 3)
    local missing = "|A:Missing-Atlas:12:48|a"
    atlasBar:SetAppearance({ separator = missing, width = 44 })
    assert(#atlasBar:GetVisibleEntries() == 2 and not atlasRegion:IsShown())
    atlasBar:SetAppearance({ separator = "x" .. missing .. "y", width = 58 })
    assert(atlasRegion:IsShown() and atlasRegion:GetText() == "xy" and atlasRegion:GetWidth() == 12)
    atlasBar:SetAppearance({ separator = "|A:" .. cap .. ":21:12|a", orientation = "VERTICAL", height = 67 })
    assert(#atlasBar:GetVisibleEntries() == 2 and atlasRegion:GetHeight() == 21)

    local page = demoCategory("Data")
    local launcher = assert(row(page.children[1].content, "Open Data Broker Bars"))
    click(launcher)
    local dialog = assert(find(frames, function(child)
        return child.content and child.title and child.title:GetText() == "Data Broker Bars"
    end))
    local scroll = assert(find(dialog.content.children, function(child) return child.viewport end))
    local content = scroll.content
    local function screenBar(id)
        return assert(find(UIParent.children, function(child)
            return child.GetBarID and child:GetBarID() == id
        end))
    end
    local top, currency, utilities = screenBar("DemoTopBar"), screenBar("DemoCurrencyBar"), screenBar("DemoUtilitiesBar")
    local function checkAnchor(frame, expected, target)
        local anchor, relativeTo, relativeAnchor = frame:GetPoint(1)
        assert(anchor == expected and relativeTo == UIParent and relativeAnchor == (target or expected))
    end
    checkAnchor(top, "BOTTOM", "CENTER")
    checkAnchor(currency, "TOP", "CENTER")
    checkAnchor(utilities, "LEFT", "CENTER")
    assert(select(5, top:GetPoint(1)) > dialog:GetHeight() / 2)
    assert(select(5, currency:GetPoint(1)) < -dialog:GetHeight() / 2)
    assert(select(4, utilities:GetPoint(1)) > dialog:GetWidth() / 2)
    assert(select(4, utilities:GetPoint(1)) + utilities:GetWidth() < UIParent:GetWidth() / 2)
    assert(select(5, top:GetPoint(1)) + top:GetHeight() < UIParent:GetHeight() / 2)
    assert(-select(5, currency:GetPoint(1)) + currency:GetHeight() < UIParent:GetHeight() / 2)
    for frame, separatorText in pairs({ [top] = "|", [currency] = "·", [utilities] = "-" }) do
        assert(#frame:GetVisibleEntries() == #frame:GetOrder())
        assert(find(frame.children, function(child)
            return child:IsShown() and child:GetText() == separatorText
        end))
    end
    local theme = context:GetTheme()
    local chrome = theme.dialog.padding * 2 + theme.dialog.headerHeight + theme.dialog.footerHeight
    local gutter = scroll.scrollBar:GetWidth() + theme.scrollContainer.gap
    local viewportWidth = dialog:GetWidth() - theme.dialog.padding * 2 - gutter
    local viewportHeight = dialog:GetHeight() - chrome
    scroll.viewport:SetSize(viewportWidth, viewportHeight)
    assert(scroll.viewport:GetVerticalScrollRange() == 0 and not scroll.scrollBar:IsShown())
    local compactViewport = 800 - 144 - theme.dialog.padding * 2 - gutter
    for _, child in ipairs(content.children) do
        if child:IsShown() then
            local _, _, _, x, y = child:GetPoint(1)
            assert((x or 0) + child:GetWidth() <= compactViewport)
            assert(-(y or 0) + child:GetHeight() <= content:GetHeight())
        end
    end
    scroll.viewport:SetSize(compactViewport, 500 - 144 - chrome)
    assert(scroll.viewport:GetVerticalScrollRange() > 0 and scroll.scrollBar:IsShown())
    scroll:SetScroll(scroll.viewport:GetVerticalScrollRange())
    assert(scroll.viewport:GetVerticalScroll() > 0)
    scroll.viewport:SetSize(viewportWidth, viewportHeight)
    assert(scroll.viewport:GetVerticalScroll() == 0 and not scroll.scrollBar:IsShown())
    local count = #content.children
    local selection = assert(row(content, "Select an entry"))
    local function field(x, y)
        return assert(find(content.children, function(child)
            return child.input and child.points[1][4] == x and child.points[1][5] == y
        end))
    end
    local idField, labelField, valueField = field(0, -192), field(188, -192), field(376, -192)
    local feedback = assert(find(content.children, function(child)
        return child:GetText() == "Drag any bar by its unused background."
    end))
    local addButton = assert(row(content, "Add entry"))
    click(addButton)
    assert(feedback:GetText() == "Enter a custom entry ID." and #top:GetOrder() == 4)
    idField:SetValue(" custom.one ")
    labelField:SetValue("A")
    valueField:SetValue("9")
    click(addButton)
    assert(top:GetEntry("custom.one").value == "9" and selection:GetValue() == "custom.one")
    assert(row(top, "A 9") and feedback:GetText() == "Added custom.one.")
    click(addButton)
    assert(#top:GetOrder() == 5 and feedback:GetText() == "Entry ID already exists: custom.one")
    idField:SetValue("front")
    labelField:SetValue("Front")
    click(assert(row(content, "Insert first")))
    assert(#top:GetOrder() == 6 and top:GetOrder("LEFT")[1] == "front" and selection:GetValue() == "front")
    assert(feedback:GetText() == "Inserted front." and row(top, "Front 9"))
    top:SetWidth(70)
    idField:SetValue("overflow")
    labelField:SetValue("Tail")
    click(addButton)
    assert(top:GetEntry("overflow") and selection:GetValue() == "overflow")
    assert(not row(top, "Tail 9") and feedback:GetText() == "Added overflow. Hidden by overflow.")
    top:SetWidth(760)
    assert(row(top, "Tail 9"))
    top:SetWidth(560)
    selection:SetValue("custom.one", true)
    assert(idField:GetValue() == "custom.one" and labelField:GetValue() == "A")
    labelField:SetValue("Changed")
    click(assert(row(content, "Update entry")))
    assert(top:GetEntry("custom.one").label == "Changed" and selection:GetValue() == "custom.one")
    click(assert(row(content, "Remove entry")))
    assert(selection:GetValue() == nil and not top:GetEntry("custom.one"))
    assert(not selection:SetValue("custom.one") and idField:GetValue() == "")
    local barChoice = assert(row(content, "TopBar"))
    assert(barChoice:SetValue("UtilitiesBar", true))
    idField:SetValue("shortcut")
    click(addButton)
    assert(feedback:GetText() == "Choose an icon for UtilitiesBar.")
    local iconChoice, groupChoice = assert(row(content, "No icon")), assert(row(content, "Left"))
    assert(iconChoice:SetValue("Help") and groupChoice:SetValue("RIGHT"))
    click(addButton)
    assert(utilities:GetEntry("shortcut").alignment == "RIGHT" and utilities:GetEntry("shortcut").icon)
    assert(barChoice:SetValue("TopBar", true))
    assert(selection:GetValue() == nil and not selection:SetValue("shortcut"))

    local preset, separator = assert(row(content, "Vertical line (|)")), field(152, -82)
    top:SetWidth(640)
    local function shownSeparator(value)
        return find(top.children, function(child) return child:IsShown() and child:GetText() == value end)
    end
    assert(shownSeparator("|"))
    for _, value in ipairs({ "-", "--", "|", "•", "·", "/" }) do
        assert(preset:SetValue(value, true) and separator:GetValue() == value and shownSeparator(value))
    end
    assert(preset:SetValue("", true) and separator:GetValue() == "" and not shownSeparator("/"))
    assert(preset:SetValue("custom", true) and separator:GetValue() == "")
    separator.input:SetText("::", true)
    assert(preset:GetValue() == "custom" and shownSeparator("::"))
    assert(barChoice:SetValue("CurrencyBar", true))
    assert(preset:GetValue() == "·" and separator:GetValue() == "·")
    assert(preset:SetValue("goldCap", true) and separator:GetValue() == context:FormatBrokerBarAtlas(cap))
    assert(barChoice:SetValue("TopBar", true))
    assert(preset:GetValue() == "custom" and separator:GetValue() == "::" and shownSeparator("::"))
    assert(preset:SetValue("gold", true) and shownSeparator(context:FormatBrokerBarAtlas(gold)))
    atlases[cap] = nil
    preset:SetValue("goldCap", true)
    assert(preset:GetValue() == "gold" and feedback:GetText() == "Atlas is unavailable or invalid.")
    atlases[cap] = true
    local atlasName, atlasWidth, atlasHeight = field(0, -136), field(245, -136), field(319, -136)
    atlasName:SetValue(cap)
    atlasWidth:SetValue("invalid")
    click(assert(row(content, "Use atlas")))
    assert(feedback:GetText() == "Atlas dimensions must be positive integers.")
    atlasWidth:SetValue("17")
    atlasHeight:SetValue("14")
    click(assert(row(content, "Use atlas")))
    assert(preset:GetValue() == "custom" and shownSeparator(context:FormatBrokerBarAtlas(cap, 17, 14)))
    separator.input:SetText("|", true)
    assert(preset:GetValue() == "custom" and shownSeparator("|"))
    assert(barChoice:SetValue("CurrencyBar", true) and preset:GetValue() == "goldCap"
        and separator:GetValue() == context:FormatBrokerBarAtlas(cap))
    assert(barChoice:SetValue("TopBar", true) and preset:GetValue() == "custom" and separator:GetValue() == "|")

    local originalScreenChildren = #UIParent.children
    top:ClearAllPoints()
    top:SetPoint("LEFT", UIParent, "LEFT", 32, -40)
    click(assert(row(content, "Lock / unlock bar")))
    dialog:ClearAllPoints()
    dialog:SetPoint("CENTER", UIParent, "CENTER", -80, 60)
    dialog:Hide()
    assert(top:IsVisible() and currency:IsVisible() and utilities:IsVisible())
    click(launcher)
    assert(screenBar("DemoTopBar") == top and top:IsLocked())
    checkAnchor(top, "LEFT")
    local _, _, _, xOffset, yOffset = top:GetPoint(1)
    assert(xOffset == 32 and yOffset == -40 and #UIParent.children == originalScreenChildren)
    click(assert(row(content, "Hide all demo bars")))
    assert(not top:IsShown() and not currency:IsShown() and not utilities:IsShown())
    dialog:Hide()
    click(launcher)
    assert(dialog:IsShown() and #content.children == count and not top:IsShown())
    click(assert(row(content, "Show all demo bars")))
    assert(top:IsShown() and #top:GetOrder() == 6)
    checkAnchor(top, "LEFT")
    dialog:Hide()
    LibStub.libs["LibDataBroker-1.1"], LibStub.minors["LibDataBroker-1.1"] = nil, nil
    C_Texture, CreateAtlasMarkup = oldTexture, oldCreateAtlasMarkup
    Widget.GetUnboundedStringWidth, Widget.GetStringHeight = getWidth, getHeight
end

local function testManagedWindows()
    local oldWidth, oldHeight = UIParent:GetSize()
    local oldCursorX, oldCursorY = cursorX, cursorY
    local plain = context:CreateWindow({ title = "Plain", closeButton = false })
    assert(not plain.Minimize and not plain.closeButton and not plain.windowControls)
    local function controlIcon(button)
        return assert(find(button.children, function(child)
            return child.kind == "Texture" and child.points[1] and child.points[1][1] == "CENTER"
        end))
    end
    local function tintMatches(region, color)
        return region.tint[1] == color.r and region.tint[2] == color.g and region.tint[3] == color.b
    end
    local palette = context:GetTheme().colors
    local ordinary = context:CreateWindow({})
    local closeIcon = controlIcon(ordinary.closeButton)
    assert(closeIcon.texture == context:ResolveMedia("windowControlClose") and closeIcon:GetWidth() == 16)
    ordinary.closeButton:Fire("OnEnter")
    assert(tintMatches(closeIcon, palette.highlightGold))
    ordinary.closeButton:Fire("OnMouseDown", "LeftButton")
    assert(tintMatches(closeIcon, palette.antiqueGold))
    ordinary.closeButton:Disable()
    assert(tintMatches(closeIcon, palette.secondaryText))
    local customDialog = context:CreateDialog(UIParent, { closeIcon = 123456, closeIconSize = 11 })
    assert(controlIcon(customDialog.closeButton).texture == 123456)
    assert(controlIcon(customDialog.closeButton):GetHeight() == 11)
    customDialog:Show()
    click(customDialog.closeButton)
    assert(not customDialog:IsShown())
    local fallbackDialog = context:CreateDialog(UIParent, { closeIcon = false })
    assert(not controlIcon(fallbackDialog.closeButton):IsShown())
    assert(find(fallbackDialog.closeButton.children, function(child)
        return child.kind == "FontString" and child:IsShown() and child:GetText() == context:GetTheme().window.closeText
    end))

    local lib = LibStub("libOUS-1.0")
    lib:RegisterTheme("WindowIconTest", {
        media = { windowControlUnlock = 111, windowControlLock = 222 },
        window = { management = { controlIconSize = 14 } },
    })
    local themed = lib:CreateContext("Window icon test", { theme = "WindowIconTest" })
    local themedWindow = themed:CreateWindow({ management = { controls = { lock = true } } })
    local themedIcon = controlIcon(themedWindow.windowControls.lock)
    assert(themedIcon.texture == 111 and themedIcon:GetWidth() == 14)
    assert(themedWindow:SetLocked(true) and themedIcon.texture == 222)
    local fixed = context:CreateWindow({ movable = false, closeButton = false,
        management = { controls = { lock = { width = 32, height = 22, icon = 333, activeIcon = 444, iconSize = 13 } } } })
    local only = fixed.windowControls.lock
    local customIcon = controlIcon(only)
    assert(only:GetWidth() == 32 and only:GetHeight() == 22 and not fixed.windowControls.pin)
    assert(customIcon.texture == 333 and customIcon:GetWidth() == 13)
    click(only)
    assert(fixed:IsLocked() and customIcon.texture == 444)
    assert(tintMatches(customIcon, palette.brightMetallicGold))
    assert(find(only.children, function(child)
        return child ~= customIcon and child.tint and tintMatches(child, palette.buttonSelectedBackground)
    end))
    click(only)
    assert(not fixed:IsLocked() and not fixed.resizeGrip and not fixed.header:GetScript("OnDragStart"))

    local notifications, hidden = {}, 0
    local window = context:CreateWindow({
        title = "Managed regression", width = 540, height = 380, footerHeight = 32, resizable = true,
        minWidth = 350, minHeight = 240, maxWidth = 850, maxHeight = 620,
        position = { point = "CENTER", relativeTo = UIParent, x = 25, y = -17 },
        onHide = function() hidden = hidden + 1 end,
        management = {
            controls = { lock = true, pin = true, minimize = true, maximize = true },
            doubleClickMinimize = true, minimizedWidth = 120, minimizedHeight = 22, screenMargin = 20,
            onStateChanged = function(_, state, value)
                notifications[#notifications + 1] = state .. "=" .. tostring(value)
            end,
        },
    })
    window.left, window.top = 200, 600
    window:Show()
    local controls = window.windowControls
    local lockIcon, pinIcon = controlIcon(controls.lock), controlIcon(controls.pin)
    local minimizeIcon, maximizeIcon = controlIcon(controls.minimize), controlIcon(controls.maximize)
    assert(lockIcon.texture == context:ResolveMedia("windowControlUnlock"))
    assert(tintMatches(lockIcon, palette.primaryText))
    assert(minimizeIcon.texture == context:ResolveMedia("windowControlMinimize"))
    assert(maximizeIcon.texture == context:ResolveMedia("windowControlMaximize"))
    local order = { "lock", "pin", "minimize", "maximize", "close" }
    for index = 1, #order - 1 do assert(select(2, controls[order[index]]:GetPoint(1)) == controls[order[index + 1]]) end
    local input = context:CreateEditBox(window.content, { value = "Unsubmitted draft" })
    local dropdown = context:CreateDropdown(window.content, { entries = {{ value = "a", label = "A" }} })
    local menu = context:CreateContextMenu(window, { entries = {{ id = "a", label = "A" }} })
    local independentMenu = context:CreateContextMenu(UIParent, { entries = {{ id = "b", label = "B" }} })
    local popup = open(dropdown)
    assert(menu:Open() and independentMenu:Open() and not menu:IsOpen())
    input.input:SetFocus()
    click(controls.minimize)
    assert(minimizeIcon.texture == context:ResolveMedia("windowControlRestoreMinimized"))
    assert(tintMatches(minimizeIcon, palette.primaryText))
    assert(window:IsMinimized() and window:IsShown() and hidden == 0)
    assert(not window.content:IsShown() and not window.footer:IsShown() and not window.resizeGrip:IsShown())
    assert(window.emblemWidget:GetWidth() == 24 and window.header:GetHeight() >= controls.close:GetHeight())
    assert(not input.input:HasFocus() and not popup:IsShown() and independentMenu:IsOpen())
    independentMenu:Dismiss()
    assert(window:Restore())
    assert(#notifications == 1)
    local anchor, _, _, x, y = window:GetPoint(1)
    assert(anchor == "CENTER" and x == 25 and y == -17 and window:GetWidth() == 540)
    assert(window.content:IsShown() and window.footer:IsShown() and input:GetValue() == "Unsubmitted draft")
    assert(menu:Open())
    assert(window:Minimize(true) and not menu:IsOpen() and notifications[2] == "minimized=true")
    window.header:Fire("OnDragStart")
    assert(window.moving)
    window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 240, 570 - UIParent:GetTop())
    window.header:Fire("OnDragStop")
    assert(window:Restore())
    anchor, _, _, x, y = window:GetPoint(1)
    assert(anchor == "TOPLEFT" and x == 240 and y == 570 - UIParent:GetTop())
    assert(window:ResetPosition() and select(4, window:GetPoint(1)) == 25)
    window:SetSize(610, 415)
    window.resizeGrip:Fire("OnMouseDown", "LeftButton")
    assert(window.sizing == "BOTTOMRIGHT")
    click(controls.lock)
    assert(lockIcon.texture == context:ResolveMedia("windowControlLock"))
    assert(not window.sizing and window:IsLocked() and not window.resizeGrip:IsShown())
    window.header:Fire("OnDragStart")
    assert(not window.moving)
    input:SetValue("Changed")
    click(controls.lock)
    assert(window.resizeGrip:IsShown())
    window.header:Fire("OnDragStart")
    assert(window.moving)
    click(controls.maximize)
    assert(maximizeIcon.texture == context:ResolveMedia("windowControlRestoreMaximized"))
    assert(not window.moving and window:IsMaximized() and not window.resizeGrip:IsShown())
    assert(window:GetWidth() == 850 and window:GetHeight() == 620)
    window.header:Fire("OnDragStart")
    window.resizeGrip:Fire("OnMouseDown", "LeftButton")
    assert(not window.moving and not window.sizing)
    local events = assert(find(window.children, function(child) return child.events.DISPLAY_SIZE_CHANGED end))
    UIParent:SetSize(800, 500)
    events:Fire("OnEvent", "DISPLAY_SIZE_CHANGED")
    assert(window:GetWidth() == 760 and window:GetHeight() == 460)
    window:SetScale(2)
    events:Fire("OnEvent", "UI_SCALE_CHANGED")
    assert(window:GetWidth() == 360 and window:GetHeight() == 210)
    window:SetScale(1)
    UIParent:SetSize(oldWidth, oldHeight)
    assert(window:Minimize() and window:IsMaximized() and window:IsMinimized())
    assert(window:Restore() and window:IsMaximized() and not window:IsMinimized())
    assert(window:Restore() and window:GetWidth() == 610 and window:GetHeight() == 415)
    assert(window:ResetSize() and window:GetWidth() == 540 and input:GetValue() == "Changed")
    assert(window:Maximize() and window:Minimize() and window:ResetSize() and window:ResetPosition())
    assert(window:ToggleMaximized() and not window:IsMaximized() and not window:IsMinimized())
    assert(window:GetWidth() == 540 and select(4, window:GetPoint(1)) == 25)

    window:SetFrameStrata("HIGH")
    popup = open(dropdown)
    click(controls.pin)
    assert(pinIcon.texture == context:ResolveMedia("windowControlPin"))
    assert(tintMatches(pinIcon, palette.brightMetallicGold))
    assert(window:IsPinned() and window:GetFrameStrata() == "FULLSCREEN" and not popup:IsShown())
    assert(open(dropdown):GetFrameStrata() == "FULLSCREEN")
    assert(menu:Open())
    local pinnedMenu = assert(find(frames, function(child)
        return child ~= popup and child:GetParent() == UIParent and child:IsShown()
            and child.events.GLOBAL_MOUSE_DOWN and child:GetFrameStrata() == "FULLSCREEN"
    end))
    local modal = context:CreateDialog(window, { modal = true })
    modal:Show()
    assert(modal:GetFrameStrata() == "FULLSCREEN_DIALOG" and not menu:IsOpen()
        and not popup:IsShown() and not pinnedMenu:IsShown())
    local modalChoice = context:CreateDropdown(modal.content, { entries = {{ value = 1, label = "One" }} })
    assert(open(modalChoice):GetFrameStrata() == "FULLSCREEN_DIALOG")
    modal:Hide()
    click(controls.pin)
    assert(not window:IsPinned() and window:GetFrameStrata() == "HIGH")
    assert(pinIcon.texture == context:ResolveMedia("windowControlPin") and tintMatches(pinIcon, palette.primaryText))
    combat = true
    assert(not window:SetPinned(true) and not window:Minimize())
    combat = false
    window.protected = true
    assert(not window:Maximize() and not window:SetLocked(true))
    window.protected = false
    cursorX, cursorY = 100, 100
    for _ = 1, 2 do
        window.header:Fire("OnMouseDown", "LeftButton")
        window.header:Fire("OnMouseUp", "LeftButton")
    end
    assert(window:IsMinimized() and notifications[1] == "minimized=true")
    click(controls.close)
    assert(hidden == 1 and not window:IsShown() and not events.events.DISPLAY_SIZE_CHANGED)
    window:Show()
    assert(window:IsMinimized() and window:Restore())
    local escapeRegistered = find(UISpecialFrames, function(name) return _G[name] == window end)
    assert(escapeRegistered)
    _G[escapeRegistered]:Hide()
    assert(hidden == 2)

    local page = demoCategory("Frames")
    local launcher = assert(find(page.children[1].content.children, function(child)
        return child.label and child.label.text == "Enhanced Window Management"
    end))
    click(launcher)
    local demo = assert(find(UIParent.children, function(child)
        return child.title and child.title:GetText() == "Enhanced Window Management"
    end))
    local count = #UIParent.children
    local cycle = assert(find(page.children[1].content.children, function(child)
        return child.label and child.label.text == "Cycle managed window title"
    end))
    assert(demo.windowControls.pin and demo:Minimize())
    click(cycle)
    assert(demo:IsMinimized() and demo.title:GetText() == "OUS")
    click(cycle)
    assert(demo.title:GetText() == "Odysseus Utility Suite")
    click(cycle)
    assert(demo:GetWidth() == UIParent:GetWidth())
    assert(demo:Restore())
    demo:Hide()
    click(launcher)
    assert(demo:IsShown() and #UIParent.children == count)
    demo:Hide()
    cursorX, cursorY = oldCursorX, oldCursorY
end

local function testCompactTitleWidths()
    local oldWidth, oldHeight = UIParent:GetSize()
    local window = context:CreateWindow({
        width = 620, height = 420, title = "OUS",
        management = { controls = { lock = true, pin = true, minimize = true, maximize = true } },
    })
    local title, controls = window.title, window.windowControls
    title:SetMaxLines(2)
    title:ClearAllPoints()
    title:SetPoint("LEFT", window.header, "LEFT", 64, 0)
    controls.close:ClearAllPoints()
    controls.close:SetPoint("RIGHT", window.header, "RIGHT", 3, 0)
    window:Show()
    assert(window:Minimize() and window:GetWidth() == 360)
    assert(not title:CanWordWrap() and title:GetMaxLines() == 1)
    assert(not window:GetScript("OnUpdate"))
    title:SetFormattedText("%s Utility Suite", "Odysseus")
    title:SetTextScale(2)
    local fullTitleWidth = 198 + title:GetUnboundedStringWidth()
    assert(window:GetWidth() == fullTitleWidth)
    controls.pin:Hide()
    assert(window:GetWidth() == fullTitleWidth - 30)
    assert(select(2, controls.lock:GetPoint(1)) == controls.minimize)
    window.emblemWidget:Hide()
    assert(window:GetWidth() == fullTitleWidth - 30 - 32)
    controls.lock:SetWidth(38)
    assert(window:GetWidth() == fullTitleWidth - 30 - 32 + 12)
    controls.pin:Show()
    window.emblemWidget:Show()
    assert(window:GetWidth() == fullTitleWidth + 12)

    title:SetText(("Odysseus Utility Suite "):rep(16))
    assert(window:GetWidth() == UIParent:GetWidth() and title:GetMaxLines() == 1)
    UIParent:SetSize(800, 500)
    window:SetScale(2)
    assert(window:GetWidth() == 400)
    window:SetScale(10)
    assert(window:GetWidth() == 80 and not title:IsShown())
    window:SetScale(1)
    assert(window:GetWidth() == 800 and title:IsShown())
    combat = true
    title:SetText("Short")
    assert(window:GetWidth() == 800)
    combat = false
    local events = assert(find(window.children, function(child) return child.events.PLAYER_REGEN_ENABLED end))
    events:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
    assert(window:GetWidth() == 360)
    assert(window:Restore() and window:GetWidth() == 620 and window:GetHeight() == 420)
    assert(title:CanWordWrap() and title:GetMaxLines() == 2 and select(4, title:GetPoint(1)) == 64)
    assert(select(4, controls.close:GetPoint(1)) == 3)
    window:Hide()
    UIParent:SetSize(oldWidth, oldHeight)

    local fixed = context:CreateWindow({
        title = ("Long title "):rep(16), emblem = false, closeButton = false,
        management = { controls = { minimize = { width = 38 } }, minimizedWidth = 250 },
    })
    fixed:Show()
    assert(fixed:Minimize() and fixed:GetWidth() == 250)
    fixed.title:SetText("OUS")
    assert(fixed:GetWidth() == 250 and fixed.title:GetMaxLines() == 1)
    assert(fixed:Restore())
    fixed:Hide()

    local lib = LibStub("libOUS-1.0")
    lib:RegisterTheme("CompactWidthTest", { window = { management = { minimizedWidth = 0 } } })
    local compactContext = lib:CreateContext("Compact width test", { theme = "CompactWidthTest" })
    local minimal = compactContext:CreateWindow({
        title = "Odysseus Utility Suite", closeButton = false, emblem = false, management = {},
    })
    minimal:Show()
    assert(minimal:Minimize() and minimal:GetWidth() == 12 + minimal.title:GetUnboundedStringWidth())
    minimal:Hide()
end

local function testScrollGrip()
    local theme = context:GetTheme()
    local slimBar = context:CreateScrollBar(UIParent, { height = 100 })
    local _, slimThumb = slimBar.children[1]:GetChildren()
    assert(slimThumb:GetWidth() == 4 and slimThumb:GetHeight() == 32)
    assert(not find(slimThumb.children, function(texture) return texture.texture == theme.media.scrollGrip end))
    slimBar:SetVisibleFraction(0.5)
    assert(slimBar:GetThumbMode() == "proportional" and slimThumb:GetHeight() == 50)

    addon.libOUS:RegisterTheme("Grip default test", { scrollBar = { thumbStyle = "grip", gripThumbWidth = 12 } })
    local themed = addon.libOUS:CreateContext("Grip default test", { theme = "Grip default test" })
    local themedBar = themed:CreateScrollBar(UIParent)
    local _, themedThumb = themedBar.children[1]:GetChildren()
    assert(themedThumb:GetWidth() == 12)
    local override = themed:CreateScrollBar(UIParent, { thumbStyle = "slim", style = { thumbWidth = 5 } })
    local _, overrideThumb = override.children[1]:GetChildren()
    assert(overrideThumb:GetWidth() == 5)
    assert(not find(overrideThumb.children, function(texture) return texture.texture == theme.media.scrollGrip end))

    local fixed = context:CreateScrollBar(UIParent, { thumbStyle = "grip", height = 100, maxThumbSize = 36 })
    local slider = fixed.children[1]
    local track, thumb = slider:GetChildren()
    local grip = assert(find(thumb.children, function(texture) return texture.texture == theme.media.scrollGrip end))
    local point, target, relativePoint = thumb:GetPoint(1)
    assert(point == "CENTER" and target == slider:GetThumbTexture() and relativePoint == "CENTER")
    point, target, relativePoint = grip:GetPoint(1)
    assert(point == "CENTER" and target == thumb and relativePoint == "CENTER")
    assert(fixed:GetWidth() == 18 and slider:GetThumbTexture():GetWidth() == 18 and track:GetWidth() == 4)
    assert(thumb:GetWidth() == 10 and thumb:GetHeight() == 32 and grip:GetWidth() == 7 and grip:GetHeight() == 7)
    local function checkColors(bodyKey, gripKey)
        local ink, accent = theme.colors[bodyKey], theme.colors[gripKey]
        local fill = thumb.children[1].tint
        assert(fill[1] == ink.r and fill[2] == ink.g and fill[3] == ink.b)
        assert(grip.tint[1] == accent.r and grip.tint[2] == accent.g and grip.tint[3] == accent.b)
        assert(grip.tint[4] == 0.55)
    end
    checkColors("antiqueGold", "darkGunmetal")
    slider:Fire("OnEnter")
    checkColors("brightMetallicGold", "darkGunmetal")
    slider:Fire("OnMouseDown", "LeftButton")
    checkColors("highlightGold", "mainBackground")
    slider:Fire("OnMouseUp", "LeftButton")
    checkColors("brightMetallicGold", "darkGunmetal")
    fixed:SetEnabled(false)
    checkColors("switchAluminiumMuted", "panelBackground")
    fixed:SetEnabled(true)
    fixed:Hide()
    checkColors("antiqueGold", "darkGunmetal")

    fixed:SetVisibleFraction(0.65)
    assert(fixed:GetThumbMode() == "proportional" and thumb:GetHeight() == 36 and grip:GetHeight() == 7)
    fixed:SetHeight(9)
    assert(thumb:GetHeight() == 8 and grip:GetWidth() == 4 and grip:GetHeight() == 4)
    fixed:SetHeight(100)
    fixed:SetThumbSize(12)
    assert(fixed:GetThumbMode() == "fixed" and thumb:GetHeight() == 18 and grip:GetHeight() == 7)

    local custom = context:CreateScrollBar(UIParent, {
        thumbStyle = "grip",
        style = { thumbWidth = 6, gripWidth = 8, gripHeight = 4, gripOpacity = 0.3 },
        media = { scrollGrip = 123456 },
    })
    local _, customThumb = custom.children[1]:GetChildren()
    local customGrip = assert(find(customThumb.children, function(texture) return texture.texture == 123456 end))
    assert(customGrip:GetWidth() == 4.5 and customGrip:GetHeight() == 2.25 and customGrip.tint[4] == 0.3)
    local bare = context:CreateScrollBar(UIParent, { thumbStyle = "grip", media = { scrollGrip = false } })
    local _, bareThumb = bare.children[1]:GetChildren()
    assert(not find(bareThumb.children, function(texture) return texture.texture == theme.media.scrollGrip end))

    local scroll = context:CreateScrollContainer(UIParent, {
        contentHeight = 350, smoothScroll = true, scrollDuration = 0.20, hideWhenFits = true,
        scrollBar = { thumbStyle = "grip", thumbMode = "fixed", thumbSize = 32 },
    })
    scroll.viewport:SetSize(200, 100)
    local bar = scroll.scrollBar
    local native = bar.children[1]
    local function expect(offset)
        assert(math.abs(scroll:GetScroll() - offset) < 0.0001 and bar:GetValue() == scroll:GetScroll())
    end
    scroll.viewport:Fire("OnMouseWheel", -1)
    scroll.viewport:Fire("OnMouseWheel", -1)
    expect(0)
    scroll:Fire("OnUpdate", 0.10)
    expect(84)
    scroll.viewport:Fire("OnMouseWheel", 1)
    scroll:Fire("OnUpdate", 0.20)
    expect(36)
    assert(not scroll:GetScript("OnUpdate"))

    native:Fire("OnMouseWheel", -1)
    native:Fire("OnMouseDown", "LeftButton")
    assert(not scroll:GetScript("OnUpdate"))
    -- Both a native track click and a thumb drag deliver the slider's value change.
    native:SetValue(128)
    expect(128)
    native:SetValue(171.5)
    expect(171.5)
    native:Fire("OnMouseUp", "LeftButton")
    scroll:SetScroll(999)
    expect(250)
    scroll.viewport:Fire("OnMouseWheel", -1)
    assert(not scroll:GetScript("OnUpdate"))
    scroll.viewport:SetHeight(200)
    expect(150)
    scroll:SetContentHeight(90)
    expect(0)
    assert(not bar:IsShown())
    scroll:SetContentHeight(350)
    assert(bar:IsShown() and bar:GetThumbMode() == "fixed" and native:GetThumbTexture():GetHeight() == 32)
    scroll:SetScroll(-1)
    expect(0)

    local entries = {}
    for index = 1, 16 do entries[index] = { value = index, label = "Row " .. index } end
    local dropdown = context:CreateDropdown(UIParent, { entries = entries, popupHeight = 120,
        scroll = { smoothScroll = true, scrollDuration = 0.20, scrollBar = { thumbMode = "fixed", thumbSize = 32 } },
    })
    local popup, _, viewport = open(dropdown)
    local popupScroll = viewport:GetParent()
    assert(popupScroll:GetScrollRange() > 0)
    viewport:Fire("OnMouseWheel", -1)
    popupScroll:Fire("OnUpdate", 0.20)
    assert(popupScroll:GetScroll() > 0 and popupScroll.scrollBar:GetValue() == popupScroll:GetScroll())
    assert(dropdown:GetValue() == nil)
    popup:Hide()
end

testScrollGrip()
print("Scrollbar style selection, geometry, interaction states, wheel easing and range synchronization passed.")

local function testResponsiveGrid()
    local oldAfter, delayed = C_Timer.After, {}
    C_Timer.After = function(_, callback) delayed[#delayed + 1] = callback end
    local scroll = context:CreateScrollContainer(UIParent, { width = 420, height = 120 })
    scroll.viewport:SetSize(420, 120)
    local changes, reenter = 0, false
    local grid = context:CreateResponsiveGrid(scroll.content, {
        width = 420, minItemWidth = 120, maxItemWidth = 150, spacingX = 10, spacingY = 7, alignment = "RIGHT",
        onLayoutChanged = function(widget, height)
            changes = changes + 1
            scroll:SetContentHeight(height)
            if reenter then
                local ok, reason = widget:Refresh()
                assert(not ok and reason == "busy")
            end
        end,
    })
    local function child(height)
        local frame = CreateFrame("Frame", nil, grid)
        frame:SetHeight(height)
        assert(grid:AddChild(frame))
        return frame
    end
    local a, b, c, d = child(30), child(50), child(20), child(40)
    assert(grid:GetColumnCount() == 3 and grid:GetContentHeight() == 97 and scroll.content:GetHeight() == 97)
    assert(a:GetWidth() < 150 and math.abs((select(4, d:GetPoint(1))) - (420 - d:GetWidth())) < 0.001)
    assert(select(5, d:GetPoint(1)) == -57)
    local edit = context:CreateEditBox(b, { value = "Keep this draft" })
    assert(grid:SetLayout({ flexibleWidth = false }))
    assert(a:GetWidth() == 120 and select(4, a:GetPoint(1)) == 40)
    grid:SetWidth(90)
    assert(grid:GetColumnCount() == 1 and a:GetWidth() == 90 and grid:GetContentHeight() == 161)
    assert(scroll:GetScrollRange() > 0)
    b:Hide()
    assert(grid:GetContentHeight() == 104 and select(5, c:GetPoint(1)) == -37)
    b:Show()
    assert(edit:GetValue() == "Keep this draft" and select(5, b:GetPoint(1)) == -37)
    b:SetHeight(65)
    assert(grid:GetContentHeight() == 176)
    assert(grid:SetLayout({ itemHeight = 24, flexibleWidth = true, minColumns = 2, maxColumns = 3,
        alignment = "CENTER" }))
    assert(grid:GetColumnCount() == 2 and a:GetWidth() == 40 and grid:GetContentHeight() == 55)
    grid:SetWidth(5)
    assert(grid:GetColumnCount() == 1 and a:GetWidth() == 5)
    grid:SetWidth(520)
    assert(grid:GetColumnCount() == 3 and a:GetWidth() == 150 and select(4, a:GetPoint(1)) == 25)
    assert(not grid:SetLayout({ maxColumns = 1 }))
    local before = changes
    assert(grid:Refresh() and changes == before and not grid:GetScript("OnUpdate"))
    assert(not grid:AddChild(a) and not grid:AddChild(UIParent) and not grid:AddChild(123))
    local locked = CreateFrame("Frame", nil, grid)
    locked.protected = true
    assert(not grid:AddChild(locked) and #locked.points == 0)
    reenter = true
    local oldHook = b:GetScript("OnHide")
    assert(grid:RemoveChild(b) and b:IsShown() and #b.points == 0)
    assert(#delayed == 1)
    b:Hide()
    delayed[1]()
    assert(#delayed == 1)
    reenter = false
    assert(grid:AddChild(b) and b:GetScript("OnHide") == oldHook)
    b:Show()
    assert(select(5, b:GetPoint(1)) == -31 and edit:GetValue() == "Keep this draft")
    assert(scroll:GetScrollRange() == 0)
    C_Timer.After = oldAfter

    local page = demoCategory("Layout")
    local launcher = assert(find(page.children[1].content.children, function(widget)
        return widget.label and widget.label.text == "Open Responsive Layout"
    end))
    click(launcher)
    local example = assert(find(UIParent.children, function(widget)
        return widget.title and widget.title:GetText() == "Responsive Layout"
    end))
    local point, target, relativePoint, x, y = example.content:GetPoint(2)
    local padding = context:GetTheme().window.padding
    assert(example.footer:GetHeight() == 0 and point == "BOTTOMRIGHT" and target == example
        and relativePoint == "BOTTOMRIGHT" and x == -padding and y == padding,
        "A footerless window body must not depend on the zero-height footer for its bounds")
    local withFooter = context:CreateWindow({ footerHeight = 32 })
    point, target, relativePoint = withFooter.content:GetPoint(2)
    assert(point == "BOTTOMRIGHT" and target == withFooter.footer and relativePoint == "TOPRIGHT")
    local demoScroll = assert(find(example.content.children, function(widget) return widget.viewport end))
    local demoGrid = assert(find(demoScroll.content.children, function(widget) return widget.AddChild end))
    demoGrid:SetWidth(635)
    assert(example:IsShown() and example.resizeGrip and demoGrid:GetColumnCount() == 3)
    assert(demoGrid:GetContentHeight() > 0 and demoScroll.content:GetHeight() == demoGrid:GetContentHeight())
    demoScroll.viewport:SetHeight(110)
    assert(demoScroll.scrollBar:GetThumbMode() == "fixed")
    local _, demoThumb = demoScroll.scrollBar.children[1]:GetChildren()
    assert(demoThumb:GetWidth() == 10)
    assert(demoScroll.scrollBar.children[1]:GetThumbTexture():GetHeight() == 32)
    demoScroll.viewport:Fire("OnMouseWheel", -1)
    demoScroll:Fire("OnUpdate", 0.19)
    assert(demoScroll:GetScript("OnUpdate"))
    demoScroll:Fire("OnUpdate", 0.02)
    assert(not demoScroll:GetScript("OnUpdate") and demoScroll:GetScroll() > 0)
    local count = #UIParent.children
    example:Hide()
    click(launcher)
    assert(example:IsShown() and #UIParent.children == count)
    example:Hide()
end

testResponsiveGrid()
print("Responsive grid reflow, spacing, retained child state, scroll extent and demo reuse passed.")
local function testTemporaryCompaction()
    local settings = { temporaryCompaction = true, controls = { minimize = true, lock = true, pin = true } }
    local frame = context:CreateWindow({ title = "Temporary", width = 540, height = 380, footerHeight = 32,
        resizable = true, management = settings, position = { point = "BOTTOM", x = 25, y = 40 } })
    local escape = UISpecialFrames[#UISpecialFrames]
    local draft = context:CreateEditBox(frame.content, { value = "Retain draft" })
    local extra = context:CreateButton(frame.header, { text = "Header action" })
    frame:SetScale(1.25)
    frame:Show()
    frame.content:SetSize(500, 280)
    local scroll = context:CreateScrollContainer(frame.content, { contentHeight = 600 })
    scroll.viewport:SetSize(300, 240)
    scroll:SetScroll(150)
    local function expectOriginal()
        local point, parent, relative, x, y = frame:GetPoint(1)
        assert(point == "BOTTOM" and parent == UIParent and relative == "BOTTOM" and x == 25 and y == 40)
        assert(frame:GetWidth() == 540 and frame:GetHeight() == 380 and frame:GetScale() == 1.25)
        assert(not frame:IsTemporarilyCompacted() and frame.content:IsShown() and frame.footer:IsShown())
        assert(extra:IsShown() and frame.closeButton:IsEnabled() and draft:GetValue() == "Retain draft")
        assert(select(2, frame.content:GetPoint(1)) == frame.header and scroll:GetScroll() == 150)
        assert(find(UISpecialFrames, function(name) return name == escape end))
    end
    local ordinary = context:CreateWindow({ management = {} })
    assert(select(2, ordinary:CompactTemporarily()) == "unsupported")
    local embedded = context:CreateWindow({ parent = frame.content, management = settings })
    assert(select(2, embedded:CompactTemporarily()) == "unsupported")
    embedded.protected = true
    assert(select(2, frame:CompactTemporarily()) == "protected")
    embedded.protected = nil
    extra.restricted = true
    assert(select(2, frame:CompactTemporarily()) == "protected")
    extra.restricted = nil
    assert(select(2, frame:CompactTemporarily({ x = math.huge })) == "placement")
    expectOriginal()

    for _, anchor in ipairs({ { "TOPLEFT", 0, 1 }, { "TOP", 0.5, 1 }, { "TOPRIGHT", 1, 1 },
        { "LEFT", 0, 0.5 }, { "CENTER", 0.5, 0.5 }, { "RIGHT", 1, 0.5 },
        { "BOTTOMLEFT", 0, 0 }, { "BOTTOM", 0.5, 0 }, { "BOTTOMRIGHT", 1, 0 } }) do
        combat = true
        assert(select(2, frame:Minimize()) == "combat")
        assert(frame:CompactTemporarily({ point = anchor[1] }))
        local w, h = frame:GetWidth() * 1.25, frame:GetHeight() * 1.25
        local _, parent, relative, x, y = frame:GetPoint(1)
        assert(parent == UIParent and relative == "TOPLEFT")
        assert(math.abs(x * 1.25 - (1280 - w) * anchor[2]) < 0.001)
        assert(math.abs(y * 1.25 - (720 - h) * (anchor[3] - 1)) < 0.001)
        assert(select(2, frame:CompactTemporarily({ point = "CENTER" })) == "unchanged")
        assert(select(2, frame:RestoreTemporaryCompaction()) == "combat")
        assert(select(2, frame:Restore()) == "compacted" and select(2, frame:SetPinned(true)) == "compacted")
        assert(not frame.content:IsShown() and not frame.footer:IsShown() and not frame.resizeGrip:IsShown())
        assert(frame.content:GetWidth() == 500 and frame.content:GetHeight() == 280 and scroll:GetScroll() == 150)
        assert(not extra:IsShown() and not frame.closeButton:IsEnabled())
        assert(not find(UISpecialFrames, function(name) return name == escape end))
        click(frame.closeButton)
        assert(frame:IsShown() and frame:IsTemporarilyCompacted())
        combat = false
        frame.header:Fire("OnDragStart")
        assert(not frame.moving and frame:RestoreTemporaryCompaction())
        expectOriginal()
    end

    assert(frame:CompactTemporarily({ point = "TOPLEFT", relativePoint = "CENTER", x = 30, y = -40 }))
    assert(select(4, frame:GetPoint(1)) * 1.25 == 670 and select(5, frame:GetPoint(1)) * 1.25 == -400)
    assert(frame:RestoreTemporaryCompaction())
    assert(frame:CompactTemporarily({ point = "TOPRIGHT", x = 5000, y = 5000 }))
    assert(select(4, frame:GetPoint(1)) * 1.25 + frame:GetWidth() * 1.25 == 1280)
    assert(select(5, frame:GetPoint(1)) == 0 and frame:RestoreTemporaryCompaction())
    assert(frame:SetLocked(true) and frame:SetPinned(true) and frame:Maximize() and frame:Minimize())
    local minimizedWidth = frame:GetWidth()
    assert(frame:CompactTemporarily({ point = "BOTTOMRIGHT" }))
    assert(frame:IsLocked() and frame:IsPinned() and frame:IsMinimized() and frame:IsMaximized())
    assert(frame:RestoreTemporaryCompaction() and frame:GetWidth() == minimizedWidth and not frame.content:IsShown())
    assert(frame:Restore() and frame:Restore() and frame:SetLocked(false) and frame:SetPinned(false))
    expectOriginal()

    local setSize = frame.SetSize
    frame.SetSize = function() error("mock native failure") end
    combat = true
    assert(select(2, frame:CompactTemporarily()) == "compact-failed" and frame:IsTemporarilyCompacted())
    combat = false
    assert(select(2, frame:RestoreTemporaryCompaction()) == "restore-failed")
    frame.SetSize = setSize
    assert(frame:RestoreTemporaryCompaction())
    expectOriginal()

    frame.SetSize = function(self)
        self.SetSize = setSize
        error("mock failure with immediate rollback")
    end
    assert(select(2, frame:CompactTemporarily()) == "compact-failed")
    expectOriginal()
    frame:Hide()
    assert(select(2, frame:CompactTemporarily()) == "hidden")

    local framesPage = demoCategory("Frames")
    local launch = assert(find(frames, function(child) return child.text == "Temporary compaction" and child:IsVisible() end))
    click(launch.parent)
    local panel = assert(find(frames, function(child) return child.content and child.title
        and child.title:GetText() == "Temporary compaction" end))
    local target = assert(find(UIParent.children, function(child) return child.title
        and child.title:GetText() == "Compaction test window" end))
    local oldLeft, oldTop = UIParent.left, UIParent.top
    UIParent.left, UIParent.top = 0, 720
    target.left, target.top = 260, 590
    panel.left, panel.top = 12, 405
    local capture = assert(find(panel.content.children, function(child)
        return child.label and child.label:GetText() == "Use current window position"
    end))
    local originalPoints = target.points
    click(capture)
    assert(target.points == originalPoints and not target:IsTemporarilyCompacted())
    local automatic = assert(find(panel.content.children, function(child) return child.kind == "Button" and child.GetValue end))
    local main = assert(find(UIParent.children, function(child)
        return child.title and child.title:GetText() == "libOUS " .. addon.libOUS.version
    end))
    local events = assert(find(frames, function(child)
        return not child:GetParent() and child.events.PLAYER_REGEN_DISABLED and child.events.PLAYER_REGEN_ENABLED
    end))
    local keyboard = assert(find(UIParent.children, function(child)
        return child.strata == "FULLSCREEN" and child.keyboardEnabled and child.events.PLAYER_REGEN_DISABLED
    end))
    local mainPoints, mainWidth, mainHeight = main.points, main:GetSize()
    local values = {}
    for _, child in ipairs(panel.content.children) do
        if child.GetValue then values[child] = child:GetValue() end
    end
    automatic:SetValue(true)
    values[automatic] = true
    combat = true
    keyboard:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    assert(not panel:IsShown() and main:IsShown() and target:IsShown())
    events:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    events:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    assert(target:IsTemporarilyCompacted() and target:IsShown() and not main:IsShown() and not panel:IsShown())
    assert(math.abs(select(4, target:GetPoint(1)) - 260) < 0.011)
    assert(math.abs(select(5, target:GetPoint(1)) + 130) < 0.011)
    SlashCmdList.LIBOUSDEMO()
    assert(not main:IsShown())
    combat = false
    events:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
    assert(not target:IsTemporarilyCompacted() and target.content:IsShown() and panel:IsShown())
    assert(main:IsShown() and framesPage:IsVisible() and main.points == mainPoints)
    assert(main:GetWidth() == mainWidth and main:GetHeight() == mainHeight)
    for child, value in pairs(values) do assert(child:GetValue() == value) end

    -- Repeat with the demo coordinator receiving combat entry before dialog cleanup.
    combat = true
    events:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    assert(target:IsTemporarilyCompacted() and target:IsShown() and not main:IsShown() and not panel:IsShown())
    combat = false
    events:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
    assert(panel:IsShown() and framesPage:IsVisible() and not target:IsTemporarilyCompacted())

    local function diagnosticButton(label)
        return assert(find(panel.content.children, function(child)
            return child.label and child.label:GetText() == label
        end))
    end
    local toggle = assert(find(panel.content.children, function(child)
        return child ~= automatic and child.kind == "Button" and child:GetValue() == false
    end))
    local grip = target.resizeGrip
    assert(not toggle:GetValue() and not grip._resizeTrace)
    toggle:SetValue(true, true)
    local listener = assert(find(target.children, function(child) return child.events.GLOBAL_MOUSE_UP end))
    grip:Fire("OnMouseDown", "LeftButton")
    grip:Fire("OnMouseDown", "LeftButton")
    target:SetWidth(target:GetWidth() + 100)
    listener:Fire("OnEvent", "GLOBAL_MOUSE_UP", "LeftButton")
    grip:Fire("OnMouseUp", "LeftButton")
    grip:Fire("OnMouseUp", "LeftButton")
    target:SetWidth(target:GetWidth() + 60)
    local stop = target.StopMovingOrSizing
    grip:Fire("OnMouseDown", "LeftButton")
    target:SetWidth(target:GetWidth() + 100)
    target.header:Fire("OnMouseDown", "LeftButton")
    target.header:Fire("OnDragStart")
    assert(not target.moving and target.sizing)
    target.header:Fire("OnMouseUp", "LeftButton")
    local release = assert(find(target.children, function(child)
        return child ~= listener and child.events.GLOBAL_MOUSE_UP
    end))
    target.header:Fire("OnDragStop")
    assert(target.sizing)
    release:Fire("OnEvent", "GLOBAL_MOUSE_UP", "RightButton")
    assert(target.sizing)
    release:Fire("OnEvent", "GLOBAL_MOUSE_UP", "LeftButton")
    assert(not target.sizing and not release.events.GLOBAL_MOUSE_UP)
    grip:Fire("OnMouseDown", "LeftButton")
    target.StopMovingOrSizing = function() error("mock resize stop failure") end
    assert(not pcall(grip.Fire, grip, "OnMouseUp", "LeftButton"))
    target.StopMovingOrSizing = stop
    target:StopMovingOrSizing()
    target:Fire("OnDragStart")
    target:Fire("OnDragStop")
    click(diagnosticButton("View / copy log"))
    local viewer = assert(find(frames, function(child)
        return child.content and child.title and child.title:GetText() == "Resize diagnostic log"
    end))
    local log = assert(find(viewer.content.children, function(child) return child.GetText end))
    local report = log:GetText()
    assert(report == target:GetDiagnosticLog())
    for _, token in ipairs({ "r12", "resize.normalize.before", "grip.OnMouseDown", "grip.OnMouseUp",
        "resize.mouse-start", "resize.stop.request",
        "native.start.attempt", "native.start.returned", "GLOBAL_MOUSE_UP", "native.stop.returned",
        "native.stop.error", "mock resize stop failure",
        "move.OnMouseDown", "move.OnMouseUp", "move.drag-start", "move.drag-stop", "handle=title-bar",
        "native.move.start.attempt", "native.move.start.returned", "native.move.stop.attempt",
        "native.move.stop.returned", "handle=window-background" }) do
        assert(report:find(token, 1, true), token)
    end
    local _, sizeDeltas = report:gsub("delta=%+100%.0", "")
    assert(sizeDeltas == 2)
    viewer:Dismiss()
    for _ = 1, 200 do target:Fire("OnShow") end
    click(diagnosticButton("View / copy log"))
    local _, retained = log:GetText():gsub("#%d+ ", "")
    assert(retained == 192 and not log:GetText():find("trace.enabled", 1, true))
    viewer:Dismiss()
    toggle:SetValue(false, true)
    assert(not grip._resizeTrace and not target._moveTrace and not listener.events.GLOBAL_MOUSE_UP)
    local retainedReport = target:GetDiagnosticLog()
    target:Fire("OnShow")
    assert(retainedReport ~= "" and target:GetDiagnosticLog() == retainedReport)
    click(diagnosticButton("Clear log"))
    assert(log:GetText() == "No events recorded." and target:GetDiagnosticLog() == "")

    local live = assert(find(panel.content.children, function(child)
        return child ~= automatic and child ~= toggle and child.kind == "Button"
            and child.GetValue and child:GetValue() == false
    end))
    local liveStatus = assert(find(panel.content.children, function(child) return child.GetText and child:GetText() == "Live subscription off." end))
    local filter = assert(find(panel.content.children, function(child)
        return child.GetValue and child:GetValue() == "abnormal"
    end))
    live:SetValue(true, true)
    target:Fire("OnShow")
    assert(liveStatus:GetText() == "Waiting for matching events.")
    filter:SetValue("all", true)
    target:Fire("OnShow")
    assert(liveStatus:GetText() == "routine: window.show" and target:GetDiagnosticLog() == "")

    panel:Dismiss()
    assert(not live:GetValue() and not target._moveTrace and liveStatus:GetText() == "Live subscription off.")
    combat = true
    events:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    assert(not main:IsShown() and target:IsShown() and not target:IsTemporarilyCompacted())
    combat = false
    events:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
    assert(main:IsShown() and not panel:IsShown() and target:IsShown())

    click(launch.parent)
    target:Hide()
    combat = true
    events:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    combat = false
    events:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
    assert(panel:IsShown() and not target:IsShown())
    SlashCmdList.LIBOUSDEMO()
    combat = true
    events:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    combat = false
    events:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
    assert(not main:IsShown() and not panel:IsShown() and not target:IsShown())
    SlashCmdList.LIBOUSDEMO()
    target:Hide()
    UIParent.left, UIParent.top = oldLeft, oldTop
end

local function testCaptureCompactionOffsets()
    local window = context:CreateWindow({ title = ("Wide title "):rep(10), width = 620, height = 420,
        management = { temporaryCompaction = true, controls = { minimize = true, close = true } } })
    assert(select(2, window:GetCompactionOffsets("TOP")) == "hidden")
    window:Show()
    window.title:SetWordWrap(true)
    window.title.GetUnboundedStringWidth = function(title) return title:CanWordWrap() and 630 or 340 end
    window.GetLeft = function(self) return self.left or 0 end
    window.GetTop = function(self) return self.top or 460 end
    assert(select(2, window:GetCompactionOffsets("INVALID")) == "placement")
    local screenLeft, screenTop, screenScale = UIParent.left, UIParent.top, UIParent:GetScale()
    UIParent.left, UIParent.top = 15, 735
    UIParent:SetScale(0.75)
    local anchors = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }
    for _, ratio in ipairs({ 0.8, 1.25 }) do
        window:SetScale(ratio)
        for _, minimized in ipairs({ false, true }) do
            if minimized then assert(window:Minimize()) end
            for _, anchor in ipairs(anchors) do
                for _, position in ipairs({ { 170, -80 }, { -25, 30 }, { 1220, -710 } }) do
                    window.left = (UIParent.left + position[1]) / ratio
                    window.top = (UIParent.top + position[2]) / ratio
                    local points, headerPoints, titlePoints = window.points, window.header.points, window.title.points
                    local w, h = window:GetSize()
                    local relative = anchor == "CENTER" and "TOPRIGHT" or anchor
                    local x, y = window:GetCompactionOffsets(anchor, relative)
                    assert(type(x) == "number" and type(y) == "number")
                    assert(window:GetWidth() == w and window:GetHeight() == h and window:GetScale() == ratio)
                    assert(window.points == points and window.header.points == headerPoints
                        and window.title.points == titlePoints and not window:IsTemporarilyCompacted())
                    assert(window:CompactTemporarily({ point = anchor, relativePoint = relative, x = x, y = y }))
                    local expectedLeft = math.max(0, math.min(1280 - window:GetWidth() * ratio, position[1]))
                    local expectedTop = math.min(0, math.max(window:GetHeight() * ratio - 720, position[2]))
                    local _, _, _, actualLeft, actualTop = window:GetPoint(1)
                    assert(math.abs(actualLeft * ratio - expectedLeft) < 0.001)
                    assert(math.abs(actualTop * ratio - expectedTop) < 0.001)
                    assert(window:RestoreTemporaryCompaction() and window:IsMinimized() == minimized)
                end
            end
            if minimized then assert(window:Restore()) end
        end
    end
    window:Hide()
    UIParent.left, UIParent.top = screenLeft, screenTop
    UIParent:SetScale(screenScale)
end

testManagedWindows()
testCompactTitleWidths()
testTemporaryCompaction()

do
    local oldLeft, oldTop, oldScale = UIParent.left, UIParent.top, UIParent.scale
    UIParent.left, UIParent.top, UIParent.scale = 16, 768, 0.8
    local context = addon.libOUS:CreateContext("resize-normalization")
    local initialBounds, firstBoundsWrite
    local setResizeBounds = Widget.SetResizeBounds
    Widget.SetResizeBounds = function(_, ...) initialBounds = { ... } end
    local window = context:CreateWindow({ resizable = true, width = 1050, height = 700,
        minWidth = 800, minHeight = 500, maxWidth = 1500, maxHeight = 900 })
    assert(initialBounds[1] == 800 and initialBounds[2] == 500
        and initialBounds[3] == 1500 and initialBounds[4] == 900)
    Widget.SetResizeBounds = function() firstBoundsWrite = true end
    window:SetDiagnosticsEnabled(true)
    window:Show()
    local grip = window.resizeGrip
    local movedLeft, movedTop = 288.33, 842.50
    local startCount, perturb = 0, false
    local relativeFrame = { GetName = function() return "ResizeMockParent" end }
    local function topLeftOffset(self, index, screenCoordinate, previousCoordinate)
        local point, parent, relative = self:GetPoint(1)
        if point == "TOPLEFT" and parent == UIParent and relative == "TOPLEFT" then
            return screenCoordinate * UIParent:GetEffectiveScale() / self:GetEffectiveScale()
                + select(index, self:GetPoint(1))
        end
        return previousCoordinate
    end
    window.GetLeft = function(self)
        local left = topLeftOffset(self, 4, UIParent.left, movedLeft)
        return left + (perturb and self:GetPoint(1) == "TOPLEFT" and 1 or 0)
    end
    window.GetTop = function(self) return topLeftOffset(self, 5, UIParent.top, movedTop) end
    window.StartSizing = function(self, point, ...)
        local anchor, parent, relative = self:GetPoint(1)
        assert(anchor == "TOPLEFT" and parent == UIParent and relative == "TOPLEFT")
        assert(point == "BOTTOMRIGHT" and select("#", ...) == 0)
        assert(math.abs(self:GetLeft() - movedLeft) < 0.001 and math.abs(self:GetTop() - movedTop) < 0.001)
        assert(self:GetWidth() == 1050 and self:GetHeight() == 700)
        startCount = startCount + 1
        Widget.StartSizing(self, point)
    end
    local function place(point, relativeTo)
        window:ClearAllPoints()
        window:SetPoint(point, relativeTo, point, -191.25, 39.58)
    end
    place("RIGHT")
    window.header:Fire("OnDragStart")
    assert(window.moving)
    window.header:Fire("OnDragStop")
    place("CENTER", relativeFrame) -- The native movement stop can leave a CENTER anchor.
    window:SetScale(0.8)
    grip:Fire("OnMouseDown", "LeftButton")
    assert(window.sizing == "BOTTOMRIGHT" and math.abs(window:GetEffectiveScale() - 0.64) < 0.0001)
    grip:Fire("OnMouseUp", "LeftButton")
    local trace = window:GetDiagnosticLog()
    local before = assert(trace:find("resize.normalize.before", 1, true))
    local after = assert(trace:find("resize.normalize.after geometry preserved", before, true))
    local attempt = assert(trace:find("native.start.attempt", after, true))
    assert(trace:find("CENTER/ResizeMockParent/CENTER", before, true) < after)
    assert(trace:find("TOPLEFT/UIParent/TOPLEFT", after, true) < attempt)
    assert(trace:find("native.start.returned", attempt, true))

    window:SetDiagnosticsEnabled(false)
    window:SetScale(1.25)
    place("BOTTOMRIGHT", UIParent)
    grip:Fire("OnMouseDown", "LeftButton")
    grip:Fire("OnMouseUp", "LeftButton")
    assert(startCount == 2 and not firstBoundsWrite)

    window:SetDiagnosticsEnabled(true)
    place("RIGHT")
    perturb = true
    grip:Fire("OnMouseDown", "LeftButton")
    local point, relativeTo, relativePoint, offsetX, offsetY = window:GetPoint(1)
    assert(startCount == 2 and not window.sizing and point == "RIGHT" and relativeTo == nil
        and relativePoint == "RIGHT" and offsetX == -191.25 and offsetY == 39.58)
    assert(window:GetDiagnosticLog():find("resize.normalize.rollback restored original anchor", 1, true))
    perturb = false
    window.StartSizing = Widget.StartSizing
    window.protected = true
    grip:Fire("OnMouseDown", "LeftButton")
    assert(not window.sizing and window:GetPoint(1) == "RIGHT")
    window.protected = false
    window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 5, -5)
    grip:Fire("OnMouseDown", "LeftButton")
    assert(window.sizing == "BOTTOMRIGHT" and window:GetNumPoints() == 2)
    grip:Fire("OnMouseUp", "LeftButton")
    window:Hide()
    Widget.SetResizeBounds = setResizeBounds
    UIParent.left, UIParent.top, UIParent.scale = oldLeft, oldTop, oldScale
end

testCaptureCompactionOffsets()
do
    local first = context:CreateWindow({ movable = false })
    local second = context:CreateWindow()
    assert(not first:SetDiagnosticsEnabled(false) and first:GetDiagnosticLog() == "")
    first:ClearDiagnosticLog()
    assert(first:SetDiagnosticsEnabled(true) and not first:SetDiagnosticsEnabled(true))
    first:Show()
    assert(first:GetDiagnosticLog():find("window.show", 1, true) and second:GetDiagnosticLog() == "")
    first:ClearDiagnosticLog()
    assert(first:GetDiagnosticLog() == "" and first:SetDiagnosticsEnabled(false))
    first:Hide()
end
do
    local options = { resizable = true, width = 620, height = 420, minWidth = 490, maxWidth = 1220 }
    local first = addon.libOUS:CreateContext("native-start-one"):CreateWindow(options)
    local second = addon.libOUS:CreateContext("native-start-two"):CreateWindow(options)
    first:Show()
    second:Show()
    first:SetDiagnosticsEnabled(true)
    local calls = {}
    first.StopMovingOrSizing = function(self)
        calls[#calls + 1] = "stop"
        Widget.StopMovingOrSizing(self)
    end
    first.StartSizing = function(self, point)
        calls[#calls + 1] = "size"
        self.header:Fire("OnDragStart")
        assert(not self.moving)
        Widget.StartSizing(self, point)
        self:SetSize(1220, 900)
    end
    first.resizeGrip:Fire("OnMouseDown", "RightButton")
    assert(#calls == 0)
    first.resizeGrip:Fire("OnMouseDown", "LeftButton")
    assert(table.concat(calls, ",") == "stop,size,stop" and not first.sizing)
    assert(first:GetWidth() == 620 and first:GetHeight() == 420)
    assert(first:GetDiagnosticLog():find("resize.start.recovery verified geometry restored", 1, true))
    first.StartSizing = Widget.StartSizing
    first.resizeGrip:Fire("OnMouseDown", "LeftButton")
    second.header:Fire("OnDragStart")
    second.resizeGrip:Fire("OnMouseDown", "LeftButton")
    assert(first.sizing == "BOTTOMRIGHT" and second.moving and not second.sizing)
    local release = assert(find(first.children, function(child)
        return child.events.GLOBAL_MOUSE_UP and not child.events.PLAYER_REGEN_ENABLED
    end))
    release:Fire("OnEvent", "GLOBAL_MOUSE_UP", "LeftButton")
    local stops = #calls
    first.resizeGrip:Fire("OnMouseUp", "LeftButton")
    assert(not first.sizing and second.moving and #calls == stops)
    second:Hide()
    assert(not second.moving)

    -- Simulate native anchor corruption masked by the screen clamp.
    first:ClearAllPoints()
    first:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
    first.GetLeft = function() return UIParent:GetLeft() end
    first.GetTop = function() return UIParent:GetTop() end
    first.StartMoving = function(self)
        Widget.StartMoving(self)
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", nil, "TOPLEFT", -1000, 800)
    end
    first.header:Fire("OnDragStart")
    local point, parent, relative, xOffset, yOffset = first:GetPoint(1)
    assert(not first.moving and point == "TOPLEFT" and parent == UIParent and relative == "TOPLEFT"
        and xOffset == 0 and yOffset == 0)
    assert(first:GetDiagnosticLog():find("move.start.recovery verified geometry restored", 1, true))
    first.StartMoving = Widget.StartMoving
    first.header:Fire("OnDragStart")
    assert(first.moving)
    first:Hide()
    assert(not first.moving)
    first:Show()
    first.resizeGrip:Fire("OnMouseDown", "LeftButton")
    assert(first.sizing == "BOTTOMRIGHT")
    combat = true
    release:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    first.resizeGrip:Fire("OnMouseDown", "LeftButton")
    assert(not first.sizing and not release.events.GLOBAL_MOUSE_UP)
    combat = false
    first.StartSizing = function(self, point)
        Widget.StartSizing(self, point)
        self:Hide()
    end
    first.resizeGrip:Fire("OnMouseDown", "LeftButton")
    assert(not first.sizing and not release.events.GLOBAL_MOUSE_UP)
end
print("Enhanced windows, native interaction recovery, temporary compaction and demo lifecycle passed.")
do
    local oldCursorX, oldCursorY = cursorX, cursorY
    local ui = addon.libOUS:CreateContext("native-cursor-validation")
    local window = ui:CreateWindow({
        width = 820.83, height = 534.17, resizable = true,
        minWidth = 490, minHeight = 260, maxWidth = 1220, maxHeight = 900,
        management = { controls = { lock = true, minimize = true } },
    })
    local input = ui:CreateEditBox(window.content, {})
    assert(not input.input:GetScript("OnDragStart") and not window.windowControls.lock:GetScript("OnDragStart"))
    assert(not window.resizeGrip:GetScript("OnDragStart"))
    local fixed = ui:CreateWindow({ movable = false })
    assert(not fixed:GetScript("OnDragStart") and not fixed.emblemWidget:GetScript("OnDragStart"))
    window:SetDiagnosticsEnabled(true)
    window:Show()
    local function place(x, y)
        window:ClearAllPoints()
        window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
    end
    local function offset()
        return select(4, window:GetPoint(1))
    end
    local function drag(handle, dx, dy)
        cursorX, cursorY = 699.20, 545.60
        handle:Fire("OnMouseDown", "LeftButton")
        cursorX, cursorY = cursorX + dx, cursorY + dy
        handle:Fire("OnDragStart")
    end
    local function mockMove(dx, dy)
        window.StartMoving = function(self)
            Widget.StartMoving(self)
            local x, y = offset()
            place(x + dx, y + dy)
        end
    end
    for _, scale in ipairs({ 0.64, 1.25 }) do
        window:SetScale(scale / UIParent:GetEffectiveScale())
        mockMove(12.27 / scale, -13.33 / scale)
        for _, handle in ipairs({ window, window.header, window.emblemWidget }) do
            place(100, -15)
            drag(handle, 12.27, -13.33)
            assert(window.moving and math.abs(offset() - 100 - 12.27 / scale) < 0.01)
            handle:Fire("OnDragStop")
            assert(not window.moving)
        end
    end
    window:SetScale(0.64 / UIParent:GetEffectiveScale())
    place(3, -4)
    mockMove(-3, 4)
    drag(window.header, -8, 8)
    assert(window.moving and offset() == 0 and select(2, offset()) == 0)
    window.header:Fire("OnDragStop")

    -- Multiple unrelated start jumps are rejected. The next valid gesture uses the same window and state.
    place(521, -154.17)
    mockMove(-450, 154.17)
    for _ = 1, 3 do
        drag(window, 12.27, -13.33)
        assert(not window.moving and offset() == 521)
    end
    mockMove(19.17, -20.83)
    drag(window, 12.27, -13.33)
    assert(window.moving and not window:IsMinimized() and window:GetWidth() == 820.83)
    window:Fire("OnDragStop")

    local grip = window.resizeGrip
    window.GetResizeBounds = function() return 490, 260, 1220, 900 end
    local function resizeAtCursor(width, height)
        window.StartSizing = function(self, point)
            Widget.StartSizing(self, point)
            self:SetSize(width, height)
        end
        cursorX = (window:GetLeft() + window:GetWidth() - 14.33) * 0.64
        cursorY = (window:GetTop() - window:GetHeight() + 10.84) * 0.64
        grip:Fire("OnMouseDown", "LeftButton")
    end
    for _ = 1, 2 do
        resizeAtCursor(1220, 900)
        assert(not window.sizing and window:GetWidth() == 820.83 and window:GetHeight() == 534.17)
    end
    resizeAtCursor(809.17, 525.83)
    assert(window.sizing == "BOTTOMRIGHT" and window:GetWidth() == 809.17)
    grip:Fire("OnMouseUp", "LeftButton")
    window:SetSize(495, 265)
    resizeAtCursor(490, 260)
    assert(window.sizing == "BOTTOMRIGHT" and window:GetWidth() == 490 and window:GetHeight() == 260)
    grip:Fire("OnMouseUp", "LeftButton")
    local trace = window:GetDiagnosticLog()
    assert(trace:find("move.start.accepted cursor catch-up expected cursor=", 1, true))
    assert(trace:find("move.start.recovery verified geometry restored", 1, true))
    assert(trace:find("handle=emblem", 1, true))
    assert(trace:find("resize.start.accepted grip snap expected grip=", 1, true))
    assert(trace:find("resize.start.recovery verified geometry restored", 1, true))
    window:Hide()
    cursorX, cursorY = oldCursorX, oldCursorY
end
print("Native cursor catch-up, clamping, grip snaps, valid handles and rejection recovery passed.")
testBrokerBars()
print("Broker bar data, alignment, reuse, movement, late LDB subscriptions and demo regressions passed.")
testMinimapBackends()
print("Minimap geometry, drag lifecycle, fixed backend selection and broker ownership regressions passed.")

do
    local toggle = assert(find(frames, function(child)
        return child.label and child.label:GetText() == "Toggle indicator"
    end))
    local page = toggle:GetParent()
    local card = assert(find(page.children, function(child) return child.switch and child.indicator end))
    local change = assert(find(page.children, function(child)
        return child.label and child.label:GetText() == "Change indicator"
    end))
    for _, atlas in ipairs({
        "CharacterCreate-NewLabel", "Mode-Selection-New", "NewCharacter-Alliance",
        "NewCharacter-Horde", "UI-Journeys-GreatVault-Tag-new",
    }) do
        assert(find(page.children, function(child) return child.GetText and child:GetText() == atlas end))
    end
    click(toggle)
    assert(not card.indicator:IsShown())
    click(change)
    assert(card.indicator.children[2]:GetText() == "UPDATED")
    click(toggle)
    assert(card.indicator:IsShown())
    click(change)
end

do
    local priorTextureAPI, priorSetAtlas, priorGetAtlas = C_Texture, Widget.SetAtlas, Widget.GetAtlas
    local priorPropagate = Widget.SetPropagateMouseMotion
    local catalog = {
        ["NewCharacter-Alliance"] = { width = 90, height = 30 },
        ["NewCharacter-Horde"] = { width = 40, height = 20 },
        BrokenAtlas = { width = 100, height = 20 },
    }
    C_Texture = { GetAtlasInfo = function(name) return catalog[name] end }
    function Widget:SetAtlas(name, useAtlasSize)
        assert(not useAtlasSize and catalog[name])
        if name == "BrokenAtlas" then error("atlas unavailable during assignment") end
        self.atlas = name
    end
    function Widget:GetAtlas() return self.atlas end
    function Widget:SetPropagateMouseMotion(value) self.propagatesMouseMotion = value end
    local ui = addon.libOUS:CreateContext("indicators")
    local host = CreateFrame("Frame", nil, UIParent)
    local natural = ui:CreateIndicator(host, { preset = "NEW" })
    local naturalImage, naturalLabel = natural.children[1], natural.children[2]
    assert(natural:GetWidth() == 128 and natural:GetHeight() == 36)
    assert(naturalImage:GetWidth() == 108 and naturalImage:GetHeight() == 36)
    for _, preset in ipairs({ "BETA", "UPDATED" }) do
        natural:SetAppearance({ preset = preset })
        assert(natural:GetWidth() == math.ceil(naturalLabel:GetTextWidth() + 10) and natural:GetHeight() == 18)
    end
    natural:SetAppearance({ text = "CUSTOM" })
    local customWidth = natural:GetWidth()
    natural:SetAppearance({ atlas = "UnavailableAtlas", text = "FALLBACK" })
    assert(natural:GetWidth() == math.ceil(naturalLabel:GetTextWidth() + 10) and natural:GetWidth() > customWidth)
    natural:SetAppearance({ preset = "NEW" })
    assert(natural:GetWidth() == 128 and natural:GetHeight() == 36)
    natural:SetWidth(90)
    natural:SetAppearance({ preset = "UPDATED" })
    assert(natural:GetWidth() == 90 and natural:GetHeight() == 18)

    local badge = ui:CreateIndicator(host, { preset = "NEW", width = 80, height = 20 })
    local image, textBox = badge.children[1], badge.children[2]
    assert(image.atlas == "NewCharacter-Alliance" and image:GetWidth() == 60 and image:GetHeight() == 20)
    assert(not badge.mouseEnabled and not textBox:IsShown() and image.tint[1] == 1)
    badge:SetSize(30, 20)
    assert(image:GetWidth() == 30 and image:GetHeight() == 10)
    local frameCount = #frames
    badge:SetAppearance({ preset = "NEW", atlas = "UnavailableAtlas" })
    assert(not image:IsShown() and textBox:IsShown() and textBox:GetText() == "NEW")
    assert(badge:GetWidth() == 30 and badge:GetHeight() == 20)
    badge:SetAppearance({ preset = "NEW", atlas = "BrokenAtlas", text = "Missing" })
    assert(not image:IsShown() and textBox:GetText() == "Missing")
    badge:SetAppearance({ preset = "NEW", texture = 918, aspectRatio = 2, tint = { r = .5, g = 1, b = 1 } })
    assert(image:IsShown() and image.texture == 918 and image:GetHeight() == 15 and image.tint[1] == .5)
    badge:SetAppearance({ preset = "UPDATED", text = "Custom", color = { r = .4, g = .6, b = .8 } })
    assert(not image:IsShown() and textBox:GetText() == "Custom" and textBox.children[1].textColor[1] == .4)
    badge:Hide()
    badge:Show()
    assert(#frames == frameCount and not badge:GetScript("OnUpdate"))

    addon.libOUS:RegisterTheme("IndicatorTest", { indicator = {
        height = 24, presets = { NEW = { atlas = "NewCharacter-Horde" }, ALPHA = { text = "ALPHA" } },
    } })
    local themedUI = addon.libOUS:CreateContext("themed-indicators", { theme = "IndicatorTest" })
    local themedBadge = themedUI:CreateIndicator(host, { preset = "NEW" })
    assert(themedBadge:GetHeight() == 24 and themedBadge.children[1].atlas == "NewCharacter-Horde")
    themedBadge:SetAppearance({ preset = "ALPHA" })
    assert(themedBadge.children[2]:GetText() == "ALPHA")
    C_Texture = nil
    themedBadge:SetAppearance({ preset = "NEW" })
    assert(themedBadge.children[2]:GetText() == "NEW" and themedBadge.children[2]:IsShown())

    local cardClicks, switchChanges, selectedID = 0, 0
    C_Texture = { GetAtlasInfo = function(name) return catalog[name] end }
    local card = ui:CreateCard(host, {
        width = 236, height = 84, title = "Compact", description = "Keep this readable", switch = {
            onValueChanged = function() switchChanges = switchChanges + 1 end,
        },
        indicator = { preset = "NEW", tooltip = { body = "Pass-through badge", delay = 0 } },
        onClick = function() cardClicks = cardClicks + 1 end,
    })
    assert(card.indicator:GetPoint(1) == "BOTTOMLEFT" and card.switch:GetPoint(1) == "BOTTOMRIGHT")
    local description = assert(find(card.children[1].children, function(child)
        return child.kind == "FontString" and child:GetText() == "Keep this readable"
    end))
    local switchLeft = card:GetWidth() + select(4, card.switch:GetPoint(1)) - card.switch:GetWidth()
    assert(card.indicator:GetWidth() == 110 and card.indicator:GetHeight() == 28)
    assert(select(4, card.indicator:GetPoint(1)) + card.indicator:GetWidth() < switchLeft)
    local bigReserve = select(5, description:GetPoint(3))
    assert(bigReserve >= 8 + card.indicator:GetHeight())
    card.indicator:SetAppearance({ preset = "UPDATED" })
    local cardLabel = card.indicator.children[2]
    assert(card.indicator:GetWidth() >= cardLabel:GetTextWidth() + 10)
    assert(select(4, card.indicator:GetPoint(1)) + card.indicator:GetWidth() < switchLeft)
    assert(select(5, description:GetPoint(3)) < bigReserve)
    assert(card.indicator.mouseClickEnabled == false and card.indicator.mouseMotionEnabled)
    assert(card.indicator.propagatesMouseMotion and not card.indicator:GetScript("OnMouseDown"))
    card.indicator:Fire("OnEnter")
    local tooltip = assert(find(UIParent.children, function(child)
        return child.strata == "TOOLTIP" and child:IsShown()
    end))
    card.indicator:Hide()
    assert(not tooltip:IsShown())
    assert(description:GetNumPoints() == 2)
    click(card.children[1])
    click(card.switch)
    assert(cardClicks == 1 and switchChanges == 1 and card:GetHeight() == 84)
    assert(not ui:CreateCard(host, {}).indicator)
    local navigation = ui:CreateNavigationGroup(host, {
        entries = {
            { id = "plain", text = "Plain" },
            { id = "badged", text = "Badged", icon = 1, indicator = { preset = "BETA" } },
        },
        onSelect = function(id) selectedID = id end,
    })
    local button = navigation:GetButton("badged")
    assert(button.indicator and not navigation:GetButton("plain").indicator)
    assert(button.indicator:GetWidth() == 54 and button.indicator:GetHeight() == 16)
    local reserved = select(4, button.label:GetPoint(2))
    button.indicator:Hide()
    assert(select(4, button.label:GetPoint(2)) > reserved)
    button.indicator:Show()
    assert(select(4, button.label:GetPoint(2)) == reserved)
    click(button)
    assert(button:IsSelected() and selectedID == "badged")
    host:Hide()
    C_Texture, Widget.SetAtlas, Widget.GetAtlas = priorTextureAPI, priorSetAtlas, priorGetAtlas
    Widget.SetPropagateMouseMotion = priorPropagate
end
print("Indicator atlases, fallbacks, proportions, theme overrides, attachments and lifecycle passed.")

-- Exercise the reported client where installing a wheel script arms the receiver.
do
    local owner = CreateFrame("Frame", nil, UIParent)
    local ui = addon.libOUS:CreateContext("modal-lifecycle")
    local reasons = {}
    local function onDismiss(_, reason) reasons[#reasons + 1] = reason end
    local first = ui:CreateDialog(owner, { modal = true, onDismiss = onDismiss })
    local second = ui:CreateDialog(owner, {
        modal = true, onDismiss = onDismiss, actions = {{ text = "Cancel" }, { text = "Confirm" }},
    })
    local function check(dialog, active)
        local host = assert(dialog:GetModalHost())
        assert(host:IsVisible() == active and host.mouseEnabled == active and host.wheelEnabled == active)
    end
    check(first, false)
    check(second, false)
    first:Show()
    check(first, true)
    check(second, false)
    first.closeButton:Fire("OnClick")
    check(first, false)
    first:Show()
    local keyboard = assert(find(frames, function(frame)
        return frame:IsShown() and frame.keyboardEnabled and frame.events.PLAYER_REGEN_DISABLED
    end))
    keyboard:Fire("OnKeyDown", "ESCAPE")
    check(first, false)
    for _, action in ipairs(second.actions) do
        second:Show()
        check(second, true)
        action:Fire("OnClick")
        check(second, false)
    end
    first:Show()
    second:Show()
    owner:Hide()
    check(first, false)
    check(second, false)
    owner:Show()
    first:Show()
    second:Show()
    combat = true
    keyboard:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
    combat = false
    check(first, false)
    check(second, false)
    assert(table.concat(reasons, ",") == "close,escape,action,action,owner,owner,combat,combat")
end
print("Modal input host initialization, activation and dismissal regressions passed.")

-- Exercise live delivery through real Window producers while legacy history is off.
do
    local target = context:CreateWindow({ resizable = true, width = 620, height = 420 })
    local other = context:CreateWindow()
    local reads, rejected = 0, 0
    target.GetLeft = function(self) reads = reads + 1; return Widget.GetLeft(self) end
    local removeReject = target:SubscribeWindowDiagnostics(function() error("rejected callback ran") end,
        function(_, class) assert(class == "routine"); rejected = rejected + 1; return false end)
    target:Show()
    assert(rejected == 1 and reads == 0 and target:GetDiagnosticLog() == "")
    assert(removeReject() and not removeReject())

    local events, warnings, foreign = {}, {}, 0
    local removeForeign = other:SubscribeWindowDiagnostics(function() foreign = foreign + 1 end)
    local removeError = target:SubscribeWindowDiagnostics(function(event)
        event.kind = "changed by another consumer"
        other:Show() -- A nested window event cannot reenter subscribers.
        error("isolated subscriber")
    end, function() return true end)
    local removeBrokenFilter = target:SubscribeWindowDiagnostics(function() error("bad filter accepted") end,
        function() error("isolated filter") end)
    local removeAll = target:SubscribeWindowDiagnostics(function(event) events[#events + 1] = event end)
    local removeWarnings = target:SubscribeWindowDiagnostics(function(event) warnings[#warnings + 1] = event end,
        function(_, class) return class == "abnormal" end)
    target.header:Fire("OnDragStart")
    assert(target.moving)
    target.header:Fire("OnDragStop")
    assert(not target.moving and foreign == 0 and #warnings == 0)
    local move = assert(find(events, function(event) return event.kind == "move.start.accepted" end))
    assert(move.classification == "routine" and move.width == 620 and move.handle == "title-bar"
        and move.detail:find("position=", 1, true))
    assert(find(events, function(event) return event.kind == "native.move.stop.returned" end))
    assert(find(events, function(event) return event.classification == "detailed" end))

    target.StartSizing = function(self, point)
        Widget.StartSizing(self, point)
        self:SetSize(1220, 900)
    end
    target.resizeGrip:Fire("OnMouseDown", "LeftButton")
    assert(not target.sizing and target:GetWidth() == 620)
    assert(find(warnings, function(event) return event.kind == "resize.start.rejected" end))
    assert(find(warnings, function(event) return event.kind == "resize.start.recovery" end))
    target.StartSizing = function() error(secretValue, 0) end
    assert(not pcall(target.resizeGrip.Fire, target.resizeGrip, "OnMouseDown", "LeftButton"))
    local failed = assert(find(warnings, function(event) return event.kind == "native.start.error" end))
    assert(not failed.detail and target:GetDiagnosticLog() == "")

    local removeLater
    local removeEarlier = target:SubscribeWindowDiagnostics(function()
        if removeLater then removeLater() end
    end)
    local later = 0
    removeLater = target:SubscribeWindowDiagnostics(function() later = later + 1 end)
    target:SetDiagnosticsEnabled(true)
    assert(later == 0 and target:GetDiagnosticLog():find("trace.enabled", 1, true))
    target:SetDiagnosticsEnabled(false)
    local retained = target:GetDiagnosticLog()
    local before = #events
    target:Hide()
    assert(#events == before + 1 and target:GetDiagnosticLog() == retained)
    target:ClearDiagnosticLog()
    assert(target:GetDiagnosticLog() == "")
    for _, release in ipairs({removeError, removeBrokenFilter, removeAll, removeWarnings, removeEarlier, removeForeign}) do
        assert(release())
    end
    before = #events
    target:Show()
    assert(#events == before)
    target:Hide()
    other:Hide()
end
print("Window diagnostic subscription, filtering, isolation, recovery and legacy history regressions passed.")
