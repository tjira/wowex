local _, ns = ...

local LOAD_BATCH    = 1000
local LOAD_REQUESTS = 50
local LOAD_INTERVAL = 0.05
local LOAD_PASSES   = 5
local PASS_DELAY    = 1
local ROW_HEIGHT    = 40

ns.defaults.dealsMinProfit = 1

local window, loading

local function GetProfit(deal)
    return deal.sell * deal.quantity - deal.cost
end

local function GetVisibleDeals(key)
    local saved = WowexPrices.deals[key]

    local deals, profit = {}, 0

    for _, deal in ipairs(saved and saved.list or {}) do
        if GetProfit(deal) >= WowexDB.dealsMinProfit * 100 then
            table.insert(deals, deal)

            profit = profit + GetProfit(deal)
        end
    end

    return deals, profit, saved and saved.time
end

local function UpdateStatus(deals, profit, scanned)
    if not window or not window:IsShown() then
        return
    end

    if loading then
        window.status:SetText(("Loading vendor prices... %d%%"):format(loading.done / loading.total * 100))
    elseif not scanned then
        window.status:SetText("Click Scan Prices to find deals.")
    elseif #deals == 0 then
        window.status:SetText("No deals. Scanned " .. ns.FormatAge(time() - scanned) .. ".")
    else
        window.status:SetText(#deals .. " deals, " .. GetMoneyString(profit) .. " profit. Scanned " .. ns.FormatAge(time() - scanned) .. ".")
    end
end

local function Refresh()
    if not window or not window:IsShown() then
        return
    end

    local deals, profit, scanned = GetVisibleDeals(ns.GetCurrentHouseKey())

    window.scrollBox:SetDataProvider(CreateDataProvider(deals))

    UpdateStatus(deals, profit, scanned)
end

local function CreateDeal(itemID, levels, name, quality, icon, sell)
    local deal = { id = itemID, name = name, quality = quality, icon = icon, sell = sell, quantity = 0, cost = 0 }

    for price, quantity in pairs(levels) do
        if price < sell then
            deal.quantity = deal.quantity + quantity

            deal.cost = deal.cost + price * quantity

            deal.price = math.min(price, deal.price or price)
        end
    end

    if deal.quantity > 0 then
        deal.cost  = math.floor(deal.cost  + 0.5)
        deal.price = math.floor(deal.price + 0.5)

        return deal
    end
end

local function FinishLoading(current)
    table.sort(current.deals, function(a, b)
        return GetProfit(a) > GetProfit(b)
    end)

    WowexPrices.deals[current.key] = { time = current.time, list = current.deals }

    loading = nil

    local deals, profit = GetVisibleDeals(current.key)

    local message = "Found " .. #deals .. " vendor deals"

    if #deals > 0 then
        message = message .. " worth " .. GetMoneyString(profit) .. " profit"
    end

    if #current.queue > 0 then
        message = message .. " (" .. #current.queue .. " items skipped, their vendor price did not load)"
    end

    ns.Print(message .. ".")

    Refresh()
end

local function LoadBatch(current)
    if loading ~= current then
        return
    end

    local requests = 0

    for _ = 1, LOAD_BATCH do
        local itemID = current.queue[current.index]

        if not itemID then
            break
        end

        current.index = current.index + 1

        local name, _, quality, _, _, _, _, _, _, icon, sell = C_Item.GetItemInfo(itemID)

        if name then
            current.done = current.done + 1

            local deal = CreateDeal(itemID, current.levels[itemID], name, quality, icon, sell or 0)

            if deal then
                table.insert(current.deals, deal)
            end
        else
            table.insert(current.missing, itemID)

            requests = requests + 1

            if requests >= LOAD_REQUESTS then
                break
            end
        end
    end

    local delay = requests > 0 and LOAD_INTERVAL or 0

    if current.index > #current.queue then
        current.queue, current.missing, current.index = current.missing, {}, 1

        current.pass = current.pass + 1

        if #current.queue == 0 or current.pass > LOAD_PASSES then
            FinishLoading(current)

            return
        end

        delay = PASS_DELAY
    end

    UpdateStatus()

    C_Timer.After(delay, function()
        LoadBatch(current)
    end)
end

function ns.FindDeals(key, levels)
    local current = { key = key, levels = levels, time = time(), queue = {}, missing = {}, deals = {}, index = 1, pass = 1, done = 0 }

    for itemID in pairs(levels) do
        table.insert(current.queue, itemID)
    end

    current.total = math.max(1, #current.queue)

    loading = current

    Refresh()

    LoadBatch(current)
end

local function SearchItem(name)
    local filters = {}

    for filter, enabled in pairs(AUCTION_HOUSE_DEFAULT_FILTERS or {}) do
        if enabled then
            table.insert(filters, filter)
        end
    end

    AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)

    AuctionHouseFrame:GetCategoriesList():SetSelectedCategory(nil)

    AuctionHouseFrame:SetSearchText(name)

    AuctionHouseFrame:SendBrowseQuery(name, 0, 0, filters)
end

local function CreateRow(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")

    row.icon:SetSize(32, 32)

    row.icon:SetPoint("LEFT", 4, 0)

    row.profit = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")

    row.profit:SetPoint("TOPRIGHT", -6, -5)

    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")

    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, -1)

    row.name:SetPoint("RIGHT", row.profit, "LEFT", -6, 0)

    row.name:SetJustifyH("LEFT")

    row.name:SetWordWrap(false)

    row.details = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")

    row.details:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 6, 1)

    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    row:SetScript("OnClick", function(self)
        SearchItem(self.deal.name)
    end)

    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

        GameTooltip:SetItemByID(self.deal.id)

        GameTooltip:Show()
    end)

    row:SetScript("OnLeave", GameTooltip_Hide)
