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
local objectScanInterval = 0.25
local objectVisitDuration = 8
local objectVisitCooldown = 5
local objectVisitTime, objectCooldown = 0, 0
local anchorMaxUnreadable = 4

local NODE_RANGE_YARDS = 100

local function GetProfessionMasterServices()
    local pm = _G.professionMaster
    if type(pm) ~= "table" or not pm.GetService then return end
    local ok, skills, maps = pcall(function() return pm:GetService("skills"), pm:GetService("map") end)
    if ok and skills and maps and skills.nodePositions and maps.GetZonesOfMap then return skills, maps end
end

local nodeStatus = "not scanned yet"

-- Nearest node ProfessionMaster's live scan reports, as yards north and west of the player
local function FindNearestLiveNode(maxSquared)
    local pm = _G.professionMaster
    if type(pm) ~= "table" or not pm.GetService then return end
    local ok, scanService = pcall(pm.GetService, pm, "minimap-scan")
    if not ok or type(scanService) ~= "table" or type(scanService.nodes) ~= "table" or #scanService.nodes == 0 then return end
    local ok2, view = pcall(scanService.ReadView, scanService, {})
    if not ok2 or not view then return end
    local bestNorth, bestWest, bestSquared
    for _, node in ipairs(scanService.nodes) do
        if node.instance == view.instance and node.worldX and node.worldY then
            local north, west = node.worldX - view.x, node.worldY - view.y
            local squared = north * north + west * west
            if squared < maxSquared and (not bestSquared or squared < bestSquared) then
                bestSquared, bestNorth, bestWest = squared, north, west
            end
        end
    end
    return bestSquared, bestNorth, bestWest
end

local objectPlate, objectUnit, objectGuid
local ignoredObjectPlate, ignoredObjectGuid
local objectPlateLost = false
local function FindNearestKnownNode()
    local maxSquared = NODE_RANGE_YARDS * NODE_RANGE_YARDS
    local bestSquared, bestNorth, bestWest = FindNearestLiveNode(maxSquared)
    if not bestSquared then
        nodeStatus = "no live tracked nodes nearby"
        return
    end

    local facing = GetPlayerFacing and GetPlayerFacing()
    if type(facing) ~= "number" or (issecretvalue and issecretvalue(facing)) then facing = 0 end
    local atan2 = math.atan2 or math.atan
    local relative = atan2(-bestWest, bestNorth) + facing
    local distance = math.sqrt(bestSquared)

    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    local x, y = width / 2, height * 0.35
    if distance > 8 then
        local reach = math.min(1, distance / 60) * height * 0.35
        x = width / 2 + math.sin(relative) * reach * 1.3
        y = height * 0.45 + math.cos(relative) * reach
    end
    x = math.max(80, math.min(width - 80, x))
    y = math.max(80, math.min(height - 80, y))
    nodeStatus = string.format("nearest live node %.0f yards, wisp target at %.0f,%.0f", distance, x, y)
    return { x = x, y = y, name = "node" }
end

function addonTable.PrintWispDebug()
    local db = addonTable.GetDB and addonTable.GetDB() or {}
    print("TBF wisp: animation=" .. tostring(db.wispAnimation) .. ", combat=" .. tostring(IsCombat())
        .. ", tank override=" .. tostring(db.forceTankMode == true)
        .. ", tank detected=" .. tostring(addonTable.IsPlayerTank and addonTable.IsPlayerTank() or false)
        .. ", target=" .. tostring(mainWispState.combatTarget)
        .. ", PM=" .. tostring(GetProfessionMasterServices() ~= nil))
    print("TBF wisp: " .. nodeStatus .. ", object plate=" .. tostring(objectPlate ~= nil))
    print("TBF wisp: detected=" .. #detectedNearbyObjects .. ", circling=" .. tostring(mainWispState.circlingObject ~= nil)
        .. ", shown=" .. tostring(mainWisp and mainWisp:IsShown() or false))
end

local function IsSkinningText(text)
    if issecretvalue and issecretvalue(text) then return false end
    return type(text) == "string" and not (issecretvalue and issecretvalue(UNIT_SKINNABLE_LEATHER))
        and type(UNIT_SKINNABLE_LEATHER) == "string"
        and text == UNIT_SKINNABLE_LEATHER
end

