local _, ns = ...

if not (ns.GetCurrentPrices and C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic) then
    return
end

local ALL           = "all"
local FEW_LISTED    = 2
local CUT           = 0.05
local NEUTRAL_CUT   = 0.15
local CAPTURE_DELAY = 0.5
local LOAD_RETRIES  = 3

ns.defaults.craftProfession = ALL
ns.defaults.craftKnownOnly  = true

local window, professionsButton

local retries, captured, capturePending = 0, {}, false

local frame = CreateFrame("Frame")

local function IsOwnProfession()
    local api = C_TradeSkillUI

    return not (api.IsNPCCrafting and api.IsNPCCrafting())
       and not (api.IsTradeSkillLinked and api.IsTradeSkillLinked())
       and not (api.IsTradeSkillGuild and api.IsTradeSkillGuild())
end

local function GetOpenProfession()
    local info = C_TradeSkillUI.GetBaseProfessionInfo()

    if info and info.professionID and info.professionID > 0 and IsOwnProfession() then
        return info
    end
end

function ns.KnowsRecipe(recipeID)
    if IsPlayerSpell(recipeID) then
        return true
    end

    local character = WowexPrices.recipes[UnitGUID("player")]

    for _, profession in pairs(character and character.professions or {}) do
        for _, recipe in ipairs(profession.list) do
            if recipe.id == recipeID then
                return recipe.learned == true
            end
        end
    end

    return false
end

local function ReadRecipe(recipeID)
    local info = C_TradeSkillUI.GetRecipeInfo(recipeID)

    if not info or info.isDummyRecipe or info.isRecraft or info.isSalvageRecipe or info.isGatheringRecipe then
        return
    end

    local schematic = C_TradeSkillUI.GetRecipeSchematic(recipeID, false)

    if not schematic then
        return
    end

    local recipe = {
        id        = recipeID,
        name      = info.name,
        icon      = info.icon,
        learned   = info.learned,
        output    = schematic.outputItemID,
        count     = schematic.outputItemID and (schematic.quantityMin + schematic.quantityMax) / 2 or 1,
        materials = {},
    }

    for _, slot in ipairs(schematic.reagentSlotSchematics) do
        if slot.required and slot.reagentType == Enum.CraftingReagentType.Basic then
            local reagent = slot.reagents[1]

            table.insert(recipe.materials, { id = reagent and reagent.itemID or 0, count = slot.quantityRequired })
        end
    end

    if #recipe.materials > 0 then
        return recipe
    end
end

local function CaptureRecipes()
    capturePending = false

    local profession = GetOpenProfession()

    if not profession or captured[profession.professionID] then
        return
    end

    local list = {}

    for _, recipeID in ipairs((C_TradeSkillUI.GetAllRecipeIDs or C_TradeSkillUI.GetFilteredRecipeIDs)()) do
        local recipe = ReadRecipe(recipeID)

        if recipe then
            table.insert(list, recipe)
        end
    end

    if #list == 0 then
        return
    end

    captured[profession.professionID] = true

    local guid = UnitGUID("player")

    local character = WowexPrices.recipes[guid] or { professions = {} }

    character.name = UnitName("player")

    character.professions[profession.professionID] = { name = profession.professionName, list = list }

    WowexPrices.recipes[guid] = character

    ns.RefreshCrafting()

    ns.UpdateOffers()
end

local function ScheduleCapture()
    if capturePending then
        return
    end

    capturePending = true

    C_Timer.After(CAPTURE_DELAY, CaptureRecipes)
end

local function SaveVendorPrices()
    for index = 1, GetMerchantNumItems() do
        local itemID = GetMerchantItemID(index)

        local info = C_MerchantFrame.GetItemInfo(index)

        if itemID and info and info.price > 0 and info.stackCount > 0 and info.numAvailable == -1 and not info.hasExtendedCost then
            WowexPrices.vendor[itemID] = info.price / info.stackCount
        end
    end
end

function ns.GetAuctionCost(item, count)
    if not item then
        return
    end

    if not item.tiers or (item.quantity or 0) < count then
        return item.price * count, true
    end

    local cost, remaining, last = 0, count, item.price

    for index = 1, #item.tiers, 2 do
        local taken = math.min(remaining, item.tiers[index + 1])

        last = item.tiers[index]

        cost = cost + last * taken

        remaining = remaining - taken
    end

    return cost + last * remaining, false
end

local function GetMaterialCost(prices, material)
    local cost, uncertain = ns.GetAuctionCost(prices[material.id], material.count)

    local vendor = WowexPrices.vendor[material.id]

    if vendor and (not cost or vendor * material.count <= cost) then
        return vendor * material.count, false, "Vendor"
    end

    return cost, uncertain, "AH"
