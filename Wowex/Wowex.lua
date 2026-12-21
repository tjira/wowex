local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99Wowex:|r " .. msg)
end

local function RepairAll()
    if not CanMerchantRepair() then
        return
    end

    local cost, canRepair = GetRepairAllCost()

    if not canRepair or cost == 0 then
        return
    end

    if cost > GetMoney() then
        Print("Not enough money to repair (" .. GetMoneyString(cost) .. ").")

        return
    end

    RepairAllItems()

    Print("Repaired for " .. GetMoneyString(cost) .. ".")
end

local function SellJunk()
    local total = 0

    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local item = C_Container.GetContainerItemInfo(bag, slot)

            if item and item.quality == Enum.ItemQuality.Poor and not item.hasNoValue then
                local price = select(11, C_Item.GetItemInfo(item.itemID)) or 0

                total = total + price * item.stackCount

                C_Container.UseContainerItem(bag, slot)
            end
        end
    end

    if total > 0 then
        Print("Sold junk for " .. GetMoneyString(total) .. ".")
    end
end

local vendorFrame = CreateFrame("Frame")

vendorFrame:RegisterEvent("MERCHANT_SHOW")

vendorFrame:SetScript("OnEvent", function()
    RepairAll()

    SellJunk()
end)

local function SetWaypoint(x, y)
    local mapID = C_Map.GetBestMapForUnit("player")

    if not mapID or not C_Map.CanSetUserWaypointOnMap(mapID) then
        Print("You can't place a pin on this map.")

        return
    end

    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapID, x / 100, y / 100))

    Print(string.format("Pin placed at %.1f, %.1f.", x, y))
end

local function ClearWaypoint()
    C_Map.ClearUserWaypoint()

    Print("Pin removed.")
end

SLASH_WOWEX1 = "/wx"

SlashCmdList["WOWEX"] = function(msg)
    local cmd, rest = msg:lower():match("^(%S*)%s*(.-)%s*$")

    if cmd == "way" then
        if rest == "clear" then
            ClearWaypoint()
        else
            local x, y = rest:match("^([%d.]+)[%s,]+([%d.]+)$")

            x, y = tonumber(x), tonumber(y)

            if x and y then
                SetWaypoint(x, y)
            else
                Print("Usage: /wx way <x> <y>, for example /wx way 45.2 67.8, or /wx way clear")
            end
        end
    else
        Print("Commands: /wx way")
    end
end
