# RP Item Manipulation

Project Zomboid (Build 42) mod for roleplay. Players can rename any item and personalize it with etchings, embroidery
and paintings: images or text that show in the item tooltip for every player.

```
Etched with a stylized image of an orchid.
Etching: Bitch Stick
Embroidered with a red rose.
Embroidery: Property of Carl
Painted with a skull and crossbones.     (in the paint's color)
Painted: MINDY EATS BUGS
```

## What it adds

Right-click an item → **Personalize**:

| Option | What it does |
|---|---|
| Rename... | Any item. Uses vanilla's name field (`setName` + `setCustomName`), so the name shows everywhere vanilla shows it. |
| Restore Original Name | Shown when the item has a custom name. Puts the script's display name back. |
| Etch Image... | Hard goods. Player describes the design; tooltip shows `Etched with <description>.` (a period is added if missing). |
| Etch Text... | Tooltip shows `Etching: <text>`. |
| Scratch Out ▸ | Items that can be etched. Lists readable etchings and paintings. The chosen one becomes `A scratched-out etching.` (or `painting.`) and keeps its slot. |
| Embroider Image... | Soft goods. Tooltip shows `Embroidered with <description>.` |
| Embroider Text... | Tooltip shows `Embroidery: <text>`. |
| Unpick ▸ | Lists embroideries. The chosen one is pulled out: the line is gone and its slot freed. |
| Paint Image ▸ | Anything that takes etching or embroidery. Pick a paint; tooltip shows `Painted with <description>.` in its color. |
| Paint Text ▸ | Pick a paint; tooltip shows `Painted: <text>` in its color. |
| Paint Over ▸ | Lists paintings, then paints (not markers). The chosen one becomes `A painted-over marking.` in the new color and keeps its slot. |
| Scrub Off ▸ | Lists paintings (painted-over ones too). The chosen one is washed off: the line is gone and its slot freed. |

Which items take what (`Core.lua`):

- **Etching only:** hard goods. Not food, books/paper/maps, bandages, ammo, animals or body parts (`EXCLUDED_CLASSES`,
  `EXCLUDED_CATEGORIES`). Jewelry, watches and glasses (`HARD_ONLY_LOCATIONS`) are clothing with no soft part.
- **Embroidery only:** clothing with a vanilla `FabricType`, other items with one (rags, the test vanilla uses for
  patching), bags, sleeping bags, curtains, sheets, towels, pillows, dolls and plush toys (`SOFT_CATEGORIES`,
  `SOFT_TYPES`, `SOFT_TYPE_PATTERNS`), and garments without a `FabricType` that are still all soft, such as underwear
  and trousers (`SOFT_ONLY_LOCATIONS`).
- **Both:** other clothing without a `FabricType`: shoes, hard hats, helmets, belts, armor. Etchings and embroidery
  then share the item's slots.
- **Painting:** anything that takes either.
- Worn clothing must be taken off first, for every marking.

Etching rules:

- **Tools:** tags `SharpKnife`, `Awl`, `Screwdriver`, and the four chisels count as sharp; `DullKnife` as dull. The best
  tool in the inventory is picked (sharp first, then condition), never the item being etched. Broken tools don't count.
