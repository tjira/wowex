local _, ns = ...

if select(2, UnitClass("player")) ~= "MAGE" then
    return
end

local COOLDOWN = 60

local DISPLAY_TIME = 120

ns.defaults.portalAlert   =  true
ns.defaults.portalWhisper = false
ns.defaults.portalInvite  = false
ns.defaults.portalReply   =  true
ns.defaults.portalSolo    =  true

ns.defaults.portalMessage  = "Hi! I can make you a portal for 1g, sending you an invite."
ns.defaults.portalKeywords =                                                "port,portal"
ns.defaults.portalIgnore   =                       "water,food,table,wts,service,dalaran"
ns.defaults.portalRequire  =                         "buy,wtb,lf,lfm,need,anyone,someone"

ns.AddPanel("Mage", function(ui)
    ui.Header("Mage")

    ui.Section("Portal requests")

    ui.Checkbox("portalAlert",   "Alert me when someone asks for a portal")
    ui.Checkbox("portalWhisper", "Auto whisper the message below"         )
    ui.Checkbox("portalInvite",  "Auto invite"                            )
    ui.Checkbox("portalReply",   "Press Enter to whisper the requester"   )

    ui.TextBox("portalMessage",  "Whisper message")

    ui.Section("Matching")

    ui.Checkbox("portalSolo", "Ignore requests while I'm in a group")

    ui.TextBox("portalKeywords", "Keywords (comma separated)"                  )
    ui.TextBox("portalRequire",  "And also one of (comma separated)"           )
    ui.TextBox("portalIgnore",   "Ignore messages containing (comma separated)")
end)

local lastSeen = {}

local display = CreateFrame("Button", nil, UIParent)

display:SetPoint("TOP", 0, -120)

display:SetFrameStrata("HIGH")

display:Hide()

local background = display:CreateTexture(nil, "BACKGROUND")

background:SetAllPoints()

background:SetColorTexture(0, 0, 0, 0.6)

local displayText = display:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")

displayText:SetPoint("CENTER")

displayText:SetWidth(600)

display:SetScript("OnClick", display.Hide)

local function ShowRequest(name, text)
    displayText:SetText(name .. ": " .. text)

    display:SetSize(620, displayText:GetStringHeight() + 20)

    display:Show()

    local shownAt = GetTime()

    display.shownAt = shownAt

    C_Timer.After(DISPLAY_TIME, function()
        if display.shownAt == shownAt then
            display:Hide()
        end
    end)
end

local function SetReplyTarget(sender)
    local GetLastActiveWindow = ChatEdit_GetLastActiveWindow or (ChatFrameUtil and ChatFrameUtil.GetLastActiveWindow)

    local editBox = GetLastActiveWindow and GetLastActiveWindow() or DEFAULT_CHAT_FRAME.editBox

    if editBox and not editBox:HasFocus() then
        editBox:SetAttribute("chatType",   "WHISPER")
        editBox:SetAttribute("stickyType", "WHISPER")

        editBox:SetAttribute("tellTarget", sender)

        if editBox.UpdateHeader then
            editBox:UpdateHeader()
        elseif ChatEdit_UpdateHeader then
            ChatEdit_UpdateHeader(editBox)
        end
    end

    local SetLastTellTarget = ChatEdit_SetLastTellTarget or (ChatFrameUtil and ChatFrameUtil.SetLastTellTarget)

    if SetLastTellTarget then
        SetLastTellTarget(sender, "WHISPER")
    end
end

local function ContainsAny(text, list)
    for word in list:gmatch("[^,]+") do
        word = strtrim(word):lower():gsub("%p", "%%%0")

        if word ~= "" and text:find("%f[%w]" .. word .. "%f[%W]") then
            return true
        end
    end

    return false
end

local function IsPortalRequest(text)
    text = text:lower()

    return ContainsAny(text, WowexDB.portalKeywords) and ContainsAny(text, WowexDB.portalRequire) and not ContainsAny(text, WowexDB.portalIgnore)
end

local frame = CreateFrame("Frame")

frame:RegisterEvent("CHAT_MSG_CHANNEL")
frame:RegisterEvent("CHAT_MSG_SAY"    )
frame:RegisterEvent("CHAT_MSG_YELL"   )
frame:RegisterEvent("CHAT_MSG_WHISPER")

frame:SetScript("OnEvent", function(self, event, text, sender)
    if issecretvalue and (issecretvalue(text) or issecretvalue(sender)) then
        return
    end

    local name = Ambiguate(sender, "none")

    if name == UnitName("player") or not IsPortalRequest(text) then
        return
    end

    if WowexDB.portalSolo and IsInGroup() then
        return
    end

    if lastSeen[sender] and GetTime() - lastSeen[sender] < COOLDOWN then
        return
    end

    lastSeen[sender] = GetTime()

    if WowexDB.portalInvite then
        C_PartyInfo.InviteUnit(sender)
    end

    if WowexDB.portalReply then
        SetReplyTarget(sender)
    end

    if WowexDB.portalAlert then
        PlaySound(SOUNDKIT.RAID_WARNING, "Master")

        FlashClientIcon()

        RaidNotice_AddMessage(RaidWarningFrame, "Portal request from " .. name, ChatTypeInfo["RAID_WARNING"])

        ShowRequest(name, text)

        ns.Print("Portal request from " .. name .. ": " .. text)
    end

    if WowexDB.portalWhisper and WowexDB.portalMessage ~= "" then
        local SendChat = C_ChatInfo.SendChatMessage or SendChatMessage

        SendChat(WowexDB.portalMessage, "WHISPER", nil, sender)
    end
end)