local function IsDeadUnit(unit)
    if not UnitIsDead then return false end
    local dead = UnitIsDead(unit)
    return not (issecretvalue and issecretvalue(dead)) and not not dead
end

local function IsSkinnableUnit(unit)
    if not IsDeadUnit(unit) or not (C_TooltipInfo and C_TooltipInfo.GetUnit) then return false end
    local data = C_TooltipInfo.GetUnit(unit)
    if not data or not data.lines then return false end
    for _, line in ipairs(data.lines) do
        if IsSkinningText(line.leftText) then return true end
    end
    return false
end

local function FindObjectPlate()
    if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return end
    if ignoredObjectPlate and not ignoredObjectPlate:IsShown() then
        ignoredObjectPlate, ignoredObjectGuid = nil, nil
    end

    local function GetObjectPlate(unit)
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if not plate or not plate:IsShown() then return end
        local isObject = UnitIsGameObject and UnitIsGameObject(unit)
        if issecretvalue and issecretvalue(isObject) then return end
        if not isObject and not IsSkinnableUnit(unit) then return end
        local guid = UnitGUID and UnitGUID(unit)
        if issecretvalue and issecretvalue(guid) then guid = nil end
        if plate == ignoredObjectPlate then
            if not ignoredObjectGuid or not guid or ignoredObjectGuid == guid then return end
            ignoredObjectPlate, ignoredObjectGuid = nil, nil
        end
        return plate, unit, guid
    end

    if objectVisitTime > 0 and objectPlate and objectUnit then
        local plate, unit, guid = GetObjectPlate(objectUnit)
        if plate == objectPlate and (not objectGuid or not guid or objectGuid == guid) then
            return plate, unit, guid or objectGuid
        end
        return nil, nil, nil, true
    end

    for index = 1, 40 do
        local plate, unit, guid = GetObjectPlate("nameplate" .. index)
        if plate then return plate, unit, guid end
    end
end

local plateProbe
-- Player facing cannot project a plate accurately when the camera turns independently.
local function GetPlateScreenPosition(plate)
    plateProbe = plateProbe or CreateFrame("Frame", nil, UIParent)
    plateProbe:SetSize(1, 1)
    plateProbe:ClearAllPoints()
    plateProbe:SetPoint("CENTER", plate, "BOTTOM", 0, 0)
    local ok, x, y = pcall(plateProbe.GetCenter, plateProbe)
    if not ok then return end
    if issecretvalue and (issecretvalue(x) or issecretvalue(y)) then return end
    local scale, uiScale = plateProbe:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if issecretvalue and (issecretvalue(scale) or issecretvalue(uiScale)) then return end
    if type(x) ~= "number" or type(y) ~= "number" or type(scale) ~= "number"
        or type(uiScale) ~= "number" or uiScale <= 0 then return end
    return x * scale / uiScale, y * scale / uiScale
end

local function MatchesResourceWord(text)
    for _, keyword in ipairs({ "herb", "ore", "vein", "deposit", "flower", "plant", "mining", "herbalism", "treasure", "quest" }) do
        if string.find(text, "%f[%a]" .. keyword .. "%f[%A]") then return true end
    end
end

local function ScanForNearbyObjects()
    detectedNearbyObjects = {}
    objectPlate, objectUnit, objectGuid, objectPlateLost = FindObjectPlate()

    -- Corpse nameplates can disappear on death; a hovered skinnable corpse has a tooltip instead.
    if GameTooltip and GameTooltip:IsShown() and GameTooltipTextLeft1 then
        local tooltipText = GameTooltipTextLeft1:GetText()
        local isResource = not (issecretvalue and issecretvalue(tooltipText))
            and type(tooltipText) == "string" and MatchesResourceWord(tooltipText:lower())
        local isSkinnable = false
        if IsDeadUnit("mouseover") and GameTooltip.NumLines then
            for index = 2, GameTooltip:NumLines() do
                local line = _G["GameTooltipTextLeft" .. index]
                if line and IsSkinningText(line:GetText()) then
                    isSkinnable = true
                    break
                end
            end
        end
        if isResource or isSkinnable then
            local cursorX, cursorY = GetCursorPosition()
            local uiScale = UIParent:GetEffectiveScale()
            table.insert(detectedNearbyObjects, { x = cursorX / uiScale, y = cursorY / uiScale, name = tooltipText })
        end
    end

    local node = nil
    local ok, result = pcall(FindNearestKnownNode)
    if ok then node = result else nodeStatus = "error: " .. tostring(result) end
    if node then table.insert(detectedNearbyObjects, node) end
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

