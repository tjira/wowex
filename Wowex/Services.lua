local _, ns = ...

local IS_MAGE = select(2, UnitClass("player")) == "MAGE"

local options = {}

local function GetIncludedKey(profession)
    return "services" .. profession.name
end

for _, profession in ipairs(ns.professions) do
    local key = GetIncludedKey(profession)

    ns.defaults[key] = true

    table.insert(options, { key = key, label = "Include " .. profession.name })
end

ns.defaults.servicesPortals = true

if IS_MAGE then
    table.insert(options, { key = "servicesPortals", label = "Include Portals" })
end

local function GetIncludedProfessions()
    local included = {}

    for _, profession in ipairs(ns.professions) do
        if WowexDB[GetIncludedKey(profession)] and ns.HasProfession(profession) then
            table.insert(included, profession)
        end
    end

    return included
end

ns.AddOffer({
    key     = "services",
    name    = "My Services",
    message = "{professions} LFW, your mats or mine{portals}, whisper me what you need!",
    channel = "Trade",
    label   = "Message ({professions} and {portals} Are Filled in for Your Character)",
    options = options,

    isAvailable = function()
        return #GetIncludedProfessions() > 0
    end,

    placeholders = {
        professions = function()
            local links = {}

            for _, profession in ipairs(GetIncludedProfessions()) do
                table.insert(links, ns.GetProfessionLink(profession) or profession.name)
            end

            return table.concat(links, " and ")
        end,

        portals = function()
            return ns.OffersPortals and ns.OffersPortals() and WowexDB.servicesPortals and ", also portals for " .. WowexDB.portalPrice or ""
        end,
    },

    getHint = function()
        if not WowexDB.servicesOfferMessage:find("{professions}", 1, true) then
            return
        end

        for _, profession in ipairs(GetIncludedProfessions()) do
            if not ns.GetProfessionLink(profession) then
                return "Open your " .. profession.name .. " window once to add its link."
            end
        end
    end,
})
