local ADDON_NAME, addonTable = ...

-- Slimmed down to a single global default configuration size profile
addonTable.FrameSize = 300

function addonTable.SetSignalWidgetScale(frame, scale)
    frame:SetScale(scale)
end

-- ===========================================================================
-- DUAL-CHANNEL TEXTURE WIDGET MANAGER (V10.0.0 - MASK LOCK BYPASS)
-- ===========================================================================
function addonTable.CreateNewSignalWidget()
    local widgetPool = addonTable.widgetPool
    
    if #widgetPool > 0 then
        local frame = table.remove(widgetPool)
        addonTable.SetSignalWidgetScale(frame, addonTable.GetDB().widgetScale or 1.0)
        return frame
    end
    
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(addonTable.FrameSize, addonTable.FrameSize)
    frame:SetFrameStrata("HIGH")
    frame:SetClipsChildren(false)

    addonTable.SetSignalWidgetScale(frame, addonTable.GetDB().widgetScale or 1.0)

    -- THE PERCENTAGE TEXT LAYER
    frame.textLayer = CreateFrame("Frame", nil, frame)
    frame.textLayer:SetAllPoints(frame)
    frame.textLayer:SetFrameLevel(frame:GetFrameLevel() + 2)
    frame.text = frame.textLayer:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge", 7)
    frame.text:SetPoint("CENTER", frame, "CENTER", 0, 0)
    frame.text:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    frame.text:SetTextColor(1, 1, 1)
    
    return frame
end

function addonTable.RecycleSignalWidget(frame)
    frame:Hide() 
    frame:ClearAllPoints() 
    frame.unit = nil
    frame.currentThreatDisplayValue = nil
    if addonTable.ReleaseCombatWisp then addonTable.ReleaseCombatWisp(frame) end
    table.insert(addonTable.widgetPool, frame)
end
