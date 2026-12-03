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

local NODE_RANGE_YARDS = 100
local nodeLists, mapVectors = {}, {}

local function GetProfessionMasterServices()
    local pm = _G.professionMaster
    if type(pm) ~= "table" or not pm.GetService then return end
    local ok, skills, maps = pcall(function() return pm:GetService("skills"), pm:GetService("map") end)
    if ok and skills and maps and skills.nodePositions and maps.GetZonesOfMap then return skills, maps end
end

-- Herb and ore positions of a zone map from ProfessionMaster's static node database
local function GetNodeList(mapId)
    local list = nodeLists[mapId]
    if list then return list end
    local skills, maps = GetProfessionMasterServices()
    if not skills then return nil end
    list = {}
    local zoneIds = maps:GetZonesOfMap(mapId)
    for skillId, positions in pairs(skills.nodePositions) do
        if zoneIds and skills:GetSkillById(skillId) and not maps:IsFishSkill(skillId) then
            for _, zoneId in ipairs(zoneIds) do
                local text = positions[zoneId]
                if text then
                    local px
                    for number in string.gmatch(text, "%d+") do
                        local value = tonumber(number) / 1000
                        if px then
                            list[#list + 1] = { x = px, y = value }
                            px = nil
                        else
                            px = value
                        end
                    end
                end
            end
        end
    end
    nodeLists[mapId] = list
    return list
end

-- Yards per unit of the map's x and y axes, in world north/west components
local function GetMapVectors(mapId)
    local vectors = mapVectors[mapId]
    if vectors ~= nil then return vectors or nil end
    local _, origin = C_Map.GetWorldPosFromMapPos(mapId, CreateVector2D(0, 0))
    local _, right = C_Map.GetWorldPosFromMapPos(mapId, CreateVector2D(1, 0))
    local _, down = C_Map.GetWorldPosFromMapPos(mapId, CreateVector2D(0, 1))
    if origin and right and down then
        vectors = { ax = right.x - origin.x, ay = right.y - origin.y, bx = down.x - origin.x, by = down.y - origin.y }
    else
        vectors = false
    end
    mapVectors[mapId] = vectors
    return vectors or nil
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

-- Nearest herb or ore spot of ProfessionMaster's static database
local function FindNearestStaticNode(maxSquared)
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then nodeStatus = "no C_Map API" return end
    local mapId = C_Map.GetBestMapForUnit("player")
    if not mapId or (issecretvalue and issecretvalue(mapId)) then nodeStatus = "no map id" return end
    local position = C_Map.GetPlayerMapPosition(mapId, "player")
    if not position or (issecretvalue and issecretvalue(position)) then nodeStatus = "no player position on map " .. mapId return end
    local playerX, playerY = position:GetXY()
    if type(playerX) ~= "number" or (issecretvalue and issecretvalue(playerX)) then nodeStatus = "player position unreadable" return end
    local list = GetNodeList(mapId)
    if not list then nodeStatus = "ProfessionMaster services not available" return end
    if #list == 0 then nodeStatus = "map " .. mapId .. ": ProfessionMaster has no herb/ore spots here" return end
    local vectors = GetMapVectors(mapId)
    if not vectors then nodeStatus = "map " .. mapId .. ": no world coordinates" return end

    local bestNorth, bestWest, bestSquared
    for i = 1, #list do
        local node = list[i]
        local dx, dy = node.x - playerX, node.y - playerY
        local north = dx * vectors.ax + dy * vectors.bx
        local west = dx * vectors.ay + dy * vectors.by
        local squared = north * north + west * west
        if squared < maxSquared and (not bestSquared or squared < bestSquared) then
            bestSquared, bestNorth, bestWest = squared, north, west
        end
    end
    if not bestSquared then nodeStatus = string.format("map %d: %d spots known, none within %d yards", mapId, #list, NODE_RANGE_YARDS) end
    return bestSquared, bestNorth, bestWest
end

local objectPlate, objectUnit
local function FindNearestKnownNode()
    local maxSquared = NODE_RANGE_YARDS * NODE_RANGE_YARDS
    local source = "live scan"
    local bestSquared, bestNorth, bestWest = FindNearestLiveNode(maxSquared)
    if not bestSquared then
        source = "database"
        bestSquared, bestNorth, bestWest = FindNearestStaticNode(maxSquared)
    end
    if not bestSquared then return end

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
    nodeStatus = string.format("nearest spot %.0f yards (%s), wisp target at %.0f,%.0f", distance, source, x, y)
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

-- Game objects (herbs, veins, quest items, ...) get a nameplate unit on WoW Forever
local function FindObjectPlate()
    if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit and UnitIsGameObject) then return end
    for index = 1, 40 do
        local unit = "nameplate" .. index
        local isObject = UnitIsGameObject(unit)
        if isObject and not (issecretvalue and issecretvalue(isObject)) then
            local plate = C_NamePlate.GetNamePlateForUnit(unit)
            if plate and plate:IsShown() then return plate, unit end
        end
    end
end

local plateProbe
-- Nameplates can't be measured, so project the object's world position (relative to the player) onto the screen
local function GetPlateScreenPosition(plate, unit)
    if unit and UnitPosition then
        local ok, objY, objX = pcall(UnitPosition, unit)
        local okPlayer, playerY, playerX = pcall(UnitPosition, "player")
        if ok and okPlayer and type(objX) == "number" and type(playerX) == "number"
            and not (issecretvalue and (issecretvalue(objX) or issecretvalue(objY))) then
            local north, west = objX - playerX, objY - playerY
            local facing = GetPlayerFacing and GetPlayerFacing()
            if type(facing) ~= "number" or (issecretvalue and issecretvalue(facing)) then facing = 0 end
            local atan2 = math.atan2 or math.atan
            local relative = atan2(-west, north) + facing
            local distance = math.sqrt(north * north + west * west)
            local width, height = UIParent:GetWidth(), UIParent:GetHeight()
            local x, y = width / 2, height * 0.35
            if distance > 8 then
                local reach = math.min(1, distance / 60) * height * 0.35
                x = width / 2 + math.sin(relative) * reach * 1.3
                y = height * 0.45 + math.cos(relative) * reach
            end
            return math.max(80, math.min(width - 80, x)), math.max(80, math.min(height - 80, y))
        end
    end
    plateProbe = plateProbe or CreateFrame("Frame", nil, UIParent)
    plateProbe:SetSize(1, 1)
    plateProbe:ClearAllPoints()
    plateProbe:SetPoint("CENTER", plate, "BOTTOM", 0, 0)
    local ok, x, y = pcall(plateProbe.GetCenter, plateProbe)
    if not ok or not x or not y then return end
    if issecretvalue and (issecretvalue(x) or issecretvalue(y)) then return end
    local scale = plateProbe:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return x * scale, y * scale
end

local function MatchesResourceWord(text)
    for _, keyword in ipairs({ "herb", "ore", "vein", "deposit", "flower", "plant", "mining", "herbalism", "treasure", "quest" }) do
        if string.find(text, "%f[%a]" .. keyword .. "%f[%A]") then return true end
    end
end

local function ScanForNearbyObjects()
    detectedNearbyObjects = {}
    objectPlate, objectUnit = FindObjectPlate()

    -- A hovered object under the cursor that looks gatherable
    if GameTooltip and GameTooltip:IsShown() and GameTooltipTextLeft1 then
        local tooltipText = GameTooltipTextLeft1:GetText()
        if tooltipText and not (issecretvalue and issecretvalue(tooltipText))
            and MatchesResourceWord(tostring(tooltipText):lower()) then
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
        mainWispState.combatTarget = nil
        local screenWidth = UIParent:GetWidth()
        local screenHeight = UIParent:GetHeight()
        local margin = 100
        
        local skinnableObject
        if objectPlate and objectPlate:IsShown() then
            local px, py = GetPlateScreenPosition(objectPlate, objectUnit)
            if px then
                skinnableObject = { x = px, y = py + 40 }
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
        skinnableObject = skinnableObject or FindSkinnableObject()
        
        if skinnableObject then
            if not mainWispState.circlingObject then mainWispState.circleAngle = 0 end
            mainWispState.circlingObject = skinnableObject
        else
            mainWispState.circlingObject = nil
        end
        
        if mainWispState.circlingObject then
            mainWispState.circleAngle = mainWispState.circleAngle + (db.wispRoamSpeed or 100) * elapsed * 0.01
            local circleRadius = 100
            local targetX = mainWispState.circlingObject.x + math.cos(mainWispState.circleAngle) * circleRadius
            local targetY = mainWispState.circlingObject.y + math.sin(mainWispState.circleAngle) * circleRadius
            local blend = math.min(1, elapsed * 4)
            mainWispState.x = mainWispState.x or targetX
            mainWispState.y = mainWispState.y or targetY
            mainWispState.x = mainWispState.x + (targetX - mainWispState.x) * blend
            mainWispState.y = mainWispState.y + (targetY - mainWispState.y) * blend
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
