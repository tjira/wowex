local _, ns = ...

if not (C_AuctionHouse and C_AuctionHouse.ReplicateItems and TooltipDataProcessor) then
    return
end

local SCAN_COOLDOWN = 15 * 60
local SCAN_TIMEOUT  = 180
local BATCH_SIZE    = 1000
local NEUTRAL       = "Blackwater"
local HISTORY_DAYS  = 14
local PRICE_TIERS   = 5

ns.AddSection("Auction house")

ns.AddOption("auctionPrices", true, "Show auction prices", "Show the last scanned auction house price in item tooltips. Scan with the button below the auction house window.")

local button, scan

local currentHouse

local frame = CreateFrame("Frame")

local function GetHouseKey(house)
    local legacy = GetRealmName():gsub("^.*Realm %d+%s*", "") .. " " .. house

    local preset = C_GameRules and C_GameRules.GetForeverExperiencePreset and C_GameRules.GetForeverExperiencePreset()

    if not preset then
        return legacy
    end

    local key = "Ruleset " .. preset .. " " .. house

    local houses = WowexPrices.houses

    if not houses[key] and houses[legacy] then
        houses[key], houses[legacy] = houses[legacy], nil
    end

    return key
end

function ns.GetCurrentHouseKey()
    return GetHouseKey(currentHouse or UnitFactionGroup("player"))
end

local function DetectHouse()
    if UnitExists("npc") then
        return UnitFactionGroup("npc") or NEUTRAL
    end

    return UnitFactionGroup("player")
end

local function UpdateButton()
    if not button then
        return
    end

    local remaining = (WowexPrices.nextScan or 0) - time()

    local busy = scan and not scan.late

    if busy then
        button:SetText("Scanning...")
    elseif remaining > 0 then
        button:SetText(("Scan (%d:%02d)"):format(math.floor(remaining / 60), remaining % 60))
    else
        button:SetText("Scan Prices")
    end

    button:SetEnabled(not busy and remaining <= 0)
end

local function StopScan(message)
    scan = nil

    frame:UnregisterEvent("REPLICATE_ITEM_LIST_UPDATE")

    frame:SetScript("OnUpdate", nil)

    UpdateButton()

    ns.Print(message)
end

local function SaveHistory(key, prices)
    local history = WowexPrices.history[key] or {}

    history[date("%Y-%m-%d")] = prices

    local oldest = date("%Y-%m-%d", time() - HISTORY_DAYS * 86400)

    for day in pairs(history) do
        if day <= oldest then
            history[day] = nil
        end
    end

    WowexPrices.history[key] = history
end

