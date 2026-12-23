local _, ns = ...

ns.AddProfessionOffer({
    key     = "tailoring",
    name    = "Tailoring",
    message = "{link} LFW, your mats or mine, whisper me what you need!",
}, { ns.TAILORING })

ns.AddProfessionOffer({
    key     = "tailoringEnchanting",
    name    = "Tailoring & Enchanting",
    message = "{link} LFW, your mats or mine, whisper me what you need!",
}, { ns.TAILORING, ns.ENCHANTING })

ns.ReplaceDefault("tailoringOfferMessage",           "Tailor LFW, your mats or mine, whisper me what you need!")
ns.ReplaceDefault("tailoringEnchantingOfferMessage", "Tailor and Enchanter LFW, your mats or mine, whisper me what you need!")
