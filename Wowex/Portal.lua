local _, ns = ...

if select(2, UnitClass("player")) ~= "MAGE" then
    return
end

local COOLDOWN = 60

ns.defaults.portalAlert   =  true
ns.defaults.portalWhisper = false
ns.defaults.portalInvite  = false
ns.defaults.portalReply   =  true
ns.defaults.portalSolo    =  true

ns.defaults.portalMessage  = "Hi! I can make you a portal for 1g, sending you an invite."
ns.defaults.portalKeywords =                                                "port,portal"
ns.defaults.portalIgnore   =                               "water,food,table,wts,service"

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
    ui.TextBox("portalIgnore",   "Ignore messages containing (comma separated)")
end)

local lastSeen = {}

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

    return ContainsAny(text, WowexDB.portalKeywords) and not ContainsAny(text, WowexDB.portalIgnore)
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

        ns.Print("Portal request from " .. name .. ": " .. text)
    end

    if WowexDB.portalWhisper and WowexDB.portalMessage ~= "" then
        local SendChat = C_ChatInfo.SendChatMessage or SendChatMessage

        SendChat(WowexDB.portalMessage, "WHISPER", nil, sender)
    end
end)