function ns.GetTiers(levels, limit)
    local sorted, quantity = {}, 0

    for price, count in pairs(levels) do
        table.insert(sorted, { price, count })

        quantity = quantity + count
    end

    table.sort(sorted, function(a, b)
        return a[1] < b[1]
    end)

    local tiers = {}

    for index = 1, math.min(limit or PRICE_TIERS, #sorted) do
        table.insert(tiers, math.ceil(sorted[index][1]))
        table.insert(tiers, sorted[index][2])
    end

    return tiers, quantity
end

function ns.IsAuctionHouseOpen()
    return currentHouse ~= nil
end

function ns.SavePrice(itemID, price, tiers, quantity)
    local key = ns.GetCurrentHouseKey()

    WowexPrices.houses[key] = WowexPrices.houses[key] or {}

    WowexPrices.houses[key][itemID] = { price = price, time = time(), tiers = tiers, quantity = quantity }

    local today = WowexPrices.history[key] and WowexPrices.history[key][date("%Y-%m-%d")]

    if today then
        today[itemID] = price
    end
end

function ns.IsNeutralHouse()
    return currentHouse == NEUTRAL
end

function ns.GetCurrentPrices()
    return WowexPrices.houses[ns.GetCurrentHouseKey()] or {}
end

local function SaveScan()
    local key = GetHouseKey(scan.house)

    local items = WowexPrices.houses[key] or {}

    local now, count = time(), 0

    for _, item in pairs(items) do
        item.tiers, item.quantity = nil, 0
    end

    for itemID, price in pairs(scan.prices) do
        local tiers, quantity = ns.GetTiers(scan.levels[itemID] or {})

        items[itemID] = { price = price, time = now, tiers = tiers, quantity = quantity }

        count = count + 1
    end

    WowexPrices.houses[key] = items

    SaveHistory(key, scan.prices)

    local levels = scan.levels

    StopScan("Scan complete, saved prices of " .. count .. " items from " .. scan.total .. " auctions.")

    ns.FindDeals(key, levels)

    if ns.RefreshCrafting then
        ns.RefreshCrafting()
    end
end

local function ProcessBatch()
    scan.total = math.max(scan.total, C_AuctionHouse.GetNumReplicateItems())

    local player = UnitName("player")

    local last = math.min(scan.index + BATCH_SIZE, scan.total) - 1

    for index = scan.index, last do
        local _, _, count, _, _, _, _, _, _, buyout, _, _, _, owner, _, _, itemID = C_AuctionHouse.GetReplicateItemInfo(index)

        if itemID and count and count > 0 and buyout and buyout > 0 then
            local price = math.max(1, math.floor(buyout / count + 0.5))

            scan.prices[itemID] = math.min(price, scan.prices[itemID] or price)

            if owner ~= player then
                local levels = scan.levels[itemID] or {}

                levels[buyout / count] = (levels[buyout / count] or 0) + count

                scan.levels[itemID] = levels
            end
        end
    end

    scan.index = last + 1

    if scan.index >= scan.total then
        SaveScan()
    end
end

local function StartScan()
    local current = { house = currentHouse, prices = {}, levels = {}, index = 0, started = time() }

    scan = current

    WowexPrices.nextScan = time() + SCAN_COOLDOWN

    frame:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")

    C_AuctionHouse.ReplicateItems()

    UpdateButton()

    ns.Print("Scanning, this can take a minute or more. Keep the auction house open.")

    C_Timer.After(SCAN_TIMEOUT, function()
        if scan == current and not current.total then
            current.late = true

            WowexPrices.nextScan = nil

            UpdateButton()

            ns.Print("No reply from the auction house yet. The game allows one full scan every 15 minutes, so you may have to try again later.")
        end
    end)
end

local function CreateButton()
    if button or not AuctionHouseFrame then
        return
    end

    button = CreateFrame("Button", nil, AuctionHouseFrame, "UIPanelButtonTemplate")

    button:SetSize(130, 22)

    button:SetPoint("TOPRIGHT", AuctionHouseFrame, "BOTTOMRIGHT", -8, -2)

    button:SetScript("OnClick", StartScan)

    button:SetScript("OnShow", UpdateButton)

    C_Timer.NewTicker(1, UpdateButton)

    UpdateButton()

    local dealsButton = ns.CreateDealsButton(button)

    if ns.CreateCraftingButton then
        ns.CreateCraftingButton(AuctionHouseFrame, dealsButton)
    end
end

frame:RegisterEvent("AUCTION_HOUSE_SHOW"  )
frame:RegisterEvent("AUCTION_HOUSE_CLOSED")

frame:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_SHOW" then
        currentHouse = DetectHouse()

        C_Timer.After(0, CreateButton)
    elseif event == "AUCTION_HOUSE_CLOSED" then
        currentHouse = nil

        if scan then
            StopScan("Scan cancelled because the auction house was closed.")
        end
    elseif scan and not scan.total then
        local total = C_AuctionHouse.GetNumReplicateItems()

        if total > 0 then
            scan.total = total
            scan.late  = nil

            WowexPrices.nextScan = scan.started + SCAN_COOLDOWN

            UpdateButton()

            frame:UnregisterEvent("REPLICATE_ITEM_LIST_UPDATE")

            frame:SetScript("OnUpdate", ProcessBatch)
        end
    end
end)

function ns.FormatAge(seconds)
    if seconds < 60 then
        return "just now"
    elseif seconds < 3600 then
        return math.floor(seconds / 60) .. "m ago"
    elseif seconds < 86400 then
        return math.floor(seconds / 3600) .. "h ago"
    end

    return math.floor(seconds / 86400) .. "d ago"
end

local function GetStackCount(guid)
    local location = guid and C_Item.GetItemLocation and C_Item.GetItemLocation(guid)

    if location and C_Item.DoesItemExist(location) then
        return C_Item.GetStackCount(location)
    end

    return 1
end

local function AddPriceLine(tooltip, data, house, label)
    local items = WowexPrices.houses[GetHouseKey(house)]

    local item = items and items[data.id]

    if not item then
        return
    end

    local text = GetMoneyString(item.price)

    local count = GetStackCount(data.guid)

    if count > 1 then
        text = text .. " (x" .. count .. ": " .. GetMoneyString(item.price * count) .. ")"
    end

    tooltip:AddDoubleLine(label .. " (" .. ns.FormatAge(time() - item.time) .. ")", text, nil, nil, nil, 1, 1, 1)
end

ns.OnLoad(function()
    WowexPrices = WowexPrices or {}

    WowexPrices.houses  = WowexPrices.houses  or {}
    WowexPrices.history = WowexPrices.history or {}
    WowexPrices.deals   = WowexPrices.deals   or {}
    WowexPrices.vendor  = WowexPrices.vendor  or {}
    WowexPrices.recipes = WowexPrices.recipes or {}
    WowexPrices.mail    = WowexPrices.mail    or {}

    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        if not WowexDB.auctionPrices or not data then
            return
        end

        if issecretvalue and (issecretvalue(data.id) or issecretvalue(data.guid)) then
            return
        end

        if not data.id then
            return
        end

        AddPriceLine(tooltip, data, UnitFactionGroup("player"), "AH")

        AddPriceLine(tooltip, data, NEUTRAL, "Blackwater AH")
    end)
end)
