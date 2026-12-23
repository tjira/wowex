local _, ns = ...

local COOLDOWN = 60

local DISPLAY_TIME = 120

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

local function IsRequest(key, text)
    text = text:lower()

    return ContainsAny(text, WowexDB[key .. "Keywords"]) and ContainsAny(text, WowexDB[key .. "Require"]) and not ContainsAny(text, WowexDB[key .. "Ignore"])
end

function ns.AddRequestAlert(key, title, isAvailable)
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

        if name == UnitName("player") or not IsRequest(key, text) then
            return
        end

        if isAvailable and not isAvailable() then
            return
        end

        if WowexDB[key .. "Solo"] and IsInGroup() then
            return
        end

        if lastSeen[sender] and GetTime() - lastSeen[sender] < COOLDOWN then
            return
        end

        lastSeen[sender] = GetTime()

        if WowexDB[key .. "Invite"] then
            C_PartyInfo.InviteUnit(sender)
        end

        if WowexDB[key .. "Reply"] then
            SetReplyTarget(sender)
        end

        if WowexDB[key .. "Alert"] then
            PlaySound(SOUNDKIT.RAID_WARNING, "Master")

            FlashClientIcon()

            RaidNotice_AddMessage(RaidWarningFrame, title .. " Request from " .. name, ChatTypeInfo["RAID_WARNING"])

            ShowRequest(name, text)

            ns.Print(title .. " request from " .. name .. ": " .. text)
        end

        local message = WowexDB[key .. "Message"]

        if WowexDB[key .. "Whisper"] and message ~= "" then
            local SendChat = C_ChatInfo.SendChatMessage or SendChatMessage

            SendChat(message, "WHISPER", nil, sender)
        end
    end)
end
