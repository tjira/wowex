# Wowex

A World of Warcraft addon with a collection of quality of life features.

## Layout

- `Wowex/` - the addon itself. This folder is exactly what goes into the game's `Interface\AddOns\`.
- Everything else (this README, scripts, notes) is project-only and is not shipped.

## Install

Copy the `Wowex` folder into your game's AddOns folder. `<game folder>` is the version folder inside your WoW install (e.g. the WoW Forever one); the Battle.net launcher can open it via the gear icon → Show in Explorer.

```
C:\Program Files (x86)\World of Warcraft\<game folder>\Interface\AddOns\Wowex\Wowex.toc
```

Then restart the game (or `/reload`) and enable **Wowex** in the AddOns list on the character select screen.

## Development

Instead of copying after every change, create a directory junction once (no admin rights needed). Run this in PowerShell from the repository root, replacing `<WoW folder>` with the full path to your game's version folder (the one containing `Interface`, see Install above):

```powershell
cmd /c mklink /J "<WoW folder>\Interface\AddOns\Wowex" "$PWD\Wowex"
```

After editing `.lua` files, type `/reload` in game. Restart the game if you add new files or change the `.toc`.

## Code structure

Files load in the order listed in `Wowex.toc`:

- `Core.lua` - shared helpers: `ns.Print`, `ns.OnLoad` (run code once `WowexDB` is ready), `ns.AddOption` (add a checkbox to the main options page with its saved default), `ns.AddSection` (start a titled section on the main options page), `ns.AddPanel` (add a custom options sub-page with checkboxes and text boxes), `ns.FillIn` (replace words in braces in a message) and the `/wx` command dispatcher (`ns.commands`)
- `Options.lua` - builds the options pages from `ns.AddOption` and `ns.AddPanel`
- `Vendor.lua` - auto repair and auto sell junk
- `Auction.lua` - auction house scan button and prices in item tooltips
- `List.lua` - the list window shared by vendor deals and crafting profit
- `Deals.lua` - list of auctions priced below what a vendor pays
- `Crafting.lua` - list of recipes by crafting profit
- `Search.lua` - updates saved prices from normal auction house searches
- `Buy.lua` - buys the missing materials of a recipe, one confirmed purchase at a time
- `Way.lua` - `/wx way` map pins
- `Minimap.lua` - the minimap button
- `Nameplates.lua` - hide friendly pet, guardian and totem nameplates
- `Professions.lua` - `ns.professions`, the crafting professions, `ns.HasProfession`, a check for a profession of the character, and `ns.GetProfessionLink`, their chat links
- `Requests.lua` - `ns.AddRequestAlert`, the chat request alerts shared by portals and priced crafts. The Requests page has their common settings. It takes the prefix of the request words and ignored words, and a list of targets with their own keywords and message
- `Offers.lua` - `ns.AddOffer`, the buttons that advertise services in chat. The buttons are in the order of the files in `Wowex.toc`. `placeholders` maps names in braces in the message to functions that return their text, and `options` adds checkboxes to the offer on its options. An offer with a `page` is configured there with `ns.AddOfferOptions` instead of on the Offers page
- `Portal.lua` - portal request alerts and offer for mages
- `Overlay.lua` - artwork around the character for mage procs. The game hides buffs from addons in combat, so the artwork is drawn by Blizzard's `AuraContainer`, which shows it while the buff is active. To add another proc, add an entry to `OVERLAYS` and a checkbox to the Mage page in `Portal.lua`
- `PricedCrafts.lua` - request alerts and the shared offer for crafts with a fixed price, from any profession in `ns.professions`. To add a craft, add an entry with a unique `key`, `name`, `profession`, `spellID` (the recipe), `price` and `keywords` (optionally `priceYourMats`) to `CRAFTS`; it appears on the Priced Crafts page and in the offer
- `Services.lua` - the My Services offer, built from the professions of the character

To add a feature, create a new file, list it in `Wowex.toc` after `Core.lua`, and use the helpers above. Sections and options appear on the main options page in the order of the files in `Wowex.toc`.

## Commands

- `/wx` - open the options
- `/wx way <x> <y>` - place a pin on the map at the given coordinates in your current zone, e.g. `/wx way 45.2 67.8`
- `/wx way clear` - remove the pin

## Automatic features

