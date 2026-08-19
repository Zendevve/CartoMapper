--[[--------------------------------------------------------------------------------------------
Coords.lua
Coordinate display for the World Map.
Shows real-time Player and Cursor coordinates, speed (yd/s), and active waypoint ETA.
--------------------------------------------------------------------------------------------]]--

local Coords = {}
CartoMapper.modules["coords"] = Coords
Coords.liveToggle = true

Coords.defaults = {
    coords = true,
    coordsSpeed = true,
    coordsAccuracy = 1,
}

local coordstext

local function MouseXY()
    if not WorldMapDetailFrame or not WorldMapDetailFrame:IsShown() then return nil, nil end
    local left, top = WorldMapDetailFrame:GetLeft(), WorldMapDetailFrame:GetTop()
    local width, height = WorldMapDetailFrame:GetWidth(), WorldMapDetailFrame:GetHeight()
    local scale = WorldMapDetailFrame:GetEffectiveScale()

    if not left or not top or not width or not height or not scale or width <= 0 or height <= 0 then
        return nil, nil
    end

    local x, y = GetCursorPosition()
    local cx = (x / scale - left) / width
    local cy = (top - y / scale) / height

    if cx < 0 or cx > 1 or cy < 0 or cy > 1 then
        return nil, nil
    end

    if WorldMapScrollFrame and WorldMapScrollFrame:IsShown() and not WorldMapScrollFrame:IsMouseOver() then
        return nil, nil
    end

    return cx, cy
end

local function OnUpdate(self, elapsed)
    local cx, cy = MouseXY()
    local px, py = GetPlayerMapPosition("player")
    local acc = CartoMapper.DB.GetOpt("coordsAccuracy") or 1

    local pStr, cStr
    if px and px > 0 and py and py > 0 then
        pStr = string.format("Player: %." .. acc .. "f, %." .. acc .. "f", px * 100, py * 100)
    end
    if cx then
        cStr = string.format("Cursor: %." .. acc .. "f, %." .. acc .. "f", cx * 100, cy * 100)
    end

    local suffix = ""
    if CartoMapper.DB.GetOpt("coordsSpeed") then
        local currentSpeed = GetUnitSpeed("player") or 0
        if currentSpeed > 0.5 then
            suffix = string.format("   |cff00ffb0%.1f yd/s|r", currentSpeed)

            local waypoints = CartoMapper.modules["waypoints"]
            local active = waypoints and waypoints.GetActive and waypoints.GetActive()
            if active and px and px > 0 and py and py > 0 then
                local dist = nil
                if waypoints.GetDistanceInYards then
                    dist = waypoints.GetDistanceInYards(px, py, active.x / 100, active.y / 100)
                else
                    local dx = (active.x / 100 - px) * 2500
                    local dy = (active.y / 100 - py) * 1666
                    dist = math.sqrt(dx * dx + dy * dy)
                end

                if dist and dist > 5 then
                    local eta = math.floor(dist / currentSpeed)
                    if eta > 3600 then
                        suffix = suffix .. string.format("   |cffffd700ETA %d:%02d:%02d|r", eta / 3600, (eta % 3600) / 60, eta % 60)
                    elseif eta >= 0 then
                        suffix = suffix .. string.format("   |cffffd700ETA %d:%02d|r", eta / 60, eta % 60)
                    end
                end
            end
        end
    end

    if pStr and cStr then
        coordstext:SetText(pStr .. "   " .. cStr .. suffix)
    elseif pStr then
        coordstext:SetText(pStr .. suffix)
    elseif cStr then
        coordstext:SetText(cStr)
    else
        coordstext:SetText("")
    end
end

local function UpdatePosition()
    if not coordstext then return end
    local display = _G["CartoMapper_CoordsFrame"]
    if not display then return end

    display:ClearAllPoints()
    if WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE then
        display:SetPoint("BOTTOM", WorldMapPositioningGuide or WorldMapFrame, "BOTTOM", 0, -2)
    else
        display:SetPoint("BOTTOM", WorldMapPositioningGuide or WorldMapFrame, "BOTTOM", 0, 10)
    end
    display:SetFrameLevel((WorldMapFrame:GetFrameLevel() or 1) + 15)

    coordstext:ClearAllPoints()
    coordstext:SetPoint("CENTER", display, "CENTER", 0, 0)
end

function Coords.Enable()
    Coords.enabled = true

    local display = _G["CartoMapper_CoordsFrame"]
    if not display then
        display = CreateFrame("Frame", "CartoMapper_CoordsFrame", WorldMapFrame)
        display:SetSize(450, 20)
        display:SetFrameLevel((WorldMapFrame:GetFrameLevel() or 1) + 15)
    end

    if not coordstext then
        coordstext = display:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        coordstext:SetShadowColor(0, 0, 0, 1)
        coordstext:SetShadowOffset(1, -1)
    end

    UpdatePosition()
    display:SetScript("OnUpdate", OnUpdate)
    display:Show()

    if not Coords.hookedSize then
        hooksecurefunc("WorldMapFrame_SetFullMapView", UpdatePosition)
        hooksecurefunc("WorldMapFrame_SetQuestMapView", UpdatePosition)
        hooksecurefunc("WorldMap_ToggleSizeDown", UpdatePosition)
        hooksecurefunc("WorldMap_ToggleSizeUp", UpdatePosition)
        Coords.hookedSize = true
    end
end

function Coords.Disable()
    Coords.enabled = false
    local frame = _G["CartoMapper_CoordsFrame"]
    if frame then
        frame:SetScript("OnUpdate", nil)
        frame:Hide()
    end
end
