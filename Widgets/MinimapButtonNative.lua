local _, addon = ...
local lib = addon.libOUS
if not lib then return end

-- Quadrants use the GetMinimapShape convention: bottom right, bottom left, top right, top left.
local roundCorners = {
    SQUARE = {},
    ["CORNER-TOPLEFT"] = { [4] = true },
    ["CORNER-TOPRIGHT"] = { [3] = true },
    ["CORNER-BOTTOMLEFT"] = { [2] = true },
    ["CORNER-BOTTOMRIGHT"] = { [1] = true },
    ["SIDE-LEFT"] = { [2] = true, [4] = true },
    ["SIDE-RIGHT"] = { [1] = true, [3] = true },
    ["SIDE-TOP"] = { [3] = true, [4] = true },
    ["SIDE-BOTTOM"] = { [1] = true, [2] = true },
    ["TRICORNER-TOPLEFT"] = { [2] = true, [3] = true, [4] = true },
    ["TRICORNER-TOPRIGHT"] = { [1] = true, [3] = true, [4] = true },
    ["TRICORNER-BOTTOMLEFT"] = { [1] = true, [2] = true, [4] = true },
    ["TRICORNER-BOTTOMRIGHT"] = { [1] = true, [2] = true, [3] = true },
}

function lib.CreateNativeMinimapButton(context, handle, map, options, style, geometry, resolveIcon, binding)
    local width, height, iconWidth, iconHeight, position, edgeOffset = unpack(geometry)
    local broker = binding and binding.broker
    local locked, dragged, dragOrigin = options.locked == true, false, nil
    position = position % 360
    local icon = options.icon
    if icon == nil and broker then icon = broker.icon end
    local button = context:CreateIconButton(map, {
        width = width, height = height, iconWidth = iconWidth, iconHeight = iconHeight,
        icon = resolveIcon(icon), iconKey = options.iconKey or "minimapIcon",
        style = style.button, colors = options.colors, media = options.media, enabled = options.enabled,
        onClick = function(frame, mouseButton)
            if mouseButton == "LeftButton" and dragged then return end
            if options.onClick then options.onClick(handle, mouseButton, frame)
            elseif broker and broker.OnClick then broker.OnClick(frame, mouseButton) end
        end,
    })
    -- Place the button above the minimap's ordinary child chrome at the same strata.
    button:SetFrameLevel(map:GetFrameLevel() + 2)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local tooltip
    if options.tooltip then
        local info = {}
        for key, value in pairs(options.tooltip) do info[key] = value end
        info.hover = false
        tooltip = context:CreateTooltip(button, info)
    end

    local function refreshPosition()
        local angle = math.rad(position)
        local x, y = math.cos(angle), math.sin(angle)
        local shape = GetMinimapShape and GetMinimapShape()
        local corners = roundCorners[shape]
        local quadrant = 1 + (x < 0 and 1 or 0) + (y > 0 and 2 or 0)
        if corners and not corners[quadrant] then
            local edge = math.max(math.abs(x), math.abs(y))
            x, y = x / edge, y / edge
        end
        local rx = math.max(0, map:GetWidth() / 2 + edgeOffset)
        local ry = math.max(0, map:GetHeight() / 2 + edgeOffset)
        button:SetPoint("CENTER", map, "CENTER", x * rx, y * ry)
    end

    local function notify()
        if options.onPositionChanged then options.onPositionChanged(handle, position) end
    end

    local function stopDrag(commit)
        local start = dragOrigin
        dragOrigin = nil
        button:SetScript("OnUpdate", nil)
        if commit and start and start ~= position then notify() end
    end

    local function updateDrag()
        if not IsMouseButtonDown("LeftButton") then stopDrag(true); return end
        local mx, my = map:GetCenter()
        local x, y = GetCursorPosition()
        local scale = map:GetEffectiveScale()
        if not (lib.MinimapNumber(mx) and lib.MinimapNumber(my) and lib.MinimapNumber(scale) and scale > 0
            and lib.MinimapNumber(x) and lib.MinimapNumber(y)) then return end
        x, y = x / scale - mx, y / scale - my
        if x == 0 and y == 0 then return end
        position = math.deg(math.atan2(y, x)) % 360
        refreshPosition()
    end

    local function refreshDrag()
        if locked or not button:IsEnabled() then
            stopDrag(false)
            button:RegisterForDrag()
        else
            button:RegisterForDrag("LeftButton")
        end
    end

    button:HookScript("OnMouseDown", function(_, mouseButton)
        if mouseButton == "LeftButton" then dragged = false end
    end)
    button:SetScript("OnDragStart", function()
        if locked or not button:IsEnabled() or not button:IsVisible() then return end
        dragged, dragOrigin = true, position
        if tooltip then tooltip:HideTooltip() end
        button:SetScript("OnUpdate", updateDrag)
        updateDrag()
    end)
    button:SetScript("OnDragStop", function() stopDrag(true) end)
    button:HookScript("OnHide", function() stopDrag(false) end)
    button:HookScript("OnShow", refreshPosition)
    button:HookScript("OnEnable", refreshDrag)
    button:HookScript("OnDisable", function()
        refreshDrag()
        if tooltip then tooltip:HideTooltip() end
    end)
    if tooltip then
        button:HookScript("OnEnter", function()
            if not dragOrigin and button:IsEnabled() then tooltip:ShowTooltip() end
        end)
        button:HookScript("OnLeave", function() tooltip:HideTooltip() end)
    end
    refreshDrag()
    refreshPosition()
    if options.shown == false then button:Hide() end

    return {
        GetFrame = function() return button end,
        Show = function() button:Show(); refreshPosition() end,
        Hide = function() button:Hide() end,
        IsShown = function() return button:IsShown() end,
        GetPosition = function() return position end,
        RefreshPosition = refreshPosition,
        SetPosition = function(_, angle, send)
            if not lib.MinimapNumber(angle) then return false, "invalid-position" end
            local nextPosition = angle % 360
            if nextPosition == position then refreshPosition(); return false end
            stopDrag(false)
            position = nextPosition
            refreshPosition()
            if send then notify() end
            return true
        end,
        IsLocked = function() return locked end,
        SetLocked = function(_, value) locked = value == true; refreshDrag(); return true end,
        IsEnabled = function() return button:IsEnabled() end,
        SetEnabled = function(_, value) button:SetEnabled(value == true); return true end,
        SetIcon = function(_, value)
            local asset = resolveIcon(value)
            if binding and binding.owned and not asset then return false, "missing-broker-icon" end
            button:SetIcon(asset)
            if binding and binding.owned then broker.icon = asset end
            return true
        end,
    }
end
