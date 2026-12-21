local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99Wowex:|r " .. msg)
end

local function SetWaypoint(x, y)
    local mapID = C_Map.GetBestMapForUnit("player")

    if not mapID or not C_Map.CanSetUserWaypointOnMap(mapID) then
        Print("You can't place a pin on this map.")

        return
    end

    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapID, x / 100, y / 100))

    Print(string.format("Pin placed at %.1f, %.1f.", x, y))
end

SLASH_WOWEX1 = "/wx"

SlashCmdList["WOWEX"] = function(msg)
    local x, y = msg:match("^way%s+([%d%.]+)[%s,]+([%d%.]+)%s*$")

    x, y = tonumber(x), tonumber(y)

    if x and y then
        SetWaypoint(x, y)
    else
        Print("Usage: /wx way <x> <y>, for example /wx way 45.2 67.8")
    end
end
