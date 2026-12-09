# RP Item Manipulation

Project Zomboid (Build 42) mod for roleplay. Players can rename any item and carve images or text onto hard goods.
Carvings show in the item tooltip for every player.

```
Engraved with a stylized image of an orchid.
Engraved with an image of Spiffo eating a brain.
Engraving: Bitch Stick
```

## What it adds

Right-click an item → **Personalize**:

| Option | What it does |
|---|---|
| Rename... | Any item. Uses vanilla's name field (`setName` + `setCustomName`), so the name shows everywhere vanilla shows it. |
| Restore Original Name | Shown when the item has a custom name. Puts the script's display name back. |
| Carve Image... | Player describes the design; tooltip shows `Engraved with <description>.` (a period is added if missing). |
| Carve Text... | Tooltip shows `Engraving: <text>`. |
| Scratch Out ▸ | Lists readable carvings. The chosen one becomes `A scratched-out engraving.` and keeps its slot. |

Carving rules:

- **Items:** hard goods. Not food, clothing, books/paper/maps, wearable bags, bandages, ammo, animals or body parts
  (`Core.lua`: `EXCLUDED_CLASSES`, `EXCLUDED_CATEGORIES`).
- **Tools:** tags `SharpKnife`, `Awl`, `Screwdriver`, and the four chisels count as sharp; `DullKnife` as dull. The best
  tool in the inventory is picked (sharp first, then condition), never the item being carved. Broken tools don't count.
- **Time:** 120 ticks + 5 per character; scratching out 100. Each Carving level is 4% faster. Dull ×1.5.
- **XP:** Carving XP per finished carving (sandbox, default 5). None for scratching out.
- **Wear:** the item and the tool each roll separately to lose 1 condition. Chance = sandbox base (20%) × (1 − 5% per
  Carving + Maintenance level), ×2 with a dull knife. Carving 10 + Maintenance 10 = no loss.
- **Limit:** 3 carvings per item (sandbox). Scratched-out carvings still take a slot, so a defaced item can't be wiped
  clean and re-carved for free.

## Sandbox options

| Option | Default | Range |
|---|---|---|
| Allow renaming items | on | |
| Allow carving | on | |
| Carvings per item | 3 | 1–10 |
| Carving length (characters) | 60 | 10–200 |
| Item name length (characters) | 32 | 8–100 (vanilla Rename: 28) |
| Carving XP per carving | 5 | 0–100 |
| Condition loss chance (%) | 20 | 0–100 |

## How it works

- **Data:** carvings are a list in the item's mod data, key `RPIM_Carvings`: `{ kind = "image"|"text"|"scratched",
  text = "..." }`. Only the raw text is stored; the prefix is added when drawn, so it follows each viewer's language.
  Mod data is saved with the item and goes with it between containers and players.
- **Multiplayer sync (B42):** `syncItemModData()` only sends from the server. So:
  - Rename runs on the client and calls `item:syncItemFields()`, exactly like vanilla's Rename (that packet carries
    name, custom-name flag, condition and mod data).
  - Carving is a shared timed action, `RPItemManipulationCarveAction`. Its `complete()` runs on the server in MP (on
    the client in SP), re-checks every rule with the server's sandbox values, then calls `item:syncItemFields()`.
  - B42 rebuilds the action on the server by calling `new()` with the fields named like its parameters, so `text` and
    `index` are never nil (a nil would shift the following arguments).
- **Tooltip:** the item tooltip is drawn in Java with no Lua hook. Vanilla's one free-text slot (mod data `Tooltip`)
  replaces the item's own script tooltip and holds a single line, so it's not used. `Tooltip.lua` wraps
  `ISToolTipInv.render` and draws a matching box joined below the tooltip (above it near the screen bottom).

## Layout

| File | What it does |
|---|---|
| `shared/RPItemManipulation/Core.lua` | Sandbox access, tool and item rules, carving data, text cleanup, time and wear formulas. |
| `shared/TimedActions/RPItemManipulationCarveAction.lua` | Carve / scratch-out action; authoritative changes in `complete()`. |
| `client/RPItemManipulation/Menu.lua` | Personalize submenu, text boxes, rename. |
| `client/RPItemManipulation/Tooltip.lua` | Carvings under the item tooltip. |

## For other mods

```lua
RPItemManipulation.getCarvings(item)            -- { {kind=, text=}, ... }, never creates mod data
RPItemManipulation.EXCLUDED_CATEGORIES.Material = true   -- stop carving on a display category
table.insert(RPItemManipulation.SHARP_TOOL_TAGS, "SAW")  -- another ItemTag constant name as a tool
```

## Testing

See [TESTING.md](TESTING.md). Offline tests: `.\tests\run-tests.ps1` (needs LuaJIT).

## Removing the mod

Custom names stay (they're vanilla data). Carvings stay in the item's mod data but stop showing.

## Contributing

Bug reports, fixes and translations are welcome: see the shared
[contributing guide](https://github.com/Fungusfriend/pz-tools/blob/main/CONTRIBUTING.md) in pz-tools.
Every commit needs a DCO sign-off (`git commit -s`), and AI-generated parts must be disclosed in the pull request.

## License

Copyright (C) 2026 Fungusfriend. Licensed under the GNU General Public License v3.0 or later (GPL-3.0-or-later):
see [LICENSE](LICENSE). A copy ships with the mod in `Contents/mods/RPItemManipulation/LICENSE`.