local _, ns = ...

local REQUIRE = "buy,wtb,lf,looking for,need,any,anyone,someone"
local IGNORE  = "wts,selling,service,services,lfw,lf work,your mats,formula,recipe"

local ENCHANTS = {
    {
        key      = "fieryWeapon",
        name     = "Fiery Weapon",
        spellID  = 13898,
        offer    = "WTS {link} for 3g with my mats, whisper me!",
        message  = "Hi! Fiery Weapon costs 3g with my materials, sending you an invite.",
        keywords = "fiery weapon,fiery weap,fiery wep,fiery enchant,fiery ench,enchant fiery,enchanter fiery,enchanter for fiery,enchanter with fiery",
    },
}

local function GetEnchantLink(spellID)
    local GetRecipeLink = C_TradeSkillUI and C_TradeSkillUI.GetRecipeLink
    local GetLink       = C_Spell and C_Spell.GetSpellLink or GetSpellLink

    return GetRecipeLink and GetRecipeLink(spellID) or GetLink(spellID)
end

local function AddEnchant(enchant)
    local key = enchant.key

    ns.defaults[key .. "Alert"]   = true
    ns.defaults[key .. "Whisper"] = true
    ns.defaults[key .. "Invite"]  = true
    ns.defaults[key .. "Reply"]   = true
    ns.defaults[key .. "Solo"]    = true

    ns.defaults[key .. "Message"]  = enchant.message
    ns.defaults[key .. "Keywords"] = enchant.keywords
    ns.defaults[key .. "Require"]  = enchant.require or REQUIRE
    ns.defaults[key .. "Ignore"]   = enchant.ignore  or IGNORE

    ns.AddPanel(enchant.name, function(ui)
        ui.Header(enchant.name)

        ui.Section("Enchant Requests (Only on Characters with Enchanting)")

        ui.Checkbox(key .. "Alert",   "Alert Me When Someone Asks for " .. enchant.name)
        ui.Checkbox(key .. "Whisper", "Auto Whisper the Message Below"                 )
        ui.Checkbox(key .. "Invite",  "Auto Invite"                                    )
        ui.Checkbox(key .. "Reply",   "Press Enter to Whisper the Requester"           )

        ui.TextBox(key .. "Message",  "Whisper Message")

        ui.Section("Matching")

        ui.Checkbox(key .. "Solo", "Ignore Requests While I'm in a Group")

        ui.TextBox(key .. "Keywords", "Keywords (Comma Separated)"                  )
        ui.TextBox(key .. "Require",  "And Also One of (Comma Separated)"           )
        ui.TextBox(key .. "Ignore",   "Ignore Messages Containing (Comma Separated)")
    end)

    ns.AddRequestAlert(key, enchant.name, ns.IsEnchanter)

    if enchant.offer then
        ns.AddOffer({
            key         = key,
            name        = enchant.name,
            message     = enchant.offer,
            channel     = "Trade",
            isAvailable = ns.IsEnchanter,
            getLink     = function()
                return GetEnchantLink(enchant.spellID)
            end,
        })
    end
end

ns.AddProfessionOffer({
    key     = "enchanting",
    name    = "Enchanting",
    message = "{link} LFW, your mats or mine, whisper me what you need!",
}, { ns.ENCHANTING })

for _, enchant in ipairs(ENCHANTS) do
    AddEnchant(enchant)
end

ns.ReplaceDefault("fieryWeaponMessage",      "Hi! Fiery Weapon costs 5g with my materials, sending you an invite.")
ns.ReplaceDefault("fieryWeaponOfferMessage", "WTS {link} for 5g with my mats, whisper me!")

ns.ReplaceDefault("fieryWeaponMessage",      "Hi! Fiery Weapon costs 2g50s with my materials, sending you an invite.")
ns.ReplaceDefault("fieryWeaponOfferMessage", "WTS {link} for 2g50s with my mats, whisper me!")

ns.ReplaceDefault("enchantingOfferMessage", "Enchanter LFW, your mats or mine, whisper me what you need!")
