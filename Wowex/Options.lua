local _, ns = ...

local category

function ns.OpenOptions()
    Settings.OpenToCategory(category:GetID())
end

ns.commands[""] = ns.OpenOptions

ns.OnLoad(function()
    category = Settings.RegisterVerticalLayoutCategory("Wowex")

    for _, option in ipairs(ns.options) do
        local setting = Settings.RegisterAddOnSetting(category, "Wowex_" .. option.key, option.key, WowexDB, "boolean", option.name, option.default)

        if option.onChange then
            setting:SetValueChangedCallback(option.onChange)
        end

        Settings.CreateCheckbox(category, setting, option.tooltip)
    end

    Settings.RegisterAddOnCategory(category)
end)
