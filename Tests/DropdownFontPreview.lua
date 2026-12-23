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

function Widget:SetScript(key, fn) self.scripts[key] = fn end
function Widget:HookScript(key, fn)
    local previous = self.scripts[key]
    self.scripts[key] = previous and function(...) previous(...) fn(...) end or fn
end
function Widget:Fire(key, ...) if self.scripts[key] then self.scripts[key](self, ...) end end
function Widget:RegisterEvent(event) self.events[event] = true end
function Widget:UnregisterEvent(event) self.events[event] = nil end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Widget:Show() self.shown = true end
function Widget:Hide() self.shown = false; self:Fire("OnHide") end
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
function Widget:SetPoint(point, ...)
    for index, anchor in ipairs(self.points) do
        if anchor[1] == point then self.points[index] = {point, ...}; return end
    end
    self.points[#self.points + 1] = {point, ...}
end
function Widget:GetPoint(index) return unpack(self.points[index], 1, 5) end
function Widget:ClearAllPoints() self.points = {} end
function Widget.GetFrameLevel() return 1 end
function Widget.GetTop() return 460 end
function Widget.GetBottom() return 430 end
function Widget.GetEffectiveScale() return 1 end
function Widget:GetLeft() return self.left end
function Widget:GetRight() return self.right end
function Widget:IsMouseOver() return self.mouseOver == true end
function Widget:SetFrameStrata(strata) self.strata = strata end
function Widget:EnableMouse(enabled) self.mouseEnabled = enabled end
function Widget:SetClampedToScreen(clamped) self.clamped = clamped end
function Widget:GetStringWidth() return #(self.text or "") * 6 end
function Widget.GetStringHeight() return 12 end
function Widget.HasFocus() return false end
function Widget.ClearFocus() end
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
    self.font = font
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
function Widget:SetText(text)
    if self.kind == "FontString" then
        assert(self.font, "FontString:SetText(): Font not set")
        self.fontAtText = self.font
        self.textWrites = (self.textWrites or 0) + 1
    end
    self.text = text
    self:Fire("OnTextChanged")
end
function Widget:GetText() return self.text end
function Widget:ClearText() self.text = "" end
function Widget:GetUnboundedStringWidthForText(text) return self.font and #text * 6 or 0 end

UIParent = CreateFrame("Frame")
UIParent:SetSize(1280, 720)
UIParent.left, UIParent.right = 0, 1280
UISpecialFrames, SlashCmdList = {}, {}
C_UIFileAsset = { IsKnownFile = function(path) return path ~= "Missing.ttf" end }
local hoverTimer
C_Timer = {
    NewTimer = function(delay, callback)
        hoverTimer = { delay = delay, callback = callback, Cancel = function(self) self.cancelled = true end }
        return hoverTimer
    end,
}
function InCombatLockdown() return false end
function GetCurrentKeyBoardFocus() end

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
