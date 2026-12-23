local _, ns = ...

ns.AddSection("Vendor")

ns.AddOption("autoRepair", true, "Auto Repair",    "Repair all gear when you open a vendor that can repair.")
ns.AddOption("autoSell",   true, "Auto Sell Junk", "Sell all grey items when you open a vendor."            )

local function RepairAll()
    if not CanMerchantRepair() then
        return
    end

    local cost, canRepair = GetRepairAllCost()

    if not canRepair or cost == 0 then
        return
    end

    if cost > GetMoney() then
        ns.Print("Not enough money to repair (" .. GetMoneyString(cost) .. ").")

        return
    end

    RepairAllItems()

    ns.Print("Repaired for " .. GetMoneyString(cost) .. ".")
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
        ns.Print("Sold junk for " .. GetMoneyString(total) .. ".")
    end
end

local frame = CreateFrame("Frame")

frame:RegisterEvent("MERCHANT_SHOW")

frame:SetScript("OnEvent", function()
    if WowexDB.autoRepair then
        RepairAll()
    end

    if WowexDB.autoSell then
        SellJunk()
    end
end)
