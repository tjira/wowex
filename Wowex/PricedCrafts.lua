local _, ns = ...

local CRAFTS = {
    {
        key           = "fieryWeapon",
        name          = "Fiery Weapon",
        profession    = "Enchanting",
        spellID       = 13898,
        price         = "3g",
        priceYourMats = "1g",
        keywords      = "fiery weapon,fiery weap,fiery wep,fiery enchant,fiery ench,enchant fiery,enchanter fiery,enchanter for fiery,enchanter with fiery",
    },
}

local SEPARATOR = ", "

local targets = {}

local firstCraft = 1

ns.defaults.pricedCraftsRequire =                    "buy,wtb,lf,looking for,need,any,anyone,someone"
ns.defaults.pricedCraftsIgnore  = "wts,selling,service,services,lfw,lf work,your mats,formula,recipe"

local function GetCraftLink(craft)
    local GetRecipeLink =  C_TradeSkillUI and C_TradeSkillUI.GetRecipeLink
    local GetLink       = C_Spell and C_Spell.GetSpellLink or GetSpellLink

    return GetRecipeLink and GetRecipeLink(craft.spellID) or GetLink(craft.spellID) or craft.name
end

local function GetPrices(craft)
    local price         = strtrim(WowexDB[craft.key .. "Price"        ])
    local priceYourMats = strtrim(WowexDB[craft.key .. "PriceYourMats"])

    local prices = {}

    if price ~= "" then
        table.insert(prices, price .. " with my mats")
    end

    if priceYourMats ~= "" then
        table.insert(prices, priceYourMats .. " with your mats")
    end

    return table.concat(prices, " or ")
end

local function GetAdvert(craft)
    local prices = GetPrices(craft)

    return GetCraftLink(craft) .. (prices ~= "" and " for " .. prices or "")
end

local function IsAvailable(craft)
    return WowexDB[craft.key .. "Included"] and ns.HasProfession(ns.GetProfession(craft.profession)) and (not ns.KnowsRecipe or ns.KnowsRecipe(craft.spellID))
end

local function GetAvailableCrafts()
    local available = {}

    for _, craft in ipairs(CRAFTS) do
        if IsAvailable(craft) then
            table.insert(available, craft)
        end
    end

    return available
end

local function GetNextAdverts()
    local available = GetAvailableCrafts()

    local template = ns.FillIn(strtrim(WowexDB.pricedCraftsOfferMessage), {
        crafts = function()
            return ""
        end,
    })

    local room = ns.MAX_MESSAGE_LENGTH - #template

    local text, count = "", 0

    for offset = 0, #available - 1 do
        local craft = available[(firstCraft - 1 + offset) % #available + 1]

        local longer = text .. (count > 0 and SEPARATOR or "") .. GetAdvert(craft)

        if count > 0 and #longer > room then
            break
        end

        text, count = longer, count + 1
    end

    return text, count, #available
end

for _, craft in ipairs(CRAFTS) do
    local key = craft.key

    ns.defaults[key .. "Included"] = true

    ns.defaults[key .. "Price"] = craft.price

    ns.defaults[key .. "PriceYourMats"] = craft.priceYourMats or ""

    ns.defaults[key .. "Message"] = "Hi! " .. craft.name .. " costs {prices}, sending you an invite."

    ns.defaults[key .. "Keywords"] = craft.keywords

    table.insert(targets, {
        key   = key,
        title = craft.name,

        isAvailable = function()
            return IsAvailable(craft)
        end,

        placeholders = {
            prices = function()
                return GetPrices(craft)
            end,
        },
    })
end

ns.AddRequestAlert("pricedCrafts", targets)

ns.AddOffer({
    key     = "pricedCrafts",
    name    = "Priced Crafts",
    message = "WTS {crafts}, whisper me!",
    channel = "Trade",
    label   = "Message ({crafts} Is Replaced with the Links and Prices)",
    page    = "Priced Crafts",

    isAvailable = function()
        return #GetAvailableCrafts() > 0
    end,

    placeholders = {
        crafts = function()
            return (GetNextAdverts())
        end,
    },

    getHint = function()
        local _, count, total = GetNextAdverts()

        if count < total then
            return "Offers " .. count .. " of " .. total .. " crafts at a time. The next click continues with the rest."
        end
    end,

    onSent = function()
        local _, count, total = GetNextAdverts()

        firstCraft = total > 0 and (firstCraft - 1 + count) % total + 1 or 1
    end,
})

ns.AddPanel("Priced Crafts", function(ui)
    ui.Header("Priced Crafts")

    ui.Section("Requests (Only Crafts You Know, Open the Profession Once)")

    ui.TextBox("pricedCraftsRequire", "Request Words, One Is Needed (Comma Separated)")
    ui.TextBox("pricedCraftsIgnore",  "Ignore Messages Containing (Comma Separated)"  )

    ns.AddOfferOptions(ui, "pricedCrafts")

    for _, craft in ipairs(CRAFTS) do
        local key = craft.key

        ui.Category(craft.name .. " (" .. craft.profession .. ")")

        ui.Checkbox(key .. "Included", "Offer and Watch for Requests", nil, ns.UpdateOffers)

        ui.TextBox(key .. "Price",         "Price with My Mats"                                    )
        ui.TextBox(key .. "PriceYourMats", "Price with Their Mats (Empty If Not Offered)"          )
        ui.TextBox(key .. "Message",       "Whisper Message ({prices} Is Replaced with the Prices)")
        ui.TextBox(key .. "Keywords",      "Keywords (Comma Separated)"                            )
    end
end)
