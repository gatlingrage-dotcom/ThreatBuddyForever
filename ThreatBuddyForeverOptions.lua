local ADDON_NAME, addonTable = ...
local SafeGetText = addonTable.SafeGetText
local testFrame

local function UpdateTestFrame()
    if testFrame and testFrame:IsShown() and addonTable.UpdateSingleWidgetData then
        addonTable.UpdateSingleWidgetData(testFrame, "test")
    end
end

-- Localization lookup caching node
local languages = {
    { label = "Default (Game)", value = nil },
    { label = "English", value = "enUS" },
    { label = "Português", value = "ptBR" },
    { label = "Español", value = "esES" },
    { label = "Italiano", value = "itIT" },
    { label = "Français", value = "frFR" },
    { label = "Deutsch", value = "deDE" },
    { label = "日本語", value = "jaJP" }
}

-- 1. WINDOW PANEL CANVAS FRAME STORAGE REGISTRATION
local optionsPanel = CreateFrame("Frame", "ThreatBuddyForeverOptionsPanel", UIParent)
optionsPanel.name = "ThreatBuddyForever"

-- 2. BLIZZARD-STYLE CANVAS SCROLL CONTAINER
local scrollFrame = CreateFrame("ScrollFrame", "TBFOptionsScrollFrame", optionsPanel, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 8, -10)
scrollFrame:SetPoint("BOTTOMRIGHT", -28, 10)

local scrollChild = CreateFrame("Frame", "TBFOptionsScrollChild", scrollFrame)
scrollChild:SetSize(600, 1800)
scrollFrame:SetScrollChild(scrollChild)
-- ===========================================================================
-- ANIMATED HEADER COMPOSITOR SECTION
-- ===========================================================================
local logoContainer = CreateFrame("Frame", "TBFLogoContainer", scrollChild)
logoContainer:SetSize(300, 50)
logoContainer:SetPoint("TOPLEFT", 16, -16)

logoContainer.bg = logoContainer:CreateTexture(nil, "BACKGROUND")
logoContainer.bg:SetSize(46, 46)
logoContainer.bg:SetPoint("LEFT", logoContainer, "LEFT", 0, 0)
logoContainer.bg:SetTexture("Interface\\COMMON\\Indicator-Green")

logoContainer.glow = logoContainer:CreateTexture(nil, "BORDER")
logoContainer.glow:SetSize(62, 62)
logoContainer.glow:SetPoint("CENTER", logoContainer.bg, "CENTER", 0, 0)
logoContainer.glow:SetTexture("Interface\\UNITPOWERBARALT\\ArtifactChipsBurst")
logoContainer.glow:SetVertexColor(0.0, 1.0, 0.0, 0.6)

local title = logoContainer:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("LEFT", logoContainer.bg, "RIGHT", 12, 4)
title:SetTextColor(1.0, 0.82, 0.0)

local sub = scrollChild:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
sub:SetPoint("TOPLEFT", logoContainer.bg, "BOTTOMLEFT", 0, -12)

local elapsedGlow = 0
logoContainer:SetScript("OnUpdate", function(_, elapsed)
    elapsedGlow = elapsedGlow + elapsed
    logoContainer.glow:SetAlpha(0.4 + math.sin(elapsedGlow * 3) * 0.2)
end)

-- ===========================================================================
-- CHECKBOX SELECTION HOOK INTERFACES
-- ===========================================================================
local glowCheck = CreateFrame("CheckButton", "TBFGlowCheckButton", scrollChild, "InterfaceOptionsCheckButtonTemplate")
glowCheck:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -20)