end

function ns.GetMaterialCost(material)
    return GetMaterialCost(ns.GetCurrentPrices(), material)
end

local function CreateResult(recipe, prices, owner)
    local result = { recipe = recipe, owner = owner, cost = 0, materials = {} }

    for _, material in ipairs(recipe.materials) do
        local cost, uncertain, source = GetMaterialCost(prices, material)

        table.insert(result.materials, { id = material.id, count = material.count, cost = cost, uncertain = uncertain, source = source })

        if cost then
            result.cost = result.cost + cost
        else
            result.unknown = true
        end

        result.uncertain = result.uncertain or uncertain
    end

    if not recipe.output then
        result.enchant, result.loaded, result.icon = true, true, recipe.icon

        return result
    end

    local item = prices[recipe.output]

    local name, _, quality, _, _, _, _, _, _, icon, sell = C_Item.GetItemInfo(recipe.output)

    result.loaded  = name ~= nil
    result.quality = quality
    result.icon    = icon or C_Item.GetItemIconByID(recipe.output)
    result.listed  = item and item.quantity or 0

    local auction = item and item.price * (1 - (ns.IsNeutralHouse() and NEUTRAL_CUT or CUT)) or 0

    if auction > 0 and auction >= (sell or 0) then
        result.sale, result.source = auction * recipe.count, "AH"

        result.uncertain = result.uncertain or result.listed <= FEW_LISTED
    elseif sell and sell > 0 then
        result.sale, result.source = sell * recipe.count, "Vendor"
    end

    if result.sale and not result.unknown then
        result.profit = result.sale - result.cost
    end

    return result
end

function ns.CreateCraftResult(recipe, crafts)
    local scaled = { id = recipe.id, name = recipe.name, output = recipe.output, count = recipe.count * crafts, materials = {} }

    for _, material in ipairs(recipe.materials) do
        table.insert(scaled.materials, { id = material.id, count = material.count * crafts })
    end

    return CreateResult(scaled, ns.GetCurrentPrices())
end

local function GetSelectionKey(guid, professionID)
    return guid .. ":" .. professionID
end

local function GetResults()
    local prices = ns.GetCurrentPrices()

    local results, seen, loaded = {}, {}, true

    local function AddCharacter(guid, character)
        for professionID, profession in pairs(character.professions) do
            if WowexDB.craftProfession == ALL or WowexDB.craftProfession == GetSelectionKey(guid, professionID) then
                for _, recipe in ipairs(profession.list) do
                    if not seen[recipe.id] and (recipe.learned or not WowexDB.craftKnownOnly) then
                        seen[recipe.id] = recipe.learned

                        local result = CreateResult(recipe, prices, character.name)

                        loaded = loaded and result.loaded

                        table.insert(results, result)
                    end
                end
            end
        end
    end

    local player = UnitGUID("player")

    if WowexPrices.recipes[player] then
        AddCharacter(player, WowexPrices.recipes[player])
    end

    for guid, character in pairs(WowexPrices.recipes) do
        if guid ~= player then
            AddCharacter(guid, character)
        end
    end

    local unique, best = {}, {}

    for _, result in ipairs(results) do
        local id = result.recipe.id

        if not best[id] then
            best[id] = result

            table.insert(unique, result)
        elseif result.recipe.learned and not best[id].recipe.learned then
            best[id].recipe, best[id].owner = result.recipe, result.owner
        end
    end

    table.sort(unique, function(a, b)
        if a.profit and b.profit and a.profit ~= b.profit then
            return a.profit > b.profit
        elseif (a.profit == nil) ~= (b.profit == nil) then
            return a.profit ~= nil
        elseif a.enchant ~= b.enchant then
            return not a.enchant
        end

        return a.recipe.name < b.recipe.name
    end)

    return unique, loaded
end

local function MatchesSearch(name, search)
    name = name:lower()

    for word in search:lower():gmatch("%S+") do
        if not name:find(word, 1, true) then
            return false
        end
    end

    return true
end

local function FilterResults(results, search)
    local filtered = {}

    for _, result in ipairs(results) do
        if MatchesSearch(result.recipe.name, search) then
            table.insert(filtered, result)
        end
    end

    return filtered
end

