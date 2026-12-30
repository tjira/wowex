local _, ns = ...

if select(2, UnitClass("player")) ~= "MAGE" then
    return
end

ns.defaults.portalAlert   =  true
ns.defaults.portalWhisper = false
ns.defaults.portalInvite  = false
ns.defaults.portalReply   =  true
ns.defaults.portalSolo    =  true

ns.defaults.portalMessage  = "Hi! I can make you a portal for 1g, sending you an invite."
ns.defaults.portalKeywords =                                                "port,portal"
ns.defaults.portalIgnore   =                       "water,food,table,wts,service,dalaran"
ns.defaults.portalRequire  =                         "buy,wtb,lf,lfm,need,anyone,someone"

ns.AddPanel("Mage", function(ui)
    ui.Header("Mage")

    ui.Section("Portal Requests")

    ui.Checkbox("portalAlert",   "Alert Me When Someone Asks for a Portal")
    ui.Checkbox("portalWhisper", "Auto Whisper the Message Below"         )
    ui.Checkbox("portalInvite",  "Auto Invite"                            )
    ui.Checkbox("portalReply",   "Press Enter to Whisper the Requester"   )

    ui.TextBox("portalMessage",  "Whisper Message")

    ui.Section("Matching")

    ui.Checkbox("portalSolo", "Ignore Requests While I'm in a Group")

    ui.TextBox("portalKeywords", "Keywords (Comma Separated)"                  )
    ui.TextBox("portalRequire",  "And Also One of (Comma Separated)"           )
    ui.TextBox("portalIgnore",   "Ignore Messages Containing (Comma Separated)")

    ui.Section("Spell Alerts")

    ui.Checkbox("missileBarrageOverlay", "Show Artwork for Missile Barrage", nil, ns.UpdateOverlays)
    ui.Checkbox("clearcastingOverlay",   "Show Artwork for Clearcasting",    nil, ns.UpdateOverlays)
end)

ns.AddRequestAlert("portal", "Portal")

ns.AddOffer({
    key     = "portal",
    name    = "Portal",
    message = "WTS portals for 1g, whisper me!",
    channel = "Services",
})
