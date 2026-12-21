local _, ns = ...

local category

function ns.OpenOptions()
    Settings.OpenToCategory(category:GetID())
end

ns.commands[""] = ns.OpenOptions

StaticPopupDialogs["WOWEX_RESET"] = {
    text = "Reset all Wowex settings to their defaults? This will reload your UI.",
    button1 = YES,
    button2 =  NO,

    timeout = 0,

    whileDead =    true,
    hideOnEscape = true,

    OnAccept = function()
        WowexDB = nil

        ReloadUI()
    end,
}

local function CreateBuilder(panel)
    local ui = {}

    local y = -16

    function ui.Header(text)
        local header = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")

        header:SetPoint("TOPLEFT", 16, y)

        header:SetText(text)

        y = y - 32
    end

    function ui.Checkbox(key, label)
        local checkbox = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")

        checkbox:SetPoint("TOPLEFT", 16, y)

        checkbox:SetScript("OnShow", function(self)
            self:SetChecked(WowexDB[key])
        end)

        checkbox:SetScript("OnClick", function(self)
            WowexDB[key] = self:GetChecked()
        end)

        local text = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")

        text:SetPoint("LEFT", checkbox, "RIGHT", 4, 0)

        text:SetText(label)

        y = y - 32
    end

    function ui.TextBox(key, label)
        local text = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")

        text:SetPoint("TOPLEFT", 20, y)

        text:SetText(label)

        local box = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")

        box:SetPoint("TOPLEFT", 26, y - 18)

        box:SetSize(500, 20)

        box:SetAutoFocus(false)

        box:SetScript("OnShow", function(self)
            self:SetText(WowexDB[key])

            self:SetCursorPosition(0)
        end)

        box:SetScript("OnTextChanged", function(self, userInput)
            if userInput then
                WowexDB[key] = self:GetText()
            end
        end)

        box:SetScript("OnEnterPressed",  box.ClearFocus)
        box:SetScript("OnEscapePressed", box.ClearFocus)

        y = y - 52
    end

    return ui
end

ns.OnLoad(function()
    local layout

    category, layout = Settings.RegisterVerticalLayoutCategory("Wowex")

    for _, option in ipairs(ns.options) do
        local setting = Settings.RegisterAddOnSetting(category, "Wowex_" .. option.key, option.key, WowexDB, "boolean", option.name, option.default)

        if option.onChange then
            setting:SetValueChangedCallback(option.onChange)
        end

        Settings.CreateCheckbox(category, setting, option.tooltip)
    end

    layout:AddInitializer(CreateSettingsButtonInitializer("Reset all settings", "Reset", function()
        StaticPopup_Show("WOWEX_RESET")
    end, "Reset every Wowex setting, including the Mage page and minimap button position, to its default.", true))

    Settings.RegisterAddOnCategory(category)

    for _, panel in ipairs(ns.panels) do
        local frame = CreateFrame("Frame")

        panel.build(CreateBuilder(frame))

        Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutSubcategory(category, frame, panel.name))
    end
end)
