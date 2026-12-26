local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local function createTrace(target)
    local grip = target.resizeGrip
    local limit, entries = 192, {}
    local nextSlot, count, sequence = 1, 0, 0
    local enabled, sizing, moving, gesture, lastWidth, lastHeight, lastSample
    local lastLeft, lastTop
    local listener = CreateFrame("Frame", nil, target)
    local function number(value)
        return not issecretvalue(value) and type(value) == "number" and ("%.2f"):format(value) or "?"
    end
    local function coordinate(value)
        if not issecretvalue(value) and type(value) == "number" then return value end
    end
    local function append(event, detail, handle)
        local _, revision = LibStub("libOUS-1.0")
        local x, y = GetCursorPosition()
        local w, h = target:GetSize()
        local left, top = coordinate(target:GetLeft()), coordinate(target:GetTop())
        local positionDelta = ""
        if event == "native.move.start.attempt" then lastLeft, lastTop = left, top end
        if left and top and lastLeft and lastTop then
            local dx, dy = left - lastLeft, top - lastTop
            if math.max(math.abs(dx), math.abs(dy)) >= 8 then
                positionDelta = (" position-delta=%+.1f,%+.1f"):format(dx, dy)
                lastLeft, lastTop = left, top
            end
        end
        if event == "native.move.stop.returned" then lastLeft, lastTop = nil, nil end
        local anchors, bounds = {}, {}
        for index = 1, target:GetNumPoints() do
            local point, parent, relative, dx, dy = target:GetPoint(index)
            local relativeFrame = parent == UIParent and "UIParent"
                or parent and ((parent.GetName and parent:GetName()) or tostring(parent)) or "nil"
            anchors[index] = ("%s/%s/%s(%s,%s)"):format(point, relativeFrame,
                relative or "?", number(dx), number(dy))
        end
        if target.GetResizeBounds then
            local minW, minH, maxW, maxH = target:GetResizeBounds()
            bounds = { number(minW), number(minH), number(maxW), number(maxH) }
        end
        if issecretvalue(detail) or type(detail) ~= "string" then detail = "" end
        sequence = sequence + 1
        entries[nextSlot] = ("#%d %.3fs r%s %s %s\n"
            .. "size=%sx%s left/top=%s,%s%s scale=%s cursor=%s,%s screen=%sx%s bounds=%s anchors=%s\n"
            .. "handle=%s moving=%s sizing=%s combat=%s shown=%s min=%s max=%s temporary=%s"):format(
            sequence, GetTime(), tostring(revision), event, detail:gsub("[%c]", " "):sub(1, 180),
            number(w), number(h), number(left), number(top), positionDelta, number(target:GetEffectiveScale()),
            number(x), number(y),
            number(UIParent:GetWidth()), number(UIParent:GetHeight()), table.concat(bounds, ","),
            table.concat(anchors, ";"), handle or "?", tostring(moving), tostring(sizing),
            tostring(InCombatLockdown()), tostring(target:IsShown()),
            tostring(target.IsMinimized and target:IsMinimized() or false),
            tostring(target.IsMaximized and target:IsMaximized() or false),
            tostring(target.IsTemporarilyCompacted and target:IsTemporarilyCompacted() or false))
        nextSlot = nextSlot % limit + 1
        count = math.min(count + 1, limit)
    end
    local function record(event, detail, handle)
        if enabled then pcall(append, event, detail, handle) end
    end
    local function trace(event, active, detail)
        sizing = active
        if event == "resize.mouse-start" then gesture = true end
        if event == "native.start.attempt" then
            lastWidth, lastHeight = target:GetSize()
            lastSample = GetTime()
        end
        record(event, detail, "resize-grip")
    end
    local function traceMove(event, active, handle, detail)
        moving = active
        if event == "move.drag-start" then gesture = true end
        record(event, detail, handle)
    end
    local function watchInput(frame, handle, category)
        for _, script in ipairs({ "OnMouseDown", "OnMouseUp" }) do
            frame:HookScript(script, function(_, button)
                if not enabled or button ~= "LeftButton" then return end
                if script == "OnMouseDown" then gesture = true end
                record(category .. "." .. script, button, handle)
            end)
        end
    end
    if grip then watchInput(grip, "resize-grip", "grip") end
    if target:GetScript("OnDragStart") then
        watchInput(target.header, "title-bar", "move")
        watchInput(target, "window-background", "move")
        if target.emblemWidget then watchInput(target.emblemWidget, "emblem", "move") end
    end
    target:HookScript("OnSizeChanged", function(_, w, h)
        if not enabled or not coordinate(w) or not coordinate(h) then return end
        if not coordinate(lastWidth) or not coordinate(lastHeight) then
            lastWidth, lastHeight, lastSample = w, h, GetTime()
            return
        end
        local delta = math.max(math.abs(w - lastWidth), math.abs(h - lastHeight))
        local now = GetTime()
        if delta < 12 or (delta < 96 and now - lastSample < 0.08) then return end
        record("window.size", ("delta=%+.1f,%+.1f"):format(w - lastWidth, h - lastHeight))
        lastWidth, lastHeight, lastSample = w, h, now
    end)
    target:HookScript("OnShow", function() record("window.show") end)
    target:HookScript("OnHide", function() record("window.hide") end)
    for _, method in ipairs({ "Minimize", "Maximize", "ToggleMaximized", "Restore",
        "CompactTemporarily", "RestoreTemporaryCompaction" }) do
        if target[method] then hooksecurefunc(target, method, function() record("window." .. method) end) end
    end
    listener:SetScript("OnEvent", function(_, event, button)
        if event ~= "GLOBAL_MOUSE_UP" then
            record(event)
        elseif button == "LeftButton" and (gesture or sizing or moving) then
            record(event, button)
            gesture = false
        end
    end)

    local function setEnabled(value)
        if enabled == value then return false end
        enabled, sizing, moving, gesture = value, nil, nil, false
        lastLeft, lastTop = nil, nil
        if enabled then
            lastWidth, lastHeight = target:GetSize()
            lastSample = GetTime()
            if grip then grip._resizeTrace = trace end
            target._moveTrace = traceMove
            listener:RegisterEvent("GLOBAL_MOUSE_UP")
            listener:RegisterEvent("PLAYER_REGEN_DISABLED")
            listener:RegisterEvent("PLAYER_REGEN_ENABLED")
            record("trace.enabled")
        else
            if grip then grip._resizeTrace = nil end
            target._moveTrace = nil
            listener:UnregisterEvent("GLOBAL_MOUSE_UP")
            listener:UnregisterEvent("PLAYER_REGEN_DISABLED")
            listener:UnregisterEvent("PLAYER_REGEN_ENABLED")
        end
        return true
    end
    local function getLog()
        local lines = {}
        for index = 1, count do
            lines[index] = entries[(nextSlot - count + index - 2) % limit + 1]
        end
        return table.concat(lines, "\n\n")
    end
    local function clear()
        entries, nextSlot, count = {}, 1, 0
    end
    return setEnabled, getLog, clear
end

function lib.InstallWindowDiagnostics(frame)
    local setEnabled, getLog, clear
    function frame.SetDiagnosticsEnabled(_, enabled)
        if issecretvalue(enabled) then return false end
        enabled = enabled == true
        if not setEnabled then
            if not enabled then return false end
            setEnabled, getLog, clear = createTrace(frame)
        end
        return setEnabled(enabled)
    end
    function frame.GetDiagnosticLog()
        return getLog and getLog() or ""
    end
    function frame.ClearDiagnosticLog()
        if clear then clear() end
    end
end
