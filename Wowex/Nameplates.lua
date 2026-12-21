local _, ns = ...

local GROUPS = {
    { unit = "Pet",      key = "hidePetNameplates",      name = "Hide friendly pet nameplates",      tooltip = "Hide names and nameplates of friendly pets, such as hunter pets and warlock demons." },
    { unit = "Guardian", key = "hideGuardianNameplates", name = "Hide friendly guardian nameplates", tooltip = "Hide names and nameplates of friendly guardians, such as an Infernal."               },
    { unit = "Totem",    key = "hideTotemNameplates",    name = "Hide friendly totem nameplates",    tooltip = "Hide names and nameplates of friendly totems."                                       },
}

local frame = CreateFrame("Frame")

local pending = {}

local function Apply(group)
    if InCombatLockdown() then
        pending[group] = true

        frame:RegisterEvent("PLAYER_REGEN_ENABLED")

        return
    end

    for _, cvar in ipairs({ "UnitNameFriendly" .. group.unit .. "Name", "nameplateShowFriendly" .. group.unit .. "s" }) do
        if C_CVar.GetCVar(cvar) then
            local value = WowexDB[group.key] and "0" or C_CVar.GetCVarDefault(cvar)

            C_CVar.SetCVar(cvar, value)

            if C_CVar.GetCVar(cvar) ~= value then
                ns.Print("The game didn't allow changing " .. cvar .. ".")
            end
        end
    end
end

frame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")

    for group in pairs(pending) do
        Apply(group)
    end

    pending = {}
end)

ns.AddSection("Nameplates")

for _, group in ipairs(GROUPS) do
    ns.AddOption(group.key, false, group.name, group.tooltip, function()
        Apply(group)
    end)
end

ns.OnLoad(function()
    for _, group in ipairs(GROUPS) do
        if WowexDB[group.key] then
            Apply(group)
        end
    end
end)
