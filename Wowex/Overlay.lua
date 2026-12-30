local _, ns = ...

if select(2, UnitClass("player")) ~= "MAGE" then
    return
end

local SIZE = 205

local OVERLAYS = {
    { key = "missileBarrageOverlay", spellID = 400589, texture = 449486, offset = 33, level = 5, pulse = true  },
    { key = "clearcastingOverlay",   spellID =  12536, texture = 450921, offset = 77, level = 7, pulse = false },
}

local SIDES = { "LEFT", "RIGHT" }

local container

for _, overlay in ipairs(OVERLAYS) do
    ns.defaults[overlay.key] = true
end

local function AddPulse(button, texture)
    local pulse = texture:CreateAnimationGroup()

    pulse:SetLooping("REPEAT")

    for order, scale in ipairs({ 1.08, 1 / 1.08 }) do
        local animation = pulse:CreateAnimation("Scale")

        animation:SetScale(scale, scale)

        animation:SetDuration(0.5)

        animation:SetSmoothing("IN_OUT")

        animation:SetOrder(order)
    end

    button:AddAuraShownAnimation(pulse)
end

local function InitializeButton(button, overlay, side)
    button:EnableMouse(false)

    button:SetSize(SIZE / 2, SIZE)

    button:SetFrameLevel(overlay.level)

    if side == "LEFT" then
        button:SetPoint("RIGHT", container, "LEFT", -overlay.offset, 0)
    else
        button:SetPoint("LEFT", container, "RIGHT", overlay.offset, 0)
    end

    local texture = button:CreateTexture(nil, "ARTWORK")

    texture:SetAllPoints()

    texture:SetTexture(overlay.texture)

    if side == "RIGHT" then
        texture:SetTexCoord(1, 0, 0, 1)
    end

    if overlay.pulse then
        AddPulse(button, texture)
    end
end

function ns.UpdateOverlays()
    if not container then
        return
    end

    for _, overlay in ipairs(OVERLAYS) do
        for _, side in ipairs(SIDES) do
            container:SetAuraSlotEnabled(overlay.key .. side, WowexDB[overlay.key] == true)
        end
    end
end

ns.OnLoad(function()
    C_AddOns.LoadAddOn("Blizzard_AuraContainer")

    if not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then
        return
    end

    container = CreateFrame("AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")

    container:SetSize(SIZE, SIZE)

    container:SetPoint("CENTER")

    container:SetUnit("player")

    for _, overlay in ipairs(OVERLAYS) do
        for _, side in ipairs(SIDES) do
            container:AddAuraSlot(overlay.key .. side, "HELPFUL", {
                candidateFilters = { includeSpellIDs = { [overlay.spellID] = true } },

                initializeFrame = function(button)
                    InitializeButton(button, overlay, side)
                end,
            })
        end
    end

    ns.UpdateOverlays()
end)
