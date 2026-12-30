local _, ns = ...

local CAPTURE_DELAY = 0.5

local TAILORING      = { skillLine = 197, name = "Tailoring",      spells = { 3908, 3909, 3910, 12180 } }
local ENCHANTING     = { skillLine = 333, name = "Enchanting",     spells = { 7411, 7412, 7413, 13920 } }
local ALCHEMY        = { skillLine = 171, name = "Alchemy",        spells = { 2259, 3101, 3464, 11611 } }
local BLACKSMITHING  = { skillLine = 164, name = "Blacksmithing",  spells = { 2018, 3100, 3538,  9785 } }
local ENGINEERING    = { skillLine = 202, name = "Engineering",    spells = { 4036, 4037, 4038, 12656 } }
local LEATHERWORKING = { skillLine = 165, name = "Leatherworking", spells = { 2108, 3104, 3811, 10662 } }

ns.professions = { TAILORING, ENCHANTING, ALCHEMY, BLACKSMITHING, ENGINEERING, LEATHERWORKING }

function ns.GetProfession(name)
    for _, profession in ipairs(ns.professions) do
        if profession.name == name then
            return profession
        end
    end
end

local function FindProfession(profession)
    for _, index in pairs({ GetProfessions() }) do
        local _, _, _, _, _, offset, skillLine = GetProfessionInfo(index)

        if skillLine == profession.skillLine then
            return offset
        end
    end
end

function ns.HasProfession(profession)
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

    for _, profession in ipairs(ns.professions) do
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
