# RP Item Manipulation

Project Zomboid (Build 42) mod for roleplay. Players can rename any item, carve images or text onto hard goods, and
embroider images or text onto clothing and other soft goods. Carvings and embroidery show in the item tooltip for every
player.

```
Engraved with a stylized image of an orchid.
Engraved with an image of Spiffo eating a brain.
Engraving: Bitch Stick
Embroidered with a red rose.
Embroidery: Property of Bob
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
| Embroider Image... | Soft goods. Tooltip shows `Embroidered with <description>.` |
| Embroider Text... | Tooltip shows `Embroidery: <text>`. |
| Unpick ▸ | Lists embroideries. The chosen one is pulled out: the line is gone and its slot freed. |

An item gets either the carving options or the embroidery options, never both.

Carving rules:

- **Items:** hard goods. Not food, clothing or other soft goods (see embroidery), books/paper/maps, bandages, ammo,
  animals or body parts (`Core.lua`: `EXCLUDED_CLASSES`, `EXCLUDED_CATEGORIES`, `isEmbroiderable`).
- **Tools:** tags `SharpKnife`, `Awl`, `Screwdriver`, and the four chisels count as sharp; `DullKnife` as dull. The best
  tool in the inventory is picked (sharp first, then condition), never the item being carved. Broken tools don't count.
- **Time:** 120 ticks + 5 per character; scratching out 100. Each Carving level is 4% faster. Dull ×1.5.
- **XP:** Carving XP per finished carving (sandbox, default 5). None for scratching out.
- **Wear:** the item and the tool each roll separately to lose 1 condition. Chance = sandbox base (20%) × (1 − 5% per
  Carving + Maintenance level), ×2 with a dull knife. Carving 10 + Maintenance 10 = no loss.
- **Limit:** 3 carvings per item (sandbox). Scratched-out carvings still take a slot, so a defaced item can't be wiped
  clean and re-carved for free.

Embroidery rules:

- **Items:** every clothing item (even hard hats have a fabric strap), anything with a vanilla `FabricType` (rags,
  aprons: the test vanilla uses for patching), bags, sleeping bags, curtains, and a list of soft goods: sheets, towels,
  pillows, dolls and plush toys (`Core.lua`: `SOFT_CATEGORIES`, `SOFT_TYPES`, `SOFT_TYPE_PATTERNS`). Worn items must be
  taken off first.
- **Needs:** a sewing needle (tag `SewingNeedle`) and thread (tag `Thread`) with a use left. Unpicking needs no thread,
  only something to pick or cut stitches: tags `SewingNeedle`, `Scissors`, `Razor`, `SharpKnife` or `Awl`, first found
  in that order (`UNPICK_TOOL_TAGS`), never the embroidered item itself. Broken tools don't count.
- **Cost:** one use of thread per embroidery, like a vanilla patch. No condition loss.
- **Time:** 150 ticks + 5 per character; unpicking 80. Each Tailoring level is 4% faster.
- **XP:** Tailoring XP per finished embroidery (sandbox, default 3). None for unpicking.
- **Limit:** shares the personalization slots with carving (3). Unpicking frees the slot.

## Sandbox options

| Option | Default | Range |
|---|---|---|
| Allow renaming items | on | |
| Allow carving | on | |
| Allow embroidery | on | |
| Personalization slots (carvings or embroideries per item) | 3 | 1–10 |
| Personalization length (characters) | 60 | 10–200 |
| Item name length (characters) | 32 | 8–100 (vanilla Rename: 28) |
| Carving XP per carving | 5 | 0–100 |
| Tailoring XP per embroidery | 3 | 0–100 |
| Condition loss chance (%) | 20 | 0–100 (carving only) |

## How it works

- **Data:** carvings and embroideries share one list in the item's mod data, key `RPIM_Carvings`:
  `{ method = "embroider" (embroidery only), kind = "image"|"text"|"scratched", text = "..." }`. An entry without
  `method` is a carving, so carvings made before embroidery existed still read correctly. Only the raw text is stored; the prefix is added when drawn, so it follows each viewer's language.
  Mod data is saved with the item and goes with it between containers and players.
- **Multiplayer sync (B42):** `syncItemModData()` only sends from the server. So:
  - Rename runs on the client and calls `item:syncItemFields()`, exactly like vanilla's Rename (that packet carries
    name, custom-name flag, condition and mod data).
  - Carving is a shared timed action, `RPItemManipulationCarveAction`. Its `complete()` runs on the server in MP (on
    the client in SP), re-checks every rule with the server's sandbox values, then calls `item:syncItemFields()`.
  - Embroidery is a second shared action, `RPItemManipulationEmbroiderAction`, built the same way. It uses one use of
    thread and syncs the thread with `UseAndSync()`, as vanilla's patch action does.
  - B42 rebuilds the action on the server by calling `new()` with the fields named like its parameters, so each
    parameter is stored under its own name. A nil field is sent as a null marker and arrives as nil.
- **Tooltip:** the item tooltip is drawn in Java with no Lua hook. Vanilla's one free-text slot (mod data `Tooltip`)
  replaces the item's own script tooltip and holds a single line, so it's not used. `Tooltip.lua` wraps
  `ISToolTipInv.render` and draws a matching box joined below the tooltip (above it near the screen bottom).

## Layout

| File | What it does |
|---|---|
| `shared/RPItemManipulation/Core.lua` | Sandbox access, tool and item rules, carving data, text cleanup, time and wear formulas. |
| `shared/TimedActions/RPItemManipulationCarveAction.lua` | Carve / scratch-out action; authoritative changes in `complete()`. |
| `shared/TimedActions/RPItemManipulationEmbroiderAction.lua` | Embroider / unpick action; uses thread, authoritative changes in `complete()`. |
| `client/RPItemManipulation/Menu.lua` | Personalize submenu, text boxes, rename. |
| `client/RPItemManipulation/Tooltip.lua` | Carvings and embroidery under the item tooltip. |

## For other mods

```lua
RPItemManipulation.getCarvings(item)            -- { {method=, kind=, text=}, ... }, never creates mod data
RPItemManipulation.EXCLUDED_CATEGORIES.Material = true   -- stop carving on a display category
table.insert(RPItemManipulation.SHARP_TOOL_TAGS, "SAW")  -- another ItemTag constant name as a tool
RPItemManipulation.SOFT_TYPES["MyMod.Banner"] = true    -- embroider another item type
table.insert(RPItemManipulation.UNPICK_TOOL_TAGS, "SHEAR") -- another ItemTag constant name that can unpick
```

## Testing

See [TESTING.md](TESTING.md). Offline tests: `.\tests\run-tests.ps1` (needs LuaJIT).

## Removing the mod

Custom names stay (they're vanilla data). Carvings and embroidery stay in the item's mod data but stop showing.

## Contributing

Bug reports, fixes and translations are welcome: see the shared
[contributing guide](https://github.com/Fungusfriend/pz-tools/blob/main/CONTRIBUTING.md) in pz-tools.

## License

Copyright (C) 2026 Fungusfriend. Licensed under the GNU General Public License v3.0 or later (GPL-3.0-or-later):
see [LICENSE](LICENSE). A copy ships with the mod in `Contents/mods/RPItemManipulation/LICENSE`.