local _, ns = ...

local button

local function UpdatePosition()
    local angle = math.rad(WowexDB.minimapAngle)

    local radius = Minimap:GetWidth() / 2 + 10

    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function UpdateVisibility()
    button:SetShown(WowexDB.minimapButton)
end

ns.defaults.minimapAngle = 225

ns.AddSection("Minimap")

ns.AddOption("minimapButton", true, "Show Minimap Button", "Show the Wowex button on the minimap.", UpdateVisibility)

local function OnDragUpdate()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()

    local scale = Minimap:GetEffectiveScale()

    WowexDB.minimapAngle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))

    UpdatePosition()
end

local function AddTexture(layer, path, size, x, y)
    local texture = button:CreateTexture(nil, layer)

    texture:SetTexture(path)

    texture:SetSize(size, size)

    texture:SetPoint("TOPLEFT", x, y)
end

ns.OnLoad(function()
    button = CreateFrame("Button", "WowexMinimapButton", Minimap)

    button:SetSize(31, 31)

    button:SetFrameLevel(8)

    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    AddTexture("BACKGROUND", "Interface\\Minimap\\UI-Minimap-Background", 20, 7, -5)

    AddTexture("ARTWORK", "Interface\\Icons\\INV_Misc_Gear_01", 17, 7, -6)

    AddTexture("OVERLAY", "Interface\\Minimap\\MiniMap-TrackingBorder", 53, 0, 0)

    button:RegisterForDrag("LeftButton")

    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", OnDragUpdate)
    end)

    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    button:SetScript("OnClick", ns.OpenOptions)

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")

        GameTooltip:AddLine("Wowex")

        GameTooltip:AddLine("Click to open options. Drag to move.", 1, 1, 1)

        GameTooltip:Show()
    end)

    button:SetScript("OnLeave", GameTooltip_Hide)

    UpdatePosition()

    UpdateVisibility()
end)
