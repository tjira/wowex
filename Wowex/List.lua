local _, ns = ...

local ROW_HEIGHT = 40

local windows = {}

function ns.SearchItem(name)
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

local function SetRowItem(row, name, quality, icon)
    local color = ITEM_QUALITY_COLORS[quality or 1] or ITEM_QUALITY_COLORS[1]

    row.icon:SetTexture(icon)

    row.name:SetText(name)

    row.name:SetTextColor(color.r, color.g, color.b)
end

local function CreateRow(row, onClick, onEnter)
    row.SetItem = SetRowItem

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

    row.details:SetPoint("RIGHT", -6, 0)

    row.details:SetJustifyH("LEFT")

    row.details:SetWordWrap(false)

    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    row:SetScript("OnClick", onClick)

    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

        onEnter(self)

        GameTooltip:Show()
    end)

    row:SetScript("OnLeave", GameTooltip_Hide)
end

function ns.CreateListWindow(title, updateRow, onClick, onEnter)
    local window = CreateFrame("Frame", nil, UIParent, "BasicFrameTemplateWithInset")

    window:Hide()

    window:SetSize(380, 538)

    window:SetClampedToScreen(true)

    window:EnableMouse(true)

    window.TitleText:SetText(title)

    window.status = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")

    window.status:SetPoint("TOPLEFT", 14, -34)

    local scrollBox = CreateFrame("Frame", nil, window, "WowScrollBoxList")

    scrollBox:SetPoint("TOPLEFT", 10, -84)

    scrollBox:SetPoint("BOTTOMRIGHT", -28, 10)

    local scrollBar = CreateFrame("EventFrame", nil, window, "MinimalScrollBar")

    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 6, -2)

    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 6, 2)

    local view = CreateScrollBoxListLinearView()

    view:SetElementExtent(ROW_HEIGHT)

    view:SetElementInitializer("Button", function(row, data)
        if not row.icon then
            CreateRow(row, onClick, onEnter)
        end

        row.data = data

        updateRow(row, data)
    end)

    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

    window.scrollBox = scrollBox

    function window:SetRows(rows)
        scrollBox:SetDataProvider(CreateDataProvider(rows), ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition)
    end

    table.insert(windows, window)

    return window
end

function ns.ToggleListWindow(window, host)
    local show = not (window:IsShown() and window.host == host)

    for _, other in ipairs(windows) do
        other:Hide()
    end

    if not show then
        return
    end

    window.host = host

    window:SetParent(host)

    window:SetFrameStrata("HIGH")

    window:ClearAllPoints()

    window:SetPoint("TOPLEFT", host, "TOPRIGHT", 4, 0)

    window:Show()
end