end

local function UpdateRow(row, deal)
    if not row.icon then
        CreateRow(row)
    end

    row.deal = deal

    local color = ITEM_QUALITY_COLORS[deal.quality] or ITEM_QUALITY_COLORS[1]

    row.icon:SetTexture(deal.icon)

    row.name:SetText(deal.name)

    row.name:SetTextColor(color.r, color.g, color.b)

    row.profit:SetText("+" .. GetMoneyString(GetProfit(deal)))

    row.details:SetText("x" .. deal.quantity .. "  from " .. GetMoneyString(deal.price) .. "  vendor " .. GetMoneyString(deal.sell))
end

local function CreateWindow()
    window = CreateFrame("Frame", nil, AuctionHouseFrame, "BasicFrameTemplateWithInset")

    window:Hide()

    window:SetSize(380, 538)

    window:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 4, 0)

    window:EnableMouse(true)

    window.TitleText:SetText("Vendor Deals")

    window.status = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")

    window.status:SetPoint("TOPLEFT", 14, -34)

    local label = window:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")

    label:SetPoint("TOPLEFT", 14, -56)

    label:SetText("Minimum profit (silver)")

    local box = CreateFrame("EditBox", nil, window, "InputBoxTemplate")

    box:SetPoint("LEFT", label, "RIGHT", 12, 0)

    box:SetSize(50, 20)

    box:SetAutoFocus(false)

    box:SetNumeric(true)

    box:SetMaxLetters(6)

    box:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            WowexDB.dealsMinProfit = self:GetNumber()

            Refresh()
        end
    end)

    box:SetScript("OnEnterPressed",  box.ClearFocus)
    box:SetScript("OnEscapePressed", box.ClearFocus)

    window.scrollBox = CreateFrame("Frame", nil, window, "WowScrollBoxList")

    window.scrollBox:SetPoint("TOPLEFT", 10, -78)

    window.scrollBox:SetPoint("BOTTOMRIGHT", -28, 10)

    local scrollBar = CreateFrame("EventFrame", nil, window, "MinimalScrollBar")

    scrollBar:SetPoint("TOPLEFT", window.scrollBox, "TOPRIGHT", 6, -2)

    scrollBar:SetPoint("BOTTOMLEFT", window.scrollBox, "BOTTOMRIGHT", 6, 2)

    local view = CreateScrollBoxListLinearView()

    view:SetElementExtent(ROW_HEIGHT)

    view:SetElementInitializer("Button", UpdateRow)

    ScrollUtil.InitScrollBoxListWithScrollBar(window.scrollBox, scrollBar, view)

    window:SetScript("OnShow", function()
        box:SetText(WowexDB.dealsMinProfit)

        Refresh()
    end)
end

function ns.CreateDealsButton(scanButton)
    local button = CreateFrame("Button", nil, AuctionHouseFrame, "UIPanelButtonTemplate")

    button:SetSize(110, 22)

    button:SetPoint("RIGHT", scanButton, "LEFT", -4, 0)

    button:SetText("Vendor Deals")

    button:SetScript("OnClick", function()
        if not window then
            CreateWindow()
        end

        window:SetShown(not window:IsShown())
    end)
end
