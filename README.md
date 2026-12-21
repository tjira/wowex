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

- `Core.lua` - shared helpers: `ns.Print`, `ns.OnLoad` (run code once `WowexDB` is ready), `ns.AddOption` (add a checkbox to the options panel with its saved default) and the `/wx` command dispatcher (`ns.commands`)
- `Options.lua` - builds the options panel from the options added with `ns.AddOption`
- `Vendor.lua` - auto repair and auto sell junk
- `Way.lua` - `/wx way` map pins
- `Minimap.lua` - the minimap button

To add a feature, create a new file, list it in `Wowex.toc` after `Core.lua`, and use the helpers above.

## Commands

- `/wx` - open the options
- `/wx way <x> <y>` - place a pin on the map at the given coordinates in your current zone, e.g. `/wx way 45.2 67.8`
- `/wx way clear` - remove the pin

## Automatic features

- **Auto repair** - when you open a vendor that can repair, all your gear is repaired (if you have enough money)
- **Auto sell junk** - when you open a vendor, all grey (poor quality) items in your bags are sold

## Options

Open the options with `/wx`, by clicking the minimap button, or via Esc > Options > AddOns > Wowex. You can turn auto repair, auto sell junk and the minimap button on or off. Drag the minimap button to move it around the minimap.
