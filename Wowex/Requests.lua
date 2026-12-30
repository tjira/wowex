local _, ns = ...

local COOLDOWN = 60

local DISPLAY_TIME = 120

ns.defaults.requestsAlert   =  true
ns.defaults.requestsWhisper = false
ns.defaults.requestsInvite  = false
ns.defaults.requestsReply   =  true
ns.defaults.requestsSolo    =  true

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

local function FindTarget(group, targets, text)
    text = text:lower()

    if not ContainsAny(text, WowexDB[group .. "Require"]) or ContainsAny(text, WowexDB[group .. "Ignore"]) then
        return
    end

    for _, target in ipairs(targets) do
        if ContainsAny(text, WowexDB[target.key .. "Keywords"]) and (not target.isAvailable or target.isAvailable()) then
            return target
        end
    end
end

function ns.AddRequestAlert(group, targets)
    local lastSeen = {}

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

        if name == UnitName("player") then
            return
        end

        local target = FindTarget(group, targets, text)

        if not target then
            return
        end

        if WowexDB.requestsSolo and IsInGroup() then
            return
        end

        local seenKey = target.key .. ":" .. sender

        if lastSeen[seenKey] and GetTime() - lastSeen[seenKey] < COOLDOWN then
            return
        end

        lastSeen[seenKey] = GetTime()

        if WowexDB.requestsInvite then
            C_PartyInfo.InviteUnit(sender)
        end

        if WowexDB.requestsReply then
            SetReplyTarget(sender)
        end

        if WowexDB.requestsAlert then
            PlaySound(SOUNDKIT.RAID_WARNING, "Master")

            FlashClientIcon()

            RaidNotice_AddMessage(RaidWarningFrame, target.title .. " Request from " .. name, ChatTypeInfo["RAID_WARNING"])

            ShowRequest(name, text)

            ns.Print(target.title .. " request from " .. name .. ": " .. text)
        end

        local message = ns.FillIn(WowexDB[target.key .. "Message"], target.placeholders)

        if WowexDB.requestsWhisper and message ~= "" then
            local SendChat = C_ChatInfo.SendChatMessage or SendChatMessage

            SendChat(message, "WHISPER", nil, sender)
        end
    end)
end

ns.AddPanel("Requests", function(ui)
    ui.Header("Requests")

    ui.Section("When Someone Asks for a Portal or a Priced Craft")

    ui.Checkbox("requestsAlert",   "Alert Me"                               )
    ui.Checkbox("requestsWhisper", "Auto Whisper the Message of the Service")
    ui.Checkbox("requestsInvite",  "Auto Invite"                            )
    ui.Checkbox("requestsReply",   "Press Enter to Whisper the Requester"   )
    ui.Checkbox("requestsSolo",    "Ignore Requests While I'm in a Group"   )
end)