- **Time:** 120 ticks + 5 per character; scratching out 100. Each Carving level is 4% faster. Dull ×1.5.
- **XP:** Carving XP (vanilla's Carving skill) per finished etching (sandbox, default 5). None for scratching out.
- **Wear:** the item and the tool each roll separately to lose 1 condition. Chance = sandbox base (20%) × (1 − 5% per
  Carving + Maintenance level), ×2 with a dull knife. Carving 10 + Maintenance 10 = no loss.

Embroidery rules:

- **Needs:** a sewing needle (tag `SewingNeedle`) and thread (tag `Thread`) with a use left. Unpicking needs no thread,
  only something to pick or cut stitches: tags `SewingNeedle`, `Scissors`, `Razor`, `SharpKnife` or `Awl`, first found
  in that order (`UNPICK_TOOL_TAGS`), never the embroidered item itself. Broken tools don't count.
- **Cost:** one use of thread per embroidery, like a vanilla patch. No condition loss.
- **Time:** 150 ticks + 5 per character; unpicking 80. Each Tailoring level is 4% faster.
- **XP:** Tailoring XP per finished embroidery (sandbox, default 3). None for unpicking.

Painting rules:

- **Paint (`PAINTS`):** the 15 paint cans (vanilla's wall-paint colors), spray paint (its own color if the item has
  one set, else black; vanilla sets none in this build) and the four markers. Other mods' items tagged `Paint` count as
  cans, in their own color or grey. The Paint ▸ submenus list one entry per paint type and color.
- **Cost:** one use of a can or spray paint per painting or paint-over. Markers never run out, and can't paint over.
- **Applying:** a can needs a paintbrush (tag `Paintbrush`); without one the player paints with their fingers, which
  takes twice as long and puts dirt on both hands (or gloves). Spray paint and markers apply themselves.
- **Time:** 100 ticks + 4 per character; painting over 80; fingers ×2, spray ×0.75. No skill or XP.
- **Scrub Off:** needs a scrubber (tag `CleanStains`: sponges, brushes) and 0.1 L of clean or tainted water in a
  container. Takes 150 ticks. A scratched-out painting can't be scrubbed off.
- No condition loss.

All markings share the personalization slots (3). Scratched-out and painted-over markings keep their slot, so a defaced
item can't be wiped clean for free; unpicking and scrubbing off free it.

## Sandbox options

| Option | Default | Range |
|---|---|---|
| Allow renaming items | on | |
| Allow etching | on | |
| Allow embroidery | on | |
| Allow painting | on | |
| Personalization slots (etchings, embroideries and paintings per item) | 3 | 1–10 |
| Personalization length (characters) | 60 | 10–200 |
| Item name length (characters) | 32 | 8–100 (vanilla Rename: 28) |
| Carving XP per etching | 5 | 0–100 |
| Tailoring XP per embroidery | 3 | 0–100 |
| Etching condition loss chance (%) | 20 | 0–100 |

## How it works

- **Data:** all markings share one list in the item's mod data, key `RPIM_Marks`:
  `{ method = "etch"|"embroider"|"paint", kind = "image"|"text"|"scratched"|"paintedover", text = "...",
  color = { r, g, b } (paint only) }`. Only the raw text is stored; the prefix is added when drawn, so it follows each
  viewer's language. Mod data is saved with the item and goes with it between containers and players.
- **Multiplayer sync (B42):** `syncItemModData()` only sends from the server. So:
  - Rename runs on the client and calls `item:syncItemFields()`, exactly like vanilla's Rename (that packet carries
    name, custom-name flag, condition and mod data).
  - Etching, embroidery and painting are shared timed actions (`RPItemManipulationEtchAction`, `...EmbroiderAction`,
    `...PaintAction`). Their `complete()` runs on the server in MP (on the client in SP), re-checks every rule with the
    server's sandbox values, then calls `item:syncItemFields()`. Thread and paint are used with `UseAndSync()`; water
    is taken with `adjustAmount` + `sendItemStats`, as vanilla's graffiti cleaning does.
  - Finger-paint dirt goes on in `perform()`, on the acting client: `addDirt` on the server sends nothing to clients.
  - B42 rebuilds the action on the server by calling `new()` with the fields named like its parameters, so each
    parameter is stored under its own name. A nil field is sent as a null marker and arrives as nil.
  - Removals queued from a menu carry the marking's key (`markKey`: method, kind and text) as well as its index.
    Unpicking or scrubbing shifts later lines up, so a removal queued from an older menu finds its line by key.
- **Tooltip:** the item tooltip is drawn in Java with no Lua hook. Vanilla's one free-text slot (mod data `Tooltip`)
  replaces the item's own script tooltip and holds a single line, so it's not used. `Tooltip.lua` wraps
  `ISToolTipInv.render` and draws a matching box joined below the tooltip (above it near the screen bottom). Etchings
  are tan, embroidery light blue, paintings in their paint's color, scratched-out lines grey. Paint too dark to read
  (brightest channel under `DARK_PAINT_LIMIT`, 0.35: black paint, black marker, plain spray paint) gets a grey band
  (`BACKDROP`) behind its line.

## Layout

| File | What it does |
|---|---|
| `shared/RPItemManipulation/Core.lua` | Sandbox access, tool, paint and item rules, marking data, text cleanup, time and wear formulas. |
| `shared/TimedActions/RPItemManipulationEtchAction.lua` | Etch / scratch-out action; authoritative changes in `complete()`. |
| `shared/TimedActions/RPItemManipulationEmbroiderAction.lua` | Embroider / unpick action; uses thread. |
| `shared/TimedActions/RPItemManipulationPaintAction.lua` | Paint / paint-over / scrub-off action; uses paint or water, dirties hands. |
| `client/RPItemManipulation/Menu.lua` | Personalize submenu, text boxes, rename. |
| `client/RPItemManipulation/Tooltip.lua` | Markings under the item tooltip. |

## For other mods

```lua
RPItemManipulation.getMarks(item)                        -- { {method=, kind=, text=, color=}, ... }, never creates mod data
RPItemManipulation.EXCLUDED_CATEGORIES.Material = true   -- stop etching on a display category
table.insert(RPItemManipulation.SHARP_TOOL_TAGS, "SAW")  -- another ItemTag constant name as an etching tool
RPItemManipulation.SOFT_TYPES["MyMod.Banner"] = true     -- embroider another item type
table.insert(RPItemManipulation.UNPICK_TOOL_TAGS, "SHEAR") -- another ItemTag constant name that can unpick
RPItemManipulation.PAINTS["MyMod.GoldPaint"] = { style = "can", r = 0.85, g = 0.7, b = 0.2 } -- another paint
```

## Testing

See [TESTING.md](TESTING.md). Offline tests: `.\tests\run-tests.ps1` (needs LuaJIT).

## Removing the mod

Custom names stay (they're vanilla data). Markings stay in the item's mod data but stop showing.

## Contributing

Bug reports, fixes and translations are welcome: see the shared
[contributing guide](https://github.com/Fungusfriend/pz-tools/blob/main/CONTRIBUTING.md) in pz-tools.

## License

Copyright (C) 2026 Fungusfriend. Licensed under the GNU General Public License v3.0 or later (GPL-3.0-or-later):
see [LICENSE](LICENSE). A copy ships with the mod in `Contents/mods/RPItemManipulation/LICENSE`.