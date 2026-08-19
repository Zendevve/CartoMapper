--[[--------------------------------------------------------------------------------------------
BattleMap.lua
Battlefield Minimap customization (Shift+M).
Handles sizing, opacity, dragging/unlocking, and pin scaling for WotLK.
--------------------------------------------------------------------------------------------]]--

local BattleMap = CreateFrame("Frame")
CartoMapper.modules["battleMap"] = BattleMap
BattleMap.liveToggle = true

-- Owned here rather than in Config.lua so these get registered (and filled into the
-- saved-variables file) during the normal DB.Initialize() pass like every other module's
-- options, instead of being patched in late, after Initialize has already run.
BattleMap.defaults = {
    unlockBattlefield = false,
    battleCenterOnPlayer = false,
    battleGroupIconSize = 12,
    battlePlayerArrowSize = 12,
    battleMapSize = 300,
    battleMapOpacity = 1.0,
    battleMaxZoom = 2.0,
}

local DB = CartoMapper.DB

local function ApplyBattleMapSettings()
    if not BattlefieldMinimap then return end
    
    local state = DB.GetOpt("battleMap")
    
    -- Toggle default border/corner chrome visibility
    if state then
        if BattlefieldMinimapCorner then BattlefieldMinimapCorner:Hide() end
        if BattlefieldMinimapBackground then BattlefieldMinimapBackground:Hide() end
        if BattlefieldMinimapCloseButton then BattlefieldMinimapCloseButton:Hide() end
        if BattlefieldMinimapTab then BattlefieldMinimapTab:Hide() end
    else
        if BattlefieldMinimapCorner then BattlefieldMinimapCorner:Show() end
        if BattlefieldMinimapBackground then BattlefieldMinimapBackground:Show() end
        if BattlefieldMinimapCloseButton then BattlefieldMinimapCloseButton:Show() end
        if BattlefieldMinimapTab then BattlefieldMinimapTab:Show() end
    end

    -- Ensure terrain tiles 1..12 are always shown so the map is visible
    for i = 1, 12 do
        local tex = _G["BattlefieldMinimap" .. i]
        if tex then
            tex:Show()
        end
    end

    if not state then
        -- Restore default dimensions/movability
        BattlefieldMinimap:SetScale(1.0)
        BattlefieldMinimap:SetAlpha(1.0)
        BattlefieldMinimap:SetMovable(false)
        BattlefieldMinimap:EnableMouse(false)
        return
    end

    -- Size (Scale)
    local width = DB.GetOpt("battleMapSize") or 300
    local scale = width / 224 -- 224 is default BattlefieldMinimap width
    BattlefieldMinimap:SetScale(scale)

    -- Opacity
    local opacity = DB.GetOpt("battleMapOpacity") or 1.0
    BattlefieldMinimap:SetAlpha(opacity)

    -- Unlock / Movable
    local unlocked = DB.GetOpt("unlockBattlefield")
    BattlefieldMinimap:SetMovable(unlocked)
    BattlefieldMinimap:EnableMouse(unlocked)

    if unlocked then
        BattlefieldMinimap:RegisterForDrag("LeftButton")
        BattlefieldMinimap:SetScript("OnDragStart", function(self)
            self:StartMoving()
        end)
        BattlefieldMinimap:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local point, relativeTo, relativePoint, xOfs, yOfs = self:GetPoint()
            DB.SetOpt("battleMapA", point)
            DB.SetOpt("battleMapR", relativePoint)
            DB.SetOpt("battleMapX", xOfs)
            DB.SetOpt("battleMapY", yOfs)
        end)
    else
        BattlefieldMinimap:RegisterForDrag()
        BattlefieldMinimap:SetScript("OnDragStart", nil)
        BattlefieldMinimap:SetScript("OnDragStop", nil)
    end

    -- Position restore
    local a = DB.GetOpt("battleMapA")
    local r = DB.GetOpt("battleMapR")
    local x = DB.GetOpt("battleMapX")
    local y = DB.GetOpt("battleMapY")
    if a and r and x and y then
        BattlefieldMinimap:ClearAllPoints()
        BattlefieldMinimap:SetPoint(a, UIParent, r, x, y)
    end

    -- Rescale Pins
    local pSize = DB.GetOpt("battlePlayerArrowSize") or 12
    local gSize = DB.GetOpt("battleGroupIconSize") or 12
    
    local arrowScale = pSize / 16
    local groupScale = gSize / 16

    if BattlefieldMinimapPlayer then
        BattlefieldMinimapPlayer:SetScale(arrowScale)
    end

    for i = 1, 4 do
        local f = _G["BattlefieldMinimapParty" .. i]
        if f then f:SetScale(groupScale) end
    end

    for i = 1, 40 do
        local f = _G["BattlefieldMinimapRaid" .. i]
        if f then f:SetScale(groupScale) end
    end
end

local function SetupMap()
    if not BattlefieldMinimap then return end

    ApplyBattleMapSettings()

    -- Hook BattlefieldMinimap_Update to maintain settings and pin scales
    if not BattleMap.hookedUpdate then
        hooksecurefunc("BattlefieldMinimap_Update", function()
            if not DB.GetOpt("battleMap") then return end
            ApplyBattleMapSettings()
        end)
        BattleMap.hookedUpdate = true
    end
end

function BattleMap.Enable()
    BattleMap.enabled = true
    if not IsAddOnLoaded("Blizzard_BattlefieldMinimap") then
        BattleMap:RegisterEvent("ADDON_LOADED")
        BattleMap:SetScript("OnEvent", function(self, event, addon)
            if addon == "Blizzard_BattlefieldMinimap" then
                if not BattleMap.enabled then return end
                SetupMap()
                self:UnregisterEvent("ADDON_LOADED")
            end
        end)
    else
        SetupMap()
    end
end

function BattleMap.Disable()
    BattleMap.enabled = false
    if BattleMap:IsEventRegistered("ADDON_LOADED") then
        BattleMap:UnregisterEvent("ADDON_LOADED")
    end
    ApplyBattleMapSettings()
end

function CartoMapper.UpdateBattleMap()
    ApplyBattleMapSettings()
end
