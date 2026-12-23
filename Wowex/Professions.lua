local _, ns = ...

local CAPTURE_DELAY = 0.5

local TAILORING  = { skillLine = 197, name = "Tailoring",  spells = { 3908, 3909, 3910, 12180 } }
local ENCHANTING = { skillLine = 333, name = "Enchanting", spells = { 7411, 7412, 7413, 13920 } }

ns.TAILORING  = TAILORING
ns.ENCHANTING = ENCHANTING

local function FindProfession(profession)
    for _, index in pairs({ GetProfessions() }) do
        local _, _, _, _, _, offset, skillLine = GetProfessionInfo(index)

        if skillLine == profession.skillLine then
            return offset
        end
    end
end

local function HasProfession(profession)
    if GetProfessions then
        return FindProfession(profession) ~= nil
    end

    for _, spellID in ipairs(profession.spells) do
        if IsPlayerSpell(spellID) then
            return true
        end
    end

    return false
end

function ns.IsTailor()
    return HasProfession(TAILORING)
end

function ns.IsEnchanter()
    return HasProfession(ENCHANTING)
end

local function IsLinkOf(link, profession)
    return type(link) == "string" and link:find("|Htrade:[^|]*:" .. profession.skillLine .. "|h") ~= nil
end

local function GetSpellBookLink(profession)
    local GetLink = C_SpellBook and C_SpellBook.GetSpellBookItemTradeSkillLink

    local offset = GetLink and GetProfessions and FindProfession(profession)

    if not offset then
        return
    end

    local link = GetLink(offset + 1, Enum.SpellBookSpellBank.Player)

    if IsLinkOf(link, profession) then
        return link
    end
end

function ns.GetProfessionLink(profession)
    local saved = WowexDB.professionLinks[UnitGUID("player")]

    return GetSpellBookLink(profession) or (saved and saved[profession.skillLine])
end

local function SaveOpenLink()
    local link = C_TradeSkillUI.GetTradeSkillListLink()

    local guid = UnitGUID("player")

    for _, profession in ipairs({ TAILORING, ENCHANTING }) do
        if IsLinkOf(link, profession) and link:find(guid, 1, true) then
            WowexDB.professionLinks[guid] = WowexDB.professionLinks[guid] or {}

            WowexDB.professionLinks[guid][profession.skillLine] = link
        end
    end
end

ns.OnLoad(function()
    WowexDB.professionLinks = WowexDB.professionLinks or {}

    if not (C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillListLink) then
        return
    end

    local frame = CreateFrame("Frame")

    frame:RegisterEvent("TRADE_SKILL_SHOW")

    frame:SetScript("OnEvent", function()
        C_Timer.After(CAPTURE_DELAY, SaveOpenLink)
    end)
end)

function ns.AddProfessionOffer(offer, professions)
    offer.channel = "Trade"

    offer.isAvailable = function()
        for _, profession in ipairs(professions) do
            if not HasProfession(profession) then
                return false
            end
        end

        return true
    end

    offer.getLink = function()
        local links = {}

        for _, profession in ipairs(professions) do
            table.insert(links, ns.GetProfessionLink(profession) or profession.name)
        end

        return table.concat(links, " and ")
    end

    offer.getHint = function()
        for _, profession in ipairs(professions) do
            if not ns.GetProfessionLink(profession) then
                return "Open your " .. profession.name .. " window once to add its link."
            end
        end
    end

    ns.AddOffer(offer)
end
