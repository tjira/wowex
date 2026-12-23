local ADDON_NAME, ns = ...

if not (ns.CreateCraftResult and C_AuctionHouse.StartCommoditiesPurchase) then
    return
end

local QUOTE_TIMEOUT   = 10
local BUY_TIMEOUT     = 15
local CLICK_DELAY     = 0.7
local WARNING_DELAY   = 2
local MAIL_EXPIRY     = 3 * 86400
local CHECK_TIMEOUT   = 6
local CHECK_LIFETIME  = 60
local BIND_ON_PICKUP  = 1

local IDLE, CHECKING, QUOTING, QUOTED, BUYING, UNSURE = "idle", "checking", "quoting", "quoted", "buying", "unsure"

local window, recipe, order, message, check, checked, offer

local state, crafts, skipped, unlockTime, starting, manual = IDLE, 1, {}, 0, false, false

local frame = CreateFrame("Frame")

local function GetName(itemID)
    return C_Item.GetItemNameByID(itemID) or ("Item " .. itemID)
end

local function FormatMoney(amount)
    return GetMoneyString(math.floor(amount + 0.5))
end

local function GetOwned(itemID)
    return C_Item.GetItemCount(itemID, true, false, true)
end

local function GetMail()
    local guid = UnitGUID("player")

    WowexPrices.mail[guid] = WowexPrices.mail[guid] or {}

    return WowexPrices.mail[guid]
end

local function UpdateMail()
    local mail = GetMail()

    for itemID, entry in pairs(mail) do
        local owned = GetOwned(itemID)

        if owned > entry.owned then
            entry.count = entry.count - (owned - entry.owned)
        end

        entry.owned = owned

        if entry.count <= 0 or time() - entry.time > MAIL_EXPIRY then
            mail[itemID] = nil
        end
    end
end

local function AddMail(itemID, count)
    local mail = GetMail()

    local entry = mail[itemID] or { count = 0 }

    entry.count, entry.owned, entry.time = entry.count + count, GetOwned(itemID), time()

    mail[itemID] = entry
end

local function IsCommodity(itemID)
    local info = C_AuctionHouse.GetItemKeyInfo(C_AuctionHouse.MakeItemKey(itemID))

    if info then
        return info.isCommodity
    end
end

local function GetMaterials()
    local rows, mail = {}, GetMail()

    for _, material in ipairs(recipe.materials) do
        local need = material.count * crafts

        local owned = GetOwned(material.id)

        local mailed = mail[material.id] and mail[material.id].count or 0

        local missing = math.max(0, need - owned - mailed)

        local cost, uncertain, source

        if missing > 0 then
            cost, uncertain, source = ns.GetMaterialCost({ id = material.id, count = missing })
        end

        table.insert(rows, {
            id = material.id, need = need, owned = owned, mailed = mailed, missing = missing,
            cost = cost, uncertain = uncertain, vendor = source == "Vendor",
        })
    end

    return rows
end

local function IsChecked()
    return checked ~= nil and GetTime() - checked.time < CHECK_LIFETIME
end

local function GetTargets(rows)
    local targets = {}

    for _, row in ipairs(rows) do
        if row.missing > 0 and not row.vendor and not skipped[row.id] then
            table.insert(targets, row)
        end
    end

    return targets
end

local function GetProfit()
    if not checked then
        return ns.CreateCraftResult(recipe, crafts).profit
    elseif not checked.profit then
        return
    end

    return checked.profit - checked.extra - (order and order.total and order.total - order.expected or 0)
end

local function CreateOffer(target)
    local item = ns.GetCurrentPrices()[target.id]

    local quantity = math.min(target.missing, item and item.quantity or 0)

    if quantity > 0 then
        return { id = target.id, quantity = quantity, expected = math.ceil(ns.GetAuctionCost(item, quantity)) }
    end
end

local function SetLock(delay)
    unlockTime = GetTime() + delay

    C_Timer.After(delay + 0.05, ns.RefreshBuying)
end