function ns.RefreshCrafting()
    if not window or not window:IsVisible() then
        return
    end

    window.dropdown:GenerateMenu()

    local results, loaded = GetResults()

    local search = window.search:GetText()

    results = FilterResults(results, search)

    window:SetRows(results)

    local profitable, enchants = 0, 0

    for _, result in ipairs(results) do
        if result.enchant then
            enchants = enchants + 1
        elseif result.profit and result.profit > 0 then
            profitable = profitable + 1
        end
    end

    if not next(WowexPrices.recipes) then
        window.status:SetText("Open your profession windows once to load recipes.")
    elseif not next(ns.GetCurrentPrices()) then
        window.status:SetText("Scan the auction house to get prices.")
    elseif #results == 0 and search:find("%S") then
        window.status:SetText("No recipes match your search.")
    elseif enchants > 0 and enchants == #results then
        window.status:SetText("Enchants: " .. enchants)
    else
        window.status:SetText(profitable .. " of " .. (#results - enchants) .. " recipes make a profit." .. (enchants > 0 and "  Enchants: " .. enchants or ""))
    end

    if not loaded and retries < LOAD_RETRIES then
        retries = retries + 1

        C_Timer.After(1, ns.RefreshCrafting)
    end
end

local function FormatMoney(amount)
    amount = math.floor(math.abs(amount) + 0.5)

    return GetMoneyString(amount)
end

local function FormatProfit(result)
    if not result.profit then
        return "|cff999999Unknown|r"
    elseif result.profit < 0 then
        return "|cffff4040-" .. FormatMoney(result.profit) .. "|r"
    end

    return "|cff40ff40+" .. FormatMoney(result.profit) .. "|r"
end

local function GetItemName(itemID)
    return C_Item.GetItemNameByID(itemID) or ("Item " .. itemID)
end

local function UpdateRow(row, result)
    row:SetItem(result.recipe.name, result.quality, result.icon)

    if result.enchant then
        row.profit:SetText(result.unknown and "|cff999999Unknown|r" or (FormatMoney(result.cost) .. (result.uncertain and " ?" or "")))
    else
        row.profit:SetText(FormatProfit(result) .. (result.profit and result.uncertain and " ?" or ""))
    end

    if result.unknown then
        local missing = {}

        for _, material in ipairs(result.materials) do
            if not material.cost then
                table.insert(missing, GetItemName(material.id))
            end
        end

        row.details:SetText("No Price for " .. table.concat(missing, ", "))
    elseif result.enchant then
        row.details:SetText("Enchant, Cost of Materials")
    elseif not result.sale then
        row.details:SetText("Costs " .. FormatMoney(result.cost) .. "  No Sale Price")
    else
        row.details:SetText("Costs " .. FormatMoney(result.cost) .. "  Sells " .. FormatMoney(result.sale) .. (result.source == "Vendor" and " (Vendor)" or "  Listed " .. result.listed))
    end
end

local function OnRowEnter(row)
    local result = row.data

    if result.enchant then
        GameTooltip:SetSpellByID(result.recipe.id)
    else
        GameTooltip:SetItemByID(result.recipe.output)
    end

    GameTooltip:AddLine(" ")

    GameTooltip:AddLine("Materials")

    for _, material in ipairs(result.materials) do
        local cost = material.cost and (FormatMoney(material.cost) .. " (" .. material.source .. ")" .. (material.uncertain and " ?" or "")) or "Unknown"

        GameTooltip:AddDoubleLine(material.count .. "x " .. GetItemName(material.id), cost, 1, 1, 1, 1, 1, 1)
    end

    if result.sale then
        GameTooltip:AddDoubleLine("Sells for " .. (result.source == "Vendor" and "(Vendor)" or "(After Cut)"), FormatMoney(result.sale), nil, nil, nil, 1, 1, 1)
    end

    if not result.enchant then
        GameTooltip:AddDoubleLine("Profit per Craft", FormatProfit(result))
    elseif not result.unknown then
        GameTooltip:AddDoubleLine("Cost per Enchant", FormatMoney(result.cost), nil, nil, nil, 1, 1, 1)
    end

    GameTooltip:AddLine(result.recipe.learned and ("Known by " .. result.owner) or "Not Learned", 0.6, 0.6, 0.6)

    if result.uncertain then
        GameTooltip:AddLine("? Few or no current auctions, so a price may be unreliable.", 0.6, 0.6, 0.6, true)
    end
end

local function OnRowClick(row)
    local result = row.data

    if window.host ~= AuctionHouseFrame then
        C_TradeSkillUI.OpenRecipe(result.recipe.id)

        return
    end

    MenuUtil.CreateContextMenu(row, function(_, root)
        if ns.ShowBuying then
            root:CreateButton("Buy Materials", function()
                ns.ShowBuying(result.recipe)
            end)

            root:CreateDivider()
        end

        root:CreateTitle("Search for")

        if not result.enchant then
            root:CreateButton(GetItemName(result.recipe.output), function()
                ns.SearchItem(GetItemName(result.recipe.output))
            end)

            root:CreateDivider()
        end

        for _, material in ipairs(result.materials) do
            root:CreateButton(material.count .. "x " .. GetItemName(material.id), function()
                ns.SearchItem(GetItemName(material.id))
            end)
        end
    end)
end

local function IsSelected(key)
    return WowexDB.craftProfession == key
end

local function SetSelected(key)
    WowexDB.craftProfession = key

    retries = 0

    ns.RefreshCrafting()
end

local function BuildMenu(_, root)
    root:CreateRadio("All Professions", IsSelected, SetSelected, ALL)

    local entries = {}

    for guid, character in pairs(WowexPrices.recipes) do
        local own = guid == UnitGUID("player")

        for professionID, profession in pairs(character.professions) do
            table.insert(entries, {
                own  = own,
                name = own and profession.name or (profession.name .. " (" .. character.name .. ")"),
                key  = GetSelectionKey(guid, professionID),
            })
        end
    end

    table.sort(entries, function(a, b)
        if a.own ~= b.own then
            return a.own
        end

        return a.name < b.name
    end)

    for _, entry in ipairs(entries) do
        root:CreateRadio(entry.name, IsSelected, SetSelected, entry.key)
    end
end

local function CreateWindow()
    window = ns.CreateListWindow("Crafting Profit", UpdateRow, OnRowClick, OnRowEnter)

    window.dropdown = CreateFrame("DropdownButton", nil, window, "WowStyle1DropdownTemplate")

    window.dropdown:SetPoint("TOPLEFT", 12, -52)

    window.dropdown:SetWidth(200)

    window.dropdown:SetupMenu(BuildMenu)

    local checkbox = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")

    checkbox:SetSize(24, 24)

    checkbox:SetPoint("LEFT", window.dropdown, "RIGHT", 12, 0)

    checkbox:SetScript("OnClick", function(self)
        WowexDB.craftKnownOnly = self:GetChecked()

        retries = 0

        ns.RefreshCrafting()
    end)

    local label = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")

    label:SetPoint("LEFT", checkbox, "RIGHT", 2, 0)

    label:SetText("Known Only")

    window.search = CreateFrame("EditBox", nil, window, "SearchBoxTemplate")

    window.search:SetPoint("TOPLEFT", 18, -84)

    window.search:SetPoint("RIGHT", -14, 0)

    window.search:SetHeight(20)

    window.search:SetAutoFocus(false)

    window.search:HookScript("OnTextChanged", ns.RefreshCrafting)

    window.scrollBox:SetPoint("TOPLEFT", 10, -110)

    window:SetScript("OnShow", function()
        checkbox:SetChecked(WowexDB.craftKnownOnly)

        retries = 0

        ns.RefreshCrafting()
    end)
end

function ns.ToggleCrafting(host)
    if not window then
        CreateWindow()
    end

    ns.ToggleListWindow(window, host)
end

function ns.CreateCraftingButton(host, neighbor)
    local button = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")

    button:SetSize(120, 22)

    if neighbor then
        button:SetPoint("RIGHT", neighbor, "LEFT", -4, 0)
    else
        button:SetPoint("TOPRIGHT", host, "BOTTOMRIGHT", -8, -2)
    end

    button:SetText("Crafting Profit")

    button:SetScript("OnClick", function()
        local profession = host ~= AuctionHouseFrame and GetOpenProfession()

        local guid = UnitGUID("player")

        local character = WowexPrices.recipes[guid]

        if profession and character and character.professions[profession.professionID] then
            WowexDB.craftProfession = GetSelectionKey(guid, profession.professionID)
        end

        ns.ToggleCrafting(host)
    end)

    return button
end

frame:RegisterEvent("TRADE_SKILL_SHOW"       )
frame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
frame:RegisterEvent("TRADE_SKILL_CLOSE"      )
frame:RegisterEvent("NEW_RECIPE_LEARNED"     )
frame:RegisterEvent("MERCHANT_SHOW"          )
frame:RegisterEvent("MERCHANT_UPDATE"        )

frame:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_SHOW" or event == "MERCHANT_UPDATE" then
        SaveVendorPrices()
    elseif event == "TRADE_SKILL_CLOSE" then
        captured = {}
    else
        if event == "NEW_RECIPE_LEARNED" then
            captured = {}
        elseif event == "TRADE_SKILL_SHOW" then
            C_Timer.After(0, function()
                if ProfessionsFrame and not professionsButton then
                    professionsButton = ns.CreateCraftingButton(ProfessionsFrame)
                end
            end)
        end

        ScheduleCapture()
    end
end)
