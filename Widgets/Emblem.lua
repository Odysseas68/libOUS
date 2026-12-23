local _, addon = ...
local lib = addon.libOUS
if not lib then return end

function lib.contextMethods:CreateEmblem(parent, options)
    options = options or {}
    local path = self:ResolveMedia("emblem", options.texture)
    if not path then return nil end

    local theme = self:GetTheme()
    local default = lib:GetTheme()
    local size = options.size or (theme.window and theme.window.emblemSize) or default.window.emblemSize
    local duration = options.duration or (theme.emblem and theme.emblem.duration) or default.emblem.duration
    assert(type(size) == "number" and size > 0 and size < math.huge, "Emblem size must be positive and finite")
    assert(type(duration) == "number" and duration >= 0 and duration < math.huge,
        "Emblem duration must be non-negative and finite")

    local frame = CreateFrame("Frame", nil, parent or UIParent)
    frame:SetSize(size, size)
    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetPoint("CENTER", frame, "CENTER")
    texture:SetSize(size, size)
    texture:SetTexture(path)
    frame.texture = texture
    local elapsed, hovered, mirrored = nil, false, false
    local edgeWidth = math.min(1, size)
    local projection = 1
    local function drawFace()
        local width = size * math.abs(projection)
        texture:SetWidth(math.max(edgeWidth, width))
        texture:SetAlpha(math.min(1, width / edgeWidth))
    end
    frame:SetScript("OnSizeChanged", function(_, width, height)
        size = math.max(0.01, math.min(width, height))
        edgeWidth = math.min(1, size)
        texture:SetHeight(size)
        drawFace()
    end)
    if options.animate == false or duration == 0 then return frame end

    -- Standalone emblems observe hover only. A window can register this frame as a drag handle.
    frame:SetMouseClickEnabled(false)
    frame:SetMouseMotionEnabled(true)
    frame:SetPropagateMouseMotion(true)

    local function stop()
        frame:SetScript("OnUpdate", nil)
        elapsed, mirrored, projection = nil, false, 1
        texture:SetTexCoord(0, 1, 0, 1)
        drawFace()
    end

    local function advance(_, delta)
        elapsed = elapsed + delta
        if elapsed >= duration then
            stop()
            return
        end

        local progress = elapsed / duration
        local eased = progress * progress * (3 - 2 * progress)
        projection = math.cos(2 * math.pi * eased)
        local flipped = projection < 0
        if flipped ~= mirrored then
            mirrored = flipped
            if flipped then
                texture:SetTexCoord(1, 0, 0, 1)
            else
                texture:SetTexCoord(0, 1, 0, 1)
            end
        end

        -- Fade only the subpixel edge so the mirror change is imperceptible.
        drawFace()
    end

    frame:SetScript("OnEnter", function()
        if hovered then return end
        hovered = true
        if elapsed then return end
        elapsed = 0
        frame:SetScript("OnUpdate", advance)
    end)
    frame:SetScript("OnLeave", function() hovered = false end)
    frame:SetScript("OnHide", function()
        hovered = false
        if elapsed then stop() end
    end)

    return frame
end
