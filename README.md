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

## Commands

- `/wx way <x> <y>` - place a pin on the map at the given coordinates in your current zone, e.g. `/wx way 45.2 67.8`
- `/wx way clear` - remove the pin

## Automatic features

- **Auto repair** - when you open a vendor that can repair, all your gear is repaired (if you have enough money)
- **Auto sell junk** - when you open a vendor, all grey (poor quality) items in your bags are sold