local function IsBetterThreatTarget(candidate, current, isPlayerTank)
    local candidateStatus = candidate.currentThreatStatus
    local currentStatus = current.currentThreatStatus
    local candidateHasStatus = type(candidateStatus) == "number"
    local currentHasStatus = type(currentStatus) == "number"

    if candidateHasStatus ~= currentHasStatus then
        return candidateHasStatus
    end
    if candidateHasStatus and candidateStatus ~= currentStatus then
        if isPlayerTank then return candidateStatus < currentStatus end
        return candidateStatus > currentStatus
    end

    local candidateThreat = candidate.currentThreatDisplayValue
    local currentThreat = current.currentThreatDisplayValue
    local candidateHasThreat = type(candidateThreat) == "number"
    local currentHasThreat = type(currentThreat) == "number"
    if candidateHasThreat ~= currentHasThreat then
        return candidateHasThreat
    end
    if candidateHasThreat and candidateThreat ~= currentThreat then
        if isPlayerTank then return candidateThreat < currentThreat end
        return candidateThreat > currentThreat
    end
    return false
end

local function ReadWispCenter()
    local ok, x, y, scale = pcall(function()
        local centerX, centerY = mainWisp:GetCenter()
        return centerX, centerY, mainWisp:GetEffectiveScale()
    end)
    if not ok then return end
    local uiScale = UIParent:GetEffectiveScale()
    if issecretvalue and (issecretvalue(x) or issecretvalue(y) or issecretvalue(scale) or issecretvalue(uiScale)) then return end
    if type(x) ~= "number" or type(y) ~= "number" or type(scale) ~= "number"
        or type(uiScale) ~= "number" or uiScale <= 0 then return end
    return x * scale / uiScale, y * scale / uiScale
end

