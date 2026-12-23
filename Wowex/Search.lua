local _, ns = ...

if not ns.GetCurrentPrices then
    return
end

local REFRESH_DELAY = 0.2
local LIVE_TIERS    = 50

local pending, refreshPending = {}, false

local frame = CreateFrame("Frame")

local function ScheduleRefresh()
    if refreshPending or not ns.RefreshCrafting then
        return
    end

    refreshPending = true

    C_Timer.After(REFRESH_DELAY, function()
        refreshPending = false

        ns.RefreshCrafting()

        if ns.RefreshBuying then
            ns.RefreshBuying()
        end
    end)
end

local function MarkSoldOut(itemID)
    local item = ns.GetCurrentPrices()[itemID]

    if item then
        item.tiers, item.quantity = nil, 0
    end

    ns.UpdateDeal(itemID, {})

    ScheduleRefresh()
end

local function SaveLevels(itemID, price, levels, quantity)
    local tiers, listed = ns.GetTiers(levels, LIVE_TIERS)

    ns.SavePrice(itemID, price, tiers, quantity or listed)

    ns.UpdateDeal(itemID, levels)

    ScheduleRefresh()
end

local function AdjustTiers(tiers, price)
    local adjusted = {}

    for index = 1, #(tiers or {}), 2 do
        if tiers[index] >= price then
            table.insert(adjusted, tiers[index])
            table.insert(adjusted, tiers[index + 1])
        end
    end

    if adjusted[1] ~= price then
        table.insert(adjusted, 1, 1)
        table.insert(adjusted, 1, price)
    end

    return adjusted
end

function ns.SendLookup(itemID, isCommodity)
    local itemKey = C_AuctionHouse.MakeItemKey(itemID)

    if isCommodity then
        C_AuctionHouse.SendSearchQuery(itemKey, { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }, false)
    else
        C_AuctionHouse.SendSellSearchQuery(itemKey, { { sortOrder = Enum.AuctionHouseSortOrder.Buyout, reverseSort = false } }, false)
    end
end

local function ProcessBrowseResults()
    local waiting = {}

    for _, result in ipairs(pending) do
        local info = C_AuctionHouse.GetItemKeyInfo(result.itemKey)

        if not info then
            table.insert(waiting, result)
        elseif info.isCommodity and result.minPrice > 0 and result.totalQuantity > 0 then
            local itemID = result.itemKey.itemID

            local item = ns.GetCurrentPrices()[itemID]

            ns.SavePrice(itemID, result.minPrice, AdjustTiers(item and item.tiers, result.minPrice), result.totalQuantity)

            ns.RemoveDealAbove(itemID, result.minPrice)

            ScheduleRefresh()
        end
    end

    pending = waiting
end

local function ProcessCommodity(itemID)
    local count = C_AuctionHouse.GetNumCommoditySearchResults(itemID)

    if count == 0 then
        if C_AuctionHouse.HasFullCommoditySearchResults(itemID) then
            MarkSoldOut(itemID)
        end

        return
    end

    local levels, own, price = {}, 0, nil

    for index = 1, count do
        local result = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, index)

        if result then
            local quantity = result.quantity - result.numOwnerItems

            price = math.min(result.unitPrice, price or result.unitPrice)

            own = own + result.numOwnerItems

            if quantity > 0 then
                levels[result.unitPrice] = (levels[result.unitPrice] or 0) + quantity
            end
        end
    end

    if price then
        SaveLevels(itemID, price, levels, C_AuctionHouse.GetCommoditySearchResultsQuantity(itemID) - own)
    end
end

local function ProcessItem(itemKey)
    local full = C_AuctionHouse.HasFullItemSearchResults(itemKey)

    local levels, price, last, sorted = {}, nil, 0, true

    for index = 1, C_AuctionHouse.GetNumItemSearchResults(itemKey) do
        local result = C_AuctionHouse.GetItemSearchResultInfo(itemKey, index)

        if result and result.buyoutAmount and result.buyoutAmount > 0 then
            local unitPrice = result.buyoutAmount / result.quantity

            price = math.min(unitPrice, price or unitPrice)

            sorted, last = sorted and unitPrice >= last, unitPrice

            if not result.containsOwnerItem then
                levels[unitPrice] = (levels[unitPrice] or 0) + result.quantity
            end
        end
    end

    if not full and not (price and sorted) then
        return
    end

    price = price and math.max(1, math.floor(price + 0.5))

    local itemID = itemKey.itemID

    if itemKey.itemSuffix and itemKey.itemSuffix ~= 0 then
        local item = ns.GetCurrentPrices()[itemID]

        if price and (not item or price < item.price) then
            ns.SavePrice(itemID, price, item and item.tiers, item and item.quantity or 1)

            ScheduleRefresh()
        end
    elseif price then
        SaveLevels(itemID, price, levels, not full and C_AuctionHouse.GetItemSearchResultsQuantity(itemKey) or nil)
    else
        MarkSoldOut(itemID)
    end
end

frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED"  )
frame:RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED"         )
frame:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED"    )
frame:RegisterEvent("COMMODITY_SEARCH_RESULTS_ADDED"      )
frame:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED"         )
frame:RegisterEvent("ITEM_SEARCH_RESULTS_ADDED"           )
frame:RegisterEvent("AUCTION_HOUSE_CLOSED"                )

frame:SetScript("OnEvent", function(_, event, payload)
    if event == "AUCTION_HOUSE_CLOSED" then
        pending = {}
    elseif not ns.IsAuctionHouseOpen() then
        return
    elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" or event == "COMMODITY_SEARCH_RESULTS_ADDED" then
        ProcessCommodity(payload)
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" or event == "ITEM_SEARCH_RESULTS_ADDED" then
        ProcessItem(payload)
    elseif event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
        if #pending > 0 then
            ProcessBrowseResults()
        end
    else
        if event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then
            pending = {}
        end

        for _, result in ipairs(event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" and payload or C_AuctionHouse.GetBrowseResults()) do
            table.insert(pending, result)
        end

        ProcessBrowseResults()
    end
end)
