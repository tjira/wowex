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
        if InCombatLockdown() then
            ns.Print("You can't reset settings during combat.")

            return
        end

        for _, option in ipairs(ns.options) do
            if option.onChange then
                WowexDB[option.key] = option.default

                option.onChange(option.default)
            end
        end

        WowexDB = nil

        ReloadUI()
    end,
}

local function CreateBuilder(panel)
    local ui = {}

    panel:Hide()

    local y = -16

    function ui.Header(text)
        local header = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")

        header:SetPoint("TOPLEFT", 16, y)

        header:SetText(text)

        y = y - 32
    end

    function ui.Section(text)
        local section = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")

        section:SetPoint("TOPLEFT", 16, y - 8)

        section:SetText(text)

        y = y - 30
    end

    function ui.Checkbox(key, label, tooltip, onChange)
        local checkbox = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")

        checkbox:SetPoint("TOPLEFT", 16, y)

        checkbox:SetScript("OnShow", function(self)
            self:SetChecked(WowexDB[key])
        end)

        checkbox:SetScript("OnClick", function(self)
            WowexDB[key] = self:GetChecked()

            if onChange then
                onChange(WowexDB[key])
            end
        end)

        if tooltip then
            checkbox:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

                GameTooltip:SetText(tooltip, 1, 1, 1, 1, true)

                GameTooltip:Show()
            end)

            checkbox:SetScript("OnLeave", GameTooltip_Hide)
        end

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

    function ui.Button(label, onClick)
        local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")

        button:SetPoint("TOPLEFT", 20, y - 8)

        button:SetSize(160, 22)

        button:SetText(label)

        button:SetScript("OnClick", onClick)

        y = y - 40
    end

    return ui
end

ns.OnLoad(function()
    local main = CreateFrame("Frame")

    local ui = CreateBuilder(main)

    ui.Header("Wowex")

    for _, option in ipairs(ns.options) do
        if option.section then
            ui.Section(option.section)
        else
            ui.Checkbox(option.key, option.name, option.tooltip, option.onChange)
        end
    end

    ui.Section("Reset")

    ui.Button("Reset All Settings", function()
        StaticPopup_Show("WOWEX_RESET")
    end)

    category = Settings.RegisterCanvasLayoutCategory(main, "Wowex")

    Settings.RegisterAddOnCategory(category)

    for _, panel in ipairs(ns.panels) do
        local frame = CreateFrame("Frame")

        panel.build(CreateBuilder(frame))

        Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutSubcategory(category, frame, panel.name))
    end
end)
