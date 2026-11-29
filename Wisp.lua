local ADDON_NAME, addonTable = ...

local combatWisps, pool = {}, {}
local controller = CreateFrame("Frame")
local mainWisp
local mainWispState = { x = nil, y = nil, targetX = nil, targetY = nil, wait = 0, returnTimer = 0, circlingObject = nil, circleAngle = 0 }
local ready = false

local function CreateWisp()
    local model = CreateFrame("PlayerModel", nil, UIParent)
    model:SetFrameStrata("HIGH")
    model:SetClipsChildren(false)
    model:EnableMouse(false)
    if model.SetParticlesEnabled then model:SetParticlesEnabled(true) end
    if model.SetKeepModelOnHide then model:SetKeepModelOnHide(true) end
    if model.SetFogOfWar then model:SetFogOfWar(false) end
    model:Hide()
    return model
end

local function ShowWisp(model, size)
    if model.tbfSize ~= size then
        model:SetSize(size, size)
        model.tbfSize = size
    end
    if not model:IsShown() then model:Show() end
    if not model.tbfLoaded then
        model:SetDisplayInfo(10045)
        model:SetCamDistanceScale(1.5)
        model.tbfLoaded = true
    end
end

local function HideWisp(model)
    if not model then return end
    model:Hide()
    if model.tbfLoaded then
        model:ClearModel()
        model.tbfLoaded = nil
    end
end

local function IsCombat()
    return UnitAffectingCombat("player") or InCombatLockdown()
end