local function UpdateMainWisp(elapsed, db)
    if not db.wispAnimation then
        HideWisp(mainWisp)
        mainWispState.x, mainWispState.y, mainWispState.targetX, mainWispState.targetY = nil, nil, nil, nil
        mainWispState.wait = 0
        mainWispState.returnTimer = 0
        mainWispState.circlingObject, mainWispState.platePlate, mainWispState.roamAnchor = nil, nil, nil
        objectVisitTime, objectCooldown = 0, 0
        return
    end
    
    if not mainWisp then
        mainWisp = CreateWisp()
        mainWisp:SetFrameLevel(150)
    end
    mainWispState.x = mainWispState.x or UIParent:GetWidth() / 2
    mainWispState.y = mainWispState.y or UIParent:GetHeight() / 2
    
    -- Periodically scan for nearby objects
    lastObjectScanTime = lastObjectScanTime + elapsed
    if lastObjectScanTime >= objectScanInterval then
        ScanForNearbyObjects()
        lastObjectScanTime = 0
    end
    
    if not IsCombat() then
        mainWispState.combatTarget = nil
        local screenWidth = UIParent:GetWidth()
        local screenHeight = UIParent:GetHeight()
        local margin = 100

        local function Clamp(x, y)
            return math.max(margin, math.min(screenWidth - margin, x or screenWidth / 2)),
                math.max(margin, math.min(screenHeight - margin, y or screenHeight / 2))
        end

        -- A wisp anchored to a plate follows the camera and can leave the screen; cut it loose when that is seen
        -- or, if its position cannot be read, after a few seconds.
        if mainWispState.roamAnchor or mainWispState.platePlate then
            mainWispState.anchorTime = (mainWispState.anchorTime or 0) + elapsed
            local x, y = ReadWispCenter()
            local offScreen = x and (x < 0 or x > screenWidth or y < 0 or y > screenHeight)
            if mainWispState.roamAnchor and x and not offScreen and lastObjectScanTime == 0 then
                mainWispState.x, mainWispState.y = x, y
                mainWispState.targetX, mainWispState.targetY = nil, nil
                mainWispState.roamAnchor = nil
                objectCooldown = objectVisitCooldown
            elseif offScreen or (not x and mainWispState.anchorTime > anchorMaxUnreadable) then
                ignoredObjectPlate, ignoredObjectGuid = objectPlate or mainWispState.platePlate, objectGuid
                mainWispState.x, mainWispState.y = Clamp(x or mainWispState.x, y or mainWispState.y)
                mainWispState.targetX, mainWispState.targetY = nil, nil
                mainWispState.roamAnchor, mainWispState.platePlate, mainWispState.circlingObject = nil, nil, nil
                mainWispState.wait = 0
                objectVisitTime, objectCooldown = 0, objectVisitCooldown
            end
        else
            mainWispState.anchorTime = 0
        end

        local hasObject = (objectPlate and objectPlate:IsShown()) or #detectedNearbyObjects > 0
        local visitObject = false
        if objectPlateLost then
            objectCooldown = objectVisitCooldown
            objectPlateLost = false
        elseif objectCooldown > 0 then
            objectCooldown = math.max(0, objectCooldown - elapsed)
        elseif hasObject then
            objectVisitTime = objectVisitTime + elapsed
            if objectVisitTime < objectVisitDuration then
                visitObject = true
            else
                objectCooldown = objectVisitCooldown
            end
        end
        if not visitObject and objectVisitTime > 0 then
            objectVisitTime = 0
            if mainWispState.platePlate then
                local x, y = ReadWispCenter()
                if x then
                    mainWispState.x, mainWispState.y = x, y
                    mainWispState.roamAnchor = nil
                else
                    mainWispState.roamAnchor = mainWispState.platePlate
                end
            end
            mainWispState.circlingObject, mainWispState.platePlate = nil, nil
            mainWispState.targetX, mainWispState.targetY = nil, nil
            mainWispState.wait = 0
        end

        local unreadableDeparture = false
        if visitObject and mainWispState.roamAnchor and objectPlate ~= mainWispState.roamAnchor then
            local x, y = ReadWispCenter()
            if x then
                mainWispState.x, mainWispState.y = x, y
            else
                unreadableDeparture = true
            end
            mainWispState.roamAnchor = nil
        end

        local skinnableObject
        if visitObject and objectPlate and objectPlate:IsShown() then
            local px, py
            if not mainWispState.roamAnchor and not unreadableDeparture then
                px, py = GetPlateScreenPosition(objectPlate)
            end
            if px then
                if px >= 0 and px <= screenWidth and py >= 0 and py <= screenHeight then
                    local cx, cy = Clamp(px, py + 40)
                    skinnableObject = { x = cx, y = cy }
                else
                    ignoredObjectPlate, ignoredObjectGuid = objectPlate, objectGuid
                    mainWispState.platePlate, mainWispState.roamAnchor = nil, nil
                    mainWispState.circlingObject = nil
                    objectVisitTime, objectCooldown = 0, objectVisitCooldown
                    visitObject = false
                end
            else
                -- Plate can't be measured: ease an offset from the wisp's last known spot to the ring around the plate
                local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
                if mainWispState.platePlate ~= objectPlate then
                    mainWispState.platePlate = objectPlate
                    mainWispState.plateOffX = (mainWispState.x or sw / 2) - sw / 2
                    mainWispState.plateOffY = (mainWispState.y or sh / 2) - sh * 0.4
                end
                mainWispState.circleAngle = (mainWispState.circleAngle or 0) + (db.wispRoamSpeed or 100) * elapsed * 0.03
                local ringX = math.cos(mainWispState.circleAngle) * 50
                local ringY = math.sin(mainWispState.circleAngle) * 50 + 40
                local blend = math.min(1, elapsed * 2)
                mainWispState.plateOffX = mainWispState.plateOffX + (ringX - mainWispState.plateOffX) * blend
                mainWispState.plateOffY = mainWispState.plateOffY + (ringY - mainWispState.plateOffY) * blend
                mainWispState.x = sw / 2 + mainWispState.plateOffX
                mainWispState.y = sh * 0.4 + mainWispState.plateOffY
                mainWisp:ClearAllPoints()
                mainWisp:SetPoint("CENTER", objectPlate, "BOTTOM", mainWispState.plateOffX, mainWispState.plateOffY)
                ShowWisp(mainWisp, (db.wispRoamSize or 24) * 1.5)
                return
            end
        end
        if visitObject then skinnableObject = skinnableObject or FindSkinnableObject() end
        
        if skinnableObject then
            if not mainWispState.circlingObject then mainWispState.circleAngle = 0 end
            mainWispState.circlingObject = skinnableObject
        else
            mainWispState.circlingObject = nil
        end
        
        if mainWispState.circlingObject then
            mainWispState.circleAngle = mainWispState.circleAngle + (db.wispRoamSpeed or 100) * elapsed * 0.01
            local circleRadius = 100
            local targetX, targetY = Clamp(
                mainWispState.circlingObject.x + math.cos(mainWispState.circleAngle) * circleRadius,
                mainWispState.circlingObject.y + math.sin(mainWispState.circleAngle) * circleRadius)
            local blend = math.min(1, elapsed * 4)
            mainWispState.x = mainWispState.x or targetX
            mainWispState.y = mainWispState.y or targetY
            mainWispState.x = mainWispState.x + (targetX - mainWispState.x) * blend
            mainWispState.y = mainWispState.y + (targetY - mainWispState.y) * blend
        else
            if not mainWispState.targetX then
                mainWispState.targetX = math.random(margin, screenWidth - margin)
                mainWispState.targetY = math.random(margin, screenHeight - margin)
                mainWispState.pathStartX, mainWispState.pathStartY = mainWispState.x, mainWispState.y
                local dx = mainWispState.targetX - mainWispState.x
                local dy = mainWispState.targetY - mainWispState.y
                mainWispState.pathTime = 0
                mainWispState.pathDuration = math.max(0.1, math.sqrt(dx * dx + dy * dy) / (db.wispRoamSpeed or 100))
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
                    local startX, startY = mainWispState.pathStartX, mainWispState.pathStartY
                    local dx = mainWispState.targetX - startX
                    local dy = mainWispState.targetY - startY
                    
                    local easeProgress = progress * progress * (3 - 2 * progress)
                    local waveOffset = math.sin(progress * math.pi * 3) * 50
                    
                    mainWispState.x = startX + dx * easeProgress + waveOffset * 0.5
                    mainWispState.y = startY + dy * easeProgress + math.sin(progress * math.pi * 2) * 30
                    
                end
            end
        end
        
        mainWisp:ClearAllPoints()
        if mainWispState.roamAnchor then
            mainWisp:SetPoint("CENTER", mainWispState.roamAnchor, "BOTTOM",
                mainWispState.x - screenWidth / 2, mainWispState.y - screenHeight * 0.4)
        else
            mainWisp:SetPoint("CENTER", UIParent, "BOTTOMLEFT", mainWispState.x, mainWispState.y)
        end
        
        local depthFactor = math.max(0, math.min(1, mainWispState.y / screenHeight))
        local baseSize = (db.wispRoamSize or 24)
        local depthSize = baseSize * (0.6 + depthFactor * 0.8)
        ShowWisp(mainWisp, depthSize)
    else
        -- In combat: clear ground object circling and move to threat widget
        mainWispState.circlingObject = nil
        mainWispState.circleAngle = 0
        mainWispState.platePlate = nil
        mainWispState.roamAnchor = nil
        objectVisitTime, objectCooldown = 0, 0
        
        if not db.wispCombatEnabled then
            HideWisp(mainWisp)
            return
        end
        
        local activeWidgets = addonTable.activeWidgets or {}
        local targetWidget = nil
        local currentTargetWidget = nil
        
        -- Determine if player is tank
        local isPlayerTank = db.forceTankMode == true
        if addonTable.IsPlayerTank then
            isPlayerTank = isPlayerTank or addonTable.IsPlayerTank()
        end
        
        for unit, widget in pairs(activeWidgets) do
            if widget and widget:IsVisible() then
                if widget.unit and UnitIsUnit(widget.unit, "target") then
                    currentTargetWidget = widget
                end

                if targetWidget == nil or IsBetterThreatTarget(widget, targetWidget, isPlayerTank) then
                    targetWidget = widget
                    mainWispState.combatTarget = tostring(unit) .. " (" ..
                        tostring(widget.currentThreatDisplayValue) .. "%, status " ..
                        tostring(widget.currentThreatStatus) .. ")"
                end
            end
        end

        targetWidget = targetWidget or currentTargetWidget
        if not targetWidget then
            mainWispState.combatTarget = nil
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
        -- Same settings ProfessionMaster uses so game objects get nameplates
        pcall(function()
            SetCVar("SoftTargetInteract", 3)
            SetCVar("SoftTargetIconGameObject", 1)
            SetCVar("SoftTargetInteractArc", 2)
            SetCVar("SoftTargetInteractRange", 30)
        end)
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
