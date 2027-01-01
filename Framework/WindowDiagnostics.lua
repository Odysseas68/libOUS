local _, addon = ...
local lib = addon.libOUS
if not lib then return end

local delivering

local function accessible(value)
    return not issecretvalue(value) and (not canaccessvalue or canaccessvalue(value))
end

local function classify(event)
    if event:match("%.error$") or event:match("%.rejected$") or event:match("%.blocked$")
        or event:match("%.recovery$") or event:match("%.rollback$") then return "abnormal" end
    if event == "window.size" or event == "GLOBAL_MOUSE_UP" or event:find(".OnMouse", 1, true)
        or event:find(".normalize.", 1, true) or event:find(".prepare.", 1, true)
        or event:match("%.attempt$") or event == "resize.mouse-start" then return "detailed" end
    return "routine"
end

local function createTrace(target)
    local grip = target.resizeGrip
    local limit, entries = 192, {}
    local nextSlot, count, sequence = 1, 0, 0
    local enabled, sizing, moving, gesture, lastWidth, lastHeight, lastSample
    local lastLeft, lastTop
    local active, subscribers = false, {}
    local listener = CreateFrame("Frame", nil, target)
    local function number(value)
        return accessible(value) and type(value) == "number" and ("%.2f"):format(value) or "?"
    end
    local function coordinate(value)
        if accessible(value) and type(value) == "number" then return value end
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
            local relativeFrame = "?"
            if accessible(parent) then
                if parent == UIParent then relativeFrame = "UIParent"
                elseif not parent then relativeFrame = "nil"
                else
                    local name = parent.GetName and parent:GetName()
                    if accessible(name) then relativeFrame = name or tostring(parent) end
                end
            end
            anchors[index] = ("%s/%s/%s(%s,%s)"):format(accessible(point) and point or "?", relativeFrame,
                accessible(relative) and relative or "?", number(dx), number(dy))
        end
        if target.GetResizeBounds then
            local minW, minH, maxW, maxH = target:GetResizeBounds()
            bounds = { number(minW), number(minH), number(maxW), number(maxH) }
        end
        sequence = sequence + 1
        entries[nextSlot] = ("#%d %.3fs r%s %s %s\n"
            .. "size=%sx%s left/top=%s,%s%s scale=%s cursor=%s,%s screen=%sx%s bounds=%s anchors=%s\n"
            .. "handle=%s moving=%s sizing=%s combat=%s shown=%s min=%s max=%s temporary=%s"):format(
            sequence, GetTime(), tostring(revision), event, detail or "",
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
    -- Filter using static event metadata before capturing geometry or materializing a diagnostic string.
    local function dispatch(event, detail, handle, ...)
        local interested, classification
        if not delivering and #subscribers > 0 then
            interested, classification = {}, classify(event)
            local snapshot = {}
            for index, subscriber in ipairs(subscribers) do snapshot[index] = subscriber end
            for _, subscriber in ipairs(snapshot) do
                if subscriber.callback then
                    if not subscriber.filter then
                        interested[#interested + 1] = subscriber
                    else
                        delivering = true
                        local ok, accepted = pcall(subscriber.filter, event, classification)
                        delivering = false
                        if ok and accessible(accepted) and accepted == true and subscriber.callback then
                            interested[#interested + 1] = subscriber
                        end
                    end
                end
            end
        end
        if not enabled and (not interested or #interested == 0) then return end
        if not accessible(detail) or type(detail) ~= "string" then detail = nil end
        if detail and select("#", ...) > 0 then
            for index = 1, select("#", ...) do
                if not accessible(select(index, ...)) then detail = nil; break end
            end
            if detail then detail = detail:format(...) end
        end
        if detail then detail = detail:gsub("[%c]", " "):sub(1, 180) end
        if not accessible(handle) or type(handle) ~= "string" then handle = nil end
        if enabled then pcall(append, event, detail, handle) end
        if not interested or #interested == 0 then return end

        local w, h = target:GetSize()
        local width, height = coordinate(w), coordinate(h)
        local left, top = coordinate(target:GetLeft()), coordinate(target:GetTop())
        local scale, time = coordinate(target:GetEffectiveScale()), GetTime()
        -- Each callback owns its snapshot. Nested window actions can still write legacy history.
        for _, subscriber in ipairs(interested) do
            if subscriber.callback then
                delivering = true
                pcall(subscriber.callback, {
                    kind = event, classification = classification, detail = detail, handle = handle,
                    width = width, height = height, left = left, top = top, scale = scale, timestamp = time,
                })
                delivering = false
            end
        end
    end

    local function record(event, detail, handle, ...)
        if active and (enabled or not delivering) then pcall(dispatch, event, detail, handle, ...) end
    end
    local function trace(event, inProgress, detail, ...)
        sizing = inProgress
        if event == "resize.mouse-start" then gesture = true end
        if event == "native.start.attempt" then
            lastWidth, lastHeight = target:GetSize()
            lastSample = GetTime()
        end
        record(event, detail, "resize-grip", ...)
    end
    local function traceMove(event, inProgress, handle, detail, ...)
        moving = inProgress
        if event == "move.drag-start" then gesture = true end
        record(event, detail, handle, ...)
    end
    local function watchInput(frame, handle, category)
        for _, script in ipairs({ "OnMouseDown", "OnMouseUp" }) do
            frame:HookScript(script, function(_, button)
                if not active or not accessible(button) or button ~= "LeftButton" then return end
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
        if not active or not coordinate(w) or not coordinate(h) then return end
        if not coordinate(lastWidth) or not coordinate(lastHeight) then
            lastWidth, lastHeight, lastSample = w, h, GetTime()
            return
        end
        local delta = math.max(math.abs(w - lastWidth), math.abs(h - lastHeight))
        local now = GetTime()
        if delta < 12 or (delta < 96 and now - lastSample < 0.08) then return end
        record("window.size", "delta=%+.1f,%+.1f", nil, w - lastWidth, h - lastHeight)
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
        elseif accessible(button) and button == "LeftButton" and (gesture or sizing or moving) then
            record(event, button)
            gesture = false
        end
    end)

    local function updateActive()
        local wanted = enabled == true or #subscribers > 0
        if active == wanted then return end
        active, sizing, moving, gesture = wanted, nil, nil, false
        lastLeft, lastTop = nil, nil
        if active then
            lastWidth, lastHeight = target:GetSize()
            lastSample = GetTime()
            if grip then grip._resizeTrace = trace end
            target._moveTrace = traceMove
            listener:RegisterEvent("GLOBAL_MOUSE_UP")
            listener:RegisterEvent("PLAYER_REGEN_DISABLED")
            listener:RegisterEvent("PLAYER_REGEN_ENABLED")
        else
            if grip then grip._resizeTrace = nil end
            target._moveTrace = nil
            listener:UnregisterEvent("GLOBAL_MOUSE_UP")
            listener:UnregisterEvent("PLAYER_REGEN_DISABLED")
            listener:UnregisterEvent("PLAYER_REGEN_ENABLED")
        end
    end
    local function setEnabled(value)
        if (enabled == true) == value then return false end
        enabled = value
        updateActive()
        if enabled then
            lastLeft, lastTop = nil, nil
            record("trace.enabled")
        end
        return true
    end
    local function subscribe(callback, filter)
        local subscriber = { callback = callback, filter = filter }
        subscribers[#subscribers + 1] = subscriber
        updateActive()
        return function()
            if not subscriber.callback then return false end
            subscriber.callback, subscriber.filter = nil, nil
            for index, item in ipairs(subscribers) do
                if item == subscriber then table.remove(subscribers, index); break end
            end
            updateActive()
            return true
        end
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
    return setEnabled, getLog, clear, subscribe
end

function lib.InstallWindowDiagnostics(frame)
    local setEnabled, getLog, clear, subscribe
    local function ensureTrace()
        if not setEnabled then setEnabled, getLog, clear, subscribe = createTrace(frame) end
    end
    function frame.SubscribeWindowDiagnostics(_, callback, filter)
        if not accessible(callback) or type(callback) ~= "function" or not accessible(filter)
            or (filter ~= nil and type(filter) ~= "function") then return nil end
        ensureTrace()
        return subscribe(callback, filter)
    end
    function frame.SetDiagnosticsEnabled(_, enabled)
        if issecretvalue(enabled) then return false end
        enabled = enabled == true
        if not setEnabled and not enabled then return false end
        ensureTrace()
        return setEnabled(enabled)
    end
    function frame.GetDiagnosticLog()
        return getLog and getLog() or ""
    end
    function frame.ClearDiagnosticLog()
        if clear then clear() end
    end
end
