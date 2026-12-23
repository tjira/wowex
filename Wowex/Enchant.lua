local _, ns = ...

local ENCHANTING = 333

local ENCHANTING_SPELLS = { 7411, 7412, 7413, 13920 }

local REQUIRE = "buy,wtb,lf,looking for,need,any,anyone,someone"
local IGNORE  = "wts,selling,service,services,lfw,lf work,your mats,formula,recipe"

local ENCHANTS = {
    {
        key      = "fieryWeapon",
        name     = "Fiery Weapon",
        message  = "Hi! Fiery Weapon costs 5g with my materials, sending you an invite.",
        keywords = "fiery weapon,fiery weap,fiery wep,fiery enchant,fiery ench,enchant fiery,enchanter fiery,enchanter for fiery,enchanter with fiery",
    },
}

local function IsEnchanter()
    if GetProfessions then
        local first, second = GetProfessions()

        return (first  and select(7, GetProfessionInfo(first))  == ENCHANTING)
            or (second and select(7, GetProfessionInfo(second)) == ENCHANTING)
            or false
    end

    for _, spellID in ipairs(ENCHANTING_SPELLS) do
        if IsPlayerSpell(spellID) then
            return true
        end
    end

    return false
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

    ns.AddRequestAlert(key, enchant.name, IsEnchanter)
end

for _, enchant in ipairs(ENCHANTS) do
    AddEnchant(enchant)
end
