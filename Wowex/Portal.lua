local _, ns = ...

if select(2, UnitClass("player")) ~= "MAGE" then
    return
end

local PORTAL_SPELLS = { 10059, 11416, 11417, 11418, 11419, 11420 }

ns.defaults.portalIncluded = true

ns.defaults.portalPrice    = "1g"
ns.defaults.portalMessage  = "Hi! I can make you a portal for {price}, sending you an invite."
ns.defaults.portalKeywords =                                                     "port,portal"
ns.defaults.portalIgnore   =                            "water,food,table,wts,service,dalaran"
ns.defaults.portalRequire  =                              "buy,wtb,lf,lfm,need,anyone,someone"

local function KnowsPortal()
    for _, spellID in ipairs(PORTAL_SPELLS) do
        if IsPlayerSpell(spellID) then
            return true
        end
    end

    return false
end

function ns.OffersPortals()
    return WowexDB.portalIncluded and KnowsPortal()
end

ns.AddPanel("Mage", function(ui)
    ui.Header("Mage")

    ui.Section("Portals (Only If You Know a Portal Spell)")

    ui.Checkbox("portalIncluded", "Offer and Watch for Requests", nil, ns.UpdateOffers)

    ui.TextBox("portalPrice",    "Price (Replaces {price} in the Portal Messages)")
    ui.TextBox("portalMessage",  "Whisper Message")

    ui.TextBox("portalKeywords", "Keywords (Comma Separated)"                  )
    ui.TextBox("portalRequire",  "And Also One of (Comma Separated)"           )
    ui.TextBox("portalIgnore",   "Ignore Messages Containing (Comma Separated)")

    ns.AddOfferOptions(ui, "portal")

    ui.Category("Spell Alerts")

    ui.Checkbox("missileBarrageOverlay", "Show Artwork for Missile Barrage", nil, ns.UpdateOverlays)
    ui.Checkbox("clearcastingOverlay",   "Show Artwork for Clearcasting",    nil, ns.UpdateOverlays)
end)

local PLACEHOLDERS = {
    price = function()
        return WowexDB.portalPrice
    end,
}

ns.AddRequestAlert("portal", { { key = "portal", title = "Portal", isAvailable = ns.OffersPortals, placeholders = PLACEHOLDERS } })

ns.AddOffer({
    key     = "portal",
    name    = "Portal",
    message = "WTS portals for {price}, whisper me!",
    channel = "Services",
    label   = "Message ({price} Is the Price Above)",
    page    = "Mage",

    isAvailable = ns.OffersPortals,

    placeholders = PLACEHOLDERS,
})