function addonTable.ReleaseCombatWisp(widget)
    local model = combatWisps[widget]
    if not model then return end
    HideWisp(model)
    model:ClearAllPoints()
    combatWisps[widget] = nil
    pool[#pool + 1] = model
end

function addonTable.UpdateCombatWispLevel(widget)
    local model = combatWisps[widget]
    if model then model:SetFrameLevel(widget:GetFrameLevel() + 1) end
end

function addonTable.UpdateCombatWisp(widget, preview)
    local db = addonTable.GetDB()
    widget.tbfWispPreview = preview
    addonTable.ReleaseCombatWisp(widget)
end

local function ReadPosition(frame, wispSize)
    if not frame or not frame.IsVisible or not frame:IsVisible()
        or (frame.IsForbidden and frame:IsForbidden()) then return end
    local x, y = frame:GetCenter()
    local height = frame:GetHeight()
    local scale = frame:GetEffectiveScale()
    local uiScale = UIParent:GetEffectiveScale()
    local screenHeight = UIParent:GetHeight()
    if issecretvalue and (issecretvalue(x) or issecretvalue(y) or issecretvalue(height)
        or issecretvalue(scale) or issecretvalue(uiScale) or issecretvalue(screenHeight)) then return end
    if type(x) ~= "number" or type(y) ~= "number" or type(scale) ~= "number"
        or type(height) ~= "number" or type(screenHeight) ~= "number"
        or type(uiScale) ~= "number" or uiScale <= 0 then return end
    local centerY = y * scale / uiScale
    local offset = height * scale / uiScale / 2 + wispSize / 2
    local perchY = centerY + offset
    if perchY + wispSize / 2 > screenHeight then perchY = centerY - offset end
    return x * scale / uiScale, perchY
end

local detectedNearbyObjects = {}  -- Track objects found in the area
local lastObjectScanTime = 0
local objectScanInterval = 0.5  -- Scan every half second

local function ScanForNearbyObjects()
    -- Clear old detections
    detectedNearbyObjects = {}
    
    -- Try GameTooltip first (if currently hovering)
    if GameTooltipTextLeft1 then
        local tooltipText = GameTooltipTextLeft1:GetText()
        -- Check if it's a secret value - if so, skip
        if tooltipText and not (issecretvalue and issecretvalue(tooltipText)) then
            tooltipText = tostring(tooltipText):lower()
            
            local resourceKeywords = {
                "herb", "ore", "vein", "deposit", "flower", "node", "plant",
                "mining", "herbalism", "skinning", "fish", "treasure",
                "quest", "objective", "interact", "clickable", "gather", "rich"
            }
            
            for _, keyword in ipairs(resourceKeywords) do
                if string.find(tooltipText, keyword) then
                    table.insert(detectedNearbyObjects, {
                        x = UIParent:GetWidth() / 2,
                        y = UIParent:GetHeight() / 2,
                        name = tooltipText
                    })
                    break
                end
            end
        end
    end
    
    -- Try minimap scanning for tracked resources
    if Minimap and Minimap.GetWidth and C_TooltipInfo and C_TooltipInfo.GetMinimapMouseover then
        local minimapWidth = Minimap:GetWidth()
        local minimapHeight = Minimap:GetHeight()
        local step = 8  -- Check every 8 pixels on minimap
        local scale = Minimap:GetEffectiveScale()
        local left = Minimap:GetLeft()
        local bottom = Minimap:GetBottom()
        
        local resourceKeywords = {
            "herb", "ore", "vein", "deposit", "flower", "node", "plant",
            "mining", "herbalism", "skinning", "fish", "treasure",
            "quest", "objective", "interact", "clickable", "gather", "rich"
        }
        
        for x = 0, minimapWidth, step do
            for y = 0, minimapHeight, step do
                Minimap:UpdateMouseoverAtPoint((left + x) * scale, (bottom + y) * scale)
                
                local tooltipData = C_TooltipInfo.GetMinimapMouseover()
                if tooltipData and tooltipData.lines then
                    for _, line in ipairs(tooltipData.lines) do
                        if line.leftText and not (issecretvalue and issecretvalue(line.leftText)) then
                            local text = tostring(line.leftText):lower()
                            for _, keyword in ipairs(resourceKeywords) do
                                if string.find(text, keyword) then
                                    local screenX = left + x
                                    local screenY = bottom + y
                                    table.insert(detectedNearbyObjects, {
                                        x = screenX,
                                        y = screenY,
                                        name = text
                                    })
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

local function FindSkinnableObject()
    if #detectedNearbyObjects > 0 then
        -- Return closest detected object
        local closestObject = detectedNearbyObjects[1]
        local closestDistance = 999999
        
        local centerX = UIParent:GetWidth() / 2
        local centerY = UIParent:GetHeight() / 2
        
        for _, obj in ipairs(detectedNearbyObjects) do
            local dx = centerX - obj.x
            local dy = centerY - obj.y
            local distance = math.sqrt(dx * dx + dy * dy)
            if distance < closestDistance then
                closestDistance = distance
                closestObject = obj
            end
        end
        
        return closestObject
    end
    
    return nil
end

local function UpdateMainWisp(elapsed, db)
    if not db.wispAnimation then
        HideWisp(mainWisp)
        mainWispState.x, mainWispState.y, mainWispState.targetX, mainWispState.targetY = nil, nil, nil, nil
        mainWispState.wait = 0
        mainWispState.returnTimer = 0
        return
    end
    
    if not mainWisp then
        mainWisp = CreateWisp()
        mainWisp:SetFrameLevel(150)
        mainWispState.x = UIParent:GetWidth() / 2
        mainWispState.y = UIParent:GetHeight() / 2
    end
    
    -- Periodically scan for nearby objects
    lastObjectScanTime = lastObjectScanTime + elapsed
    if lastObjectScanTime >= objectScanInterval then
        ScanForNearbyObjects()
        lastObjectScanTime = 0
    end
    
    if not IsCombat() then
        local screenWidth = UIParent:GetWidth()
        local screenHeight = UIParent:GetHeight()
        local margin = 100
        
        local skinnableObject = FindSkinnableObject()
        
        if skinnableObject and not mainWispState.circlingObject then
            mainWispState.circlingObject = skinnableObject
            mainWispState.circleAngle = 0
        elseif not skinnableObject then
            mainWispState.circlingObject = nil
        end
        
        if mainWispState.circlingObject then
            mainWispState.circleAngle = mainWispState.circleAngle + (db.wispRoamSpeed or 100) * elapsed * 0.01
            local circleRadius = 100
            local objectX = mainWispState.circlingObject.x
            local objectY = mainWispState.circlingObject.y
            mainWispState.x = objectX + math.cos(mainWispState.circleAngle) * circleRadius
            mainWispState.y = objectY + math.sin(mainWispState.circleAngle) * circleRadius
        else
            if not mainWispState.targetX then
                mainWispState.targetX = math.random(margin, screenWidth - margin)
                mainWispState.targetY = math.random(margin, screenHeight - margin)
                mainWispState.pathTime = 0
                mainWispState.pathDuration = 5
            end
            
            if mainWispState.wait > 0 then
                mainWispState.wait = math.max(0, mainWispState.wait - elapsed)
            else
                mainWispState.pathTime = (mainWispState.pathTime or 0) + elapsed
                local progress = math.min(1, mainWispState.pathTime / mainWispState.pathDuration)
                
                if progress >= 1 then
                    mainWispState.x, mainWispState.y = mainWispState.targetX, mainWispState.targetY
                    mainWispState.targetX, mainWispState.targetY = nil, nil
                    mainWispState.wait = db.wispRoamPause or 2
                else
                    local startX, startY = mainWispState.x, mainWispState.y
                    local dx = mainWispState.targetX - startX
                    local dy = mainWispState.targetY - startY
                    
                    local easeProgress = progress * progress * (3 - 2 * progress)
                    local waveOffset = math.sin(progress * math.pi * 3) * 50
                    
                    mainWispState.x = startX + dx * easeProgress + waveOffset * 0.5
                    mainWispState.y = startY + dy * easeProgress + math.sin(progress * math.pi * 2) * 30
                    
                    -- Clamp to screen bounds during roaming
                    local wispSize = (db.wispRoamSize or 24)
                    mainWispState.x = math.max(wispSize / 2, math.min(screenWidth - wispSize / 2, mainWispState.x))
                    mainWispState.y = math.max(wispSize / 2, math.min(screenHeight - wispSize / 2, mainWispState.y))
                end
            end
        end
        
        mainWisp:ClearAllPoints()
        mainWisp:SetPoint("CENTER", UIParent, "BOTTOMLEFT", mainWispState.x, mainWispState.y)
        
        local depthFactor = mainWispState.y / screenHeight
        local baseSize = (db.wispRoamSize or 24)
        local depthSize = baseSize * (0.6 + depthFactor * 0.8)
        ShowWisp(mainWisp, depthSize)
    else
        -- In combat: clear ground object circling and move to threat widget
        mainWispState.circlingObject = nil
        mainWispState.circleAngle = 0
        
        if not db.wispCombatEnabled then
            HideWisp(mainWisp)
            return
        end
        
        local activeWidgets = addonTable.activeWidgets or {}
        local targetThreat = nil
        local targetWidget = nil
        
        -- Determine if player is tank
        local isPlayerTank = false
        if addonTable.IsPlayerTank then
            isPlayerTank = addonTable.IsPlayerTank()
        end
        
        for unit, widget in pairs(activeWidgets) do
            if widget and widget:IsVisible() then
                local threat = widget.currentThreatDisplayValue or 0
                
                if targetThreat == nil then
                    targetThreat = threat
                    targetWidget = widget
                else
                    -- Tanks focus on lowest threat (mob losing threat)
                    -- Non-tanks focus on highest threat (mob pulling threat)
                    if isPlayerTank then
                        if threat < targetThreat then
                            targetThreat = threat
                            targetWidget = widget
                        end
                    else
                        if threat > targetThreat then
                            targetThreat = threat
                            targetWidget = widget
                        end
                    end
                end
            end
        end
        
        if targetWidget then
            local combatSize = (db.wispCombatSize or 250) * 1.5
            mainWisp:ClearAllPoints()
            -- Position wisp next to the target threat widget
            mainWisp:SetPoint("CENTER", targetWidget, "CENTER", 60, 0)
            ShowWisp(mainWisp, combatSize)
        else
            HideWisp(mainWisp)
        end
    end
end

function addonTable.RefreshWisps()
    if not ready or not addonTable.GetDB then return end
    local db = addonTable.GetDB()
    for widget in pairs(combatWisps) do
        addonTable.ReleaseCombatWisp(widget)
    end
    if TTP_RefreshAllNameplates then TTP_RefreshAllNameplates() end
end

controller:RegisterEvent("PLAYER_LOGIN")
controller:RegisterEvent("ADDON_LOADED")
controller:RegisterEvent("PLAYER_REGEN_DISABLED")
controller:RegisterEvent("PLAYER_REGEN_ENABLED")
controller:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        for _, model in ipairs(pool) do
            HideWisp(model)
        end
        for widget in pairs(combatWisps) do
            addonTable.ReleaseCombatWisp(widget)
        end
    elseif event == "PLAYER_LOGIN" then 
        ready = true
        for _, model in ipairs(pool) do
            HideWisp(model)
        end
        for widget in pairs(combatWisps) do
            addonTable.ReleaseCombatWisp(widget)
        end
    end
    addonTable.RefreshWisps()
end)
controller:SetScript("OnUpdate", function(_, elapsed)
    if ready and addonTable.GetDB then
        local db = addonTable.GetDB()
        UpdateMainWisp(elapsed, db)
        local time = GetTime()
        for _, model in ipairs(pool) do
            if model:IsShown() then
                model:SetRotation(time * 2)
            end
        end
        for _, model in pairs(combatWisps) do
            if model and model:IsShown() then
                model:SetRotation(time * 2)
            end
        end
        if mainWisp and mainWisp:IsShown() then
            mainWisp:SetRotation(time * 2)
        end
    end
end)