local wispChecks, wispSliders = {}, {}
local wispCheckSpecs = {
    { "TBFWispRoamCheck", "wispRoamEnabled", "TEXT_WISP_ROAM" },
    { "TBFWispCombatCheck", "wispCombatEnabled", "TEXT_WISP_COMBAT" },
    { "TBFWispPlayerCheck", "wispVisitPlayer", "TEXT_WISP_PLAYER" },
    { "TBFWispTargetCheck", "wispVisitTarget", "TEXT_WISP_TARGET" },
    { "TBFWispActionsCheck", "wispVisitActions", "TEXT_WISP_ACTIONS" },
}
local wispSliderSpecs = {
    { "TBFWispRoamSize", "wispRoamSize", "TEXT_WISP_ROAM_SIZE", 8, 64, 1, 24 },
    { "TBFWispCombatSize", "wispCombatSize", "TEXT_WISP_COMBAT_SIZE", 8, 64, 0.5, 13.5 },
    { "TBFWispSpeed", "wispRoamSpeed", "TEXT_WISP_SPEED", 20, 300, 10, 100 },
    { "TBFWispPause", "wispRoamPause", "TEXT_WISP_PAUSE", 1, 20, 1, 4 },
}
local previousWispControl = glowCheck
for _, spec in ipairs(wispCheckSpecs) do
    local check = CreateFrame("CheckButton", spec[1], scrollChild, "InterfaceOptionsCheckButtonTemplate")
    check:SetPoint("TOPLEFT", previousWispControl, "BOTTOMLEFT", 0, -12)
    check:SetScript("OnClick", function(self)
        addonTable.GetDB()[spec[2]] = self:GetChecked() == true
        if addonTable.RefreshWisps then addonTable.RefreshWisps() end
    end)
    wispChecks[#wispChecks + 1] = { control = check, spec = spec }
    previousWispControl = check
end
for _, spec in ipairs(wispSliderSpecs) do
    local slider = CreateFrame("Slider", spec[1], scrollChild, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", previousWispControl, "BOTTOMLEFT", 0, -45)
    slider:SetWidth(200)
    slider:SetMinMaxValues(spec[4], spec[5])
    slider:SetValueStep(spec[6])
    slider:SetObeyStepOnDrag(true)
    _G[spec[1] .. "Low"]:SetText(tostring(spec[4]))
    _G[spec[1] .. "High"]:SetText(tostring(spec[5]))
    _G[spec[1] .. "Text"]:ClearAllPoints()
    _G[spec[1] .. "Text"]:SetPoint("BOTTOMLEFT", slider, "TOPLEFT", 0, 6)
    slider:SetScript("OnValueChanged", function(self, value)
        local rounded = math.floor(value / spec[6] + 0.5) * spec[6]
        addonTable.GetDB()[spec[2]] = rounded
        _G[spec[1] .. "Text"]:SetText(addonTable.GetFallbackText(spec[3]) .. tostring(rounded))
        if addonTable.RefreshWisps then addonTable.RefreshWisps() end
    end)
    wispSliders[#wispSliders + 1] = { control = slider, spec = spec }
    previousWispControl = slider
end

local function SyncWispControls(db)
    for _, item in ipairs(wispChecks) do item.control:SetChecked(db[item.spec[2]] ~= false) end
    for _, item in ipairs(wispSliders) do item.control:SetValue(db[item.spec[2]] or item.spec[7]) end
end

local soloCheck = CreateFrame("CheckButton", "TBFSoloCheckButton", scrollChild, "InterfaceOptionsCheckButtonTemplate")
soloCheck:SetPoint("TOPLEFT", previousWispControl, "BOTTOMLEFT", 0, -30)

local petCheck = CreateFrame("CheckButton", "TBFPetCheckButton", scrollChild, "InterfaceOptionsCheckButtonTemplate")
petCheck:SetPoint("TOPLEFT", soloCheck, "BOTTOMLEFT", 20, -6)

local soundCheck = CreateFrame("CheckButton", "TBFSoundCheckButton", scrollChild, "InterfaceOptionsCheckButtonTemplate")
soundCheck:SetPoint("TOPLEFT", petCheck, "BOTTOMLEFT", -20, -14)

local playButton = CreateFrame("Button", "TBFPlaySoundButton", scrollChild, "UIPanelButtonTemplate")
playButton:SetHeight(22) playButton:SetPoint("LEFT", _G[soundCheck:GetName() .. "Text"], "RIGHT", 10, 0)
playButton:SetText("Play") playButton:SetWidth(60) playButton:SetScript("OnClick", function() PlaySound(8174, "Master", true) end)

local highlightCheck = CreateFrame("CheckButton", "TBFHighlightCheckButton", scrollChild, "InterfaceOptionsCheckButtonTemplate")
highlightCheck:SetPoint("TOPLEFT", soundCheck, "BOTTOMLEFT", 0, -10)

local filterCheck = CreateFrame("CheckButton", "TBFFilterCheckButton", scrollChild, "InterfaceOptionsCheckButtonTemplate")
filterCheck:SetPoint("TOPLEFT", highlightCheck, "BOTTOMLEFT", 0, -10)

local charProfileCheck = CreateFrame("CheckButton", "TBFCharProfileCheckButton", scrollChild, "InterfaceOptionsCheckButtonTemplate")
charProfileCheck:SetPoint("TOPLEFT", filterCheck, "BOTTOMLEFT", 0, -10)

local tankTestButton = CreateFrame("CheckButton", "TBFTankTestCheckButton", scrollChild, "InterfaceOptionsCheckButtonTemplate")
tankTestButton:SetPoint("TOPLEFT", charProfileCheck, "BOTTOMLEFT", 0, -10)
tankTestButton:SetScript("OnClick", function(self)
    addonTable.GetDB().forceTankMode = self:GetChecked() == true
    if type(TTP_RefreshAllNameplates) == "function" then TTP_RefreshAllNameplates() end
end)
local langLabel = scrollChild:CreateFontString(nil, "ARTWORK", "GameFontNormal")langLabel:SetPoint("TOPLEFT", tankTestButton, "BOTTOMLEFT", 0, -25)

local prevBtn = CreateFrame("Button", nil, scrollChild, "UIPanelButtonTemplate")
prevBtn:SetSize(28, 22) prevBtn:SetPoint("LEFT", langLabel, "RIGHT", 15, 0) prevBtn:SetText("<")

local choiceBtn = CreateFrame("Button", nil, scrollChild, "UIPanelButtonTemplate")
choiceBtn:SetSize(130, 22) choiceBtn:SetPoint("LEFT", prevBtn, "RIGHT", 4, 0)

local nextBtn = CreateFrame("Button", nil, scrollChild, "UIPanelButtonTemplate")
nextBtn:SetSize(28, 22) nextBtn:SetPoint("LEFT", choiceBtn, "RIGHT", 4, 0) nextBtn:SetText(">")
-- ===========================================================================
-- SLIDER TRACK MATRIX HOUSING
-- ===========================================================================
local scaleSlider = CreateFrame("Slider", "TBFScaleSlider", scrollChild, "OptionsSliderTemplate")
local targetScaleSlider = CreateFrame("Slider", "TBFTargetScaleSlider", scrollChild, "OptionsSliderTemplate")
local offsetSlider = CreateFrame("Slider", "TBFOffsetSlider", scrollChild, "OptionsSliderTemplate")
local alphaSlider = CreateFrame("Slider", "TBFAlphaSlider", scrollChild, "OptionsSliderTemplate")

scaleSlider:SetPoint("TOPLEFT", langLabel, "BOTTOMLEFT", 0, -45)
scaleSlider:SetWidth(200) scaleSlider:SetMinMaxValues(0.5, 2.0) scaleSlider:SetValueStep(0.1) scaleSlider:SetObeyStepOnDrag(true)
_G[scaleSlider:GetName() .. "Low"]:SetText("0.5") _G[scaleSlider:GetName() .. "High"]:SetText("2.0")
_G[scaleSlider:GetName() .. "Text"]:ClearAllPoints() _G[scaleSlider:GetName() .. "Text"]:SetPoint("BOTTOMLEFT", scaleSlider, "TOPLEFT", 0, 6)

targetScaleSlider:SetPoint("TOPLEFT", scaleSlider, "BOTTOMLEFT", 0, -55)
targetScaleSlider:SetWidth(200) targetScaleSlider:SetMinMaxValues(1.0, 2.5) targetScaleSlider:SetValueStep(0.05) targetScaleSlider:SetObeyStepOnDrag(true)
_G[targetScaleSlider:GetName() .. "Low"]:SetText("1.0x") _G[targetScaleSlider:GetName() .. "High"]:SetText("2.5x")
_G[targetScaleSlider:GetName() .. "Text"]:ClearAllPoints() _G[targetScaleSlider:GetName() .. "Text"]:SetPoint("BOTTOMLEFT", targetScaleSlider, "TOPLEFT", 0, 6)

offsetSlider:SetPoint("TOPLEFT", targetScaleSlider, "BOTTOMLEFT", 0, -55)
offsetSlider:SetWidth(200) offsetSlider:SetMinMaxValues(-100, 100) offsetSlider:SetValueStep(1) offsetSlider:SetObeyStepOnDrag(true)
_G[offsetSlider:GetName() .. "Low"]:SetText("-100") _G[offsetSlider:GetName() .. "High"]:SetText("100")
_G[offsetSlider:GetName() .. "Text"]:ClearAllPoints() _G[offsetSlider:GetName() .. "Text"]:SetPoint("BOTTOMLEFT", offsetSlider, "TOPLEFT", 0, 6)

alphaSlider:SetPoint("TOPLEFT", offsetSlider, "BOTTOMLEFT", 0, -55)
alphaSlider:SetWidth(200) alphaSlider:SetMinMaxValues(0.10, 1.00) alphaSlider:SetValueStep(0.05) alphaSlider:SetObeyStepOnDrag(true)
_G[alphaSlider:GetName() .. "Low"]:SetText("10%") _G[alphaSlider:GetName() .. "High"]:SetText("100%")
_G[alphaSlider:GetName() .. "Text"]:ClearAllPoints() _G[alphaSlider:GetName() .. "Text"]:SetPoint("BOTTOMLEFT", alphaSlider, "TOPLEFT", 0, 6)

-- ===========================================================================
-- GLOBAL FALLBACK REGISTRATION & STRING REFRESH PIPELINE
-- ===========================================================================
function addonTable.GetFallbackText(key)
    if addonTable.SafeGetText then 
        local localizedText = addonTable.SafeGetText(key)
        if localizedText and localizedText ~= key then return localizedText end
    end
    
    local fallbacks = {
        PANEL_SUB = "Threat Configuration Profile Panel Manager.",
        TEXT_GLOW = "Enable Neon Glow Visual Effects",
        TEXT_SOLO = "Hide While Solo (Ignore nameplates when out of groups)",
        TEXT_PET  = "Keep Enabled if Pet is Actively Engaged",
        TEXT_SOUND = "Play Audio Alarm Alerts on Aggro Losses",
        TEXT_HIGHLIGHT = "Scale Target Widget Focus Highlighting",
        TEXT_FILTER = "Filter out Trivial Mobs & Background Totems",
        TEXT_CHARPROFILE = "Use Separate Character Profiles (Ignore Global Settings)",
        TEXT_TANK_TEST = "Tank Test Inversion (act as Tank regardless of spec)",
        TEXT_PLAY = "Play",
        TEXT_WISP_ROAM = "Enable roaming Wisp outside combat",
        TEXT_WISP_COMBAT = "Enable Wisps on combat threat indicators",
        TEXT_WISP_PLAYER = "Roaming: visit player frame",
        TEXT_WISP_TARGET = "Roaming: visit target frame",
        TEXT_WISP_ACTIONS = "Roaming: visit action bar",
        TEXT_WISP_ROAM_SIZE = "Roaming Wisp size: ",
        TEXT_WISP_COMBAT_SIZE = "Combat Wisp size: ",
        TEXT_WISP_SPEED = "Roaming speed (pixels/second): ",
        TEXT_WISP_PAUSE = "Roaming stop duration (seconds): ",
        TEXT_LANG = "Language Localization Pack Profile:",
        TEXT_SCALE = "Master Widget Size Scale: ",
        TEXT_TARSCALE = "Focus Target Highlights Scaling: ",
        TEXT_DIST = "Nameplate Horizontal Pixel Spacing Offset: ",
        TEXT_ALPHA = "Threat Indicator Opacity: "
    }
    return fallbacks[key] or key
end

local function RefreshPanelStrings()
    local currentDB = addonTable.GetDB and addonTable.GetDB() or {}
    local GetText = addonTable.GetFallbackText
    
    if not GetText then return end
    
    title:SetText("ThreatBuddyForever " .. addonTable.Version) sub:SetText(GetText("PANEL_SUB"))
    _G[glowCheck:GetName() .. "Text"]:SetText(GetText("TEXT_GLOW")) _G[soloCheck:GetName() .. "Text"]:SetText(GetText("TEXT_SOLO"))
    _G[petCheck:GetName() .. "Text"]:SetText(GetText("TEXT_PET")) _G[soundCheck:GetName() .. "Text"]:SetText(GetText("TEXT_SOUND"))
    _G[highlightCheck:GetName() .. "Text"]:SetText(GetText("TEXT_HIGHLIGHT")) _G[filterCheck:GetName() .. "Text"]:SetText(GetText("TEXT_FILTER"))
    _G[charProfileCheck:GetName() .. "Text"]:SetText(GetText("TEXT_CHARPROFILE")) langLabel:SetText(GetText("TEXT_LANG"))
    _G[tankTestButton:GetName() .. "Text"]:SetText(GetText("TEXT_TANK_TEST")) tankTestButton:SetChecked(currentDB.forceTankMode == true) playButton:SetText(GetText("TEXT_PLAY"))
    playButton:SetWidth(math.max(60, (playButton:GetFontString():GetStringWidth() or 0) + 24))
    for _, item in ipairs(wispChecks) do
        _G[item.spec[1] .. "Text"]:SetText(GetText(item.spec[3]))
    end
    for _, item in ipairs(wispSliders) do
        _G[item.spec[1] .. "Text"]:SetText(GetText(item.spec[3]) .. tostring(currentDB[item.spec[2]] or item.spec[7]))
    end
    
    if ThreatBuddyForeverDB and currentDB.widgetScale then
        _G[scaleSlider:GetName() .. "Text"]:SetText(GetText("TEXT_SCALE") .. string.format("%.1f", currentDB.widgetScale))
        _G[targetScaleSlider:GetName() .. "Text"]:SetText(GetText("TEXT_TARSCALE") .. string.format("%.2fx", currentDB.targetScale or 1.35))
        _G[offsetSlider:GetName() .. "Text"]:SetText(GetText("TEXT_DIST") .. (currentDB.xOffset or 0) .. "px")
        _G[alphaSlider:GetName() .. "Text"]:SetText(GetText("TEXT_ALPHA") .. string.format("%d%%", math.floor((currentDB.widgetAlpha or 1.0) * 100)))
    end
    local currentIdx = 1
    if ThreatBuddyForeverDB then for i = 1, #languages do if ThreatBuddyForeverDB.forcedLocale == languages[i].value then currentIdx = i break end end end
    choiceBtn:SetText(languages[currentIdx].label)
end

local function CycleLanguage(direction)
    if not ThreatBuddyForeverDB then return end local currentIdx = 1
    for i = 1, #languages do if ThreatBuddyForeverDB.forcedLocale == languages[i].value then currentIdx = i break end end
    local newIdx = currentIdx + direction if newIdx < 1 then newIdx = #languages end if newIdx > #languages then newIdx = 1 end
    ThreatBuddyForeverDB.forcedLocale = languages[newIdx].value RefreshPanelStrings()
end
-- ===========================================================================
-- FORM SLIDER EVENT ASSIGNERS & INSTANT KEYSTROKE TEXT HANDLERS
-- ===========================================================================
glowCheck:SetScript("OnClick", function(self) addonTable.GetDB().wispAnimation = self:GetChecked() == true; if addonTable.RefreshWisps then addonTable.RefreshWisps() elseif type(TTP_RefreshAllNameplates) == "function" then TTP_RefreshAllNameplates() end; UpdateTestFrame() end)
soloCheck:SetScript("OnClick", function(self) addonTable.GetDB().hideWhileSolo = self:GetChecked() == true; if type(TTP_RefreshAllNameplates) == "function" then TTP_RefreshAllNameplates() end end)
petCheck:SetScript("OnClick", function(self) addonTable.GetDB().showSoloWithPet = self:GetChecked() == true; if type(TTP_RefreshAllNameplates) == "function" then TTP_RefreshAllNameplates() end end)
soundCheck:SetScript("OnClick", function(self) addonTable.GetDB().enableSound = self:GetChecked() == true end)
highlightCheck:SetScript("OnClick", function(self) addonTable.GetDB().highlightTarget = self:GetChecked() == true; UpdateTestFrame() end)
filterCheck:SetScript("OnClick", function(self) addonTable.GetDB().filterTrivial = self:GetChecked() == true end)
charProfileCheck:SetScript("OnClick", function(self)
    if not ThreatBuddyForeverDB then return end ThreatBuddyForeverDB.useCharProfile = self:GetChecked() == true
    local currentDB = addonTable.GetDB() scaleSlider:SetValue(currentDB.widgetScale or 1.0)
    local targetScaleMultiplier = currentDB.targetScale or 1.35 targetScaleSlider:SetValue(targetScaleMultiplier)
    offsetSlider:SetValue(currentDB.xOffset or 0)
    alphaSlider:SetValue(currentDB.widgetAlpha or 1.0) SyncWispControls(currentDB) RefreshPanelStrings()
    if addonTable.RefreshWisps then addonTable.RefreshWisps() end
end)

-- FIXED: Key-by-key text box processing update engine triggers
prevBtn:SetScript("OnClick", function() CycleLanguage(-1) end) nextBtn:SetScript("OnClick", function() CycleLanguage(1) end) choiceBtn:SetScript("OnClick", function() CycleLanguage(1) end)

scaleSlider:SetScript("OnValueChanged", function(self, value)
    local rounded = math.floor((value * 10) + 0.5) / 10 addonTable.GetDB().widgetScale = rounded
    _G[self:GetName() .. "Text"]:SetText(addonTable.GetFallbackText("TEXT_SCALE") .. string.format("%.1f", rounded))
    if addonTable.activeWidgets then
        for _, frame in pairs(addonTable.activeWidgets) do
            if frame.SetScale then
                if addonTable.SetSignalWidgetScale then addonTable.SetSignalWidgetScale(frame, rounded)
                else frame:SetScale(rounded) end
            end
        end
    end
    UpdateTestFrame()
end)
targetScaleSlider:SetScript("OnValueChanged", function(self, value)
    local rounded = math.floor((value * 100) + 0.5) / 100 addonTable.GetDB().targetScale = rounded
    _G[self:GetName() .. "Text"]:SetText(addonTable.GetFallbackText("TEXT_TARSCALE") .. string.format("%.2fx", rounded))
    UpdateTestFrame()
end)
offsetSlider:SetScript("OnValueChanged", function(self, value)
    local rounded = math.floor(value + 0.5) addonTable.GetDB().xOffset = rounded
    _G[self:GetName() .. "Text"]:SetText(addonTable.GetFallbackText("TEXT_DIST") .. rounded .. "px")
    if type(TTP_RefreshAllNameplates) == "function" then TTP_RefreshAllNameplates() end
end)
alphaSlider:SetScript("OnValueChanged", function(self, value)
    local rounded = math.floor((value * 100) + 0.5) / 100 addonTable.GetDB().widgetAlpha = rounded
    _G[self:GetName() .. "Text"]:SetText(addonTable.GetFallbackText("TEXT_ALPHA") .. string.format("%d%%", math.floor(rounded * 100)))
    if TTP_RefreshAllNameplates then TTP_RefreshAllNameplates() end
    UpdateTestFrame()
end)
    addonTable.settingsCategoryObject = nil

local function RegisterAddonSettingsCategory()
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(optionsPanel, optionsPanel.name)
        Settings.RegisterAddOnCategory(category)
        addonTable.settingsCategoryObject = category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(optionsPanel)
    end
end

local syncFrame = CreateFrame("Frame")
syncFrame:RegisterEvent("ADDON_LOADED") syncFrame:RegisterEvent("PLAYER_LOGIN")
syncFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        _G.ThreatBuddyForeverDB = _G.ThreatBuddyForeverDB or {} local db = _G.ThreatBuddyForeverDB local currentDB = addonTable.GetDB and addonTable.GetDB() or {}
        glowCheck:SetChecked(currentDB.wispAnimation) soloCheck:SetChecked(currentDB.hideWhileSolo) petCheck:SetChecked(currentDB.showSoloWithPet)
        soundCheck:SetChecked(currentDB.enableSound) highlightCheck:SetChecked(currentDB.highlightTarget) filterCheck:SetChecked(currentDB.filterTrivial)
        charProfileCheck:SetChecked(db.useCharProfile) scaleSlider:SetValue(currentDB.widgetScale or 1.0) targetScaleSlider:SetValue(currentDB.targetScale or 1.35)
        offsetSlider:SetValue(currentDB.xOffset or 0)
        SyncWispControls(currentDB)
        alphaSlider:SetValue(currentDB.widgetAlpha or 1.0) 
        
        RefreshPanelStrings()
        RegisterAddonSettingsCategory()
    elseif event == "PLAYER_LOGIN" then 
        RefreshPanelStrings()
        if addonTable.SafeGetText and addonTable.SafeGetText("LOADED") ~= "" then print(addonTable.SafeGetText("LOADED")) end 
    end
end)

SLASH_THREATBUDDYFOREVER1 = "/tbf"
SlashCmdList.THREATBUDDYFOREVER = function(msg)
    local cmd, arg = (msg or ""):match("^%s*(%S+)%s*(.-)%s*$")
    cmd = string.lower(cmd or "")
    local currentDB = addonTable.GetDB and addonTable.GetDB() or {}
    if cmd == "scale" and arg then
        local num = tonumber(arg) if num and num >= 0.5 and num <= 2.5 then currentDB.widgetScale = num scaleSlider:SetValue(num) end
    elseif cmd == "test" then
        local mode = arg and arg:lower():match("^%s*(.-)%s*$") or ""
        if mode ~= "" and mode ~= "tank" and mode ~= "tank secure" and mode ~= "tank warning" and mode ~= "tank lost" then
            print("ThreatBuddyForever: /tbf test [tank [secure|warning|lost]]")
            return
        end
        local tankTest = mode == "tank" and "lost" or mode:match("^tank (.+)$")
        if testFrame and testFrame:IsShown() and (mode == "" or testFrame.tankTest == tankTest) then testFrame:Hide()
        else
            if not testFrame and addonTable.CreateNewSignalWidget then 
                testFrame = addonTable.CreateNewSignalWidget() 
            end
            if testFrame then
                testFrame.tankTest = tankTest
                testFrame.currentThreatDisplayValue = nil
                testFrame:SetParent(UIParent)
                testFrame:ClearAllPoints() testFrame:SetPoint(currentDB.point or "CENTER", UIParent, currentDB.point or "CENTER", currentDB.x or 0, currentDB.y or 100)
                if addonTable.SetSignalWidgetScale then
                    addonTable.SetSignalWidgetScale(testFrame, currentDB.widgetScale or 1.0)
                else
                    testFrame:SetScale(currentDB.widgetScale or 1.0)
                end
                testFrame:Show()
                UpdateTestFrame()
            end
        end
    elseif cmd == "wisp" then
        if addonTable.PrintWispDebug then addonTable.PrintWispDebug() end
    elseif cmd == "reset" then
        currentDB.point, currentDB.x, currentDB.y = "CENTER", 0, 0
        if testFrame then testFrame:ClearAllPoints() testFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 100) end
    else
        if type(ToggleOptionsFrame) == "function" then
            ToggleOptionsFrame()
            if addonTable.settingsCategoryObject and SettingsPanel then
                C_Timer.After(0.01, function()
                    pcall(function() Settings.OpenToCategory(addonTable.settingsCategoryObject:GetID()) end)
                end)
            end
        else
            if SettingsPanel and SettingsPanel:IsShown() then 
                SettingsPanel:Hide() 
            else 
                if Settings and Settings.OpenToCategory and addonTable.settingsCategoryObject then
                    pcall(function() Settings.OpenToCategory(addonTable.settingsCategoryObject:GetID()) end)
                else
                    ShowUIPanel(GameMenuFrame)
                end
            end
        end
    end
end