- **Auto repair** - when you open a vendor that can repair, all your gear is repaired (if you have enough money)
- **Auto sell junk** - when you open a vendor, all grey (poor quality) items in your bags are sold
- **Auction prices** - click **Scan Prices** below the auction house window to save the lowest buyout per unit of every item (keep the window open until it finishes; the game allows one scan every 15 minutes). Item tooltips then show the last seen price, its age and the total for a stack. Prices are kept separately for each faction and for the neutral Blackwater auction house. Normal searches update prices too: stackable goods as soon as they appear in the results, gear when you open the item's auctions. Vendor deals and crafting profit are updated along with them
- **Vendor deals** - click **Vendor Deals** below the auction house window to list the auctions from your last scan that cost less than a vendor pays for the item, best total profit first. Click a row to search for the item, then check the live price and buy it yourself. The minimum profit (in silver) can be set at the top of the list
- **Crafting profit** - open each of your professions once so Wowex can remember its recipes (this works across your characters), then click **Crafting Profit** below the auction house or profession window. Recipes are listed by profit: the sale price after the auction house cut, or the vendor price if that is higher, minus the cost of the materials. Pick a profession or all of them at the top, and untick **Known Only** to include recipes you have not learned. Type in the search box to filter the list by name, e.g. `boots speed`. Hover a row for the cost of each material. Clicking a row opens the recipe, or at the auction house a menu to search for the item or a material. Prices of materials sold by vendors are remembered when you visit those vendors. Enchants are listed after the other recipes with the cost of their materials, because they do not create an item to sell
- **Buy materials** - click a recipe or an enchant in the crafting profit list at the auction house and choose **Buy Materials**. Set how many times you want to craft it, and Wowex lists what you are missing after counting your bags, bank and materials it bought that are still in the mail. **Check Prices** looks up the current auctions of all materials and the crafted item and shows the real total and profit (only the total for enchants). After that each click buys one material at the shown price. If the price went up in the meantime, you are asked to confirm the new one first. Checked prices are valid for one minute. Materials that are cheaper at a vendor are only listed
- **Hide friendly pet, guardian and totem nameplates** (separate checkboxes, off by default) - hides the names and nameplates of friendly pets (e.g. hunter pets and warlock demons), guardians (e.g. an Infernal) and totems; unticking restores the game's defaults
- **Portal requests** (mages who know a portal spell only) - when someone writes a portal keyword together with a request word (e.g. "WTB portal" or "LF port") in a public channel, /say, /yell or a whisper, you get a sound, an on-screen alert and a box with their name and message that stays until clicked or for 2 minutes (messages containing an ignored word, e.g. "water", "WTS" or "service", are skipped); optionally auto whisper them a custom message and auto invite them (at most once per person per minute); pressing Enter (or R) then opens a whisper to them; requests are ignored while you are in a group
- **Spell alerts** (mages only) - artwork appears on both sides of your character while Missile Barrage (pulsing) or Clearcasting is active. If you also use the SpellActivationOverlay addon, turn these off in one of the two, otherwise you see both
- **Priced craft requests** (only for crafts the character knows) - the same alerts for people asking for a craft with a fixed price, currently the Fiery Weapon enchant (e.g. "WTB fiery weapon" or "LF enchanter fiery"). The whispered price is 3g with your materials or 1g with theirs by default. Open the window of the profession once so Wowex can see which crafts you know
- **Offer buttons** (off by default, turn on the ones you want in the options) - **Offer My Services** (characters with a crafting profession), **Offer Portal** (mages who know a portal spell only) and **Offer Priced Crafts** (characters who know at least one of the priced crafts) advertise your service in chat, one message per click. My Services detects your crafting professions and offers them in the Trade channel with their links; mages who know a portal spell also mention portals for 1g. You can leave out any profession or the portals in the options. Portals are offered for 1g in the Services channel, and priced crafts with links and prices in the Trade channel. If the crafts do not all fit in one message, each click continues with the next ones. If a button says that a profession link is missing, open that profession once. Hover a button to see the message and the channel first. A button is disabled for 10 seconds after each message. Drag a button to move them. The buttons are only shown in capital cities unless you turn that off

## Options

Open the options with `/wx`, by clicking the minimap button, or via Esc > Options > AddOns > Wowex. You can turn auto repair, auto sell junk, auction prices in tooltips, hiding friendly pet, guardian and totem nameplates and the minimap button on or off. The **Requests** sub-page sets what happens when someone asks for a portal or a priced craft: the alert, auto whisper, auto invite, whispering the requester with Enter and ignoring requests while in a group. Mages also get a **Mage** sub-page to configure the portal whisper message, the keywords, the request words and the words to ignore, and to turn the Missile Barrage and Clearcasting artwork on or off. The Mage sub-page also has a checkbox that turns everything about portals on or off (requests, the offer button and the mention in My Services), the portal price and the settings of the Offer Portal button. The **Priced Crafts** sub-page has the request words and the words to ignore shared by all crafts, the settings of the Offer Priced Crafts button and, for each craft, whether to include it, the price with your materials, the price with the materials of the customer, the whisper message and the keywords. The **Offers** sub-page lets you show the buttons only in cities and configure My Services: the message, the channel, which professions to include, and portals on a mage. Words in braces in the messages, such as `{price}`, `{prices}`, `{crafts}`, `{professions}` and `{portals}`, are filled in when the message is sent; My Services uses the portal price too. Drag the minimap button to move it around the minimap. The **Reset All Settings** button at the bottom of the main page resets everything in Wowex (all options, the Requests, Mage, Priced Crafts and Offers pages, the offer buttons position, the minimap button position and the nameplate settings it changed) to the defaults and reloads the UI. It is not available during combat. Scanned auction prices are kept.
