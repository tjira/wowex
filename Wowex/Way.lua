local _, ns = ...

local function SetWaypoint(x, y)
    local mapID = C_Map.GetBestMapForUnit("player")

    if not mapID or not C_Map.CanSetUserWaypointOnMap(mapID) then
        ns.Print("You can't place a pin on this map.")

        return
    end

    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapID, x / 100, y / 100))

    ns.Print(string.format("Pin placed at %.1f, %.1f.", x, y))
end

local function ClearWaypoint()
    C_Map.ClearUserWaypoint()

    ns.Print("Pin removed.")
end

ns.commands.way = function(rest)
    if rest == "clear" then
        ClearWaypoint()

        return
    end

    local x, y = rest:match("^([%d.]+)[%s,]+([%d.]+)$")

    x, y = tonumber(x), tonumber(y)

    if x and y then
        SetWaypoint(x, y)
    else
        ns.Print("Usage: /wx way <x> <y>, for example /wx way 45.2 67.8, or /wx way clear")
    end
end
