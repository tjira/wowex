local _, ns = ...

if select(2, UnitClass("player")) ~= "MAGE" then
    return
end

local COOLDOWN = 60

ns.defaults.portalAlert   =  true
ns.defaults.portalWhisper = false
ns.defaults.portalInvite  = false

ns.defaults.portalMessage  = "Hi! I can make you a portal for 1g, sending you an invite."
ns.defaults.portalKeywords =         "wtb portal,lf portal,need portal,portal to,lf mage"

ns.AddPanel("Mage", function(ui)
    ui.Header("Portal requests")

    ui.Checkbox("portalAlert",   "Alert me when someone asks for a portal")
    ui.Checkbox("portalWhisper", "Auto whisper the message below"         )
    ui.Checkbox("portalInvite",  "Auto invite"                            )

    ui.TextBox("portalMessage",  "Whisper message"           )
    ui.TextBox("portalKeywords", "Keywords (comma separated)")
end)

local lastSeen = {}

local function IsPortalRequest(text)
    text = text:lower()

    for keyword in WowexDB.portalKeywords:gmatch("[^,]+") do
        keyword = strtrim(keyword):lower()

        if keyword ~= "" and text:find(keyword, 1, true) then
            return true
        end
    end

    return false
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

    if lastSeen[sender] and GetTime() - lastSeen[sender] < COOLDOWN then
        return
    end

    lastSeen[sender] = GetTime()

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

    if WowexDB.portalInvite then
        C_PartyInfo.InviteUnit(sender)
    end
end)
