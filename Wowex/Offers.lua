local _, ns = ...

local CLICK_DELAY   =  10
local MAX_LENGTH    = 255
local BUTTON_WIDTH  = 210
local BUTTON_HEIGHT =  24

local ORDER = { "portal", "tailoring", "enchanting", "tailoringEnchanting", "fieryWeapon" }

local CITY_MAPS = {
    [1453] = true,
    [1454] = true,
    [1455] = true,
    [1456] = true,
    [1457] = true,
    [1458] = true,
}

local offers = {}

local bar

ns.defaults.offerCitiesOnly = true

local function FindChannel(wanted)
    wanted = strtrim(wanted):lower()

    local channels = { GetChannelList() }

    for i = 1, #channels, 3 do
        local id, name, disabled = channels[i], channels[i + 1], channels[i + 2]

        local base = name:lower():gsub("%s+%-%s.*$", "")

        if not disabled and (tonumber(wanted) == id or base == wanted or base:match("%((.-)%)$") == wanted) then
            return id, name
        end
    end
end

local function GetMessage(offer)
    local link = offer.getLink and offer.getLink() or offer.name

    return (strtrim(WowexDB[offer.key .. "OfferMessage"]):gsub("{link}", function()
        return link
    end))
end

local function SendOffer(offer)
    local message = GetMessage(offer)

    if message == "" then
        ns.Print("The offer message is empty. Set it in the options under Offers.")

        return
    end

    if #message > MAX_LENGTH then
        ns.Print("The offer message is too long. Shorten it in the options under Offers.")

        return
    end

    local wanted = WowexDB[offer.key .. "OfferChannel"]

    local channel = FindChannel(wanted)

    if not channel then
        ns.Print("You are not in the channel \"" .. wanted .. "\" here. Some channels only work in cities. You can change the channel in the options under Offers.")

        return
    end

    local SendChat = C_ChatInfo.SendChatMessage or SendChatMessage

    SendChat(message, "CHANNEL", nil, channel)

    offer.button:Disable()

    C_Timer.After(CLICK_DELAY, function()
        offer.button:Enable()
    end)
end

local function ShowTooltip(self)
    local offer = self.offer

    local wanted = WowexDB[offer.key .. "OfferChannel"]

    local id, name = FindChannel(wanted)

    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

    GameTooltip:AddLine("Offer " .. offer.name)

    GameTooltip:AddLine(GetMessage(offer), 1, 1, 1, true)

    if id then
        GameTooltip:AddLine("Click to send to " .. id .. ". " .. name, 0, 1, 0)
    else
        GameTooltip:AddLine("Not in channel: " .. wanted, 1, 0.2, 0.2)
    end

    local hint = offer.getHint and WowexDB[offer.key .. "OfferMessage"]:find("{link}", 1, true) and offer.getHint()

    if hint then
        GameTooltip:AddLine(hint, 1, 0.8, 0, true)
    end

    GameTooltip:AddLine("Drag to move.", 0.6, 0.6, 0.6)

    GameTooltip:Show()
end

local function SavePosition()
    bar:StopMovingOrSizing()

    local point, _, relativePoint, x, y = bar:GetPoint()

    WowexDB.offerPosition = { point = point, relativePoint = relativePoint, x = x, y = y }
end

local function CreateOfferButton(offer)
    local button = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")

    button:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)

    button:SetText("Offer " .. offer.name)

    button.offer = offer

    button:RegisterForDrag("LeftButton")

    button:SetScript("OnDragStart", function()
        bar:StartMoving()
    end)

    button:SetScript("OnDragStop", SavePosition)

    button:SetScript("OnClick", function()
        SendOffer(offer)
    end)

    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)

    offer.button = button
end

local function IsInCity()
    if IsInInstance() then
        return false
    end

    local mapID = C_Map.GetBestMapForUnit("player")

    while mapID and mapID > 0 do
        if CITY_MAPS[mapID] or (C_Map.IsCityMap and C_Map.IsCityMap(mapID)) then
            return true
        end

        local info = C_Map.GetMapInfo(mapID)

        mapID = info and info.parentMapID
    end

    return false
end

local function UpdateBar()
    local count = 0

    for _, offer in ipairs(offers) do
        local available = WowexDB[offer.key .. "OfferShown"] and (not offer.isAvailable or offer.isAvailable())

        offer.button:SetShown(available)

        if available then
            offer.button:ClearAllPoints()

            offer.button:SetPoint("TOP", 0, -count * BUTTON_HEIGHT)

            count = count + 1
        end
    end

    bar:SetSize(BUTTON_WIDTH, math.max(count, 1) * BUTTON_HEIGHT)

    bar:SetShown(count > 0 and (not WowexDB.offerCitiesOnly or IsInCity()))
end

local function GetRank(offer)
    return tIndexOf(ORDER, offer.key) or #ORDER + 1
end

function ns.AddOffer(offer)
    ns.defaults[offer.key .. "OfferShown"]   = true
    ns.defaults[offer.key .. "OfferMessage"] = offer.message
    ns.defaults[offer.key .. "OfferChannel"] = offer.channel

    local index = #offers + 1

    while index > 1 and GetRank(offers[index - 1]) > GetRank(offer) do
        index = index - 1
    end

    table.insert(offers, index, offer)
end

ns.AddPanel("Offers", function(ui)
    ui.Header("Offers")

    ui.Checkbox("offerCitiesOnly", "Show the Buttons Only in Cities", nil, UpdateBar)

    for _, offer in ipairs(offers) do
        ui.Checkbox(offer.key .. "OfferShown", "Show the Offer " .. offer.name .. " Button", nil, UpdateBar)

        ui.TextBox(offer.key .. "OfferMessage", offer.getLink and "Message ({link} Is Replaced with the Link)" or "Message")
        ui.TextBox(offer.key .. "OfferChannel", "Channel Name or Number")
    end
end)

ns.OnLoad(function()
    bar = CreateFrame("Frame", nil, UIParent)

    bar:SetMovable(true)

    bar:SetClampedToScreen(true)

    local position = WowexDB.offerPosition

    if position then
        bar:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    else
        bar:SetPoint("LEFT", UIParent, "LEFT", 20, 0)
    end

    for _, offer in ipairs(offers) do
        CreateOfferButton(offer)
    end

    UpdateBar()

    bar:RegisterEvent("PLAYER_ENTERING_WORLD")
    bar:RegisterEvent("SKILL_LINES_CHANGED"  )

    bar:RegisterEvent("ZONE_CHANGED"         )
    bar:RegisterEvent("ZONE_CHANGED_INDOORS" )
    bar:RegisterEvent("ZONE_CHANGED_NEW_AREA")

    bar:SetScript("OnEvent", function(_, event)
        UpdateBar()

        if event == "PLAYER_ENTERING_WORLD" then
            C_Timer.After(1, UpdateBar)
        end
    end)
end)