local function UpdateButton(rows)
    local text, enabled

    local nextText = order and GetName(order.id) or ""

    offer = nil

    if state == CHECKING then
        text = ("Checking Prices... %d/%d"):format(check.index, #check.queue)
    elseif state == QUOTING or state == BUYING then
        text = "Buying..."
    elseif state == UNSURE then
        text, enabled = "I Checked My Mail, Continue", true
    elseif state == QUOTED then
        text, enabled = "Buy " .. order.quantity .. " for " .. FormatMoney(order.total), GetTime() >= unlockTime

        if order.total > GetMoney() then
            text, enabled = "Not Enough Money (" .. FormatMoney(order.total) .. ")", false
        end
    elseif not IsChecked() then
        text, enabled = "Check Prices", true
    else
        local targets = GetTargets(rows)

        local target = targets[1]

        if target then
            nextText = "Next: " .. GetName(target.id) .. (#targets > 1 and "  |cff999999(" .. #targets .. " Materials Left)|r" or "")
        end

        if not target then
            text = "Nothing Left to Buy Here"
        elseif IsCommodity(target.id) == nil then
            text = "Loading..."
        elseif not IsCommodity(target.id) then
            text, enabled = "Search", true
        else
            offer = CreateOffer(target)

            if not offer then
                text, enabled = "None Listed, Skip", true
            elseif offer.expected > GetMoney() then
                text = "Not Enough Money (" .. FormatMoney(offer.expected) .. ")"
            else
                text, enabled = "Buy " .. offer.quantity .. " for " .. FormatMoney(offer.expected), GetTime() >= unlockTime
            end
        end
    end

    window.next:SetText(nextText)

    window.button:SetText(text)

    window.button:SetEnabled(enabled or false)

    window.cancel:SetEnabled(state == QUOTED or state == CHECKING)
end

local function GetNotice(profit)
    if state == QUOTED and order.total > order.expected then
        return ("|cffff4040The price of %s went up from %s to %s.|r"):format(GetName(order.id), FormatMoney(order.expected), FormatMoney(order.total))
    elseif message then
        return message
    elseif state == IDLE and IsChecked() and profit and profit < 0 then
        return "|cffff4040This recipe loses money at current prices.|r"
    end

    return ""
end

function ns.RefreshBuying()
    if not window or not window:IsVisible() then
        return
    end

    local rows = GetMaterials()

    window:SetRows(rows)

    local total, unknown = 0, false

    for _, row in ipairs(rows) do
        if row.missing > 0 then
            total = total + (row.cost or 0)

            unknown = unknown or not row.cost
        end
    end

    local profit = GetProfit()

    window.status:SetText(recipe.name .. (IsChecked() and "  |cff40ff40Live Prices|r" or "  |cff999999Prices Not Checked|r"))

    local profitText = recipe.output and "\nExpected Profit: " .. (profit and ((profit < 0 and "-" or "") .. FormatMoney(math.abs(profit))) or "Unknown") or ""

    window.total:SetText("Left to Buy: " .. FormatMoney(total) .. (unknown and " + Unknown" or "") .. profitText)

    window.message:SetText(GetNotice(profit))

    UpdateButton(rows)
end

local function Reset(text)
    state, order, check, message = IDLE, nil, nil, text

    frame:SetScript("OnUpdate", nil)

    ns.RefreshBuying()
end

local function CancelQuote(text)
    if state == QUOTING or state == QUOTED then
        C_AuctionHouse.CancelCommoditiesPurchase()

        Reset(text)
    elseif state == CHECKING then
        Reset(text)
    end
end

local function CheckQuote()
    if state == QUOTED and C_AuctionHouse.GetQuoteDurationRemaining() == 0 then
        CancelQuote("The price offer expired.")
    end
end

local function FinishCheck()
    local failed = {}

    for _, itemID in ipairs(check.queue) do
        if not check.received[itemID] then
            table.insert(failed, GetName(itemID))

            skipped[itemID] = true
        end
    end

    checked = nil

    local profit = GetProfit()

    checked = { time = GetTime(), profit = profit, extra = 0 }

    SetLock(profit and profit < 0 and WARNING_DELAY or CLICK_DELAY)

    C_Timer.After(CHECK_LIFETIME + 0.1, ns.RefreshBuying)

    Reset(#failed > 0 and ("|cffffd100No live price for " .. table.concat(failed, ", ") .. ".|r") or nil)
end

local function UpdateCheck()
    local itemID = check.queue[check.index]

    if check.received[itemID] or GetTime() > check.deadline then
        check.index, check.sent, check.deadline = check.index + 1, false, GetTime() + CHECK_TIMEOUT

        if check.index > #check.queue then
            FinishCheck()
        else
            ns.RefreshBuying()
        end
    elseif not check.sent and IsCommodity(itemID) ~= nil and C_AuctionHouse.IsThrottledMessageSystemReady() then
        check.sent = true

        ns.SendLookup(itemID, IsCommodity(itemID))
    end
end

local function StartCheck()
    local queue = {}

    for _, material in ipairs(recipe.materials) do
        table.insert(queue, material.id)
    end

    if recipe.output and select(14, C_Item.GetItemInfo(recipe.output)) ~= BIND_ON_PICKUP then
        table.insert(queue, recipe.output)
    end

    skipped, checked, message = {}, nil, nil

    state, check = CHECKING, { queue = queue, index = 1, sent = false, received = {}, deadline = GetTime() + CHECK_TIMEOUT }

    frame:SetScript("OnUpdate", UpdateCheck)

    ns.RefreshBuying()
end

local function OnSearchResults(itemID)
    local current = check

    if not current or not current.sent or current.queue[current.index] ~= itemID then
        return
    end

    C_Timer.After(0, function()
        current.received[itemID] = true
    end)
end

local function ConfirmOrder()
    local current = order

    state = BUYING

    frame:SetScript("OnUpdate", nil)

    C_AuctionHouse.ConfirmCommoditiesPurchase(current.id, current.quantity)

    C_Timer.After(BUY_TIMEOUT, function()
        if order == current and state == BUYING then
            manual = manual or current.automatic or false

            state, message = UNSURE, "No reply yet. Check your mail before buying more " .. GetName(current.id) .. "."

            ns.RefreshBuying()
        end
    end)

    ns.RefreshBuying()
end

local function AskToConfirm()
    state = QUOTED

    SetLock(order.total > order.expected and WARNING_DELAY or CLICK_DELAY)

    frame:SetScript("OnUpdate", CheckQuote)

    ns.RefreshBuying()
end

local function StartOrder(current)
    if AuctionHouseFrame.BuyDialog and AuctionHouseFrame.BuyDialog:IsShown() then
        Reset("Close the other purchase window first.")

        return
    end

    state, order, message = QUOTING, current, nil

    starting = true

    C_AuctionHouse.StartCommoditiesPurchase(current.id, current.quantity)

    starting = false

    C_Timer.After(QUOTE_TIMEOUT, function()
        if order == current and state == QUOTING then
            CancelQuote("The auction house did not send a price. Try again.")
        end
    end)

    ns.RefreshBuying()
end

local function OnButtonClick()
    if state == QUOTED then
        if GetTime() >= unlockTime and order.total <= GetMoney() then
            order.automatic = false

            ConfirmOrder()
        end
    elseif state == UNSURE then
        checked = nil

        Reset()
    elseif state == IDLE then
        if not IsChecked() then
            StartCheck()
        elseif offer then
            if GetTime() >= unlockTime then
                StartOrder(offer)
            end
        else
            local target = GetTargets(GetMaterials())[1]

            if not target or IsCommodity(target.id) == nil then
                return
            end

            skipped[target.id] = true

            if not IsCommodity(target.id) then
                ns.SearchItem(GetName(target.id))
            end

            ns.RefreshBuying()
        end
    end
end

local function RemoveBoughtTiers(itemID, count)
    local item = ns.GetCurrentPrices()[itemID]

    if not item or not item.tiers then
        return
    end

    item.quantity = math.max(0, (item.quantity or 0) - count)

    while count > 0 and item.tiers[1] do
        local taken = math.min(count, item.tiers[2])

        item.tiers[2] = item.tiers[2] - taken

        count = count - taken

        if item.tiers[2] == 0 then
            table.remove(item.tiers, 1)
            table.remove(item.tiers, 1)
        end
    end

    item.price = item.tiers[1] or item.price
end

local function UpdateRow(row, material)
    local _, _, quality = C_Item.GetItemInfo(material.id)

    row:SetItem(GetName(material.id), quality, C_Item.GetItemIconByID(material.id))

    if material.missing == 0 then
        row.profit:SetText("|cff40ff40Enough|r")
    elseif material.vendor then
        row.profit:SetText("|cffffd100Vendor|r " .. FormatMoney(material.cost))
    elseif material.cost then
        row.profit:SetText(FormatMoney(material.cost) .. (material.uncertain and " ?" or ""))
    else
        row.profit:SetText("No Price")
    end

    row.details:SetText("Need " .. material.need .. "  Have " .. material.owned .. (material.mailed > 0 and "  In Mail " .. material.mailed or "") .. (material.missing > 0 and "  Buy " .. material.missing or ""))
end

local function OnRowClick(row)
    ns.SearchItem(GetName(row.data.id))
end

local function OnRowEnter(row)
    GameTooltip:SetItemByID(row.data.id)
end

local function CreateButton(text, width, onClick)
    local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")

    button:SetSize(width, 24)

    button:SetText(text)

    button:SetScript("OnClick", onClick)

    return button
end

local function CreateWindow()
    window = ns.CreateListWindow("Buy Materials", UpdateRow, OnRowClick, OnRowEnter)

    window.scrollBox:SetPoint("BOTTOMRIGHT", -28, 134)

    local label = window:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")

    label:SetPoint("TOPLEFT", 14, -60)

    label:SetText("Crafts")

    window.box = CreateFrame("EditBox", nil, window, "InputBoxTemplate")

    window.box:SetPoint("LEFT", label, "RIGHT", 12, 0)

    window.box:SetSize(40, 20)

    window.box:SetAutoFocus(false)

    window.box:SetNumeric(true)

    window.box:SetMaxLetters(3)

    window.box:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            CancelQuote()

            checked, message = nil, nil

            crafts = math.max(1, self:GetNumber())

            skipped = {}

            ns.RefreshBuying()
        end
    end)

    window.box:SetScript("OnEnterPressed",  window.box.ClearFocus)
    window.box:SetScript("OnEscapePressed", window.box.ClearFocus)

    local back = CreateButton("Back to List", 110, function()
        ns.ToggleCrafting(AuctionHouseFrame)
    end)

    back:SetPoint("TOPRIGHT", -14, -54)

    window.message = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")

    window.message:SetPoint("BOTTOMLEFT", 14, 104)

    window.message:SetPoint("RIGHT", -14, 0)

    window.message:SetJustifyH("LEFT")

    window.total = window:CreateFontString(nil, "ARTWORK", "GameFontHighlight")

    window.total:SetPoint("BOTTOMLEFT", 14, 66)

    window.total:SetJustifyH("LEFT")

    window.next = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")

    window.next:SetPoint("BOTTOMLEFT", 14, 44)

    window.next:SetPoint("RIGHT", -14, 0)

    window.next:SetJustifyH("LEFT")

    window.next:SetWordWrap(false)

    window.button = CreateButton("", 264, OnButtonClick)

    window.button:SetPoint("BOTTOMLEFT", 12, 12)

    window.cancel = CreateButton("Cancel", 84, function()
        CancelQuote()
    end)

    window.cancel:SetPoint("LEFT", window.button, "RIGHT", 6, 0)

    window:SetScript("OnShow", function()
        window.box:SetText(crafts)

        UpdateMail()

        ns.RefreshBuying()
    end)

    window:SetScript("OnHide", function()
        CancelQuote()
    end)
end

function ns.ShowBuying(selected)
    if not window then
        CreateWindow()
    end

    CancelQuote()

    if state == IDLE then
        message = nil
    end

    recipe, crafts, skipped, checked = selected, 1, {}, nil

    ns.ToggleListWindow(window, AuctionHouseFrame)
end

hooksecurefunc(C_AuctionHouse, "StartCommoditiesPurchase", function()
    if not starting and (state == QUOTING or state == QUOTED) then
        Reset("Cancelled because another purchase was started.")
    end
end)

frame:RegisterEvent("COMMODITY_PRICE_UPDATED"     )
frame:RegisterEvent("COMMODITY_PRICE_UNAVAILABLE" )
frame:RegisterEvent("COMMODITY_PURCHASE_SUCCEEDED")
frame:RegisterEvent("COMMODITY_PURCHASE_FAILED"   )
frame:RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED" )
frame:RegisterEvent("BAG_UPDATE_DELAYED"          )
frame:RegisterEvent("AUCTION_HOUSE_CLOSED"        )
frame:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
frame:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED"     )
frame:RegisterEvent("ADDON_ACTION_BLOCKED"            )
frame:RegisterEvent("ADDON_ACTION_FORBIDDEN"          )

frame:SetScript("OnEvent", function(_, event, payload, total)
    if event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
        OnSearchResults(payload)
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
        OnSearchResults(payload.itemID)
    elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if payload == ADDON_NAME and state == BUYING and order.automatic then
            manual, order.automatic = true, false

            AskToConfirm()
        end
    elseif event == "BAG_UPDATE_DELAYED" then
        UpdateMail()

        ns.RefreshBuying()
    elseif event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
        ns.RefreshBuying()
    elseif event == "AUCTION_HOUSE_CLOSED" then
        checked = nil

        CancelQuote()
    elseif event == "COMMODITY_PRICE_UPDATED" then
        if state ~= QUOTING then
            if state == QUOTED then
                CancelQuote("The price changed. Try again.")
            end

            return
        end

        order.total = total

        if not manual and total <= order.expected and total <= GetMoney() then
            order.automatic = true

            ConfirmOrder()
        else
            AskToConfirm()
        end
    elseif event == "COMMODITY_PURCHASE_SUCCEEDED" then
        if state == BUYING or state == UNSURE then
            AddMail(order.id, order.quantity)

            RemoveBoughtTiers(order.id, order.quantity)

            if checked then
                checked.extra = checked.extra + order.total - order.expected
            end

            SetLock(CLICK_DELAY)

            Reset("Bought " .. order.quantity .. "x " .. GetName(order.id) .. " for " .. FormatMoney(order.total) .. ".")
        end
    elseif order and (event == "COMMODITY_PRICE_UNAVAILABLE" or event == "COMMODITY_PURCHASE_FAILED") then
        skipped[order.id] = true

        Reset("Could not buy " .. order.quantity .. "x " .. GetName(order.id) .. ". Click it to see what is listed.")
    end
end)
