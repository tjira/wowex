local ADDON_NAME, ns = ...

ns.defaults = {}
ns.commands = {}

ns.options = {}

ns.panels = {}

local loaders = {}

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99Wowex:|r " .. msg)
end

function ns.OnLoad(fn)
    table.insert(loaders, fn)
end

function ns.AddOption(key, default, name, tooltip, onChange)
    ns.defaults[key] = default

    table.insert(ns.options, { key = key, default = default, name = name, tooltip = tooltip, onChange = onChange })
end

function ns.AddSection(title)
    table.insert(ns.options, { section = title })
end

function ns.AddPanel(name, build)
    table.insert(ns.panels, { name = name, build = build })
end

function ns.ReplaceDefault(key, old)
    ns.OnLoad(function()
        if WowexDB[key] == old then
            WowexDB[key] = ns.defaults[key]
        end
    end)
end

local frame = CreateFrame("Frame")

frame:RegisterEvent("ADDON_LOADED")

frame:SetScript("OnEvent", function(self, event, name)
    if name ~= ADDON_NAME then
        return
    end

    WowexDB = WowexDB or {}

    for key, value in pairs(ns.defaults) do
        if WowexDB[key] == nil then
            WowexDB[key] = value
        end
    end

    for _, fn in ipairs(loaders) do
        fn()
    end

    self:UnregisterEvent("ADDON_LOADED")
end)

SLASH_WOWEX1 = "/wx"

SlashCmdList["WOWEX"] = function(msg)
    local cmd, rest = msg:lower():match("^(%S*)%s*(.-)%s*$")

    local handler = ns.commands[cmd]

    if handler then
        handler(rest)
    else
        local names = {}

        for name in pairs(ns.commands) do
            table.insert(names, "/wx " .. name)
        end

        table.sort(names)

        ns.Print("Commands: " .. table.concat(names, ", "))
    end
end
