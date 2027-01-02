# Testing Item Personalization

## Offline tests

```powershell
.\tests\run-tests.ps1
```

They run with the game API stubbed out, so they don't prove the game calls behave as expected: that's what the
[in-game cases](#in-game-cases) are for. A test file that takes longer than 20 seconds is stopped and fails, since it's
probably in an endless loop (`-TimeoutSeconds` to change it). They cover the following.

### General rules

- Text cleanup and tooltip line formatting, with words in quotes.
- Skill words: the word for each level, the skill each marking type goes by, none on older, admin, scratched-out, or
  painted-over markings, and the level carried over to another item.
- Tooltip drawing: the sheen on level 10 markings only, its place, brightness, pause, and restart, and nothing else
  drawn over or behind the line, dark ones included.
- Percent signs in the mod's texts are written `%%`, or the game logs a warning.
- Tool grading and picking: sharp over dull, condition, broken, the etched item never its own tool, a missing `ItemTag`
  constant, files, which only scratch out, and dull tools that are neither weapons nor metal, which only work on what
  can be scored.
- Which items take etching, weld-marking, embroidery, or painting:
  - Clothing: jewelry, soft-only garments, pseudo-clothing, costume ears and tails.
  - Items whose category or class doesn't settle it: plushes, bug items, dish cloths, and sacks.
- Slots by size: each size, higher minimums, contents that don't count, and turned off.
- The markings list: shared limit, scratch-out keeps its slot, sandbox overrides, server-side truncation.
- The menu's filter for tools and materials: it passes everything that a search ever picks, checks a type's tags once,
  and runs once per menu.
- The time formula, and the wear chances: resilience, skill, blades with no sharpness left, and items (but not tools)
  without condition.
- Each action's `isValid` / `complete`.
- The material an item is etched as, in the order of the rules, the skill for each, and that it doesn't change which
  markings the item takes. What the recipes say: several products, recipes that disagree, electrical ones, and before a
  world is loaded.

### Darkness

- Each action stops and says why, and runs with light.
- The menu greys out every way to add or remove a marking, but not renaming or the Admin options.

### Names

- The write lock: own, someone else's, a written ID card, admins.
- When an item has an original name to restore.
- Which items can be renamed: not placeable items other than radios, TVs, and deer head trophies, or packed tents and sleeping bags.
- **Light sources:** the name and markings go to the lit, unlit, or refilled item before it's sent, for crafts, putting
  out, dropping, and moving. Default names and other items are left alone.
- **Filled sacks, buckets, crucibles, bowls of brain tan, and pipes:** the added part ("of Dirt"), not doubled when
  typed, hidden in the Rename box, gone when emptied, changed when refilled, and nothing back after Restore Original
  Name.
- **Pots and mugs:** vanilla's name on the dish, the container's own name back once it's empty, also after the dish was
  renamed or cooked further, and never the dish's name on the container.
- **"(Lit)":** added while lit, removed when put out (also in another language), hidden in the Rename box, not doubled
  when typed, and cleared by Restore Original Name.
- **Restore Original Name in multiplayer:** the server's copy gets the default name, and the old one doesn't come back.
- **Seed packets:** name and markings kept when opened and refilled, none on the seeds, and "(Empty)" added, removed,
  hidden, and cleared like "(Lit)".

### Etching

- XP, condition rolls (the tool's by vanilla's check), and syncs.
- The damage chances in the Etch and Scratch Out tooltips, none for scoring, and only the tool's for a broken item.

### Scoring

- Which items take it, and that they aren't etched: clay, unfired pottery, dough but not doughnuts, notebooks, not
  maps, leather clothing, and hides, a missing tag constant, other mods' types.
- Tools: the clay tool (every scorable material, also for scratching out), and screwdrivers as dull tools.
- The material's skill for time and XP, and no wear.
- The scoring sound, also for scratching out: played again when it ends, but not after the action stops.
- Scratching scorings out under scoring's own sandbox option.
- Plastic and rubber, clothing included.
- Flesh and plants: which food takes scoring and nothing else, by vanilla's tags and food types, also dried, fried, and partly eaten, from
  other mods only fish, dead animals, and heads, vanilla's seed tag on potatoes, and the skills.
- Clothing without a `FabricType`: soft types and locations embroidered only, and leather, hide, and plastic ones
  scored, such as boots, ice hockey gloves, and military helmets. Hard ones, such as bone armor, are etched.
- Vanilla items by material: scored, fabric, no markings at all, and only painted (paper, film, and cord). Literature is
  scored if it's thick, by weight or pages.
- Listed vanilla items (`ITEM_MATERIALS`): their materials, marking types, and the material each type goes by, another
  mod's materials instead, and no item in two lists.
- Armor sounds: the material of each, with and without metal, what goes before them, and the break sound only for Kevlar.
- Both etched and scored: only where the metal part is stated, and by other mods' materials. Each marking scratched out
  its own way, also under each sandbox option, and refused with the other method.
- Radios and TVs: names and markings through placing and picking up, and "(On)" kept out of the name.

### Weld-marking

- Which items take it: metal hard goods, not soft goods, food (in cans and pots too), plastic, tiny items, electronics, or the listed types.
- No weld options on items that can never take one, other mods' entries included.
- Torch, rods, and mask picking: the worn mask first, not a broken one, never the welded item itself.
- Torch and rods used and synced, Welding XP, and no damage from adding a weld-mark.
- Removing: torch and mask only, slot freed, and the damage chance by Welding and Maintenance level.
- No other removal works on a weld-mark.
- Fire and explosion risk: filled and empty tanks, torches, and lanterns, and containers with gasoline,
  strong or weak alcohol, mixtures, water, or nothing, for adding and removing.

### Embroidery

- Needle and thread picking (one per type and color, plain thread first, heavy thread last), and unpick tools.
- Thread colors: the spool's own, one set for each other vanilla thread, or none.
- Unpicking: slot freed, a stale index found again by its key.
- Thread used and synced, and Tailoring XP.
- Worn items refused.

### Painting

- Paint styles and colors: cans, spray with and without its own color, markers, other mods' paint.
- Brush, fingers, or the paint itself (spray and markers), and finger dirt on both hands.
- Paint used (markers never), and Carpentry XP for painting only.
- Paint Over: no markers.
- Scrub Off: scrubber, gasoline, amount needed, used, and shown in the tooltip, not water or bleach.
- Which removals apply to which markings.
- Delicate items: which ones, no scrubbing, painting over still works.

### Admins

- Who counts as one: a role with `EditItem` on a server, or debug mode.
- Any marking on any item, past the slots and sandbox options, with the text limit, and removing one or all.
- The skill word, and the sheen on custom markings.
- Custom markings: shown as written, in their color, carried over, and not removable by players.
- Renaming furniture and locked items, with renaming off, and restoring the name.

### Sandbox options

- `sandbox-options.txt`, the defaults in `Core.lua`, and the texts agree.
- XP per marking: each skill's option sets that skill's XP only, its default, and 0 for none.
- Reset to Defaults, on stubs of the three screens: placed below the mod's options only, and resets all of them.

### Materials

- What sample items are made of: cloth, leather, metal, bone, hard, plastic, several at once, and none for food without a container.
- The rules name only known materials, and each scorable one has a skill and an entry for its tools.
- Functions for other mods (`setMaterials`, `setMaterialsByTag`, `block`, `blockByTag`): what each changes, which one wins,
  and calls with mistakes, which change nothing and say why. Vanilla's and unregistered tags are refused.

### Item dump

- `test_server_dump.lua`: the mod that writes the dump on a dedicated server logs the line `Dump-Items.ps1` waits for, also
  when the dump fails, and does nothing in the game itself.
- One sorted line per item type, obsolete ones left out, broken and missing ones marked, and the same on a second run.
- Refused outside debug mode, with an unsafe name, and in a game version without mod storage.

### Menu

- Run with stubs for the game's UI.
- Renaming and restoring a stack: only items of the same type and name, moved first if needed, each one synced.
- One option per marking type.
- Tools and materials nearby and in equipped bags: found, fetched, and put back where they were, not found in an
  unequipped bag, fetched again for a queued second marking, carried ones first, paint that's gone by the time the text
  is entered, and a mask that's put on.
- Weld-marking: what's missing, the mask put on first unless it's worn, and turned off.
- Spray cans listed by color, delicate items greyed out, and the Admin submenu, with its color picker, for admins only.
- The Admin options: the part and the material, the skill word and the sheen in the text box, and reaching them with a
  gamepad.

### Strips, rags, and bundles

- Leather strips (clean and dirty) scored and embroidered.
- Dirty and sterilized strips and rags embroidered and never etched, and gauze bandages like rags.
- Adhesive bandages, bundles, and stacks never marked, not even when `setMaterials` says what they're made of.

### Crafting, sacks, and cooking

- **What passes nothing on:** kept items, fuel, items that only lose uses, fluid containers, and remade items (limestone,
  forged, melted, spun, shaped clay, scrap). A glove in a forge craft keeps its markings.
- **Items made of parts:** each marking linked to its part, also parts of parts and two of one type, more than the slots,
  back to each part when dismantled, markings on the whole item, and other mods' items.
- **Choosing the part and the material:** the places on items with parts, parts of parts, and one piece, what the server
  refuses, slots per part, older markings, the skill and tools by part and material, belts, shoulder pads, broken swords, the
  menu's submenus, and `setParts`. That the list fits the game needs [a dump](#item-dump-without-the-game).
- **Parts of other mods' items** (`test_detected_parts.lua`): from break functions in `OnBreak`, in a mod's own table, and
  missing ones, several outcomes, broken handles, and parts of parts. From recipes, also ambiguous ones. What goes first.
  The sandbox: functions that meddle with the game, loop without end, fail, or call another one, and that nothing is made,
  nothing in the game is reached, and everything is put back.
- **Breaking:** with stubs of vanilla's handlers: the pieces on the ground, in the inventory, and in a zombie, and
  another item of the same type nearby. Functions in a mod's own table. On a server, that each piece is sent again.
- **Merging:** heavier items first, chance between equally heavy ones, and the product's slot
  limit. One marked item keeps all of its markings.
- **Size threshold:** just under it, exactly at it, and turned off. One item into several, scraps next to a main
  product, one to one, and products that can't be marked.
- **The same item again:** crucibles filled, topped up, and emptied, a new saw blade, coffee, bowls of soup, cake
  batter.
- **Food in containers:** what sealed and open cans, jars, pots, sauces, and loose food take, also from other mods. Slots as the empty
  container's. Cans opened and emptied, cans without a label whose food Java makes, jars with their lids, cookie dough on
  trays, also baked, burnt, eaten, and marked before 0.32.0, and meals that get nothing from the packaging.
- **Flesh and plants:** nothing from what's cut up, skinned, or cooked, a carved pumpkin and a mounted head as the same item, the
  trophy on the wall and off it, and no markings on an eaten pumpkin's seeds.
- **Firing:** one to one, not back to clay, and copies, never shared lists.
- **Names:** one item into one only.
- **Filling a sack:** marked before it's sent, other items untouched, and a vanilla error leaving no note.
- **Magazines:** markable, unlike loose rounds. Name and markings back before it's sent, none left for the next one or
  for other items.
- **Evolved recipes:** the dish marked and synced once, with or without a container.
- **Thin and tiny items:** by tag and by type, still renamable. Light items that stay markable.

### Replaced items

- **Used up:** the data key vanilla copies on use-up, and a write after the copy leaving the old item alone.
- **Drying while carried:** the dry type, and the drying scan:
  - A dried towel is marked and synced once.
  - A towel already there, or a moved or dropped wet one, is left alone.
  - Two towels can dry at once.
- **Drying away from players:**
  - A put-down wet towel is handed over once, and the square and the dry towels already there are recorded.
  - In a container, the new dry towel is marked and the old one isn't.
  - A floor towel is found by its ID, even next to another drying towel.
  - It waits through an unloaded area and a reload, and saved markings are copies.
  - Expiry, picked up again, and destroyed.
  - A marked or other-type towel is never taken.
  - Two towels can dry in one spot.
- **Washing:**
  - The clean type, and markings copied to the new clean item and synced.
  - A dirty item put down is handed over with its clean type.
  - The hand-washing hook: markings on the sent item, unmarked items and other sends untouched, and a vanilla error
    leaving no note that marks a later item.

## Setup

- Deploy with [pz-tools](https://github.com/Fungusfriend/pz-tools)'
  [`Deploy-PzMods.ps1`](https://github.com/Fungusfriend/pz-tools/blob/main/scripts/Deploy-PzMods.ps1).
- Single player: `Deploy-PzMods.ps1 item-personalization`, enable the mod, new sandbox game.
- Multiplayer: follow [`MP-TWO-CLIENTS.md`](https://github.com/Fungusfriend/pz-tools/blob/main/docs/MP-TWO-CLIENTS.md).
  Deploy with `-NoSteam`, server `servertest.ini`: `Mods=ItemPersonalization`. **A** etches, **B** looks.
- Sandbox values: this mod's options take effect as soon as you click Apply Changes in the debug menu, with no restart
  (seen in 0.15.4 on a dedicated server). The mod reads them each time it needs them. Vanilla's own options may still
  need one (see [`PZ-NOTES.md`](https://github.com/Fungusfriend/pz-tools/blob/main/docs/PZ-NOTES.md)).
- Test items: each case, or a set that several cases share, has a short command that adds its items to your
  inventory. The commands need this function. Paste it into the Lua console and press Enter, once each time you load a
  game or join a server:

  ```lua
  function spawnItems(names, username)
      for word in string.gmatch(names, "%S+") do
          local name, count = string.match(word, "^([^*]+)%*?(%d*)$")
          count = count ~= "" and tonumber(count) or 1
          if isClient() then
              username = username or getPlayer():getUsername()
              SendCommandToServer('/additem "' .. username .. '" "Base.' .. name .. '" ' .. count)
          else
              getPlayer():getInventory():AddItems("Base." .. name, count)
          end
      end
  end
  ```

  - The Lua console needs `-debug`. In multiplayer, you also have to be an admin: run the commands on client A.
  - `Nails*20` adds 20. A server adds at most 100 at a time.
  - In multiplayer, a username as the second argument gives the items to that player:
    `spawnItems("Notebook", "bob")`.
  - Turn on Unlimited Carry, since some items are heavy.
- Not items you can spawn, for the cases that need them:
  - A small kiln and a furnace: build them with the debug build cheat.
  - A stove and a coffee machine, with power, and a composter with compost.
  - A sink, a clothes dryer, and a washing machine, with water and power.
  - A chair, a bookshelf, and a curtain to pick up, a crate, and a car with a trunk.
- Debug logging: `[ItemPersonalization] ...` lines appear in `console.txt` only in debug mode (`-debug` on a client,
  `-Ddebug` on a server). They're logged when a marking changes nothing, an item or tool loses condition, washing,
  crafting, cooking, or filling a sack moves markings or a name, a light source's name moves, or one of the mod's scans
  fails.

## Item dump without the game

`tests\Dump-Items.ps1` writes the same file as `ItemPersonalization.dumpItems` (case 130), using a dedicated server that it
stops while its world loads, before a port opens. It needs the dedicated server from Steam, and pz-tools next to this repo.

The server has its own non-Steam profile, `C:\Development\PZ-Dev-Dump-NoSteam`. Its mods are in `mods\`, its mod list is
`Mods=` in `Server\servertest.ini`, and the last run's log is `dump-output.txt`.

1. Once, and after a change to `tests\IPersServerDump`, in this repo:

   ```powershell
   .\tests\Dump-Items.ps1 -Setup
   ```

2. Deploy what you want to dump, in pz-tools. Other mods are deployed, or taken out with `-Remove`, the same way:

   ```powershell
   .\scripts\Deploy-PzMods.ps1 ItemPersonalization -NoSteam -CacheDir C:\Development\PZ-Dev-Dump-NoSteam
   ```

3. Write the dump, in this repo. This one makes `mod_storage\itempersonalization\items-<date>-before.csv` in the profile,
   with today's date, such as `items-2027-01-01-before.csv`. If today's dump of that name exists, it stops;
   `-Force` overwrites it:

   ```powershell
   .\tests\Dump-Items.ps1 before
   ```

**Checked 2027-01-01** (42.23.0, with the rules of 0.22.0): with IPersMaterialTest on, the file was identical to the one
made in game for case 138.

**Checked 2027-01-01** (42.23.0, with the rules of 0.24.0, in a throwaway profile): written while the world loaded. All
5,093 types have the same markings as with the rules before; only the `etchmaterial` column is new.

**Checked 2027-01-01** (42.23.0, with the rules of 0.25.0, in a throwaway profile): compared with 0.24.0, 971 of the 5,093
types changed, each as decided in DECISIONS.md: 381 of the 571 that were etched as `hard`, 10 related items, and 580 books,
maps, and other paper items whose material is `cardboard`, `paper`, or `plastic` now.

**Checked 2027-01-01** (42.23.0, with the rules of 0.26.0, in a throwaway profile): compared with the rules of 0.25.0, 212 of
the 5,093 types changed, each as decided in DECISIONS.md: 181 of the 190 that were etched as `hard`, 26 bone items, and 5
open umbrellas. 27 aren't etched anymore, 53 can be scored now, 10 embroidered, and 2 weld-marked. The `materials` column is
new.

It also prints how the list of parts (`PartList.lua`) differs from what the game's `OnBreak` functions give, as `Parts:` lines.

**Checked 2027-01-01** (42.23.0, with the rules of 0.27.0, in a throwaway profile): compared with 0.26.0, none of the 4,980
items without parts changed what it takes. Of the 113 with parts, seven ammo straps and holsters can be etched now, and the
ammo straps also scored. `Belt2` and `JawboneBovide_Morningstar` can't be weld-marked anymore. 96 listed items break, with 38
differences, all expected: broken handles, other forms of a blade, and heads that only a recipe gives back.

**Checked 2027-01-01** (42.23.0, with the rules of 0.28.0, in a throwaway profile, with Bushcraft Gear - Tools and Bushcraft
Gear - Rare Weapons on): compared with 0.27.0 without those mods, none of vanilla's 5,093 types changed. All nine weapons of
the first and the Viking Axe of the second have the right parts: metal heads, and wooden handles. The reinforced baseball bat
is one piece.

**Checked 2027-01-01** (42.23.0, with the rules of 0.29.1, in the dump profile, with Bushcraft Gear - Tools on): the dump is
identical to the one of 0.29.0, so break functions tell the same parts in the sandbox. The mod logged no errors. The dumps are
`items-2027-01-01-sandbox-before.csv` and `items-2027-01-01-sandbox-after.csv`.

## In-game cases

Mode: SP is single player, MP is two clients on a server (A and B, see [Setup](#setup)).

A marking's line starts with a word for its maker's skill: `Crudely` at levels 0 to 2, `Expertly` at 7 to 9, and
`Masterfully` at 10. The cases other than 127 and 128 give lines without it, such as `Etched with ...`.

In debug mode, and for admins on a server, every item also has Personalize > Admin. Ignore it where a case says that an
item has no Personalize option, or Rename... and nothing else.

Tools and materials nearby count, too ([case 116](#case-116-tools-and-materials-nearby)). So where a case says to have
no tool or material, or to put one down, leave it several tiles away, where the loot window doesn't show it.

Since 0.27.0, an item with several parts, or materials that fit, asks for them before the text box or the paints
([case 148](#case-148-choose-the-part-and-the-material)). Where a case doesn't say which, pick any.

Run the cases in daylight or with a light in hand: marking doesn't work in the dark ([case 98](#case-98-darkness)).

| # | Mode | Case | Last run | Last result |
|---|---|---|---|---|
| 1 | SP | [Menu](#case-1-menu) | 2026-12-27 | pass |
| 2 | SP | [Rename](#case-2-rename) | 2026-12-28 | pass |
| 5 | SP | [Etch, scratch out, and save](#case-5-etch-scratch-out-and-save) | 2026-12-28 | pass |
| 9 | SP | [XP and wear](#case-9-xp-and-wear) | | |
| 10 | SP | [Etching tools](#case-10-etching-tools) | 2026-12-28 | pass |
| 14 | SP | [Tooltip placement](#case-14-tooltip-placement) | 2026-12-28 | pass |
| 15 | SP | [Sandbox options off](#case-15-sandbox-options-off) | | |
| 16 | MP | [Etch and rename sync](#case-16-etch-and-rename-sync) | 2026-12-28 | partial pass |
| 18 | MP | [Wear syncs](#case-18-wear-syncs) | | |
| 20 | MP | [Server rules win](#case-20-server-rules-win) | | |
| 21 | both | [No errors](#case-21-no-errors) | | |
| 22 | SP | [Options by item](#case-22-options-by-item) | | |
| 25 | SP | [Embroider and unpick](#case-25-embroider-and-unpick) | | |
| 30 | MP | [Embroidery syncs](#case-30-embroidery-syncs) | | |
| 32 | SP | [Unpick tools](#case-32-unpick-tools) | | |
| 33 | SP | [Sandbox labels](#case-33-sandbox-labels) | | |
| 34 | SP | [Hard and soft, and worn items](#case-34-hard-and-soft-and-worn-items) | | |
| 36 | SP | [Paint menu and colors](#case-36-paint-menu-and-colors) | | |
| 37 | SP | [Paint with a brush](#case-37-paint-with-a-brush) | | |
| 38 | SP | [Finger paint](#case-38-finger-paint) | | |
| 41 | SP | [Paint over and scratch out paintings](#case-41-paint-over-and-scratch-out-paintings) | | |
| 42 | SP | [Scrub off](#case-42-scrub-off) | | |
| 45 | MP | [Painting syncs](#case-45-painting-syncs) | | |
| 48 | SP | [Locked ID card](#case-48-locked-id-card) | | |
| 49 | MP | [Journal lock](#case-49-journal-lock) | | |
| 50 | SP | [Restore needs a name](#case-50-restore-needs-a-name) | | |
| 51 | SP | [Scoring menu](#case-51-scoring-menu) | | |
| 52 | SP | [Score and XP](#case-52-score-and-xp) | | |
| 53 | SP | [Scratch out scorings](#case-53-scratch-out-scorings) | | |
| 54 | SP | [Kiln firing](#case-54-kiln-firing) | | |
| 56 | MP | [Firing syncs](#case-56-firing-syncs) | | |
| 57 | SP | [Clothing variants keep markings](#case-57-clothing-variants-keep-markings) | | |
| 58 | SP | [Used up keeps markings](#case-58-used-up-keeps-markings) | | |
| 59 | SP | [Towel drying](#case-59-towel-drying) | | |
| 60 | MP | [Replaced items sync](#case-60-replaced-items-sync) | | |
| 62 | SP | [Drying away from you](#case-62-drying-away-from-you) | | |
| 65 | SP | [Save, reload, and unload](#case-65-save-reload-and-unload) | | |
| 70 | SP | [Hand washing](#case-70-hand-washing) | | |
| 71 | SP | [Washing machine](#case-71-washing-machine) | | |
| 75 | SP | [Rename a fluid container](#case-75-rename-a-fluid-container) | | |
| 76 | SP | [Light sources keep names and markings](#case-76-light-sources-keep-names-and-markings) | | |
| 77 | MP | [Light sources sync](#case-77-light-sources-sync) | | |
| 78 | SP | [Fill and empty a sack](#case-78-fill-and-empty-a-sack) | | |
| 79 | SP | [Cook in a marked pot](#case-79-cook-in-a-marked-pot) | | |
| 80 | SP | [Hot drinks](#case-80-hot-drinks) | | |
| 81 | SP | [Share soup into bowls](#case-81-share-soup-into-bowls) | | |
| 82 | SP | [Merge markings](#case-82-merge-markings) | | |
| 83 | SP | [Marking preservation threshold](#case-83-marking-preservation-threshold) | | |
| 84 | SP | [Crucible](#case-84-crucible) | | |
| 86 | MP | [Crafting, sacks, and cooking sync](#case-86-crafting-sacks-and-cooking-sync) | | |
| 87 | SP | [Slots by size](#case-87-slots-by-size) | | |
| 88 | SP | [Magazines](#case-88-magazines) | | |
| 89 | MP | [Magazines sync](#case-89-magazines-sync) | | |
| 90 | SP | [Buckets and other containers](#case-90-buckets-and-other-containers) | | |
| 93 | SP | [Delicate items](#case-93-delicate-items) | | |
| 94 | SP | [Rename a stack](#case-94-rename-a-stack) | | |
| 95 | SP | [Admin options in debug mode](#case-95-admin-options-in-debug-mode) | | |
| 97 | MP | [Admin options on a server](#case-97-admin-options-on-a-server) | | |
| 98 | SP | [Darkness](#case-98-darkness) | | |
| 99 | SP | [Seed packets](#case-99-seed-packets) | | |
| 100 | SP | [Scratch out with a file](#case-100-scratch-out-with-a-file) | | |
| 102 | SP | [Plastic and rubber](#case-102-plastic-and-rubber) | | |
| 103 | SP | [Place a marked radio](#case-103-place-a-marked-radio) | | |
| 105 | MP | [Radios sync](#case-105-radios-sync) | | |
| 106 | SP | [Rename while on](#case-106-rename-while-on) | | |
| 107 | SP | [Weld-marking menu](#case-107-weld-marking-menu) | | |
| 108 | SP | [Weld-mark and mask](#case-108-weld-mark-and-mask) | | |
| 109 | SP | [Remove a weld-mark](#case-109-remove-a-weld-mark) | | |
| 111 | MP | [Weld-marking syncs](#case-111-weld-marking-syncs) | | |
| 112 | SP | [Weld-marking fire risk](#case-112-weld-marking-fire-risk) | | |
| 114 | SP | [Wear and damage chances](#case-114-wear-and-damage-chances) | | |
| 116 | SP | [Tools and materials nearby](#case-116-tools-and-materials-nearby) | | |
| 117 | MP | [Nearby supplies sync](#case-117-nearby-supplies-sync) | | |
| 119 | SP | [Menu speed near many items](#case-119-menu-speed-near-many-items) | 2026-12-27 | pass |
| 120 | SP | [Which thread is used](#case-120-which-thread-is-used) | | |
| 121 | SP | [Thread colors](#case-121-thread-colors) | | |
| 123 | SP | [Reset sandbox options](#case-123-reset-sandbox-options) | 2026-12-28 | pass |
| 124 | SP | [Painting XP](#case-124-painting-xp) | | |
| 125 | SP | [Admin rename and custom markings](#case-125-admin-rename-and-custom-markings) | | |
| 126 | MP | [Admin rename and custom markings sync](#case-126-admin-rename-and-custom-markings-sync) | | |
| 127 | SP | [Skill words and sheen](#case-127-skill-words-and-sheen) | 2026-12-29 | partial pass |
| 128 | MP | [Skill words sync](#case-128-skill-words-sync) | | |
| 129 | SP | [Items that never take weld-marks](#case-129-items-that-never-take-weld-marks) | | |
| 130 | SP | [Item dump](#case-130-item-dump) | | |
| 131 | SP | [Same markings after the materials refactor](#case-131-same-markings-after-the-materials-refactor) | 2026-12-30 | pass |
| 132 | SP | [Items the new rules change](#case-132-items-the-new-rules-change) | 2026-12-30 | pass |
| 133 | SP | [Remade items](#case-133-remade-items) | 2026-12-30 | pass |
| 134 | SP | [Parts keep their own markings](#case-134-parts-keep-their-own-markings) | | |
| 135 | SP | [Broken items](#case-135-broken-items) | | |
| 136 | MP | [Parts and broken items sync](#case-136-parts-and-broken-items-sync) | | |
| 137 | SP | [Same markings with the fire tags](#case-137-same-markings-with-the-fire-tags) | 2027-01-01 | pass |
| 138 | SP | [Another mod's materials](#case-138-another-mods-materials) | 2027-01-01 | pass |
| 139 | SP | [Soft, leather, and paper clothing](#case-139-soft-leather-and-paper-clothing) | 2027-01-01 | pass |
| 140 | SP | [Etched and scored](#case-140-etched-and-scored) | | |
| 141 | MP | [Scratch Out syncs on an item with both](#case-141-scratch-out-syncs-on-an-item-with-both) | | |
| 142 | SP | [Scoring sound](#case-142-scoring-sound) | | |
| 143 | SP | [Etching XP by material](#case-143-etching-xp-by-material) | | |
| 144 | MP | [Etching XP by material in multiplayer](#case-144-etching-xp-by-material-in-multiplayer) | | |
| 145 | SP | [Items without a hard part](#case-145-items-without-a-hard-part) | | |
| 146 | SP | [Items with listed materials](#case-146-items-with-listed-materials) | | |
| 147 | MP | [Listed materials sync](#case-147-listed-materials-sync) | | |
| 148 | SP | [Choose the part and the material](#case-148-choose-the-part-and-the-material) | | |
| 149 | SP | [Slots per part](#case-149-slots-per-part) | | |
| 150 | SP | [Parts come apart with their markings](#case-150-parts-come-apart-with-their-markings) | | |
| 151 | SP | [Markings from before 0.27.0](#case-151-markings-from-before-0270) | | |
| 152 | SP | [Another mod's parts](#case-152-another-mods-parts) | | |
| 153 | MP | [Parts and materials sync](#case-153-parts-and-materials-sync) | | |
| 154 | SP | [Parts of a modded weapon](#case-154-parts-of-a-modded-weapon) | 2027-01-01 | pass |
| 155 | MP | [Modded parts sync](#case-155-modded-parts-sync) | 2027-01-01 | pass |
| 156 | SP | [Armor sounds](#case-156-armor-sounds) | | |
| 157 | SP | [Admin parts, skill word, and sheen](#case-157-admin-parts-skill-word-and-sheen) | 2027-01-01 | pass |
| 158 | MP | [Admin parts, skill word, and sheen sync](#case-158-admin-parts-skill-word-and-sheen-sync) | | |
| 159 | SP | [Mark food in containers](#case-159-mark-food-in-containers) | | |
| 160 | SP | [Cans keep their markings](#case-160-cans-keep-their-markings) | | |
| 161 | SP | [Home-canned jars](#case-161-home-canned-jars) | | |
| 162 | SP | [Cookie dough on a tray](#case-162-cookie-dough-on-a-tray) | | |
| 163 | MP | [Food containers sync](#case-163-food-containers-sync) | | |
| 164 | SP | [Items the food rules change](#case-164-items-the-food-rules-change) | | |
| 165 | SP | [Score flesh and plants](#case-165-score-flesh-and-plants) | | |
| 166 | SP | [Flesh and plants used up](#case-166-flesh-and-plants-used-up) | | |
| 167 | SP | [Mount a marked head](#case-167-mount-a-marked-head) | | |
| 168 | MP | [Flesh, plants, and trophies sync](#case-168-flesh-plants-and-trophies-sync) | | |
| 169 | SP | [Items the flesh and plant rules change](#case-169-items-the-flesh-and-plant-rules-change) | | |

### Shared items

These cases can use the same items, so one command covers each set. Cases that aren't here have their own command under
**Items**, or need nothing. Many of those limit what you may have, so put everything else down first, several tiles
away. Every command needs the `spawnItems` function from [Setup](#setup).

#### Basics items

For cases [1](#case-1-menu), [2](#case-2-rename), and [14](#case-14-tooltip-placement).

```lua
spawnItems("BaseballBat*2 KitchenKnife Apple Book Tshirt_WhiteTINT Bag_Schoolbag PaintRed")
```

#### Sewing items

For cases [25](#case-25-embroider-and-unpick), [34](#case-34-hard-and-soft-and-worn-items), and
[57](#case-57-clothing-variants-keep-markings).

```lua
spawnItems("Needle Thread Tshirt_WhiteTINT*2 Hat_HardHat Shoes_ArmyBoots HoodieDOWN_WhiteTINT KitchenKnife")
```

#### Painting items

For cases [36](#case-36-paint-menu-and-colors), [37](#case-37-paint-with-a-brush), and
[41](#case-41-paint-over-and-scratch-out-paintings).

```lua
spawnItems([[
    PaintRed*2 PaintWhite PaintBlack PaintBrown SprayPaint*2 MarkerBlue MarkerBlack Paintbrush BaseballBat*5 Toolbox
    Spiffo KitchenKnife
]])
```

#### Pottery and scoring items

For cases [52](#case-52-score-and-xp), [53](#case-53-scratch-out-scorings), and [54](#case-54-kiln-firing).

```lua
spawnItems([[
    ClayBowlUnfired*5 BreadDough Notebook Leather_Crude_Small_Tan LeatherStrips ButterKnife PaintRed Paintbrush Log*2
    Lighter
]])
```

#### Towels items

For cases [59](#case-59-towel-drying), [62](#case-62-drying-away-from-you), and [65](#case-65-save-reload-and-unload).

```lua
spawnItems("BathTowel*10 DishCloth Bag_Schoolbag Needle Thread")
```

#### Washing items

For cases [70](#case-70-hand-washing) and [71](#case-71-washing-machine).

```lua
spawnItems("RippedSheetsDirty*6 LeatherStripsDirty DenimStripsDirty BandageDirty KitchenKnife Needle Thread")
```

#### Light sources items

For cases [76](#case-76-light-sources-keep-names-and-markings) and [77](#case-77-light-sources-sync).

```lua
spawnItems([[
    Lighter PetrolCan KitchenKnife PaintWhite Paintbrush Candle*2 Lantern_Hurricane Lantern_Hurricane_Copper
    Bag_Schoolbag
]])
```

#### Cooking items

For cases [79](#case-79-cook-in-a-marked-pot), [80](#case-80-hot-drinks), and [81](#case-81-share-soup-into-bowls).

```lua
spawnItems([[
    Pot*2 RoastingPan Bowl*4 Mugl MugWhite Coffee2 Carrots*4 Cabbage*4 Potato*4 Cheese BreadDough BaguetteDough
    KitchenKnife PaintRed Paintbrush
]])
```

#### Crafting items

For cases [82](#case-82-merge-markings) and [83](#case-83-marking-preservation-threshold).

```lua
spawnItems([[
    HuntingKnifeBlade SmallHandle*4 Plank*12 Nails*12 Wire*3 IronBandSmall*6 Hammer Log Saw Sheet*3 KitchenKnife
    Needle Thread UmbrellaRed
]])
```

#### Magazines items

For cases [88](#case-88-magazines) and [89](#case-89-magazines-sync).

```lua
spawnItems("Pistol 9mmClip*2 Bullets9mm*10 KitchenKnife")
```

#### Radios items

For cases [103](#case-103-place-a-marked-radio) and [106](#case-106-rename-while-on).

```lua
spawnItems([[
    WalkieTalkie1 RadioRed HamRadio1 TvBlack TvAntique ManPackRadio HandTorch Battery*4 KitchenKnife PaintRed
    Paintbrush
]])
```

#### Welding items

For cases [107](#case-107-weld-marking-menu) and [108](#case-108-weld-mark-and-mask).

```lua
spawnItems([[
    Crowbar SheetMetal Hat_MetalHelmet MetalCup Lighter BaseballBat Tshirt_WhiteTINT HandTorch BlowTorch WeldingRods
    WeldingMask Bag_Schoolbag KitchenKnife
]])
```

### Merged cases

On December 27, 2026, cases that overlapped were merged. Their numbers aren't used again.

| Old case | Now in |
|---|---|
| 3 | [2](#case-2-rename) |
| 6, 7, 8, 13 | [5](#case-5-etch-scratch-out-and-save) |
| 4, 101, 118 | [10](#case-10-etching-tools) |
| 29, 44, 110 | [15](#case-15-sandbox-options-off) |
| 17, 19, 96 | [16](#case-16-etch-and-rename-sync) |
| 35, 61, 68, 69, 73, 74, 85, 104, 113 | [22](#case-22-options-by-item) |
| 26, 27, 28 | [25](#case-25-embroider-and-unpick) |
| 31, 122 | [30](#case-30-embroidery-syncs) |
| 24 | [34](#case-34-hard-and-soft-and-worn-items) |
| 39, 40, 92 | [36](#case-36-paint-menu-and-colors) |
| 43 | [41](#case-41-paint-over-and-scratch-out-paintings) |
| 46, 47, 96 | [45](#case-45-painting-syncs) |
| 67, 72 | [60](#case-60-replaced-items-sync) |
| 63, 64, 66 | [62](#case-62-drying-away-from-you) |
| 91 | [76](#case-76-light-sources-keep-names-and-markings) |
| 96 | [77](#case-77-light-sources-sync) |
| 55 | [79](#case-79-cook-in-a-marked-pot) |
| 115 | [114](#case-114-wear-and-damage-chances) |
| 11, 12 | [116](#case-116-tools-and-materials-nearby) |
| 23 | [120](#case-120-which-thread-is-used) |

Parts of three more went elsewhere, too: the clay tool and XP checks of 68 to cases 51 and 52, and the sandbox steps of
53 and 95 to case 15.

### Case 1: Menu

**Items:** [Basics items](#basics-items).

**Setup:** paint in the inventory. Without any, Paint is greyed out and has no ▸.

1. Right-click a bat → Personalize. It has Rename..., Etch..., and Paint ▸. No Scratch Out yet.
2. Do the same on an apple: Rename... only.
3. On a book: Rename..., Score..., and Paint ▸.
4. On a T-shirt and a school bag: Rename..., Embroider..., and Paint ▸, no Etch.

### Case 2: Rename

**Items:** [Basics items](#basics-items).

1. Rename the bat `Old Faithful`. The inventory row and the tooltip title change.
2. Open Personalize again. Restore Original Name appears.
3. Pick it. It puts `Baseball Bat` back. Move the bat to a crate: it's still `Baseball Bat` there.
4. Try empty text, then text over 32 characters, in the text box. It refuses both.
5. Put the bat on the floor or in a crate, and pick Rename... on it there. Your character walks to it and moves it to
   the inventory first, then the box opens.

**Results:**

- **2026-12-27, fail** (42.23.0, mod 0.15.2): in step 3, the custom name came back when the bat was moved to a
  container, without Restore Original Name in the menu. Only happens in multiplayer. Fixed in 0.15.3.
- **2026-12-28, pass** (42.23.0, mod 0.15.3): the restored name stays.

### Case 5: Etch, scratch out, and save

**Items:**

```lua
spawnItems("BaseballBat KitchenKnife")
```

**Setup:** a bat without markings. A kitchen knife, and no other etching tool, in the inventory.

1. Hover Etch... on the bat. The option's tooltip says `Using: Kitchen Knife`.
2. Pick it and enter `a stylized image of an orchid`. The action plays (etching animation, sound, progress bar on the
   bat). The bat's tooltip shows `Etched with a stylized image of an orchid.` in a joined box under the tooltip.
3. Etch `bold text: "Righteous Fury"`. The line is `Etched with bold text: "Righteous Fury".`
4. Etch `"KEEP OUT!"`. The line is `Etched with "KEEP OUT!"`, with no period added.
5. Open Personalize again. The bat is full: the Etch options are greyed out with `No room for more (3 at most).`
6. Open Scratch Out. It lists the readable etchings (long ones cut with `...`). Pick one. Its line becomes grey:
   `A scratched-out etching.`
7. Open Personalize again. The scratched-out etching is gone from the Scratch Out list, and etching is still full.
8. Rename the bat, then quit and reload. The name and the lines still show.

**Results:**

- **2026-12-28, pass** (42.23.0, mod 0.15.3): on a dedicated server.

### Case 9: XP and wear

**Items:**

```lua
spawnItems("Spoon*10 ButterKnife*3")
```

**Setup:** sandbox: Minimum personalization slots at 10. A character with no Blacksmithing, Maintenance, or Short
Blade levels. Ten spoons and several fresh butter knives, no other tools.

1. Etch a spoon. Blacksmithing XP goes up by the sandbox amount, 5 by default (check the skills panel or debug).
2. Keep etching the spoons, about 30 etchings in total. The spoons and the butter knives each lose 1 condition in about
   1 of 3 etchings, not always both at once.
3. Put the butter knives away and etch with a kitchen knife. It loses condition too, and gets dull after a while.

   ```lua
   spawnItems("KitchenKnife")
   ```

4. Set Blacksmithing and Maintenance to 10 and do 20 more. Damage is rare, but still possible.

**Results:**

- **2026-12-28, pass** (42.23.0, mod 0.15.3): on a dedicated server. In about 30 etchings, the spoons lost 11
  condition (three broke, one was left at 1) and the butter knives 8 (two broke, one was left at 1), close to the
  expected 10 each. The server log has the same numbers. The chance in the tooltip went from 33% to 25% for a few
  etchings, while Carving was higher from the XP. The kitchen knife got duller and lost condition after a few etchings.
  At Carving and Maintenance 10, damage was rare, but still happened.

### Case 10: Etching tools

A dull tool that's neither a weapon nor metal is too weak to etch with, but can score. In vanilla, that's only the
plastic knife.

**Items:**

```lua
spawnItems([[
    BaseballBat Notebook Clay KitchenKnife ButterKnife Screwdriver IcePick MetalworkingPunch SharpedStone PlasticKnife
    DullBoneKnife Screwdriver_Improvised
]])
```

Keep the tools in a pile several tiles away, and pick up only those that a step names.

**Setup:** sandbox: Minimum personalization slots at 10. A bat with an etching, a notebook, and a lump of clay with a
scoring. Have only the tools that a step names, in the inventory or nearby.

1. With no tool, open Personalize on the bat. The Etch options are greyed out, with the tooltip `Needs a knife, awl,
   screwdriver, chisel, or punch.`
2. With only a butter knife, the Etch options are available, with the tooltip `A dull tool is slower.` Etch. The action
   is visibly about 1.5× longer.
3. Do step 2 with only a screwdriver: same result. [Case 114](#case-114-wear-and-damage-chances) checks the wear.
4. Have a screwdriver and a kitchen knife. The tooltip says `Using: Kitchen Knife`.
5. With only the ice pick (`Base.IcePick`), etch the bat and score the notebook. The tooltip shows no note about a dull
   tool.
6. Do step 5 with only the metalworking punch (`Base.MetalworkingPunch`), then with only the flint flake
   (`Base.SharpedStone`, Sharp Flint Flake).
7. With only a plastic knife (`Base.PlasticKnife`), open Personalize on the bat. Etch and the etching in Scratch Out are
   greyed out: a tool is needed.
8. Score the clay with it. It works. The tooltip says `Using: Plastic Knife` and `A dull tool is slower.` Scratch out
   the scoring on the clay. It works, too.
9. Pick up a butter knife. Etch on the bat uses the butter knife. Do the same with only a Blunt Bone Knife, then with
   only an improvised screwdriver.

**Results:**

- **2026-12-28, pass** (42.23.0, mod 0.15.4): on a dedicated server.

### Case 14: Tooltip placement

**Items:** [Basics items](#basics-items).

1. Hover an etched item at the bottom edge of the screen. The box goes above the tooltip, not off-screen.
2. Hover an item with a long etching near the right edge. The box shifts left.
3. Open a context menu. No extra box is drawn.

**Results:**

- **2026-12-28, pass** (42.23.0, mod 0.15.4): on a dedicated server.

### Case 15: Sandbox options off

**Items:**

```lua
spawnItems([[
    BaseballBat Tshirt_WhiteTINT ClayBowlUnfired Crowbar Apple KitchenKnife Needle Thread PaintRed Paintbrush
    BlowTorch WeldingRods WeldingMask
]])
```

**Setup:** a renamed bat with an etching and a painting, a T-shirt with an embroidery and a painting, an unfired clay
bowl with a scoring, a crowbar with two weld-marks, and an apple. Etching, embroidery, and paint tools, and a torch,
rods, and a mask. A character with Welding 0 and Maintenance 0. Click Apply Changes after each change of the options.

1. Turn off Allow renaming, Allow etching, and Allow embroidery. Set Weld-mark removal damage chance and Welding XP per
   marking to 0.
   - Bat: no Rename..., Restore Original Name, Etch, or Scratch Out. The Paint options are there, and its name and lines
     still show.
   - Apple: no Personalize menu at all.
   - T-shirt: no Embroider or Unpick. The Paint options are there, and the embroidery still shows.
   - Bowl: score it again, and scratch that scoring out. Both still work.
   - Crowbar: add a weld-mark and remove it again, a few times. You get no XP, and it's never damaged. Keep the others.
   - With `-debug`, Admin ▸ still etches the bat.
2. Turn those three back on, and turn off Allow scoring, Allow painting, and Allow weld-marking.
   - Bowl: no Score or Scratch Out.
   - Bat: the Etch options are back. There's no Paint, Paint Over, or Scrub Off, and its painting still shows in color.
   - T-shirt: the Embroider options are back.
   - Crowbar: no Weld-mark or Remove Weld-mark. Its lines still show.
3. Turn all six Allow options off. No item has a Personalize menu (in debug mode, only Admin).

**Results:**

- **2026-12-28, pass** (42.23.0, mod 0.15.4): on a dedicated server. The options took effect right after Apply Changes,
  without a restart.

### Case 16: Etch and rename sync

**Items:**

```lua
spawnItems("BaseballBat Nails*20 Lantern_Hurricane Lighter KitchenKnife")
```

**Setup:** A has a bat, 20 nails, and a lit hurricane lantern (`Base.Lantern_Hurricane`, filled and lit).

1. A etches the bat. A's tooltip shows it after the action (from the server's sync).
2. A drops the bat, and B hovers it on the floor. B sees the same line.
3. B picks it up. The line is still there. B drops it again.
4. A renames the bat and drops it. B sees the new name.
5. A picks it up and trades it to B. B's tooltip shows the etching.
6. A renames the stack of 20 nails and drops it. B sees the new name on all 20.
7. Restart the server. The bat's name and etching are still there.
8. A renames the lantern `Black Hole`, then picks Restore Original Name on the bat, the nails, and the lantern. A waits
   two in-game minutes, puts all of them in a crate, and takes them out again. They keep their default names, and B sees
   those in the crate, too.

**Results:**

- **2026-12-28, partial pass** (42.23.0, mod 0.15.3): only renaming and restoring the lit lantern in step 8. It showed
  the new name with "(Lit)", then `Hurricane Lantern (Lit)` again, also after the wait. Not run: the crate, and what B
  sees.

### Case 18: Wear syncs

**Items:**

```lua
spawnItems("Spoon*4 ButterKnife KitchenKnife")
```

**Setup:** Minimum personalization slots is 10. A has no Blacksmithing or Maintenance levels, a few spoons, a butter knife,
and a kitchen knife.

1. A etches the spoons with the butter knife until a spoon and the knife have each lost condition. A sees both right
   away.
2. A puts the butter knife away and etches with the kitchen knife until its sharpness drops. A sees that too.
3. A relogs.

**Pass:** the values survive the relog.

### Case 20: Server rules win

**Items:**

```lua
spawnItems("BaseballBat KitchenKnife")
```

**Setup:** the server's sandbox has Scale personalization slots by item size off and Minimum personalization slots at 1,
and there's a bat without markings.

1. A etches the bat with a long text.
2. While that action still runs, A opens Personalize again and queues a second etching. The menu still offers it.

**Pass:** the bat ends up with only the first etching. The second action is canceled, or it completes but adds nothing
(`complete: nothing changed` in the server log in debug mode).

### Case 21: No errors

1. After the other cases, search `console.txt` (client and server) for `ItemPersonalization`, `ERROR`, and
   `tried to call nil`.

**Pass:** no errors from the mod.

### Case 22: Options by item

**Items:** one command per step, since the lists are long.

The tools and materials, and the items of steps 1, 4, and 5:

```lua
spawnItems([[
    KitchenKnife Needle Thread PaintRed Paintbrush SprayPaint*2 Toolbox KeyRing_BlueFox KeyRing_Bug Specimen_Beetles
    Ring_Left_RingFinger_Gold WristWatch_Left_DigitalBlack Glasses_Normal Key1 LargeAnimalBone Cow_Skull PigTusk
    JawboneBovide InsectRepellent Hairspray2 Tshirt_WhiteTINT Bag_Schoolbag Spiffo Hat_BunnyEarsBlack BunnyTail
    Plushabug EyeOfCthulhu DishCloth Sandbag EmptySandbag DenimStrips DenimStripsDirty RippedSheets RippedSheetsDirty
    AlcoholRippedSheets Bandage BandageDirty AlcoholBandage LeatherStrips LeatherStripsDirty CDplayer SmallAnimalBone
    ChickenFeather
]])
```

Step 2:

```lua
spawnItems([[
    Bandaid Bullets9mm LeatherStripsBundle RippedSheetsBundle TwigsBundle RopeStack WireStack LogStacks2
    FirewoodBundle MoneyBundle NailsBox BandageBox FishingLine Twine Wire ElectricWire Yarn Nails Screws Paperclip
    FishingHook CarrotSeed GoldScrap GolfTee Ruby CigaretteSingle Quicklime SteelWool
]])
```

Step 3, without the furniture:

```lua
spawnItems([[
    TentBlue SleepingBag_Spiffo DeerLeather_Fur_Tan Generator TrapBox TrapSnare TentBlue_Packed
    ImprovisedTentKit_Packed SleepingBag_Spiffo_Packed SleepingBag_Hide_Packed
]])
```

**Setup:** paint and tools for etching, scoring, and embroidery. Pick up a chair, a bookshelf, and a curtain from the
world.

1. Open Personalize on these. Each has Rename... and the options named here. Metal items may have a Weld-mark option,
   too ([case 107](#case-107-weld-marking-menu)).
   - **Etch and Paint, no Embroider:** toolbox, blue fox keyring, bug keyring, insect specimen case, gold ring,
     wristwatch, glasses (`Base.Glasses_Normal`, which have Score too), key, large bone (`Base.LargeAnimalBone`), cow skull, pig tusk, and bovid jawbone.
   - **Etch and Paint, with Weld-mark greyed out:** insect repellent and hairspray. Spray paint has Etch and Paint, but
     no Weld-mark at all.
   - **Embroider and Paint, no Etch or Score:** T-shirt, school bag, Spiffo plush, bunny ears, bunny tail, Plumpabug,
     Eye of Cthulhu, dish cloth, sandbag, empty sack, denim strips and rags (clean and dirty), sterilized rags, and
     bandages (clean, dirty, and sterilized).
   - **Score, Embroider, and Paint, no Etch:** leather strips (clean and dirty).
   - **Score and Paint:** CD player (`Base.CDplayer`).
   - **No Etch or Paint:** small bone pieces (`Base.SmallAnimalBone`) and chicken feather.
2. Open it on these. Each has Rename... and nothing else.
   - Adhesive bandage and loose round.
   - Bundles: leather strips, rags, twigs, rope stack, wire stack, two-log stack, firewood, and money.
   - Boxes: `Base.NailsBox` and `Base.BandageBox`.
   - Thin items: thread, fishing line, twine, wire, electrical wire, yarn, and steel wool.
   - Tiny items: nails, screws, a paper clip, a needle, a fishing hook, carrot seeds, gold scrap, a golf tee, a ruby,
     quicklime, and a single cigarette.
3. Right-click these. There's no Personalize option at all (no Rename either).
   - Placeable items: the chair, bookshelf, and curtain, `Base.TentBlue`, `Base.SleepingBag_Spiffo`,
     `Base.DeerLeather_Fur_Tan`, and `Base.Generator`.
   - Traps: `Base.TrapBox` and `Base.TrapSnare`.
   - Packed items, which unpack into placeable ones: `Base.TentBlue_Packed`, `Base.ImprovisedTentKit_Packed`,
     `Base.SleepingBag_Spiffo_Packed`, and `Base.SleepingBag_Hide_Packed`.
4. Etch the skull and the large bone. Both show the line.
5. Etch the insect repellent, the hairspray, and a can of spray paint, then paint each one with another spray paint can.
   The lines show. Scratch out an etching. It becomes `A scratched-out etching.`

### Case 25: Embroider and unpick

**Items:** [Sewing items](#sewing-items).

**Setup:** a T-shirt without markings, and a needle and thread in the inventory.

1. Pick Embroider... on the T-shirt and enter `a red rose`. The sewing animation and sound play, with a progress bar on
   the shirt. Then:
   - The tooltip shows `Embroidered with a red rose.` in the thread's color.
   - The thread has one use less.
   - Tailoring XP is up by 5.
   - The shirt's condition is unchanged.
2. Embroider `"Property of Bob" in red`. The line is `Embroidered with "Property of Bob" in red.`
3. Add a third embroidery. It works, then the options are greyed out (`No room for more (3 at most).`).
4. Drop the thread: unpicking needs none. Open Unpick ▸. It lists all three.
5. Pick the first. Its line disappears and the others move up. You get no XP, and there's room for the Embroider options
   again (they need thread).
6. Pick the thread up and add a third embroidery again. Open Unpick and pick line 1. Before it finishes, open Unpick
   again and pick (old) line 2. Both lines you picked are gone; the third stays.

### Case 30: Embroidery syncs

**Items:**

```lua
spawnItems("Tshirt_WhiteTINT Needle Thread")
```

1. A embroiders a shirt with a colored spool. A sees the line after the action, in the spool's color, and A's thread
   shows one use less.
2. A drops the shirt, and B hovers it. B sees the same line in the same color.
3. B picks it up and wears it. The line is still there.
4. Both relog. The line and its color are still there, and A's thread still shows one use less.
5. B takes the shirt off and hands it back. A unpicks the line. It's gone for A.
6. A drops the shirt. The line is gone for B too.

**Pass:** also, the server log has no `nothing to unpick`.

### Case 32: Unpick tools

**Items:**

```lua
spawnItems("Tshirt_WhiteTINT*2 Needle Thread Scissors Razor KitchenKnife Awl ButterKnife")
```

Embroider both shirts first, five lines in all, since each tool unpicks one and one has to be left.

**Setup:** an embroidered item, and no needle in the inventory.

1. Unpick with only scissors, then only a razor, then only a kitchen knife, then only an awl. It works each time, and
   its tooltip says `Using: <tool>`.
2. Have only a butter knife (dull), then nothing. The Unpick entries are greyed out: `Needs a needle, scissors, a razor,
   a knife, or an awl.`

**Pass:** also, the Embroider options still need the needle.

### Case 33: Sandbox labels

1. Open the mod's sandbox page.

**Pass:**

- It shows `Scale personalization slots by item size`, then `Minimum personalization slots`, and
  `Personalization length (characters)`, with tooltips covering etching, scoring, weld-marking, embroidery,
  and painting, and `Item name length (characters)`.
- `Allow renaming items`, `Allow etching` (not carving), `Allow scoring`, `Allow weld-marking`, `Allow embroidery`, and
  `Allow painting` are there.
- `<skill> XP per marking` is there 11 times, in this order: Agriculture, Blacksmithing, Butchering, Carpentry, Carving,
  Cooking, Glassmaking, Masonry, Pottery, Tailoring, and Welding. All default to 5, but Carpentry to 3.
- `Weld-mark removal damage chance (%)` and `Marking preservation threshold (%)` are there.

### Case 34: Hard and soft, and worn items

**Items:** [Sewing items](#sewing-items).

**Setup:** needle, thread, and a knife in the inventory.

1. Open Personalize on a hard hat and army boots. Both have the Score and Embroider options, and no Etch.
2. Score `Unit 7` and embroider `Bob` on the hard hat. Both lines show (terracotta and the thread's color) and share the
   3 slots.
3. Open Scratch Out and Unpick. Scratch Out lists only the scoring, Unpick only the embroidery.
4. Wear the hard hat. Every option except Rename... is greyed out with `Take it off first.`
5. Wear a T-shirt and open Personalize on it. The Embroider options are greyed out: `Take it off first.` Take it off.
   They're available.

### Case 36: Paint menu and colors

**Items:** [Painting items](#painting-items).

**Setup:** two cans of red paint, white, black, and brown paint, a blue and a black marker, a paintbrush, and three
bats. Spray paint in two colors (the icon shows the color; run `spawnItems("SprayPaint")` until you have two), one of
them dark gray if you can.

1. Open Paint ▸ on a bat. It lists each paint once (two cans of red show once), and each spray color once, with the
   can's icon in its color. The spray cans' tooltips only say `Uses 1 paint.`, and the markers have none.
2. Paint one line each in red, white, and black, and with the blue marker, on two bats, since one holds 3. Each shows in
   its color. The marker never runs out, and hands stay clean.
3. Look at the black line. It sits on a grey band across the box and is easy to read; the others have no band. Paint a
   line with the black marker and one with brown paint. Both have the band, too.
4. Paint over the black line in white. The band goes away.
5. Spray a line: pick a spray color, type `Hi`, and click OK. The box has no color button. It needs no brush, is a bit
   quicker, and uses 1 spray. The line is in the can's color.
6. Pick Paint Over ▸, that line, and the other can. The line is `A painted-over marking.` in the other can's color, and
   that can lost 1 use.
7. Spray a line with a dark gray can. It has a grey band behind it.
8. In debug mode, change a can's color with vanilla's Edit Item, then spray a line with it. The line has the new color.
9. Have no paint at all. Paint is greyed out: `Needs paint, spray paint, or a marker.`

### Case 37: Paint with a brush

**Items:** [Painting items](#painting-items).

**Setup:** a paintbrush and red paint in the inventory.

1. Hover Paint ▸ Paint - Red. The tooltip says `Using: Paintbrush` and `Uses 1 paint.`
2. Pick it and enter `"KEEP OUT"`. The painting sound and progress bar play.

**Pass:**

- The line is `Painted with "KEEP OUT".` in dark red.
- The can has one use less.
- Hands stay clean.
- No XP and no condition loss.

### Case 38: Finger paint

**Items:**

```lua
spawnItems("PaintRed BaseballBat Gloves_LeatherGloves")
```

**Setup:** red paint, and no brush: drop it.

1. Hover Paint ▸ Paint - Red. The tooltip says painting with fingers takes twice as long and dirties hands.
2. Paint. The action takes about twice as long. Afterwards both hands show dirt (Health panel or character model).
3. Wash. The dirt goes away.
4. Paint again wearing leather gloves. The gloves get dirty instead.

### Case 41: Paint over and scratch out paintings

**Items:** [Painting items](#painting-items).

**Setup:** an item with paintings and other markings, a painted toolbox (etchable), and a painted plush (not etchable).

1. Open Paint Over ▸ on the item. It lists paintings only (not etchings or embroidery), and each opens a paint list
   without the marker.
2. Pick white. The line becomes `A painted-over marking.` in white, keeps its slot, and uses 1 paint.
3. Have only markers. The entries are greyed out: `Needs paint or spray paint (a marker can't cover it).`
4. Open Scratch Out on the toolbox. It lists the painting. Pick it. The result is `A scratched-out painting.` in grey,
   and it's gone from Scrub Off.
5. Open Personalize on the plush. There's no Scratch Out.

### Case 42: Scrub off

**Items:**

```lua
spawnItems("BaseballBat PaintRed PaintWhite Paintbrush Sponge PetrolCan Bleach WaterBottle")
```

**Setup:** an item with a painting and a painted-over line, a sponge, and a gas can with gas.

1. Open Scrub Off ▸. It lists paintings and painted-over lines. Their tooltip says `Using: Sponge` and
   `Uses 250 mL of gasoline.`
2. With the sponge and the gas can, pick one. The scrubbing animation and sound play; the line is gone, the slot is
   freed, and the can is 0.25 L lower.
3. Have no sponge or other scrubber (bath towels, dish cloths, brooms, mops, and grill and toilet brushes count too):
   `Needs something to scrub with, such as a sponge.`
4. Have only water and bleach: `Needs gasoline.` The same with less than 0.25 L of gasoline.

### Case 45: Painting syncs

**Items:**

```lua
spawnItems("Toolbox PaintRed SprayPaint*2 Sponge PetrolCan")
```

**Setup:** A has a toolbox, red paint, spray paint in two colors, a sponge, and a gas can with gas, and no brush.

1. A paints the toolbox red with fingers and drops it. A and B see the red line, and B sees dirt on A's hands.
2. A picks it up, sprays a line on it, and drops it. B picks it up and sees the line in the color of A's can.
3. B hands it back. A paints over that line with the other can. A sees that color without a relog, and so does B after
   picking it up.
4. A scrubs the red line off. A's gas can shows 0.25 L less. A drops the toolbox. B sees the change.
5. A relogs. The red can still shows one use less, and the gas can 0.25 L less.

### Case 48: Locked ID card

**Items:**

```lua
spawnItems("IDcard_Blank*2 Pencil")
```

**Setup:** without Project Writing (its window doesn't lock).

1. Rename a blank ID card `Fake ID` with Personalize.
2. Write on it with a pencil and press OK. Vanilla locks it.
3. Open Personalize on it. Rename... and Restore Original Name are greyed out with `Locked.`
4. Do step 1 on a fresh blank ID card. Both are available.

### Case 49: Journal lock

**Items:** on an admin's client with `-debug`, once A has joined, with A's username:

```lua
spawnItems("Notebook Pencil", "A's username")
```

**Setup:** without Project Writing, A and B not admins, both without `-debug` (a non-admin can't join with it).

1. A renames a notebook `A's Diary`, writes in it, presses the lock button, closes it, and drops it.
2. B picks it up. Rename... and Restore Original Name are greyed out with `Locked.`, and vanilla offers only Read.
3. B hands it back. A has both options.
4. Check it on an admin client. It has both.
5. A unlocks it. B can rename it.

### Case 50: Restore needs a name

**Items:**

```lua
spawnItems("MuldraughMap Pencil BaseballBat")
```

**Setup:** with Project Writing.

1. Make an annotated map, then rename it with Personalize → Rename... Restore Original Name isn't offered (the item has
   no display name).
2. Rename a bat. It still offers Restore Original Name ([case 2](#case-2-rename)).

### Case 51: Scoring menu

**Items:**

```lua
spawnItems([[
    Clay ClayBowlUnfired BreadDough Notebook Leather_Crude_Small_Tan Gloves_LeatherGloves Belt2 LeatherStrips ClayBowl
    BaseballBat ClayTool PaintRed
]])
```

1. Open Personalize on clay, an unfired clay bowl, bread dough, a notebook, tanned leather, leather gloves, and a leather
   belt. Each has Score..., and only the belt has Etch too. The gloves and belt also have Embroider.
2. Check the Paint options. They're on the clay, bowl, notebook, leather, gloves, and belt; there are none on the dough.
3. Open it on a fired clay bowl. It has Etch, not Score.
4. Have no tool. Score is greyed out on all of them: `Needs a knife, awl, screwdriver, chisel, punch, or clay tool.`
5. Have only a clay tool. Score is available with `Using: Clay Sculpting Tool` on all of them, and on leather strips. On a
   bat and the belt, Etch stays greyed out.
6. Score the notebook with the clay tool, then scratch the line out with it.

### Case 52: Score and XP

**Items:** [Pottery and scoring items](#pottery-and-scoring-items).

1. Pick Score... on the unfired bowl and enter `"Grandma's Bowl"`. The action plays, the line is
   `Scored with "Grandma's Bowl".` in terracotta, and Pottery XP goes up 5.
2. Score the dough: Cooking XP. The notebook: Carving XP. The leather and leather strips: Tailoring XP.
3. Score with a butter knife several times. Neither the tool nor the scored items ever lose condition.

### Case 53: Scratch out scorings

**Items:** [Pottery and scoring items](#pottery-and-scoring-items).

**Setup:** a scored unfired bowl.

1. Open Scratch Out on the bowl. It lists the scoring.
2. Pick it. The result is `A scratched-out scoring.` in grey, and the slot is kept.

### Case 54: Kiln firing

**Items:** [Pottery and scoring items](#pottery-and-scoring-items).

1. Score and paint an unfired clay bowl, and fire it in a small kiln. The fired Bowl (`Base.ClayBowl`) shows both
   lines, the painting in its color.
2. Fire an unmarked unfired bowl. It has no lines.
3. Fire two marked pieces one after another. Each keeps its own lines.

### Case 56: Firing syncs

**Items:**

```lua
spawnItems("ClayBowlUnfired KitchenKnife Log*2 Lighter")
```

1. A scores an unfired bowl and fires it. A sees the lines on the fired bowl straight away, without a relog.
2. A drops it. B sees them.
3. Relog. They're still there.
4. Search the server's `console.txt` for `ItemPersonalization` errors. There are none. A
   `crafting: markings or name moved to ...` line isn't an error.

### Case 57: Clothing variants keep markings

**Items:** [Sewing items](#sewing-items).

1. Embroider `Bob` on `Base.HoodieDOWN_WhiteTINT`.
2. Put it on, and switch the hood up and down.

**Pass:** the line stays.

### Case 58: Used up keeps markings

**Items:**

```lua
spawnItems("Sandbag PaintRed Paintbrush BaseballBat*4 Needle Thread KitchenKnife")
```

1. Embroider `Flood` on a sandbag and empty it (vanilla's empty option). The empty sack shows the line.
2. Etch `Shed` on a red paint can and paint with it until it's empty. The empty paint bucket shows the line.

### Case 59: Towel drying

Drying away from you is in cases [62](#case-62-drying-away-from-you) and [65](#case-65-save-reload-and-unload).

**Items:** [Towels items](#towels-items).

1. Embroider `Bob` on a bath towel.
2. Get wet, then Dry Yourself with it until it turns wet. The wet towel shows the line.
3. Carry it until it dries. The dry towel shows the line (within a game minute of drying).

### Case 60: Replaced items sync

**Items:**

```lua
spawnItems("BathTowel*4 RippedSheetsDirty DenimStripsDirty Needle Thread")
```

1. A dries off with an embroidered towel. A sees the line on the wet towel within a few seconds, without a relog.
2. A drops it. B sees the line.
3. A puts a wet towel embroidered `Crate` in a crate. When it dries, B opens the crate. B sees the line without a relog.
4. A drops a wet towel embroidered `Floor`. When it has dried, B picks it up. B sees the line within a game minute.
5. A washes dirty rags embroidered `Sink` by hand. A sees the line on the clean rag without a relog. A drops it. B sees
   the line.
6. A puts dirty strips embroidered `Washer` in a washing machine. After the cycle, B opens it. B sees the line on the
   clean strips without a relog.
7. Restart the server while a marked wet towel is in a crate, then wait until it dries. It shows the line.
8. Search the server's `console.txt` for `carry scan failed` and `drying sync failed`. Neither is there.

### Case 62: Drying away from you

**Items:** [Towels items](#towels-items).

**Setup:** a powered dryer (generator or debug power), a car, a crate, a school bag, two unmarked dry bath towels, wet
towels embroidered `Floor`, `Crate`, `Dryer`, and `Trunk`, another marked wet towel, and a wet dish cloth embroidered
`Bag` ([case 59](#case-59-towel-drying) says how to get wet ones). Put them all out, then wait once.

1. Drop an unmarked dry towel, then `Floor` on the same square.
2. Put the other unmarked dry towel and `Crate` in the crate.
3. Put `Bag` in the school bag and drop the bag.
4. Put `Dryer` in the dryer and turn it on.
5. Put `Trunk` and the other marked wet towel in the car's trunk. Take the other one out before it dries. It keeps its
   line in your inventory.
6. Stay nearby and wait until all of them dry, without picking them up.

**Pass:**

- Floor: the dry towel from it shows `Floor`; the other towel shows nothing.
- Crate: the new towel shows `Crate`, the old one nothing.
- Bag: the dish cloth shows `Bag`.
- Dryer: the dry towel shows `Dryer` within a game minute of drying.
- Trunk: the towel shows `Trunk`.

### Case 65: Save, reload, and unload

**Items:** [Towels items](#towels-items).

1. Put a wet towel embroidered `Saved` in a crate.
2. Save and quit before it dries, load, and wait until it dries. It shows `Saved`.
3. Put a new wet embroidered towel in the crate.
4. Walk or teleport far enough away for the area to unload (well over 100 squares), come back, and wait. It shows the
   line.

### Case 70: Hand washing

**Items:** [Washing items](#washing-items).

1. Score `Belt` on dirty leather strips, and embroider `Ma` on dirty rags, `Jo` on dirty denim strips, and `Gauze` on a
   dirty bandage.
2. Wash each at a sink (right-click the sink → Wash). The clean strips, rags, and bandage show their lines straight
   away.
3. Wash an unmarked dirty rag next to a clean marked rag. Only the marked one's lines exist afterwards.

### Case 71: Washing machine

**Items:** [Washing items](#washing-items).

**Setup:** a powered washing machine with water.

1. Put dirty rags embroidered `Machine` and an unmarked dirty rag in it and turn it on.
2. Wait for the cycle to end (and up to a game minute more). One clean rag shows `Machine`, the other none.
3. Do it again, but save and reload during the cycle: same result.

### Case 75: Rename a fluid container

The game names an item that holds fluid after the fluid, with the container in parentheses. Renaming the item should
replace only the container part.

**Items:**

```lua
spawnItems("Milk")
```

**Setup:** a full milk carton (`Base.Milk`), named `Cow's Milk (Carton)`.

1. Rename it: clear the box and enter `Aaron's Jug`. The inventory row and the tooltip title show
   `Cow's Milk (Aaron's Jug)`.
2. Empty it. The name is `Empty Aaron's Jug`.

**Known limit:** expected to fail for now. In the game's code (build 27379912), an item that holds fluid ignores its
custom name, so the name most likely stays `Cow's Milk (Carton)`.

### Case 76: Light sources keep names and markings

**Items:** [Light sources items](#light-sources-items).

**Setup:** a lighter, a gas can with gas, a knife, white paint, two candles, a hurricane lantern
(`Base.Lantern_Hurricane`), and a copper one (`Base.Lantern_Hurricane_Copper`). Check the name and the lines in every
step.

1. Rename a candle `Wick`, the lantern `Old Glow`, and the copper lantern `Penny`. Etch `Wax` on the candle, and etch
   and paint both lanterns.
2. Refill both lanterns with gas. They keep their names and lines.
3. Light `Wick`. Its name is `Wick (Lit)`, and it shows the line. Put it out with a double-click. It's `Wick` again,
   with the line.
4. Light it again, and unequip it. It goes out, and it's `Wick` again, with the line.
5. Light it again, and drop it from your hands. The candle on the floor is still `Wick`, and has the line once picked
   up.
6. Light it again and drag it into a bag. It goes out, and it's `Wick`, with the line.
7. Do steps 3 to 6 with `Old Glow` and `Penny`. Note any error with `Old Glow` in step 6.
8. Light the other candle and put it out. It has its default name and no line throughout.
9. Light `Old Glow`, etch it while it's lit, and put it out. It has the new line. (`Wick` is full: a candle holds 1.)
10. Pick Restore Original Name on `Wick`, and light it. It has its default name.
11. Light `Penny` and pick Rename.... The box shows `Penny`, without `(Lit)`. Enter `Copper Top`. The name is
    `Copper Top (Lit)`. Put it out. It's `Copper Top`.
12. Light the unnamed candle and pick Rename.... The box shows `Candle`. Cancel, and put it out.
13. Light `Old Glow`, then pick Restore Original Name. It's `Hurricane Lantern (Lit)`. Put it out. It's
    `Hurricane Lantern`.
14. Light `Copper Top`, then save and reload. It's still `Copper Top (Lit)`, with its lines. Put it out. It's `Copper
    Top`, and still has them.

**If it fails:** in step 7 with `Old Glow` dragged into a bag, check that it isn't vanilla's own bug.
`ISTransferAction:transferItem` reads `self.item`, which isn't set there, when a lit regular lantern is moved to a
container. That may raise an error or leave a second lantern, also without the mod.

### Case 77: Light sources sync

**Items:** [Light sources items](#light-sources-items).

**Setup:** A has a lighter, a knife, a candle, and a hurricane lantern with gas.

1. A renames the candle `Wick` and the lantern `Old Glow`, and etches both.
2. A lights each and puts it out, by double-click and by unequipping it. A sees the names and the lines the whole time,
   with `(Lit)` only while they're lit.
3. A drops each while it's lit. B sees the names on the floor, and the names and lines after picking them up.
4. A lights the lantern and renames it `New Glow`. It's `New Glow (Lit)`. A puts it out. It's `New Glow`.
5. A lights it and relogs. It's `New Glow (Lit)`, with its line. A puts it out. It's `New Glow`, and the line is still
   there.

**Pass:** also, the server log has no `ItemPersonalization` or `LightSources.lua` errors.

### Case 78: Fill and empty a sack

**Items:**

```lua
spawnItems("EmptySandbag*2 Shovel Needle Thread Apple")
```

**Setup:** two empty sacks (`Base.EmptySandbag`), a shovel, ground to dig, and a composter with compost.

1. Embroider `Void` on an empty sack and rename it `Black Hole`.
2. Fill it with dirt. It's `Black Hole of Dirt` and shows the line. Add more dirt. Nothing changes.
3. Pick Rename.... The box shows `Black Hole`. Enter `John's Bag`. It's `John's Bag of Dirt`.
4. Empty it. Within a game minute, it's `John's Bag`, with the line.
5. Fill it with sand, gravel, clay, and compost in turn, emptying it in between, also by crafting where the menu has a
   recipe for it. The name follows: `John's Bag of Sand`, and so on.
6. Fill it once more, save, and reload. The name and the line are still there. Empty it. It's `John's Bag`.
7. Put fruit in the empty sack. It's still `John's Bag`: the sack is a bag here, not another item.
8. Fill the other sack, which has no name or marking. It's `Sack of Dirt`. Empty it. It has its default name.

### Case 79: Cook in a marked pot

**Items:** [Cooking items](#cooking-items).

1. Etch `Ma` on a cooking pot and rename it `Ma's Pot`. Fill it with water.
2. Add an ingredient for soup. The dish shows the line, with vanilla's name. Add two more. The line stays.
3. Cook it. The line stays.
4. Eat it all. Within a game minute, the empty pot shows the line. Its custom name is back, though the game may not show
   it while the pot holds a fluid ([case 75](#case-75-rename-a-fluid-container)).
5. Make another soup and pour it out (vanilla's empty option). The pot keeps the line again.
6. Do steps 1 to 4 with a frying pan or a roasting pan.
7. Score a line on bread dough and one on baguette dough, and bake both. The bread and the baguette still show them.
   Make a sandwich of the baguette. The sandwich shows the line.

### Case 80: Hot drinks

**Items:** [Cooking items](#cooking-items).

1. Paint a line on a mug. Make a hot drink in it by adding coffee to hot water. The drink shows the line. Drink it. The
   mug still has it.
2. Do the same with another mug in a coffee machine.

### Case 81: Share soup into bowls

**Items:** [Cooking items](#cooking-items).

1. Mark a pot and two of four bowls, each with its own text. Make soup in the pot and cook it.
2. Craft 4 bowls of soup from it.

**Pass:** two bowls of soup show their own lines, the other two show none, and the empty pot shows its own.

### Case 82: Merge markings

The bucket can't come apart again, so markings merge onto it. The knife can: see
[case 134](#case-134-parts-keep-their-own-markings). Crafting the knife needs Maintenance 1, and the bucket Carpentry 2.

**Items:** [Crafting items](#crafting-items).

1. Etch `Blade 1`, `Blade 2`, and `Blade 3` on a hunting knife blade (`Base.HuntingKnifeBlade`), and `Handle` on a small
   handle. Etch `Mine` on a hammer. Craft the knife.
   - The knife shows all four lines, each with its part. The blade is full and takes no more. The handle takes one more.
   - The hammer still shows `Mine`, and the knife doesn't.
2. Etch two lines each on two planks, and one on a small handle. Craft a wooden bucket (`Base.BucketLargeWood`) with them.
   It has 4 slots: it shows the planks' four lines and not the handle's, because planks are heavier.
3. Etch two lines each on three of four planks, and craft a wooden bucket a few times. Four of the six lines stay, not
   always the same four.
4. Embroider a sheet and rename it `Escape`. Craft a sheet rope. It's named `Escape` and shows the line.

### Case 83: Marking preservation threshold

**Items:** [Crafting items](#crafting-items).

1. Etch a log and rename it. Saw it into planks. The planks have no line and their default name.
2. Set Marking preservation threshold to 80, and craft a sheet rope from an embroidered sheet. The rope weighs
   80% of the sheet, so it shows the line.
3. Set it to 81, and do it again. The line is gone.
4. Set it to 100. Open an umbrella, rename it `Parasol`, and etch it. Close it, and open it again. It keeps the name and the
   line each time.

### Case 84: Crucible

**Items:**

```lua
spawnItems("CeramicCrucible Tongs IronBar*2 Charcoal*20 ClayBarMold KitchenKnife")
```

1. Etch `Hot` on a ceramic crucible and rename it `Hot Stuff`. Etch `Bar` on an iron bar.
2. Melt the iron bar in the crucible. It's `Hot Stuff with Iron`, with `Hot` and without `Bar`.
3. Melt another iron bar in it. Nothing changes.
4. Cast bars until it's empty. Within a game minute, it's `Hot Stuff`, with its line. The bars have none.

### Case 86: Crafting, sacks, and cooking sync

**Items:**

```lua
spawnItems([[
    EmptySandbag Shovel Needle Thread HuntingKnifeBlade SmallHandle Hammer KitchenKnife Pot Carrots Cabbage Potato
]])
```

1. A does steps 1 to 4 of [case 78](#case-78-fill-and-empty-a-sack), step 1 of [case 82](#case-82-merge-markings), and
   steps 1 to 4 of [case 79](#case-79-cook-in-a-marked-pot). A sees each line and name as it says there, without a
   relog.
2. A drops the filled sack, the knife, and the soup, one of each. B sees the same lines and names.
3. Both relog. They're still there.

**Pass:** also, the server log has no `ItemPersonalization` errors.

### Case 87: Slots by size

**Items:**

```lua
spawnItems("Mugl Screwdriver Shotgun Pot KitchenKnife")
```

1. Etch a mug once. The Etch options are greyed out: `No room for more (1 at most).`
2. Etch a screwdriver twice. Then it says `No room for more (2 at most).`
3. Etch a shotgun four times. Then it says `No room for more (4 at most).`
4. Fill a cooking pot with water and etch it three times. Then it says `No room for more (3 at most).`
5. Set Minimum personalization slots to 2. The mug takes one more etching, and so do the screwdriver, the
   pot, and the shotgun.
6. Turn Scale personalization slots by item size off. All four keep their etchings and take no more:
   `No room for more (2 at most).`

### Case 88: Magazines

**Items:** [Magazines items](#magazines-items).

1. Open Personalize on a loose round. It has Rename... and nothing else.
2. Rename a 9mm magazine `Last Resort` and etch `Mine` on it. The Etch options are then greyed out: it holds 1.
3. Load a few rounds into it. It keeps its name and line.
4. Insert it into a pistol, fire once, and eject it. It's `Last Resort`, with its line and the rounds that are left.
5. Insert it, save, and reload. Eject it. It still has both.
6. Insert the other magazine, which has no name or marking, and eject it. It has its default name and no line.
7. Rename the pistol `Old Faithful`, etch it, and insert and eject `Last Resort`. Both keep their own names and lines.

### Case 89: Magazines sync

**Items:** [Magazines items](#magazines-items).

1. A inserts and ejects a renamed, etched magazine. A sees its name and line straight away, without a relog.
2. A inserts it again and drops the pistol. B picks the pistol up and ejects the magazine. B sees both.
3. B inserts it, relogs, and ejects it. Both are still there.

**Pass:** also, the server log has no `ItemPersonalization` errors.

### Case 90: Buckets and other containers

**Items:**

```lua
spawnItems([[
    Bucket BucketCarved ConcretePowder PlasterPowder MasonsTrowel PlasterTrowel GardeningSprayEmpty Milk SmokingPipe
    TobaccoLoose*3 Matches KitchenKnife
]])
```

1. Rename a bucket `Old Pail` and etch `Mine` on it. Fill it with water.
2. Mix concrete in it. It's `Old Pail of Concrete`, with its line.
3. Pick Rename.... The box shows `Old Pail`.
4. Use up the concrete. Within a game minute, it's `Old Pail`, with its line.
5. Do the same with a carved bucket and plaster: `Old Pail of Plaster`.
6. Rename an empty gardening spray can `Bug Off` and make mildew spray in it (it takes 1 L of milk, and the recipe or
   Farming 6). It's `Bug Off of Mildew Spray`.
7. Rename a smoking pipe `Puffer` and fill it with tobacco. It's `Puffer with Tobacco`. Smoke it. Within a game minute,
   it's `Puffer`.

### Case 93: Delicate items

**Items:**

```lua
spawnItems("Sponge PetrolCan PaintRed Paintbrush Book ClayBowlUnfired CardDeck Candle ClayBowl Log*2 Lighter")
```

**Setup:** a sponge, a gas can with gas, paint, a brush, a book, an unfired clay bowl, a playing card deck, a candle,
and a fired clay bowl.

1. Paint a line on each.
2. Open Scrub Off ▸ on each. On the fired bowl it works. On the others the line is greyed out:
   `Gasoline and scrubbing would ruin it.`
3. Paint over the line on the book and the card deck. It works.
4. Fire the unfired bowl. Its line can now be scrubbed off.

### Case 94: Rename a stack

**Items:**

```lua
spawnItems("Nails*20 Screws*5 Hammer Plank*4")
```

1. With 20 nails in your inventory, right-click the collapsed stack. Personalize has Rename... and
   Rename Stack (20)....
2. Pick Rename Stack and enter `Coffin Nails`. All 20 are renamed and still one stack.
3. Expand the stack and right-click one nail. There's only Rename.... Rename it `Lucky`. It's in a stack of its own.
4. Right-click the `Coffin Nails` stack and pick Restore Original Names (19). They're `Nails` again.
5. Put 20 nails in a crate and rename that stack from there. They move to your inventory first, then the box opens.

   ```lua
   spawnItems("Nails*20")
   ```

6. Do step 5 again, but cancel the move partway. No box opens, and no nail is renamed.
7. Hold Ctrl and select nails and screws together. Rename Stack counts and renames only the type you right-clicked.
8. Build something with renamed nails. It works as with unnamed ones.

### Case 95: Admin options in debug mode

**Items:**

```lua
spawnItems("BaseballBat NailsBox Apple TvBlack Tshirt_WhiteTINT")
```

1. In a game without `-debug`, open Personalize on a bat. There's no Admin ▸.
2. With `-debug`, open it on a box of nails, an apple, and a TV. Each has Admin ▸.
3. With no tools in your inventory, add one of each kind of marking to the box of nails. Each shows at once, and the
   painting has the color you picked.
4. Admin ▸ Remove ▸ lists them all. Remove one, then pick All Markings. They're gone.
5. Scratch out an etching on a bat the normal way, then remove it with Admin. The slot is free again.

   ```lua
   spawnItems("KitchenKnife")
   ```

6. Wear a shirt and embroider it with Admin. The line shows, and the shirt stays on and looks the same.

### Case 97: Admin options on a server

**Items:** the Lua console needs `-debug`, so A types these in chat:

```text
/additem "Base.BaseballBat"
/additem "Base.Tshirt_WhiteTINT"
```

**Setup:** A is an admin and B an ordinary player, both without `-debug`.

1. B opens Personalize on a bat. There's no Admin ▸.
2. A opens it on the same bat. There is. A adds a painting to it and drops it. B picks it up and sees the line.
3. A removes the line and drops the bat. B sees no line.
4. A adds an embroidery to a shirt A is wearing. A relogs. The line is still there, and B still sees the shirt on A.
5. A picks Admin ▸ Paint, and loses the admin role while the text box is open. OK adds nothing.

### Case 98: Darkness

Adding and removing markings follows the same rule as vanilla's reading and writing.

**Items:**

```lua
spawnItems([[
    HandTorch Battery Awl Needle Thread PaintRed Paintbrush Sponge PetrolCan Book BaseballBat*2 Tshirt_WhiteTINT
    Candle Lighter
]])
```

Spawn them in debug mode, then save and load the game without `-debug`.

**Setup:** a game without `-debug`, at night, in an unlit building. A flashlight with a battery, an awl, a needle,
thread, paint, a brush, a sponge, a gas can with gas, a book, a bat with an etching and a painting, a bat without
markings, and a shirt with an embroidery.

1. With the flashlight off, right-click the book. Vanilla's Read is greyed out: `Too dark to read.`
2. Open Personalize on the bat and the shirt. Every option that adds or removes a marking is greyed out:
   `Too dark to see.`
3. Rename the bat, then restore its name. Both work.
4. Hold the flashlight and turn it on. Read and the marking options work again. Etch a line on
   the unmarked bat.
5. Start another etching on it and turn the flashlight off during the action. The action stops, `Too dark to see.` shows
   over your character, and no line is added.
6. Turn it on, pick Etch..., turn it off while the text box is open, and click OK. No line is added, and the same
   message shows.
7. Hold a lit candle instead of the flashlight. Marking works.

### Case 99: Seed packets

Opening a seed packet gives the seeds and the same packet empty, which can be filled again.

**Items:**

```lua
spawnItems("BarleyBagSeed CornBagSeed KitchenKnife MarkerBlack")
```

**Setup:** `Base.BarleyBagSeed`, `Base.CornBagSeed`, a knife, and a marker.

1. Open Personalize on the barley packet. It has Rename..., Score, and Paint options.
2. Rename it `Amy's Barley` and score `Plant in May`.
3. Open it. You get 5 barley seeds with their default name and no markings, and an empty packet named
   `Amy's Barley (Empty)` with the line.
4. Pick Rename... on the empty packet. The box shows `Amy's Barley`, without `(Empty)`. Cancel.
5. Put the seeds back in the packet. The full packet is `Amy's Barley`, with the line.
6. Open it again, then pick Restore Original Name. It's `Empty Seed Packet - Barley`.
7. Open the corn packet, which was never personalized. The empty packet has vanilla's name and no markings.

### Case 100: Scratch out with a file

Files can scratch markings out, but not add them.

**Items:**

```lua
spawnItems("BaseballBat Clay File SmallFileSet KitchenKnife")
```

Use the knife to make the markings, then put it down several tiles away.

**Setup:** a bat with two etchings, a lump of clay with a scoring, `Base.File`, and `Base.SmallFileSet`. No knife, awl,
screwdriver, chisel, punch, or clay tool.

1. Put both files down and open Scratch Out on the bat, then on the clay. The markings are greyed out:
   `Needs a knife, awl, screwdriver, chisel, punch, or file.` on the bat, `Needs a knife, awl, screwdriver, chisel,
   punch, clay tool, or file.` on the clay.
2. Pick up the file. Etch on the bat and Score on the clay are still greyed out.
3. Open Scratch Out on the bat. The tooltip says `Using:` and the file's name, with no note about a dull tool.
4. Scratch out one etching. The character holds the file, and the line becomes `A scratched-out etching.`
5. Scratch out the scoring on the clay. It becomes `A scratched-out scoring.`
6. Swap the file for the small file set and scratch out the bat's other etching. It works the same.

### Case 102: Plastic and rubber

**Items:**

```lua
spawnItems([[
    KitchenKnife ClayTool PaintRed Paintbrush Bleach PetrolCan HalloweenCandyBucket Rubberducky Shoes_Wellies
    NormalTire1 Bucket
]])
```

Put the knife down for step 4.

**Setup:** a knife, paint, a brush, `Base.Bleach`, `Base.PetrolCan`, `Base.HalloweenCandyBucket`, `Base.Rubberducky`,
`Base.Shoes_Wellies`, `Base.NormalTire1`, and `Base.Bucket` (metal).

1. Open Personalize on each. All have the Score and Paint options and no Etch options, but the metal bucket has Etch and
   no Score. The rubber boots have Embroider too.
2. Score the bleach bottle. The line is terracotta, and you get Carving XP.
3. Empty the bleach bottle and fill it with water. It keeps the line.
4. Have only a clay tool. Score is available on the gas can and the rubber boots.

### Case 103: Place a marked radio

**Items:** [Radios items](#radios-items).

**Setup:** a knife, `Base.WalkieTalkie1`, `Base.RadioRed`, `Base.HamRadio1`, `Base.TvBlack`, `Base.TvAntique`,
`Base.ManPackRadio`, and a table.

1. Open Personalize on each. All have Rename... and the Paint options. The walkie-talkie, the radio, and `TvBlack` have
   Score; the ham radio, `TvAntique`, and the Manpack radio have Etch.
2. Rename the walkie-talkie `Unit 7` and score `Bob` on it. Turn it on and set a channel. It shows `Unit 7 (On)`, and
   the line stays.
3. Place it on the table as furniture, then pick it up. It has the name, the line, and the channel.
4. Place it, rotate it, save and reload, and pick it up. It still has all three.
5. Put it on the floor as an item, use its Device Options there, and pick it up. It still has all three.
6. Do steps 2 to 4 with the radio, the ham radio, and a TV, and step 5 with the radio and the Manpack radio.
7. Pick Restore Original Name on the walkie-talkie, place it as furniture, and pick it up. It has its original name.

### Case 105: Radios sync

**Items:**

```lua
spawnItems("KitchenKnife WalkieTalkie1 HamRadio1")
```

**Setup:** two clients. A has a knife, `Base.WalkieTalkie1`, and `Base.HamRadio1`.

1. A renames both `Unit 7`, marks both `Bob`, and places both as furniture. B picks them up. B sees the names and the
   lines.
2. B relogs. The names and lines are still there.

### Case 106: Rename while on

The game adds "(On)" to the name of a radio or light that's on. It mustn't become part of the name.

**Items:** [Radios items](#radios-items).

**Setup:** `Base.RadioRed`, `Base.ManPackRadio`, and `Base.HandTorch`, with batteries.

1. Turn the radio on and open Rename... The box has the name without `(On)`.
2. Name it `Tunes`. It shows `Tunes (On)`. Turn it off: `Tunes`.
3. Turn it on and rename it `Tunes (On)`. It shows `Tunes (On)`, with one `(On)`. Turn it off: `Tunes`.
4. Do steps 1 and 2 with the Manpack radio and the flashlight.
5. Open Rename... on a worn-out or dull tool. The box has the name without `(Worn)` or `(Dull)`.

### Case 107: Weld-marking menu

**Items:** [Welding items](#welding-items).

**Setup:** a crowbar, a sheet of metal, `Base.Hat_MetalHelmet`, `Base.MetalCup`, `Base.Lighter`, a bat, a T-shirt,
`Base.HandTorch`, `Base.BlowTorch`, `Base.WeldingRods`, and `Base.WeldingMask`.

1. Open Personalize on the crowbar, sheet of metal, helmet, and cup. Each has Weld-mark...
2. Open it on the lighter, bat, T-shirt, and flashlight. None has it.
3. Put the torch down. Weld-mark is greyed out: `Needs a welding torch with fuel left.`
4. Pick it up and put the rods down: `Needs welding rods.`
5. Pick them up and put the mask down: `Needs a welder mask.`
6. Pick it up. The option works, with the tooltip `Uses 1 torch fuel and 1 use of a welding rod.`

### Case 108: Weld-mark and mask

**Items:** [Welding items](#welding-items).

**Setup:** as in case 107, with the mask in an equipped bag and not worn. Note the uses left of the torch and the rods.

1. Pick Weld-mark... on the crowbar and enter `"Unit 7"`. Your character puts the mask on, then plays the welding
   animation and sound.
2. The tooltip shows `Welded with "Unit 7".` in amber. The torch and the rods each lost one use, you got Welding XP, and
   the crowbar's condition is the same.
3. Weld-mark it again. The mask is already on, so the action starts at once.
4. Etch the crowbar too. It holds both kinds of marking.
5. Weld-mark the sheet of metal with one use of rods left. The rods are gone afterward, and the weld-mark is there.
6. Save and reload. The markings are still there.

### Case 109: Remove a weld-mark

**Items:**

```lua
spawnItems("Crowbar MetalCup Awl BlowTorch WeldingRods WeldingMask")
```

Use the rods to add the weld-marks, then put them down until step 6.

**Setup:** a crowbar with an etching and two weld-marks, an awl, a torch, and a mask. No rods. Welding 0 and
Maintenance 0.

1. Open Scratch Out on the crowbar. It lists the etching, not the weld-marks.
2. Open Remove Weld-mark. It lists the weld-marks, and the tooltip gives a 90% chance to damage the item.
3. Put the mask down. The weld-marks are greyed out: `Needs a welder mask.` Pick it up again.
4. Remove a weld-mark. The line is gone, its slot is free, and the torch lost one use. You get no XP, and the crowbar
   most likely lost 1 condition.
5. Set Maintenance to 5. The tooltip gives 45%. Set Welding to 5 as well: 0%. Remove the other weld-mark. The crowbar
   keeps its condition.
6. Weld-mark the metal cup, then open Remove Weld-mark on it. If the cup has no condition, the tooltip gives no damage
   chance.

### Case 111: Weld-marking syncs

**Items:**

```lua
spawnItems("Crowbar BlowTorch WeldingRods WeldingMask")
```

**Setup:** two clients. A has a crowbar, a torch, rods, and a mask that isn't worn.

1. A weld-marks the crowbar. B sees the mask on A during the action. A sees the line, and one use less on the
   torch and the rods.
2. A drops the crowbar, and B hovers over it. B sees the line.
3. A picks it up and removes the weld-mark at Welding 0 and Maintenance 0. A drops it again. B sees no line, and the
   same condition as A.
4. A relogs. The torch, the rods, and the crowbar are as they were.

### Case 112: Weld-marking fire risk

Items with fuel, pressurized gas, gasoline, or strong alcohol in them can't be weld-marked.

**Items:**

```lua
spawnItems([[
    BlowTorch*2 WeldingRods WeldingMask PropaneTank Oxygen_Tank Lantern_Hurricane JerryCan Flask Whiskey Wine Perfume
    InsectRepellent Hairspray2 WaterBottle
]])
```

**Setup:** two `Base.BlowTorch`, rods, a mask, `Base.PropaneTank`, `Base.Oxygen_Tank`, `Base.Lantern_Hurricane`,
`Base.JerryCan`, `Base.Flask`, `Base.Whiskey`, `Base.Wine`, `Base.Perfume`, `Base.InsectRepellent`, and
`Base.Hairspray2`. Use the debug menu's Edit Item to set how full an item is.

1. Open Personalize on a full propane tank, oxygen tank, lantern, and torch. Weld-mark is greyed out:
   `Can't be weld-marked while it's filled: risk of fire or explosion.` Etch and Paint don't mention it.
2. Empty all four, but keep one torch full. All four can be weld-marked. Weld-mark the propane tank and the empty torch.
3. Fill both again. Remove Weld-mark is greyed out with the same tooltip.
4. Open it on the jerrycan with gasoline in it: `Can't be weld-marked with gasoline in it: risk of fire or explosion.`
5. Pour most of it out: still greyed out. Pour out the rest: it can be weld-marked.
6. Fill it with water. It can still be weld-marked.
7. Refill the empty torch from a propane tank. It keeps its weld-mark.
8. Empty the flask and pour whiskey in: `Can't be weld-marked with strong alcohol in it: risk of fire or explosion.`
9. Top the flask up with at least as much water as whiskey. It can be weld-marked.
10. Empty it and pour wine in. It can be weld-marked. Empty it and pour perfume in. It can't.
11. Open Personalize on the insect repellent and the hairspray. Neither has a Weld-mark option.

### Case 114: Wear and damage chances

Resilience is the game's own wear value, `ConditionLowerChanceOneIn` in the item's script. The tooltips show the
chances.

**Items:**

```lua
spawnItems("BaseballBat Notebook Crowbar CircularSawblade Toolbox KitchenKnife Screwdriver ButterKnife StoneChisel")
```

**Setup:** sandbox: Minimum personalization slots at 10. Carving, Blacksmithing, Maintenance, and all weapon skills 0. An
etched bat, a scored notebook, a crowbar, a circular sawblade, a toolbox, a kitchen knife with sharpness left, a screwdriver, a butter
knife, and a stone chisel.

1. With only the kitchen knife, hover over Etch... on the bat, then over the etching in Scratch Out. Both say
   `Chance to damage the item: 2%. Chance to damage the tool: 17%. Higher Carving and Maintenance skill lower both.`
2. Hover over Etch... on the crowbar (1% item) and the sawblade (3% item: its script sets condition, but no resilience).
   Both name Blacksmithing instead of Carving.
3. Hover over Etch... on the toolbox. It has no condition, so the tooltip gives the tool's chance only.
4. Hover over Score... on the notebook, then over the scoring in Scratch Out. Neither gives a chance.
5. Set Carving to 2 and Maintenance to 3. On the bat, the knife's chance is 9%.
6. Set both back to 0, and use up the knife's sharpness (or set it to 0 in debug). Its chance is 31%.
7. With only the screwdriver, the tool's chance is 6%. With only the butter knife, it's 33%.
8. Etch the toolbox ten times. Its condition in the debug item view stays the same.
9. With only the stone chisel, the tool's chance is 3%. Set its condition to 1 in debug and etch until it breaks. It
   can't etch anymore.
10. Set the crowbar's condition to 0 in debug. With only the kitchen knife, hover over Etch... on it. The tooltip gives
    the tool's chance only. Etch it: it works.

### Case 116: Tools and materials nearby

**Items:**

```lua
spawnItems([[
    KitchenKnife*2 ButterKnife Needle Thread BlowTorch WeldingRods WeldingMask Paintbrush PaintRed BaseballBat
    Tshirt_WhiteTINT Crowbar Bag_Schoolbag*2
]])
```

**Setup:** sandbox: Minimum personalization slots at 10. A character without the Disorganized trait. In a crate: a
kitchen knife, a needle, a torch, rods, a mask, a paintbrush, and red paint with 1 use left. On the floor: thread. In
the inventory: a bat, a T-shirt, a crowbar, and none of those tools. Stand next to the crate.

1. Open Personalize on the bat. Etch says `Using: Kitchen Knife`. Etch it. The knife moves to your inventory, the
   etching plays, and the knife goes back into the crate.
2. Start another etching, and while it plays, add a third. Both work, and the knife ends up in the crate.
3. Embroider the T-shirt. The needle goes back into the crate and the thread onto the floor, with one use less.
4. Weld-mark the crowbar. The mask is put on and stays on. The torch and the rods go back.
5. Paint the bat. The brush goes back. The paint is used up, and nothing gets stuck.
6. Carry a worn kitchen knife too. Etch uses yours, not the crate's. Swap yours for a butter knife. It uses the crate's.
7. Put the crate's knife in a backpack in your inventory that isn't equipped. Etch is greyed out. Equip the backpack and
   etch the bat. The knife moves to the main inventory, then goes back into the backpack. The bat stays in the
   inventory.
8. Put the crate's knife in a bag in the crate, and have none yourself. Etch is greyed out. Put that bag in an equipped
   backpack: still greyed out. Put it on the floor: Etch uses the knife, which goes back into the bag.
9. Put the knife back in the crate, pick Etch..., and start walking away before you enter the text. Enter it several
   tiles away. It says that you need a tool.
10. Start an etching and press Esc while it plays. No etching is added, the sound stops, and the progress bar clears.
    The knife stays in your inventory, as when a craft is canceled.
11. With a Disorganized character, repeat step 1. The knife stays in your inventory.

### Case 117: Nearby supplies sync

**Items:**

```lua
spawnItems("KitchenKnife Needle Thread BaseballBat Tshirt_WhiteTINT")
```

**Setup:** a crate with a kitchen knife, a needle, and thread. A and B next to it. A has a bat and a T-shirt.

1. A etches the bat. B sees the knife leave the crate and come back.
2. A embroiders the T-shirt. B sees the needle and thread come back, with one use less on the thread.
3. A picks Etch... and B takes the knife before A enters the text. A is told that a tool is needed.
4. A relogs. The crate's contents and the markings are as they were.

### Case 119: Menu speed near many items

The menu goes through every item in reach. In 0.14.0, there was a small hitch with 6,100 nails and a delay of about half
a second with 18,000. Vanilla has no noticeable delay.

**Items:**

```lua
spawnItems("BaseballBat KitchenKnife Paintbrush PaintRed Sponge PetrolCan Nails*6000")
```

Put the tools, paint, and gas can several tiles away until step 4.

**Setup:** a bat with an etching and a painted marking. Crates with about 6,000 nails in all, and room for more. No
tools, paint, or gasoline in reach.

1. Stand where the loot window lists all the crates, and right-click the bat. The menu opens without a hitch.
2. Fill up to about 18,000 nails and right-click the bat again. Note how long the menu takes.

   ```lua
   spawnItems("Nails*12000")
   ```

3. Put the nails in your inventory instead of the crates. It takes about the same time. (The framerate drops while you
   walk with that many. That's vanilla: it happens without the mod, too.)
4. Put a kitchen knife, a paintbrush, red paint, a sponge, and a gas can with gasoline in any of the crates, with all the
   nails still in reach. Etch, Scratch Out, Paint, and Scrub Off all work, and the menu opens as fast as before.

**Results:**

- **2026-12-27, pass** (42.23.0, mod 0.14.1): no perceptible delay with 18,000 nails nearby, or with the nails in the
  inventory. The tools in the crate can be used, and the menu opens just as fast. Step 1 wasn't run on its own: step 2
  covers it.

### Case 120: Which thread is used

**Items:**

```lua
spawnItems("Tshirt_WhiteTINT")
```

**Setup:** a T-shirt in the inventory, and no needle or thread.

1. Open Personalize on the T-shirt. The Embroider options are greyed out: `Needs a sewing needle.`
2. Add a needle. They're greyed out: `Needs thread.`

   ```lua
   spawnItems("Needle")
   ```

3. Add one spool. There's one Embroider... option, with its icon. Its tooltip says `Using: Thread` and
   `Uses 1 thread.`

   ```lua
   spawnItems("Thread")
   ```

4. Add more thread, and spools until you have two of different colors. It's now Embroider ▸, which lists the spools
   first, each in its color and with its name, such as `Thread (Navy)`, then Dental Floss, then Aramid Thread, both
   without one. Their tooltips only say `Uses 1 thread.`

   ```lua
   spawnItems("Thread_Aramid DentalFloss Thread")
   ```

5. Pick the second spool. That one has one use less, and the others are unchanged.
6. Put the first spool in a crate next to you. It's still listed. Pick it: it's fetched, used, and put back.
7. Pick it again, and walk away from the crate before you enter the text. It says `Need some thread.`

### Case 121: Thread colors

**Items:**

```lua
spawnItems("Tshirt_WhiteTINT*3 Needle Thread*2 Thread_Aramid Thread_Sinew DentalFloss FishingLine PremiumFishingLine")
```

**Setup:** three T-shirts, a needle, two spools of different colors, and one each of `Base.Thread_Aramid`,
`Base.Thread_Sinew`, `Base.DentalFloss`, `Base.FishingLine`, and `Base.PremiumFishingLine`.

1. Embroider with each spool. The tooltip lines are in the spools' colors.
2. Embroider with the others. The lines are yellowish (aramid), a paler yellowish (sinew), light green (floss), green
   (fishing line), and gold (premium fishing line).
3. Save, quit, and load. The colors are the same, and so are the spools' color names in the list. Two spools with the
   same color name are still listed once.
4. If you have an item embroidered with a version before 0.15.0: its line is still light blue.
5. Embroider with a dark spool, such as navy or maroon. To make one, run this in the debug console (navy):

   ```lua
   local s = getPlayer():getInventory():AddItem("Base.Thread"); s:setCustomColor(true)
   s:setColorRed(0); s:setColorGreen(0); s:setColorBlue(0.5); s:setColor(Color.new(0, 0, 0.5, 1))
   ```

   The line has a grey band behind it and is easy to read.

### Case 123: Reset sandbox options

1. In game, open the sandbox options from the debug menu or the admin panel, and pick the mod's page. Reset to Defaults
   is below the last option.
2. Turn off Allow etching, and set Personalization length to 20. Click Reset to Defaults. Etching is on, and the length
   is 80.
3. Click Close, and open the page again. The options are as they were before step 2.
4. Repeat step 2, but click Apply Changes instead. Open the page again: the defaults are still there.
5. Pick a vanilla page. It has no such button.
6. In the main menu, start a new single player game with the mod on, and open its page in the custom sandbox options.
   Change an option. Its label turns yellow. Reset to Defaults turns it white again.
7. Do the same in the settings of a hosted server that has the mod.

**Results:**

- **2026-12-28, pass** (42.23.0, mod 0.16.0).

### Case 124: Painting XP

**Items:**

```lua
spawnItems("BaseballBat PaintRed Paintbrush SprayPaint MarkerBlue Sponge PetrolCan")
```

**Setup:** a bat, a paint can, a paintbrush, spray paint, a marker, a sponge, and gasoline.

1. Paint the bat with the can. Carpentry XP goes up by the sandbox amount (3, times the game's own XP modifiers).
2. Paint it with a marker. It goes up again.
3. Paint over one with spray paint, and scrub one off. It doesn't change.
4. Set Carpentry XP per marking to 0, and paint the bat once more. It doesn't change.

### Case 125: Admin rename and custom markings

**Items:**

```lua
spawnItems("BaseballBat KitchenKnife PaintRed Paintbrush Sponge PetrolCan")
```

**Setup:** `-debug`. A bat, and a chair or other furniture in the inventory.

1. On the bat, pick Admin ▸ Custom Marking.... Write `Encrusted with diamonds.` and pick light blue. The line is exactly
   that, in light blue.
2. Add another without a period at the end, in black. No period is added, and it has a gray band.
3. Open Personalize on the bat with a knife, paint, a sponge, and gasoline at hand. Scratch Out, Paint Over, and Scrub
   Off don't offer the custom markings.
4. Remove both with Admin ▸ Remove ▸.
5. The chair has no Rename..., but Admin ▸ has. Rename it `Throne`. The name shows.
6. Pick Admin ▸ Restore Original Name. The default name is back, and the option is gone.
7. Turn off Allow renaming items. The bat has no Rename... outside Admin ▸, and the one in there works.

### Case 126: Admin rename and custom markings sync

**Items:**

```lua
spawnItems("BaseballBat")
```

**Setup:** A is an admin and B an ordinary player.

1. A adds a custom marking to a bat, renames it with Admin ▸ Rename..., and drops it. B picks it up. B sees the name, and
   the marking in its color.
2. B moves the bat to a crate and back, then relogs. Both are still there.
3. A takes the bat, picks Admin ▸ Restore Original Name, and moves it to the crate and back. The default name stays.

### Case 127: Skill words and sheen

**Items:**

```lua
spawnItems([[
    BaseballBat*2 KitchenKnife ClayBowlUnfired Tshirt_WhiteTINT Needle Thread PaintWhite PaintBlack PaintRed Paintbrush
    Crowbar BlowTorch WeldingRods WeldingMask
]])
```

**Setup:** Minimum personalization slots at 10. If you have one, an item marked with a version before 0.17.0.

1. Set Carving to 0 and etch a bat. The line starts with `Crudely etched with`.
2. Etch it at Carving 2, 3, 6, 7, and 9. The lines start with `Crudely etched with`, `Etched with` (3 and 6), and
   `Expertly etched with` (7 and 9). The first line hasn't changed.
3. Etch it at Carving 10. The line starts with `Masterfully etched with` and is as sharp as the others. A light
   passes over its letters from left to right, brightest in the middle, then again about 2 seconds later. The letters
   don't move.
4. Move the mouse off the bat and back on. The light starts at the first letter again.
5. Paint the second bat white, black, and red at Carpentry 10. The light passes over all three lines together. The
   black line is readable, on its grey band. On the white line, you see the light around the letters.
6. Set Carpentry back to 0. At Pottery 10, score the bowl. At Tailoring 10, embroider the T-shirt. At Welding 10,
   weld-mark the crowbar. Each line starts with `Masterfully` and shines.
7. Open Scratch Out on the first bat. Its list has the same words. Scratch out the masterful etching. The line is
   `A scratched-out etching.`, without the light.
8. Pick Admin ▸ Etch on the crowbar and leave the list at `No skill word`. The line has no word for skill, and neither has the
   older item's.
9. Save, quit, and load. The lines are the same.

**Results:**

- **2026-12-29, pass** (42.23.0, mod 0.17.0), in single player. The glow made the words a little blurry, and the sheen
  looked great. 0.18.1 takes the glow out, so the case has to be run again.
- **2026-12-29, partial pass** (42.23.0, mod 0.18.1): only the look of the masterful text, which is better without the
  glow.

### Case 128: Skill words sync

**Items:**

```lua
spawnItems("BaseballBat KitchenKnife")
```

**Setup:** A has Carving 10, and B has Carving 0.

1. A etches the bat and drops it. B hovers it, and sees `Masterfully etched with` and the light.
2. B picks it up and etches it with the knife. The new line starts with `Crudely etched with`, for A too once B drops it.

### Case 129: Items that never take weld-marks

Metal items that a torch would ruin or set off have no Weld-mark option, instead of a greyed-out one.

**Items:**

```lua
spawnItems([[
    Camera GuitarElectric CarBattery1 Lighter Calculator WoodenMallet InsectRepellent BlowTorch WeldingRods WeldingMask
]])
```

**Setup:** debug mode, for step 2.

1. Open Personalize on the camera, electric guitar, car battery, lighter, calculator, wooden mallet, and insect
   repellent. None has a Weld-mark option. The other markings are there.
2. Add a weld-mark to the camera with the Admin options. There's no Remove Weld-mark option. The Admin options can
   remove it.

**Results:**

- **2026-12-29, pass** (42.23.0, mod 0.18.1), with the steps of that version: Weld-mark was greyed out on all but the
  mallet and the insect repellent (not in the case then), and its tooltip said why. 0.19.0 hides the option instead, so
  the case had to be run again.
- **2026-12-29, pass** (42.23.0, mod 0.19.0).

### Case 130: Item dump

The debug command writes which markings each item type takes. Its files show what a change to the rules affects.

Cases that only compare dumps can also use [a dump without the game](#item-dump-without-the-game).

**Setup:** debug mode, any game, with only this mod on.

1. In the Lua console, run this. The game may freeze for a moment.

   ```lua
   ItemPersonalization.dumpItems("before")
   ```

2. `console.txt` says `item dump: <n> item types, <n> unreadable, written to items-before.csv`.
3. Run it again with the name `again`.
4. Compare the two files, in PowerShell. It prints nothing:

   ```powershell
   git diff --no-index C:\Development\PZ-Dev\mod_storage\itempersonalization\items-before.csv C:\Development\PZ-Dev\mod_storage\itempersonalization\items-again.csv
   ```

5. Look up a few types in the file, such as `Base.Crowbar`, `Base.Notebook`, `Base.Camera`, and `Base.Nails`. They
   take what the Personalize menu offers for them.

**Pass:** both files are the same, few or no types are unreadable, and the types in step 5 are right.

**Results:**

- **2026-12-29, pass** (42.23.0, mod 0.20.0): 5,093 item types, none unreadable, and both files the same.

### Case 131: Same markings after the materials refactor

Version 0.20.1 bases the markings on materials. No item should take more or fewer markings than in 0.20.0.

**Setup:** debug mode, any game, with only this mod on, and `items-before.csv` from case 130, made with 0.20.0. Don't
run the command with the name `before` again: that replaces the file.

1. In the Lua console, run this:

   ```lua
   ItemPersonalization.dumpItems("after")
   ```

2. Compare the two files, in PowerShell. It prints nothing:

   ```powershell
   git diff --no-index C:\Development\PZ-Dev\mod_storage\itempersonalization\items-before.csv C:\Development\PZ-Dev\mod_storage\itempersonalization\items-after.csv
   ```

3. Open the Personalize menu of a crowbar, a notebook, a leather jacket, and a camera. The options are as before: the
   camera has no Weld-mark option.

**Pass:** both files are the same, and the menus are as before.

**Results:**

- **2026-12-30, pass** (42.23.0, mod 0.20.1): both files the same. The menus of three of the four items in step 3 were
  checked, and right.

### Case 132: Items the new rules change

Version 0.21.0 tells sacks, pillows, bandages, and electronics by vanilla's own data. Only the items below should change.

**Setup:** debug mode, any game, with only this mod on, and `items-after.csv` from
[case 131](#case-131-same-markings-after-the-materials-refactor), made with 0.20.1.

1. In the Lua console, run this:

   ```lua
   ItemPersonalization.dumpItems("rules")
   ```

2. Compare the two files, in PowerShell:

   ```powershell
   git diff --no-index --stat C:\Development\PZ-Dev\mod_storage\itempersonalization\items-after.csv C:\Development\PZ-Dev\mod_storage\itempersonalization\items-rules.csv
   ```

   It says `55 insertions(+), 55 deletions(-)`.
3. Run it again without `--stat`. The changed lines are:
   - 14 that are embroidered now, not etched: `ToyBear`, `ToyBear_Crafted_Burlap`, `ToyBear_Crafted_Cotton`,
     `Bag_DeadMice`, `Bag_DeadRats`, `Bag_DeadRoaches`, `Bag_Gunny`, `Bag_Laundry`, `Bag_LaundryHospital`,
     `Bag_LaundryLinen`, `Bag_Mail`, `Bag_TreasureBag`, `WheatSack`, and `WheatSeedSack`.
   - `SteelWool` and `Quicklime`, which are unmarkable now.
   - 39 that can't be weld-marked now: 16 `WristWatch_*`, `AlarmClock2`, `Pocketwatch`, `Bullhorn`, `Calculator`,
     `SheepElectricShears`, `Flashlight_Crafted`, `Lantern_CraftedElectric`, `PenLight`, `Loupe`, `MagnifyingGlass`,
     `RedDot`, `x2Scope`, `x4Scope`, `x8Scope`, `GunLight`, `ManPackRadio`, `CarBatteryCharger`,
     `CompassDirectional`, `Laser`, `Stethoscope`, `Timer`, `TritiumSights`, and `WeldingRods`.

**Pass:** no other line changed.

**Results:**

- **2026-12-30, pass** (42.23.0, mod 0.21.0): 55 lines changed out of 5,093, exactly those in step 3.

### Case 133: Remade items

**Setup:** a small kiln and a primitive forge, built with the debug build cheat, and all recipes known (debug menu).

**Items:**

```lua
spawnItems("Limestone*2 Log*2 Lighter Charcoal*6 MetalBar Hammer Tongs KitchenKnife PaintRed Paintbrush")
```

1. Etch a line on both limestones and rename one `Rocky`. Fire them in the kiln. The quicklime has no line and its default
   name, and it can't be marked.
2. Etch a line on the steel rod (`Base.MetalBar`). Forge it into a bar. The bar has no line.

**Results:**

- **2026-12-30, pass** (42.23.0, mod 0.21.0).

### Case 134: Parts keep their own markings

Crafting and dismantling the knife needs Maintenance 1.

**Items:**

```lua
spawnItems("HuntingKnifeBlade SmallHandle LongStick DuctTape*2 Hammer KitchenKnife*2 PaintRed Paintbrush")
```

1. Etch `Blade` on the hunting knife blade and `Grip` on the small handle. Craft the hunting knife. It shows both lines.
2. Etch `Shaft` on the long stick. Craft a spear from the knife and the stick, with duct tape. It shows all three.
3. Paint a line on the spear's long stick, and one on the knife's blade.
4. Reclaim the knife from the spear.
   - The knife shows `Blade`, `Grip`, and its painted line. It may look different: vanilla gives back a plain hunting knife for a forged
     one.
   - The long stick shows `Shaft` and its painted line.
5. Dismantle the knife. The blade shows `Blade` and its painted line. `Grip` is gone with the handle.

**Pass:** no part shows another part's line.

**Results:**

- **2026-12-30, pass** (42.23.0, mod 0.21.0): the spear was full after step 2 until the slot limit was raised. Since
  0.27.0, each part has its own slots, and the player picks the part in step 3.

### Case 135: Broken items

**Setup:** debug mode, a zombie nearby.

**Items:**

```lua
spawnItems("HuntingKnife*2 LongStick*2 DuctTape*4 BaseballBat KitchenKnife")
```

1. Etch `Head` on a hunting knife and `Shaft` on a long stick. Craft a spear from them, with duct tape. Equip it.
2. Drop the other hunting knife, without markings, at your feet.
3. Break the spear in the Lua console:

   ```lua
   getPlayer():getPrimaryHandItem():setCondition(0)
   ```

   - The hunting knife that falls to the ground shows `Head`. The one from step 2 shows nothing.
   - The broken long stick in your hands shows `Shaft`.
4. Etch `Slugger` on the baseball bat, equip it, and break it the same way. The broken bat shows `Slugger`.
5. Make another marked spear as in step 1. In the Lua console, set it to break soon, then hit a zombie until it does:

   ```lua
   getPlayer():getPrimaryHandItem():setCondition(1)
   ```

   The knife shows `Head`, whether it's on the ground or in the zombie. If it's in the zombie, kill it and take the
   knife from its body.

**Pass:** also, `console.txt` has no `breaking:` line with an error. It has a `breaking: markings moved to` line per piece.

**Results:**

- **2026-12-30, pass** (42.23.0, mod 0.21.0): five pieces logged, and no errors from the mod in `console.txt`.

### Case 136: Parts and broken items sync

**Setup:** two clients. A has the items from [case 135](#case-135-broken-items) and a zombie nearby.

1. A crafts a marked spear, as in step 1 of case 135.
2. A lowers its condition to 1 with the admin's Edit Item, then hits a zombie until it breaks.
3. Without a relog, A sees `Shaft` on the broken long stick, and A and B both see `Head` on the knife: on the ground, or
   on the zombie's body once it's dead.
4. The knife is there once, not twice, and can be picked up.
5. A does steps 1 to 4 of [case 134](#case-134-parts-keep-their-own-markings), and sees the same lines as it says there.
6. Both relog. The lines are still there.

**Pass:** also, the server log has no `ItemPersonalization` errors.

### Case 137: Same markings with the fire tags

Version 0.21.1 tells lighters, fire starters, lighter fluid, and tinder by vanilla's tags, not by type. No vanilla item
should take more or fewer markings than in 0.21.0.

**Setup:** debug mode, any game, with only this mod on, and `items-rules.csv` from
[case 132](#case-132-items-the-new-rules-change), made with 0.21.0. Don't run the command with the name `rules` again:
that replaces the file. Since 0.23.0, the items in [case 139](#case-139-soft-leather-and-paper-clothing) differ too.

1. In the Lua console, run this:

   ```lua
   ItemPersonalization.dumpItems("fire")
   ```

2. Compare the two files, in PowerShell. It prints nothing:

   ```powershell
   git diff --no-index C:\Development\PZ-Dev\mod_storage\itempersonalization\items-rules.csv C:\Development\PZ-Dev\mod_storage\itempersonalization\items-fire.csv
   ```

**Pass:** both files are the same.

**Results:**

- **2027-01-01, pass** (42.23.0, mod 0.22.0): checked with the dump from [case 138](#case-138-another-mods-materials)
  instead of one of its own, so the test mod was on. Apart from that mod's four items, it was the same as
  `items-rules.csv`.

### Case 138: Another mod's materials

A small test mod, `tests\IPersMaterialTest`, adds four items and says what they're made of. Vanilla's items should take the
same markings as in 0.21.0.

**Setup:** 0.22.0 or later deployed to the dev profile (the Mods screen shows the version), debug mode, and
`items-rules.csv` from [case 132](#case-132-items-the-new-rules-change), as in case 137. Since 0.23.0, the items in
[case 139](#case-139-soft-leather-and-paper-clothing) differ too.

1. Copy the test mod into the dev profile. In PowerShell, in this repo's folder:

   ```powershell
   Copy-Item -Recurse tests\IPersMaterialTest C:\Development\PZ-Dev\mods\
   ```

2. Turn on this mod and Item Personalization material test, no others, and load a new game.
3. In the Lua console, run this:

   ```lua
   ItemPersonalization.dumpItems("functions")
   ```

4. Compare the two files, in PowerShell:

   ```powershell
   git diff --no-index C:\Development\PZ-Dev\mod_storage\itempersonalization\items-rules.csv C:\Development\PZ-Dev\mod_storage\itempersonalization\items-functions.csv
   ```

   Only these four lines are added, and none changed:

   ```text
   IPersTest.Jug,Household,yes,,yes,,plastic,,,yes,yes
   IPersTest.Plate,Household,,,yes,yes,,yes,yes,yes,yes
   IPersTest.Radar,Household,yes,,yes,yes,,,,yes,yes
   IPersTest.Sticker,Household,,,yes,,,,,,
   ```

5. Look in `console.txt` for the test mod's three mistakes. They're there each time the game loads its Lua:

   ```text
   [ItemPersonalization] setMaterialsByTag(iperstest:missing): no such tag. Register it in your mod's media/registries.lua
   [ItemPersonalization] setMaterialsByTag(base:hasmetal): vanilla's tags can't be used here, only a mod's own
   [ItemPersonalization] setMaterials(IPersTest.Radar): unknown name wood. Use: metal, bone, hard, cloth, clay, dough, paper, leather, plastic, rubber
   ```

6. Get the jug and a knife:

   ```lua
   getPlayer():getInventory():AddItem("IPersTest.Jug") getPlayer():getInventory():AddItem("Base.KitchenKnife")
   ```

7. Open Personalize on the jug. It has Score, but no Etch or Weld-mark. Score it.
8. Turn the test mod off, and delete `C:\Development\PZ-Dev\mods\IPersMaterialTest`.

**Pass:** also, the scoring shows on the jug.

**Results:**

- **2027-01-01, pass** (42.23.0, mod 0.22.0): only the four expected lines were added to the dump, and the three mistakes
  were in `console.txt`, with no errors from either mod. The jug had Score but no Etch or Weld-mark, and the scoring
  showed on it.

### Case 139: Soft, leather, and paper clothing

Version 0.23.0 no longer etches clothing that has no hard part, and scores leather, hide, and paper clothing that vanilla
gives no `FabricType`. It also lets the 14 items of [case 140](#case-140-etched-and-scored) be both etched and scored.

**Setup:** 0.23.0 deployed (the Mods screen shows the version; later versions change other items, such as the ice hockey
gloves in [case 145](#case-145-items-without-a-hard-part)), debug mode, any game, with only this mod on, and
`items-rules.csv` from [case 132](#case-132-items-the-new-rules-change). Don't run the command with the name `rules`
again: that replaces the file.

1. In the Lua console, run this:

   ```lua
   ItemPersonalization.dumpItems("clothing")
   ```

2. Compare the two files, in PowerShell:

   ```powershell
   git diff --no-index --stat C:\Development\PZ-Dev\mod_storage\itempersonalization\items-rules.csv C:\Development\PZ-Dev\mod_storage\itempersonalization\items-clothing.csv
   ```

   It says `203 insertions(+), 203 deletions(-)`.
3. Run it again without `--stat`. The changed lines are:
   - 171 that are no longer etched, but embroidered: soft hats, masks, gloves, shoes, vests, aprons, and eyepatches. Four
     couldn't be embroidered before: 3 `Animal_Bowtie*` and `Hat_SantaHatDebug`.
   - 13 that are scored as leather now, not etched: `Hat_LeatherStripTied`, `Hat_HideHat`, 4 `Hat_Cowboy_*` in cowhide,
     3 `Gloves_FingerlessLeatherGloves*`, `Shoes_CrudeLeatherFootwear`, `Shoes_HideBoots`, `Gorget_Leather`, and
     `Gorget_LeatherWrap`.
   - 5 that are scored as paper now, not etched, and can't be scrubbed: `Hat_NewspaperHat`, `Hat_PartyHat_Stars`,
     `Hat_PartyHat_TINT`, `Hat_TinFoilHat`, and `Aluminum`, which can't be weld-marked anymore either.
   - 14 that are etched now, and still scored: `Belt2`, 5 `Cooler*`, `Lunchbox`, `Lunchbox2`, `HandTorch`, `Torch`, 2
     `FlashLight_AngleHead*`, and 2 `Hat_CrashHelmetFULL_*Spiked`. All but the 4 flashlights can be weld-marked too.
4. Get these items, with the function from [Setup](#setup):

   ```lua
   spawnItems("Hat_BaseballCap Hat_Cowboy Vest_HighViz Shoes_HideBoots Hat_TinFoilHat Gloves_IceHockeyGloves KitchenKnife")
   ```

5. Open Personalize on each. The cap, cowboy hat, and vest have no Etch or Score. The boots and the tin foil hat have
   Score, and no Etch. The ice hockey gloves have Etch.

**Pass:** no other line changed.

**Results:**

- **2027-01-01, pass** (42.23.0, mod 0.23.0): only the 203 expected lines changed, and the menus were as in step 5. The
  file is identical to the [dump without the game](#item-dump-without-the-game) of the same version.

### Case 140: Etched and scored

**Items:**

```lua
spawnItems("Belt2 Cooler HandTorch NormalTire1 KitchenKnife PlasticKnife PaintRed Paintbrush")
```

**Setup:** sandbox option Minimum personalization slots at 5.

1. Open Personalize on the belt. It has Etch, Score, Embroider, and Paint. The cooler has those but Embroider, and
   Weld-mark, and the flashlight neither Weld-mark nor Embroider. The tire has Score and Paint, and no Etch or Weld-mark.
2. Etch `"Buckle"`, score `"Strap"`, and paint `"Red"` on the leather strips of the belt. The tooltip shows all three.
3. Put the kitchen knife out of reach, and keep the plastic knife. Etch is greyed out, and Score isn't.
4. Open Scratch Out. It lists all three. The etching is greyed out, and the scoring and the painting aren't.
5. Scratch the scoring out with the plastic knife. It becomes `A scratched-out scoring.`, and the others stay.
6. Get the kitchen knife back and open Scratch Out. The etching's tooltip gives the chance to lose condition, and the
   painting's doesn't. Scratch the etching out. It becomes `A scratched-out etching.`
7. Turn off the sandbox option Allow etching, with a new etching on the cooler and a scoring next to it. Etch is gone, and
   Scratch Out lists only the scoring. Turn the option back on.

**Pass:** also, no errors from the mod in `console.txt`.

**Results:**

- **2027-01-01, pass** (42.23.0, mod 0.23.0): all steps as described, with no errors from the mod in `console.txt`. The belt
  had Weld-mark then, and no parts.

### Case 141: Scratch Out syncs on an item with both

On an item that's both etched and scored, the client sends how a marking is scratched out, and the server refuses it if
that isn't the marking's own way. [Case 140](#case-140-etched-and-scored) checks the same in single player.

**Items:**

```lua
spawnItems("Belt2 KitchenKnife PlasticKnife PaintRed Paintbrush")
```

**Setup:** two clients, 0.23.0 or later on the server and both clients, and the server's sandbox option Minimum
personalization slots at 5. The server runs with `-Ddebug`, for its log.

1. A etches `"Strap"`, scores `"Strap"`, and paints `"Red"` on the leather strips of
   the belt, then drops it. B hovers it, and sees all three.
2. A drops the plastic knife, and B picks up the belt and the plastic knife. A keeps the kitchen knife.
3. B opens Scratch Out. The etching is greyed out, and the scoring and the painting aren't.
4. B scratches the scoring out. It becomes `A scratched-out scoring.`, and the etching with the same words stays.
5. B scratches the painting out. It becomes `A scratched-out painting.`
6. B drops the belt. A hovers it, and sees the etching and both scratched-out lines.
7. A picks it up and scratches the etching out with the kitchen knife. While that action still runs, A opens Scratch Out
   again and picks the etching once more, if it's still listed. It becomes `A scratched-out etching.` once, and the other
   lines stay.
8. A drops the belt. B hovers it, and sees three scratched-out lines.
9. Both relog. The lines are still there.

**Pass:** also, the server log has no `ItemPersonalization` errors, and no `lost condition` line from steps 4 and 5. Those
from step 7 are fine, and so is a `complete: nothing changed` from its second action.

**If it fails:** if a marking stays readable after the action, and the server log has `complete: nothing changed` in step 4
or 5, or for the first action of step 7, the server refused the way the client chose (`scratchMethod`).

### Case 142: Scoring sound

**Items:**

```lua
spawnItems("Notebook LeatherStrips ClayBowlUnfired BaseballBat Belt2 KitchenKnife")
```

**Setup:** Sound Volume above 50%, since the sound is quiet. Carving, Tailoring, and Pottery at 0, so the actions are
slow. Sandbox option Minimum personalization slots at 5, so the belt can take both markings.

1. Score the notebook with a text of about 60 characters. A light scraping sound plays, and plays again until the
   scoring is done, without an obvious gap.
2. Start another long scoring on the leather strips, and press Esc after the sound has played again. It stops.
3. Score the bowl. It has the same sound.
4. Scratch out the notebook's scoring. It has the same sound.
5. Etch the bat, then scratch the etching out. Both still have the wood carving sound.
6. Etch and score the belt, then scratch out both. Each marking has its own sound, for adding and scratching out.

**Results:**

- **2027-01-01, pass** (42.23.0, mod 0.23.1): all steps as described.

### Case 143: Etching XP by material

**Items:**

```lua
spawnItems([[
    KitchenKnife*3 Crowbar FrontCarDoor1 StoneBlock MugWhite ClayBowl GlassTumbler BaseballBat BaseballBat_Nails
    LargeAnimalBone SpearKnife
]])
```

**Setup:** sandbox: the XP per marking options at their defaults, and Minimum personalization slots at 10. Blacksmithing,
Masonry, Glassmaking, Pottery, and Carving at 0.

1. Etch each item once, and check the skills after each one. Only one skill gains XP:

   | Item | Skill |
   |---|---|
   | crowbar, car door | Blacksmithing |
   | stone block | Masonry |
   | glass tumbler | Glassmaking |
   | white mug, clay bowl | Pottery |
   | bat, bat with nails, large bone, the long stick of the spear | Carving |

2. Open Personalize on the car door. There's no Weld-mark option.
3. Set Blacksmithing to 10, and leave Carving at 0. Etch the crowbar: it's fast, and the line starts with
   `Masterfully etched with`. Etch the bat: it's slow, and the line starts with `Crudely etched with`.
4. Scratch out the crowbar's etching. No skill gains XP.
5. Set Carving XP per marking to 0, restart the game, and etch the bat and the crowbar. Carving gains no XP, and
   Blacksmithing still does.

### Case 144: Etching XP by material in multiplayer

The server gives the XP, and it reads the recipes itself.

**Items:**

```lua
spawnItems("KitchenKnife Crowbar BaseballBat_Nails StoneBlock")
```

**Setup:** a dedicated server that was just started. A has Blacksmithing, Masonry, and Carving at 0.

1. A etches the crowbar, the bat with nails, and the stone block. A gains Blacksmithing, Carving, and Masonry XP, one
   for each.
2. A relogs.

**Pass:** the XP survives the relog, and B sees the three markings with the same wording as A.

### Case 145: Items without a hard part

Version 0.25.0 no longer etches vanilla items that have nothing hard to etch. Since 0.26.0, the army helmet isn't either.

**Items:**

```lua
spawnItems([[
    KitchenKnife Needle Thread PaintRed Paintbrush Sponge PetrolCan Gloves_IceHockeyGloves Kneepad_Left MayonnaiseEmpty
    FountainCup Shoes_ArmyBoots Wallet Basketball Shoebox Tarp Vest_BulletPolice Plasticbag DuctTape Rope Hat_Army
    Shoulderpad_Football_Spiked_L GunPowder Book SheetPaper2 Map IDcard Aluminum
]])
```

**Setup:** gasoline in the gas can. Tailoring, Carving, and Glassmaking below 10.

1. Open Personalize on each of these. Each has Rename... and the options named here:

   | Item | Options |
   |---|---|
   | ice hockey gloves, knee pad, army boots | Score, Embroider, Paint |
   | mayonnaise bottle, fountain cup, wallet, basketball, shoebox, book, ID card | Score, Paint |
   | tarp, bulletproof vest | Embroider, Paint |
   | plastic bag, rope, sheet of paper, map, aluminum foil | Paint |
   | duct tape, sponge | none |
   | army helmet | Score, Embroider, Paint |
   | spiked football shoulder pad | Etch, Score, Weld-mark, Embroider, Paint |
   | gunpowder | Etch, Paint |

2. Score the boots: Tailoring XP goes up. Score the gloves: Carving XP goes up. Etch the gunpowder: Glassmaking XP goes up.
3. Paint a line on the plastic bag, the rope, the sheet of paper, and the shoebox, and open Scrub Off ▸ on each. It works on
   the bag and the rope. On the other two the line is greyed out: `Gasoline and scrubbing would ruin it.`

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 146: Items with listed materials

Version 0.26.0 gives vanilla items that were only `hard` their own materials.

**Items:**

```lua
spawnItems([[
    KitchenKnife Needle Thread PaintRed Paintbrush Sponge PetrolCan BlowTorch WeldingRods WeldingMask BaseballBat Plunger
    TennisRacket FishingRod SpearStone SpearGlass SpearHandFork Hatchet_Bone Glasses_Aviators Glasses_Normal Glasses_Shooting
    ClosedUmbrellaRed Frame Clipboard Candle Soap2 Hat_Army Necklace_Pearl
]])
```

**Setup:** gasoline in the gas can. Sandbox: the XP per marking options at their defaults, and Minimum personalization
slots at 10. Carving, Masonry, Glassmaking, and Blacksmithing at 0.

1. Open Personalize on each of these. Each has Rename..., Paint, and the options named here, and no others that add a marking:

   | Item | Options |
   |---|---|
   | bat, stone spear, glass spear, bone hatchet, aviator glasses, frame, clipboard, pearl necklace | Etch |
   | plunger, tennis racket, fishing rod, prescription glasses (`Base.Glasses_Normal`) | Etch, Score |
   | hand fork spear | Etch, Weld-mark |
   | shooting glasses, candle, soap | Score |
   | closed umbrella | Etch, Embroider |
   | army helmet | Score, Embroider |

2. Etch each of these once. Only the skill named here gains XP:

   | Item | Skill |
   |---|---|
   | bat, plunger, hand fork spear (the stick), bone hatchet (either part), frame (Wood) | Carving |
   | stone spear (the blade) | Masonry |
   | glass spear (the bottle), aviator glasses (Glass) | Glassmaking |
   | closed umbrella | Blacksmithing |

3. Score the plunger and the candle. Each gives Carving XP.
4. Scratch out the plunger's scoring, then its etching. Each works, and says `scoring` or `etching`.
5. Embroider the umbrella and rename it `Parasol`, then open it. The open umbrella has the name and both markings, and its menu
   has Embroider too. Close it. They're still there.
6. Paint a line on the candle and the bat, and open Scrub Off ▸ on each. It works on the bat. On the candle the line is greyed
   out: `Gasoline and scrubbing would ruin it.`

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 147: Listed materials sync

The server works out the material itself, for the XP and for what it accepts.

**Items:**

```lua
spawnItems("KitchenKnife Needle Thread SpearStone Plunger Candle ClosedUmbrellaRed")
```

**Setup:** a dedicated server and two clients. A has Masonry and Carving at 0.

1. A etches the stone spear's blade. A gains Masonry XP.
2. A etches and scores the plunger, and scores the candle. A gains Carving XP for each.
3. A embroiders the umbrella, renames it, opens it, and closes it. It keeps the name and the line.
4. A drops all four. B sees the same names and lines on them.
5. A relogs. The XP is still there.

**Pass:** as in the steps, with no `ItemPersonalization` errors in the server's log.

### Case 148: Choose the part and the material

**Items:**

```lua
spawnItems([[
    KitchenKnife*2 Needle Thread PaintRed Paintbrush Sponge PetrolCan BlowTorch WeldingRods WeldingMask SpearHuntingKnife Axe
    Belt2 Cooler UmbrellaRed Jacket_Leather Plunger Shoulderpads_Football
]])
```

**Setup:** gasoline in the gas can. Sandbox: the XP per marking options at their defaults, and Minimum personalization
slots at 5. Carving, Blacksmithing, and Tailoring at 0.

1. Open Personalize on the spear. Etch ▸ lists the knife's blade, its handle, and the long stick, with the game's names in
   your language. Weld-mark has no submenu, and its tooltip says `On: ` and the blade's name.
2. Etch `Edge` on the blade: Blacksmithing gains XP. Etch `Shaft` on the long stick: Carving gains XP.
3. Hover the spear. Each line ends with the name of its part, such as `Etched with Shaft. (Long Stick)`.
4. Open Scratch Out ▸. Each line names its part, and the tooltips give Blacksmithing for the blade and Carving for the
   stick. Scratch `Edge` out. The line still names the blade.
5. Open Personalize on the belt. Etch names the buckle in its tooltip, Score names the leather strips, and there's no
   Weld-mark. Embroider has no submenu. Paint ▸ lists the buckle and the strips, and each of them lists the paints.
6. Score `Strap` on the belt. Tailoring gains XP.
7. Open Paint ▸ on the cooler. It lists Plastic and Metal, then the paints. Paint one line on each. Scratch Out's tooltip gives
   the chance to lose condition only for the one on metal, if the cooler or the tool has condition.
8. Open Paint ▸ on the umbrella. It lists Metal and Fabric. Paint the fabric. Scratch Out doesn't list that line, and Scrub Off
   does. Scrub it off.
9. Open Paint ▸ on the leather jacket. It lists the paints right away.
10. Open Personalize on the plunger. Etch and Score have no submenu. Paint ▸ lists Wood and Rubber.
11. Open Score ▸ on the shoulder pads. It lists the left and the right one. Score one line on each. The tooltip tells them
    apart.

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 149: Slots per part

**Items:**

```lua
spawnItems("KitchenKnife HuntingKnife PaintRed Paintbrush")
```

**Setup:** sandbox: Minimum personalization slots at 1, and Scale personalization slots by item size on.

1. Etch the hunting knife's handle twice. In Etch ▸, the handle is greyed out: `No room for more (2 at most).` The blade
   isn't.
2. Etch the blade three times. Etch is greyed out now, without a submenu: `No room for more (5 at most).` Paint is, too.
3. Scratch out a line on the handle. Etch stays greyed out.
4. Set Minimum personalization slots to 2. Etch ▸ is back, and each part takes one more.

**Pass:** as in the steps.

### Case 150: Parts come apart with their markings

**Items:**

```lua
spawnItems([[
    SpearHuntingKnife Sword*3 Belt2 Shoulderpads_Football Shoulderpads_FootballOnTop_Spiked LeatherStrips*4 KitchenKnife*2
    Scissors Needle Thread*2 Hammer
]])
```

**Setup:** debug mode. Sandbox: Minimum personalization slots at 5.

1. On the spear, etch `Blade` on the knife's blade, `Grip` on its handle, and `Shaft` on the long stick. Reclaim the knife.
   It shows `Blade` and `Grip`, each with its part. The long stick shows `Shaft`.
2. Etch `Blade` and `Grip` on each of the three swords. Equip one, and break it in the Lua console. Do the same with the others:

   ```lua
   getPlayer():getPrimaryHandItem():setCondition(0)
   ```

   The piece of the blade that falls off shows `Blade`. What stays in your hands shows `Grip`, whether it's a handle or a
   sword with a broken blade.
3. Etch `Buckle` and score `Strap` on the belt, then cut it up. The buckle shows `Buckle`, and the leather strips show
   `Strap`.
4. Score `L` on the left and `R` on the right half of the football shoulder pads, then divide them. Each half shows its own.
5. Do the same with the spiked ones.

**Pass:** no piece shows another part's line, and `console.txt` has no errors.

### Case 151: Markings from before 0.27.0

**Setup:** debug mode, and version 0.26.0 deployed first. The hunting knife, belt, and cooler each have room for their
markings with Minimum personalization slots at 5.

1. With 0.26.0, get a hunting knife, a belt, and a cooler. Etch and paint each of them, and score the belt. Save.
2. Deploy 0.27.0 and load the save. All lines are there. None of them names a part.
3. Open Scratch Out ▸ on each. It lists the same lines as before. Scratch out the etching on the knife. It works.
4. Etch `New` on the knife's blade. Only that line names a part.
5. Dismantle the knife. The blade shows the old lines and `New`.

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 152: Another mod's parts

**Setup:** debug mode, and an item to try it on: a screwdriver, which has no parts.

1. In the Lua console, run this:

   ```lua
   ItemPersonalization.setParts("Base.Screwdriver", "head:Base.SpearHead", "handle:Base.SmallHandle")
   ```

2. Get a knife and a screwdriver, and open Etch ▸ on the screwdriver. It lists the spearhead and the small handle.
3. Run this. `console.txt` says `not a part: Base.SmallHandle`, and the screwdriver still has both parts:

   ```lua
   ItemPersonalization.setParts("Base.Screwdriver", "Base.SmallHandle")
   ```

4. Restart the game. Etch on the screwdriver has no submenu again.

**Pass:** as in the steps.

### Case 153: Parts and materials sync

The client sends the part and the material, and the server checks both.

**Items:**

```lua
spawnItems("KitchenKnife*2 SpearHuntingKnife Cooler PaintRed Paintbrush Belt2 Scissors")
```

**Setup:** a dedicated server and two clients, and the server's sandbox option Minimum personalization slots at 5. A has
Carving and Blacksmithing at 0. The server runs with `-Ddebug`, for its log.

1. A etches `Edge` on the spear's blade and `Shaft` on its stick. A gains Blacksmithing XP, then Carving XP.
2. A paints one line on the cooler's plastic and one on its metal, and etches the belt.
3. A drops all three. B sees the same lines, with the parts' names.
4. B picks up the spear and scratches `Edge` out. It becomes `A scratched-out etching.` and still names the blade.
5. B reclaims the knife. It shows the scratched-out line, and the long stick shows `Shaft`.
6. A cuts up the belt. The buckle has the line.
7. Both relog. The lines are still there.

**Pass:** also, the server log has no `ItemPersonalization` errors, and no `complete: nothing changed`.

### Case 154: Parts of a modded weapon

The mod works out the parts of another mod's weapons, and they keep their markings when the weapon breaks. The test mod is
[Bushcraft Gear - Tools](https://steamcommunity.com/sharedfiles/filedetails/?id=2423906082) (`BCGTools`), whose break
functions are in a table of its own.

**Setup:** debug mode, with `BCGTools` on, and a knife. Sandbox: Minimum personalization slots at 5. In the Lua console:

```lua
for _, name in ipairs({ "HandHatchet", "KukriMachete", "SurvivalKnife", "SpearKukriMachete" }) do
    getPlayer():getInventory():AddItem("BCGTools." .. name)
end
```

1. Open Etch ▸ on each. The hatchet, machete, and knife list a head or blade and a handle. The spear lists the machete's
   blade, its handle, and the long stick.
2. Etch `Head` on the hatchet's head and `Grip` on its handle. The tooltip names the part of each.
3. Equip the hatchet, and break it in the Lua console:

   ```lua
   getPlayer():getPrimaryHandItem():setCondition(0)
   ```

   The head on the ground shows `Head`, and the broken handle in your hands shows `Grip`.
4. Do the same with the machete.
5. Etch `Blade` on the spear's blade and `Shaft` on its stick, then reclaim the machete. It shows `Blade`, and the long stick
   shows `Shaft`.
6. Etch `Edge` on the knife's blade, save, quit to the main menu, and load. The line is still there, with its part.
7. Write [an item dump](#case-130-item-dump). In its `parts` column, all nine weapons of `BCGTools` have parts.

**Pass:** as in the steps, and `console.txt` has no errors that name `ItemPersonalization` or `BCGTools_OnBreak`.

**Repro:** with 0.27.0, step 1 lists no parts, and the pieces in step 3 have no lines.

**Results:**

- **2027-01-01, pass** (42.23.0, mod 0.28.0): all steps as described. `console.txt` shows the markings moving to both pieces
  of the hatchet and the machete, and from the spear to the machete and the long stick, with no errors from the mod or
  `BCGTools_OnBreak`. The item dump is identical to the one from a dedicated server with the same mods.
- **2027-01-01, pass** (42.23.0, mod 0.29.1, with break functions in the sandbox): all steps as described, with the same lines
  in `console.txt`, and no errors from the mod or `BCGTools_OnBreak`. The item dump is identical to the dedicated server's.

### Case 155: Modded parts sync

**Setup:** a dedicated server and two clients, with `BCGTools` on the server too. The server runs with `-Ddebug`, for its
log. A is an admin, and has a knife and a `BCGTools.HandHatchet` from the debug menu's item list. Don't use the Lua code of
[case 154](#case-154-parts-of-a-modded-weapon): in multiplayer, `AddItem` on a client adds an item that the server doesn't
know. Actions with it stop at once, and it's gone after a re-log.

1. A etches `Head` on the hatchet's head and `Grip` on its handle, and drops it. B sees both lines, with the parts' names.
2. B hits zombies with the hatchet until it breaks. The head and the broken handle each show their own line, to A too.

**Pass:** also, the server log has no `ItemPersonalization` errors, and no `complete: nothing changed`.

**Results:**

- **2027-01-01, pass** (42.23.0, mod 0.28.0): all steps as described. The server log shows the markings moving to the
  hatchet's head and handle. A first try with items from case 154's Lua code failed, as the setup now explains: the server
  logged five errors from `ItemPersonalizationEtchAction`, which got no item. There were none after the re-log, with items
  from the debug menu.

### Case 156: Armor sounds

Version 0.29.0 tells what armor is made of by the sound of a hit on it, instead of a list.

**Items:**

```lua
spawnItems([[
    KitchenKnife Needle Thread PaintRed Paintbrush BlowTorch WeldingRods WeldingMask Cuirass_Metal Cuirass_Bone Cuirass_Wood
    Cuirass_Tire Cuirass_Magazine Vambrace_Leather_Left Vambrace_LeatherSpike_Left Kneepad_Left Kneepad_Left_Leather
    ShinKneeGuardSpike_L Vest_BulletPolice
]])
```

1. Open Personalize on each of these. Each has Rename..., Paint, Embroider, and the options named here, and no others that add
   a marking:

   | Item | Options |
   |---|---|
   | metal cuirass | Etch, Weld-mark |
   | bone and wooden cuirass | Etch |
   | tire and magazine cuirass, leather vambrace, both knee pads | Score |
   | spiked leather vambrace, spiked shin guard | Etch, Score, Weld-mark |
   | bulletproof vest | none |

2. Etch, then score the spiked shin guard. The etching gives Blacksmithing XP, the scoring Carving XP.
3. Score the leather knee pad. It gives Tailoring XP.

**Pass:** as in the steps, with no errors in `console.txt`.

**Repro:** with 0.28.0, the spiked shin guard has no Score option.

### Case 157: Admin parts, skill word, and sheen

**Items:**

```lua
spawnItems("SpearHuntingKnife Cooler BaseballBat NailsBox")
```

**Setup:** `-debug`.

1. Open Personalize ▸ Admin on the spear. Etch ▸, Score ▸, Weld-mark ▸, Embroider ▸, Paint ▸, and Custom Marking ▸ each list
   the knife's blade, its handle, and the long stick.
2. Pick Weld-mark ▸ the long stick. The text box has a list under the text, set to `No skill word`, and OK and Cancel under
   that. Nothing overlaps or sticks out of the box.
3. Open the list. It has `No skill word`, `Crudely`, `Expertly`, and `Masterfully (with sheen)`. Pick `Crudely`, type `a star`,
   and press OK. The line is `Crudely welded with a star. (Long Stick)`.
4. Etch the blade with `Expertly`, then with `Masterfully`, then with no word. The lines start with `Expertly etched with`,
   `Masterfully etched with`, and `Etched with`, and name the blade. Only the masterful one has the passing light.
5. Pick Paint ▸ the long stick, a color, and `Masterfully`. The color button still works, and the light passes over the line.
6. Pick Custom Marking ▸ the blade. The text box has a tick box `Master-level sheen`, not ticked, and no list. Add `Gold-plated.`
   without it, and `Blessed.` with it. Both are shown as written, without a part. Only `Blessed.` has the light.
7. Add more etchings to the long stick than it has slots. The part is never greyed out in Admin ▸.
8. Dismantle the spear. The knife has the blade's lines, with both custom ones, and the stick has its own.
9. Open Admin on the cooler. Paint ▸ lists Plastic and Metal. Custom Marking... has no submenu.
10. Open Admin on the bat and the box of nails. No option but Remove ▸ has a submenu.
11. Pick a word, then press Cancel. Nothing is added.
12. With a gamepad, open the text box. D-pad down goes from the text to the list, then to the buttons, and up goes back. A
    opens the list, and the D-pad moves in it. A ticks the box for a custom marking.
13. Save, quit, and load. The lines are the same.

**Pass:** as in the steps, with no errors in `console.txt`.

**Results:**

- **2027-01-01, pass** (42.23.0, mod 0.30.0), in single player.

### Case 158: Admin parts, skill word, and sheen sync

**Items:** A types this in chat:

```text
/additem "Base.SpearHuntingKnife"
```

**Setup:** A is an admin and B an ordinary player.

1. A adds these to the spear with Admin ▸: an etching on the long stick with `Masterfully`, and a custom marking on the blade
   with the sheen. A drops the spear.
2. B hovers it. Both lines show as A sees them, with the light.
3. B picks it up, relogs, and dismantles it. Each part has its own line.

**Pass:** as in the steps, with no errors in either console or the server's.

### Case 159: Mark food in containers

**Items:**

```lua
spawnItems([[
    CannedCorn CannedTomato Pot Bowl Carrots*2 Ketchup Vinegar2 OilOlive Gravy Caviar Seasoning_Basil Basil Wasabi
    Guacamole Lard Icing Apple Crisps Pumpkin MayonnaiseFull BeerCan KitchenKnife PaintRed Paintbrush BlowTorch WeldingRods
    WeldingMask
]])
```

1. Open Personalize on the canned corn. It has Etch and Paint, and no Score or Weld-mark option.
2. The ketchup, vinegar, mayonnaise, and dried basil have Score and Paint. The olive oil and gravy have Etch and Paint. The
   caviar has Etch and Paint, and no Weld-mark option.
3. The fresh basil, wasabi, guacamole, lard, icing, apple, chips, and pumpkin have no marking options, only Rename.
4. Etch on the canned tomatoes (a jar) asks for the part: Jar or Jar Lid. Etch both. The lines name the part.
5. Make soup in the pot. It has Etch and Paint, and no Weld-mark option. The empty pot has Weld-mark too.
6. Etch the olive oil, the gravy, and the canned corn. They train Glassmaking, Pottery, and Blacksmithing.
7. The beer can has the same options as in 0.31.0: drinks didn't change.

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 160: Cans keep their markings

**Items:**

```lua
spawnItems("CannedCorn*2 MysteryCan*2 DentedCan WaterRationCan TinOpener KitchenKnife Pot Carrots*3")
```

1. Etch `X` on a can of corn and rename it `Ration 7`. Open it with the can opener. The open can has the line and the name.
2. Eat it all. The empty tin can has the line, and the default name.
3. Etch `M` on one of the cans without a label, and rename it. Put an open can without markings in the inventory first. Open the marked one.
   The new open can has the line and the name. The other one has neither.
4. Open the one without markings. What's in it has no line.
5. Do step 3 with the dented can and the water ration can. If a can turns out spoiled and nothing is left, no other item gets the line.
6. Etch the other can of corn, open it, and use it up in a soup. The soup doesn't show the line. The emptied can, if there is one,
   does.
7. Save, quit, and load. The lines are the same.

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 161: Home-canned jars

**Items:**

```lua
spawnItems("EmptyJar*2 JarLid*2 BellPepper*12 Vinegar2 Salt Pot KitchenKnife")
```

**Setup:** Cooking 8 or higher, for the recipe, and a pot full of water.

1. Etch `J` on a jar and `L` on a lid, and rename the jar `Gran's Jar`. Put the other lid in the inventory too.
2. Jar the bell peppers with the marked jar and lid: put the others down, several tiles away. The sealed jar shows both lines, naming
   Jar and Jar Lid.
3. Rename it `Hot Ones`, pick up the other lid, and open the jar. The open jar has `J`, without a part, and the name `Hot Ones`. The
   lid that came off has `L`. The other lid has nothing.
4. Eat the peppers. The empty jar has `J`, and within a game minute, its name is `Gran's Jar`.
5. Jar more peppers with a jar and a lid without markings. Nothing is marked.

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 162: Cookie dough on a tray

**Items:**

```lua
spawnItems("BakingTray CookiesSugarDough*4 KitchenKnife")
```

**Setup:** an oven.

1. Etch on the cookie dough lists only the baking tray, and Score only the dough. Add `T` to the tray and `D` to the dough of all four.
2. Bake one. Once it's baked, it has only `T`, and Score is gone from its menu. Take the cookies off. The cookies have no line, and the baking tray has `T`, without a part.
3. Take the second, raw one, and empty the tray. The tray has only `T`.
4. Burn another one, made like the first. It has only `T`, as well.
5. Eat from the third until it's gone. Within a game minute, the tray that's left has only `T`.
6. Etch `U` on the empty tray from the spawned items and make cookie dough with it, if the recipe is known. The dough shows `U` on the tray.

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 163: Food containers sync

**Items:** A types these in chat:

```text
/additem "Base.CannedCorn"
/additem "Base.MysteryCan"
/additem "Base.CannedTomato"
/additem "Base.CookiesSugarDough"
/additem "Base.TinOpener"
/additem "Base.KitchenKnife"
```

1. A etches the two cans, the jar, its lid, and the tray under the dough, and scores the dough.
2. A opens the cans and the jar, and empties the tray. A sees each line where it was, and none of the dough's on the tray.
3. A drops the open cans, the open jar, the lid, and the tray, and B picks them up. B sees the same lines.
4. Both relog. The lines are the same.
5. A marks the tray and the dough of another `Base.CookiesSugarDough` and bakes it in an oven. Once it's baked, both see only the
   tray's line, in the oven and when B takes it out.

**Pass:** as in the steps, with no errors in either console or the server's.

### Case 164: Items the food rules change

Version 0.32.0 lets food in containers be marked. Only food, and what the food lists name, should change.

**Setup:** [Item dump without the game](#item-dump-without-the-game), with the mod deployed to the dump profile. The dump from before is
`items-2027-01-01-sandbox-after.csv`: no rule about items changed between it and 0.31.0.

1. Run `.\tests\Dump-Items.ps1 food-containers-after`.
2. Compare the two files. The newer one has one more column, `container`, so leave that out.

**Pass:** the only items with other markings are food in cans, jars, pots, and the like, and listed bottles, tubs, and shakers. None
of them takes weld-marks.

### Case 165: Score flesh and plants

**Items:**

```lua
spawnItems([[
    Ham Bluegill DeadBird Deer_Buck_Head Apple WatermelonSliced Potato PepperJalapeno Tofu Lettuce BerryBlack Kale
    FishFried ChickenNuggets BeefJerky WatermelonSmashed PepperJalapenoDried Fries Basil MincedMeat Crisps KitchenKnife ClayTool PaintRed Paintbrush
]])
```

1. Open Personalize on each food. The ham, bluegill, dead bird, head, apple, watermelon slice, potato, jalapeno, tofu, lettuce,
   fried fish, nuggets, jerky, watermelon chunks, dried jalapeno, and fries have Score, and no
   Etch, Weld-mark, Embroider, or Paint options. The blackberries, kale, basil, ground beef, and chips have only Rename.
2. Score the ham with the knife and the head with the clay tool. Each gives Butchering XP.
3. Score the apple and the potato. Each gives Agriculture XP.
4. Scratch out the line on the apple. It reads `A scratched-out scoring.`, and there's no XP.
5. Set `Butchering XP per marking` to 0, restart, and score the bluegill. There's no Butchering XP.

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 166: Flesh and plants used up

**Items:**

```lua
spawnItems([[
    Ham Potato Apple Pumpkin*3 DeadBird Bluegill Deer_Buck_Head Carrots Pot KitchenKnife HuntingKnife Saw
]])
```

**Setup:** an oven, and water for the pot. Score a line on each food and rename one pumpkin `Jack`.

1. Cook the ham and the potato. Both keep their line, also once they're burnt.
2. Eat half of the apple. The rest keeps its line.
3. Carve `Jack` into a jack-o'-lantern. It has the line and the name.
4. Slice the second pumpkin. The slices have no line.
5. Eat the third pumpkin. Within a game minute, the seeds it leaves, if any, have no line, and can't be marked.
6. Butcher the dead bird, fillet the bluegill, and cut the head to a skull. The products have no line.
7. Make a soup with the carrots. It has no line from them.

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 167: Mount a marked head

**Items:**

```lua
spawnItems([[
    Deer_Buck_Head*2 Plank*4 Nails*4 Thread_Sinew*4 RippedSheets*20 Hammer Saw Awl Needle KitchenKnife
]])
```

**Setup:** a room with a wall facing south and one facing east. Carpentry and Tailoring 6, or the recipe known.

1. Score `H` on one head and rename it `Old Tom`. Etch `P` on both planks for it.
2. Make the trophy with them. It's called `Old Tom` and has only `H`.
3. Open Personalize on it. It has Rename and Score, and no Etch or Paint options.
4. Hang it on the wall facing south, save and reload, and take it down. It has the name and the line.
5. Hang it on the wall facing east, and take it down. It still has both.
6. Make the second trophy from a head without markings, hang it, and take it down. It has its default name and no line.

**Pass:** as in the steps, with no errors in `console.txt`.

### Case 168: Flesh, plants, and trophies sync

**Items:** A types these in chat:

```text
/additem "Base.Ham"
/additem "Base.Pumpkin"
/additem "Base.Mov_HuntingTrophy"
/additem "Base.KitchenKnife"
```

**Setup:** two clients.

1. A scores the ham, the pumpkin, and the trophy, and renames the trophy. A gets Butchering and Agriculture XP.
2. A carves the pumpkin. The jack-o'-lantern has the line.
3. A drops the ham and the jack-o'-lantern, and B picks them up. B sees the lines.
4. A hangs the trophy on a wall, and B takes it down. B sees the name and the line.
5. Both relog. The names and lines are the same.

**Pass:** as in the steps, with no errors in either console or the server's.

### Case 169: Items the flesh and plant rules change

Version 0.33.0 makes flesh and plants scorable. Nothing else should change.

**Setup:** [Item dump without the game](#item-dump-without-the-game), with the mod deployed to the dump profile. The dump from before is
`items-2027-01-02-food-containers-after.csv`.

1. Run `.\tests\Dump-Items.ps1 flesh-and-plant-rules-after`.
2. Compare the two files.

**Pass:** the only items that change are meat, fish, dead animals, fruit, vegetables, and mushrooms, also dried, fried, and prepared, the severed heads, and the
deer head trophy. All of them gain scoring, and nothing else but renaming for the trophy.

## Results

| Build | Date | Case | Result |
|---|---|---|---|
| 42.23.0 (Steam build 27379912) | 2026-12-27 | 119 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-27 | 1 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-27 | 2 | fail |
| 42.23.0 (Steam build 27379912) | 2026-12-28 | 2 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-28 | 16 | partial pass |
| 42.23.0 (Steam build 27379912) | 2026-12-28 | 5 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-28 | 9 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-28 | 10 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-28 | 15 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-28 | 14 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-28 | 123 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-29 | 127 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-29 | 127 | partial pass |
| 42.23.0 (Steam build 27379912) | 2026-12-29 | 129 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-29 | 129 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-29 | 130 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-30 | 131 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-30 | 132 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-30 | 133 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-30 | 134 | pass |
| 42.23.0 (Steam build 27379912) | 2026-12-30 | 135 | pass |
| 42.23.0 (Steam build 27379912) | 2027-01-01 | 137 | pass |
| 42.23.0 (Steam build 27379912) | 2027-01-01 | 138 | pass |
| 42.23.0 (Steam build 27379912) | 2027-01-01 | 139 | pass |
| 42.23.0 (Steam build 27379912) | 2027-01-01 | 140 | pass |
| 42.23.0 (Steam build 27379912) | 2027-01-01 | 142 | pass |
| 42.23.0 (Steam build 27379912) | 2027-01-01 | 154 | pass |
| 42.23.0 (Steam build 27379912) | 2027-01-01 | 155 | pass |
| 42.23.0 (Steam build 27379912) | 2027-01-01 | 154 | pass |
| 42.23.0 (Steam build 27379912) | 2027-01-01 | 157 | pass |

## Known limits

- Meat, fruit, and vegetables from other mods can't be scored unless a mod names their material (`setMaterials`). Fish and severed heads
  with vanilla's tags, and dead animals with vanilla's eating sound, can.
- Items from other mods have parts only if their `OnBreak` function or a recipe tells a head and a handle. Others are one
  piece, unless a mod states their parts (`setParts`). A function that gets its pieces from a helper or a table of its own mod
  doesn't tell them.
- Apart from armor with a metal sound, what counts as metal is vanilla's `hasMetal`, so a wooden weapon with a metal part can be weld-marked, and a metal
  item from another mod can't if it has neither a `MetalValue` nor the `HasMetal` tag.
- Etching, or removing a weld-mark, can't damage items without condition, such as a toolbox.
- The gasoline check looks at the item's own fluid, not at what's in a bag or toolbox: a toolbox with a full gas can in
  it can be weld-marked.
- Markings are text only; nothing changes on the item's icon or 3D model.
- Scratched-out and painted-over markings keep their slot for good. Raise Minimum personalization slots if that's too
  strict.
- Paint on paper, unfired clay, and other delicate items can't be scrubbed off, only painted over or, where the item can
  be cut, scratched out.
- Loose rounds lose a custom name when they're loaded: the game keeps only a count.
- Restore Original Name uses the script's display name, so generated names (e.g. cooked food) come back as the base
  name. Items with no display name and no `ItemName` translation don't offer it.
- Rename follows vanilla's write lock, which only exists on literature. The check runs on the client, like vanilla's.
- Of several radios or deer head trophies that look the same, vanilla may place another one than the one picked. Names and
  markings stay on their own item. The fix is planned for Reishi Balm.
- Rename isn't offered on placeable items other than radios, TVs, and deer head trophies (`isRenamable`): picking one up gives a fresh item
  with its default name. Nor is it on packed tents and sleeping bags, which unpack into placeable ones.
- Drying racks lose names and markings: they make their items in Java, with no Lua hook.
- Crafting onto something that can't be marked (a bundle, a placeable item, wire) loses the markings.
- The name of an emptied sack, pot, or crucible comes back at the next scan, within a game minute, once a player carries
  it.
- A towel or dish cloth keeps its markings through drying carried, on the floor, in a container, or a dryer, also across
  reloads. Gaps:
  - In a vehicle, on a character, or on a corpse, nothing records a square, so the towel must dry before its area
    unloads or the game reloads. Otherwise it loses them, unless someone carries it again first.
  - A towel that is put down and dries in the same game minute loses them.
  - Two marked towels of one type drying in the same spot in the same minute may swap markings. An unmarked dry towel
    of that type put there in that minute can take them instead.
  - Multiplayer: a towel that dried on the floor shows its markings to players only once someone picks it up
    (vanilla's floor update packet carries no mod data).
  - The list forgets a towel not seen for an in-game year (`AWAY_MAX_HOURS`).
- Scoring picks items by type, class, and tag, because B42 items have no material. Wood stays with etching. A soft
  material from another mod gets scoring only if that mod says so (`setMaterials`).
- Etching checks the item's class and display category. Odd items in an allowed category can be etched; add the
  category to `NO_HARD_PARTS_CATEGORIES` if that matters. Soft goods (rags, sheets, towels, pillows, plushies) take
  embroidery instead.
- Embroidery covers clothing, `FabricType` items, bags, and the `SOFT_TYPES` list. A soft item
  outside those (from another mod, say) counts as a hard good and gets the etching options instead.
- Clothing without a `FabricType` takes both etching and embroidery unless its body location is in
  `SOFT_ONLY_LOCATIONS` (underwear, trousers, shirts, ...) or `HARD_ONLY_LOCATIONS` (jewelry, watches, glasses), or it's a
  vanilla type listed as soft, such as a baseball cap (`SOFT_TYPES`, `SOFT_PATTERNS`). A soft hat from another mod takes
  both unless that mod says it's cloth (`setMaterials`) or gives it a Kevlar sound. A garment from another mod in a new body location takes both.
- An etching made before 0.23.0 on an item that's only soft now, such as a baseball cap, stays and keeps its slot, but
  can't be scratched out.
- Worn clothing can't be marked: take it off first.
- A marking an admin adds to an item that can't normally be marked is lost when the item is placed, opened, or taken
  apart.
- Paint and thread colors are exact. Black and brown paint, a black marker, and dark spray paint and thread get a grey
  band behind the line to stay readable; dark paint and thread from other mods get it too.
