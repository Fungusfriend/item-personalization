# Testing Item Personalization

## Offline tests

```powershell
.\tests\run-tests.ps1
```

They cover text cleanup, tooltip line formatting, tool grading and picking (sharp over dull, condition, broken, the
etched item never its own tool, a missing `ItemTag` constant), which items take etching, embroidery, both, or painting
(jewelry, soft-only garments, pseudo-clothing), the markings list (shared limit, scratch-out keeps its slot, sandbox
overrides, server-side truncation), the time and wear formulas, and each action's `isValid` / `complete`. Etching: XP,
condition rolls, syncs. Embroidery: needle and thread picking, unpick tools, unpicking (slot freed, a stale index found
again by its key), thread used and synced, Tailoring XP, worn items refused. Painting: paint styles and colors (cans,
spray with and without its own color, markers, other mods' paint), brush/fingers/self, finger dirt on both hands,
paint used (markers never), Paint Over (no markers), Scrub Off (scrubber, water amount, tainted water, not petrol), and
which removals apply to which markings. Scoring: which items take it (clay, unfired pottery, dough but not doughnuts,
paper, maps, leather clothing, and hides, a missing tag constant, other mods' types) and that they're never etched, the
clay tool (clay and dough only, also for scratching out), screwdrivers as dull tools, the material's skill for time and XP, no wear, scratching scorings out under its own sandbox option,
and carrying markings from unfired to fired pottery (one output only, not back to clay, not with two marked inputs).
Replaced items: the data key vanilla copies on use-up, a write after the copy leaving the old item alone, the dry
type, and the drying scan (dried towel marked and synced once, a towel already there or a moved or dropped wet one left
alone, two towels drying at once), and drying away from players (a put-down wet towel handed over once, the square
and dry towels already there recorded, a container's new dry towel marked and the old one not, the floor towel by its
ID even next to another drying towel, waiting through an unloaded area and a reload, copies of saved markings,
expiry, picked up again, destroyed, a marked or other-type towel never taken, two towels drying in one spot). Item
types: costume ears and tails, plushes, bug items, dish cloths, and sacks.
Strips, rags, and bundles: leather strips (clean and dirty) scored and embroidered, dirty and sterilized strips and rags
embroidered and never etched, gauze bandages like rags, adhesive bandages, bundles, and stacks never marked (not even
when listed in `SCORING_TYPES`). Washing: the clean type, markings copied to the new clean item and synced, a dirty
item put down handed over with its clean type, and the hand-washing hook (markings on the sent item, unmarked items and other sends untouched, a vanilla error
leaving no note that marks a later item).
Names: the write lock (own, someone else's, a written ID card, admins) and when an item has an original name to
restore. All with the game API stubbed out. They don't prove the game calls behave as expected: that's what the
in-game cases are for.

## Setup

- Deploy with [pz-tools](https://github.com/Fungusfriend/pz-tools)'
  [`Deploy-PzMods.ps1`](https://github.com/Fungusfriend/pz-tools/blob/main/scripts/Deploy-PzMods.ps1).
- Single player: `Deploy-PzMods.ps1 item-personalization`, enable the mod, new sandbox game.
- Multiplayer: follow [`MP-TWO-CLIENTS.md`](https://github.com/Fungusfriend/pz-tools/blob/main/docs/MP-TWO-CLIENTS.md).
  Deploy with `-NoSteam`, server `servertest.ini`: `Mods=ItemPersonalization`. **A** etches, **B** looks.
- Sandbox values: restart the game after changing them (see
  [`PZ-NOTES.md`](https://github.com/Fungusfriend/pz-tools/blob/main/docs/PZ-NOTES.md): Apply Changes is unreliable).
- Spawn test items with the debug item list: `Base.BaseballBat`, `Base.KitchenKnife`, `Base.ButterKnife`,
  `Base.Screwdriver`, `Base.Toolbox`, `Base.Bag_Schoolbag`, an apple, a T-shirt, a book. For embroidery: `Base.Needle`,
  `Base.Thread`, `Base.Hat_HardHat`, `Base.RippedSheets`, `Base.Spiffo`, `Base.KeyRing_BlueFox`. For items that are
  both hard and soft: `Base.Shoes_ArmyBoots`, `Base.Belt2`, and for etch-only clothing `Base.Ring_Left_RingFinger_Gold`,
  `Base.WristWatch_Left_DigitalBlack`, `Base.Glasses_Normal`. For painting: `Base.PaintRed`, `Base.PaintWhite`,
  `Base.PaintBlack`, `Base.SprayPaint`, `Base.MarkerBlue`, `Base.Paintbrush`, `Base.Sponge`, `Base.WaterBottle`
  (filled), `Base.Gloves_LeatherGloves`. For scoring: `Base.Clay`, `Base.ClayBowlUnfired`, `Base.ClayTool`,
  `Base.BreadDough`, `Base.Notebook`, `Base.Leather_Crude_Small_Tan`, `Base.Gloves_LeatherGloves`, and a small kiln
  with `Base.Log` and a lighter (build it with the debug build cheat). For names: `Base.IDcard_Blank`, `Base.Pencil`. For
  replaced items: `Base.Sandbag`, `Base.BathTowel`, `Base.DishCloth`. For item types: `Base.Hat_BunnyEarsBlack`,
  `Base.BunnyTail`, `Base.Plushabug`, `Base.EyeOfCthulhu`, `Base.KeyRing_Bug`, `Base.Specimen_Beetles`. For strips and
  bundles: `Base.LeatherStrips`, `Base.LeatherStripsDirty`, `Base.DenimStrips`, `Base.DenimStripsDirty`,
  `Base.RippedSheetsDirty`, `Base.AlcoholRippedSheets`, `Base.LeatherStripsBundle`, `Base.RippedSheetsBundle`,
  `Base.TwigsBundle`, `Base.RopeStack`, `Base.WireStack`, `Base.LogStacks2`, `Base.FirewoodBundle`,
  `Base.MoneyBundle`, `Base.Bandage`, `Base.BandageDirty`, `Base.AlcoholBandage`, `Base.Bandaid`, and a washing
  machine with water and power.
- Debug logging: with `-debug`, `[ItemPersonalization] ...` lines appear in `console.txt` when a marking changes nothing
  or wear is rolled.

## In-game cases

| # | Mode | Case | Last run |
|---|---|---|---|
| 1 | SP | **Menu.** Right-click a bat → Personalize: Rename..., Etch Image..., Etch Text..., Paint Image ▸, Paint Text ▸. No Scratch Out yet. On an apple: Rename... only. On a book: Rename..., Score Image..., Score Text..., Paint Image ▸, Paint Text ▸. On a T-shirt or school bag: Rename..., the Embroider options, and the Paint options, no Etch options. | |
| 2 | SP | **Rename.** Rename the bat `Old Faithful`: inventory row and tooltip title change. Restore Original Name appears; it puts `Baseball Bat` back. Text box refuses empty text and text over 32 characters. | |
| 3 | SP | **Rename from a container.** Bat on the floor or in a crate: Rename walks/transfers it to the inventory first, then opens the box. | |
| 4 | SP | **No tool.** No knife etc. in inventory: Etch options greyed out, tooltip `Needs a knife, awl, screwdriver, or chisel.` | |
| 5 | SP | **Etch image.** With a kitchen knife: Etch Image... → `a stylized image of an orchid`. Action plays (etching animation, sound, progress bar on the bat), then tooltip shows `Etched with a stylized image of an orchid.` in a joined box under the tooltip. Option tooltip said `Using: Kitchen Knife`. | |
| 6 | SP | **Etch text.** Etch Text... → `Bitch Stick`: line `Etching: Bitch Stick`, no period added. | |
| 7 | SP | **Limit.** Third etching works; then Etch options greyed out with `No room for more (3 at most).` | |
| 8 | SP | **Scratch out.** Scratch Out lists the readable etchings (long ones cut with `...`). Pick one: line becomes grey `A scratched-out etching.`; it's gone from the Scratch Out list; etching is still full. | |
| 9 | SP | **XP and wear.** Carving XP goes up by the sandbox amount per etching (check skills panel / debug). Set Etching condition loss chance to 100, restart: each etching takes 1 condition from the bat and the knife. Set to 0: never. | |
| 10 | SP | **Dull knife.** Only a butter knife: options available, tooltip `A dull tool is slower and wears things down faster.`; action visibly ~1.5× longer. Same with only a screwdriver. With a screwdriver and a kitchen knife: tooltip says `Using: Kitchen Knife`. | |
| 11 | SP | **Tool in a bag.** Knife inside a backpack: etching moves knife (and bat, if elsewhere) to the main inventory first, then etches. | |
| 12 | SP | **Interrupt.** Esc during the action: no etching added, sound stops, progress bar clears. | |
| 13 | SP | **Save/load.** Quit and reload: names and etchings still shown. | |
| 14 | SP | **Tooltip placement.** Hover a etched item at the bottom edge of the screen: box goes above the tooltip, not off-screen. Near the right edge with a long etching: box shifts left. Open a context menu: no extra box drawn. | |
| 15 | SP | **Sandbox off.** Allow etching off (restart): no Etch/Scratch options; existing etchings still show. Allow renaming off too: no Personalize menu at all. | |
| 16 | MP | **Etch syncs.** A etches the bat. A's tooltip shows it after the action (from the server's sync). A drops the bat; B hovers it on the floor: same line. B picks it up: still there. | |
| 17 | MP | **Rename syncs.** A renames the bat, drops it. B sees the new name. Server restart: name and etching still there. | |
| 18 | MP | **Wear syncs.** Chance 100: after a etching, A's bat and knife show 1 less condition; values survive relog. | |
| 19 | MP | **Trade.** A trades the etched bat to B: B's tooltip shows the etchings. | |
| 20 | MP | **Server rules win.** Server sandbox Personalization slots = 1, client has a stale menu: second etching's action completes but adds nothing (`complete: nothing changed` in server log with `-debug`). | |
| 21 | both | **No errors.** Search `console.txt` (client and server) for `ItemPersonalization`, `ERROR`, and `tried to call nil`. | |
| 22 | SP | **Embroidery menu.** On a T-shirt, rags, school bag, and Spiffo plush: Embroider Image... and Embroider Text..., no Etch options. On the blue fox keyring and toolbox: Etch options, no Embroider options. | |
| 23 | SP | **No needle or thread.** No needle: Embroider options greyed out, `Needs a sewing needle.` Needle but no thread (or an empty spool): `Needs thread.` | |
| 24 | SP | **Worn.** Wear the T-shirt: Embroider options greyed out, `Take it off first.` Take it off: available. | |
| 25 | SP | **Embroider image.** Needle + thread: Embroider Image... → `a red rose`. Sewing animation and sound, progress bar on the shirt; tooltip shows `Embroidered with a red rose.` in light blue (etchings are tan). Thread has one use less. Tailoring XP up by 3. Shirt condition unchanged. | |
| 26 | SP | **Embroider text.** Embroider Text... → `Property of Bob`: `Embroidery: Property of Bob`, no period added. | |
| 27 | SP | **Limit and unpick.** Third embroidery works, then options greyed out (`No room for more (3 at most).`). Unpick ▸ lists all three; pick the first: its line disappears, the others move up, options are available again. Unpick needs no thread (empty the spool first). No XP for unpicking. | |
| 28 | SP | **Queued unpicks.** Open Unpick, pick line 1; before it finishes, open Unpick again and pick (old) line 2. Both lines you picked are gone; the third stays. | |
| 29 | SP | **Sandbox off.** Allow embroidery off (restart): no Embroider/Unpick options; existing embroidery still shows. All four Allow options off: no Personalize menu. | |
| 30 | MP | **Embroidery syncs.** A embroiders a shirt: A sees the line after the action, A's thread shows one use less (after relog too). A drops the shirt; B hovers it: same line. B picks it up and wears it: still there. | |
| 31 | MP | **Unpick syncs.** A unpicks a line: gone for A, and for B after A drops it. Server log has no `nothing to unpick`. | |
| 32 | SP | **Unpick tools.** Remove the needle. With only scissors, then only a razor, then only a kitchen knife, then only an awl: Unpick works, and its tooltip says `Using: <tool>`. With only a butter knife (dull) or nothing: Unpick entries greyed out, `Needs a needle, scissors, a razor, a knife, or an awl.` Embroider options still need the needle. | |
| 33 | SP | **Sandbox labels.** Sandbox page shows `Personalization slots` and `Personalization length (characters)`, with tooltips covering etching, embroidery, and painting. Allow etching (not carving), Allow scoring, Allow painting, `Carving XP per etching`, `XP per scoring`, and `Etching condition loss chance (%)` are there. | |
| 34 | SP | **Hard and soft.** Hard hat, army boots, and belt: both the Etch and Embroider options. Etch `Unit 7` and embroider `Bob` on the hard hat: both lines show (tan and light blue) and share the 3 slots. Scratch Out lists only the etching; Unpick only the embroidery. Wear the hard hat: every option greyed out with `Take it off first.` | |
| 35 | SP | **Etch-only clothing.** Gold ring, wristwatch, and glasses: Etch options (and Paint), no Embroider options. | |
| 36 | SP | **Paint menu.** With red paint, white paint, black paint, spray paint, and a blue marker: Paint Image ▸ and Paint Text ▸ list each once (two cans of red show once). No paint at all: both greyed out, `Needs paint, spray paint, or a marker.` | |
| 37 | SP | **Paint with a brush.** Paintbrush + red paint: Paint Text ▸ Paint - Red → `KEEP OUT`. Tooltip said `Using: Paintbrush` and `Uses 1 paint.` Painting sound and progress bar; line `Painted: KEEP OUT` in dark red. Can has one use less. Hands stay clean. No XP, no condition loss. | |
| 38 | SP | **Finger paint.** Drop the brush. Paint Image ▸ Paint - Red: tooltip says painting with fingers takes twice as long and dirties hands. Action takes about twice as long. Afterwards both hands show dirt (Health panel / character model). Wearing leather gloves: the gloves get dirty instead. Wash to clean. | |
| 39 | SP | **Spray and marker.** Spray paint: no brush needed, a bit quicker, uses 1 spray. Line is black (vanilla spray paint has no color). Blue marker: line in blue, marker never runs out, hands clean. | |
| 40 | SP | **Colors.** One line each in red, white, black, and blue: each in its color. The black line (and a black marker or spray paint line) sits on a grey band across the box and is easy to read; the others have no band. Paint over the black line in white: the band goes away. | |
| 41 | SP | **Paint over.** Paint Over ▸ lists paintings only (not etchings or embroidery); each opens a paint list without the marker. Pick white: line becomes `A painted-over marking.` in white, keeps its slot, uses 1 paint. Only markers: entries greyed out, `Needs paint or spray paint (a marker can't cover it).` | |
| 42 | SP | **Scrub off.** Scrub Off ▸ lists paintings and painted-over lines. Sponge + water bottle: scrubbing animation and sound; line gone, slot freed, bottle 0.1 L lower. No sponge: `Needs something to scrub with, such as a sponge.` No water (or petrol only): `Needs water in a bottle or other container.` | |
| 43 | SP | **Scratch paintings.** On a painted crate (etchable): Scratch Out lists the painting; result `A scratched-out painting.` in grey; it's gone from Scrub Off. On a painted plush (not etchable): no Scratch Out. | |
| 44 | SP | **Paint sandbox off.** Allow painting off (restart): no Paint, Paint Over, or Scrub Off; existing paintings still show in color. | |
| 45 | MP | **Painting syncs.** A paints a crate red: A and B see the red line; A's can shows one use less after relog. A paints over it and scrubs it off: B sees each change after A drops the crate. | |
| 46 | MP | **Finger dirt syncs.** A finger-paints: B sees dirt on A's hands. | |
| 47 | MP | **Water syncs.** After a scrub, A's water bottle shows 0.1 L less, also after relog. | |
| 48 | SP | **Locked ID card.** Without Project Writing (its window doesn't lock). Rename a blank ID card `Fake ID` with Personalize, then write on it with a pencil and press OK: vanilla locks it. Personalize: Rename... and Restore Original Name are greyed out with `Locked.`. A fresh blank ID card: both available. (If a debug game counts you as admin, both stay available: note it.) | |
| 49 | MP | **Journal lock.** Without Project Writing, A and B not admins, B without `-debug`. A renames a notebook `A's Diary`, writes in it, presses the lock button, closes it, and drops it. B picks it up: Rename... and Restore Original Name greyed out with `Locked.`, vanilla offers only Read. B hands it back: A has both. An admin client has both. A unlocks it: B can rename it. | |
| 50 | SP | **Restore needs a name.** With Project Writing: make an annotated map, then Personalize → Rename it. Restore Original Name isn't offered (the item has no display name). A renamed bat still offers it (case 2). | |
| 51 | SP | **Scoring menu.** Score Image... and Score Text..., no Etch options, on: clay, unfired clay bowl, bread dough, notebook, tanned leather, leather gloves (these also have Embroider). Paint options on the clay, bowl, notebook, leather, and gloves; none on the dough. A fired clay bowl has Etch, not Score. No tool: Score greyed out, `Needs a knife, awl, screwdriver, chisel, or clay tool.` on the clay, bowl, and dough, `Needs a knife, awl, screwdriver, or chisel.` on the notebook, leather, and gloves. Only a clay tool: Score available with `Using: Clay Tool` on the clay, bowl, and dough; greyed out on the notebook, leather, and gloves; on a bat the Etch options stay greyed out. | |
| 52 | SP | **Score and XP.** Score Text... on the unfired bowl → `Grandma's Bowl`: action plays, line `Scoring: Grandma's Bowl` in terracotta. Pottery XP up 5. Score the dough: Cooking XP; the notebook: Carving XP; the leather: Tailoring XP. Set Etching condition loss chance to 100 (restart): neither the tool nor the scored item loses condition. | |
| 53 | SP | **Scratch out scorings.** Scratch Out on the bowl lists the scoring; result `A scratched-out scoring.` in grey, slot kept. Allow etching off (restart): Score and Scratch Out still work on the bowl. Allow scoring off: no Score or Scratch Out on the bowl; the bat still has its Etch options once etching is back on. | |
| 54 | SP | **Kiln firing.** Score and paint an unfired clay bowl, fire it in a small kiln: the fired Clay Bowl shows both lines, the painting in its color. Fire an unmarked unfired bowl: no lines. Fire two marked pieces one after another: each keeps its own lines. | |
| 55 | SP | **Baking.** Score `Happy Birthday` on bread dough and bake it: the bread still shows the line. | |
| 56 | MP | **Firing syncs.** A scores an unfired bowl and fires it: A sees the lines on the fired bowl straight away, without a relog. A drops it: B sees them. Relog: still there. Search the server's `console.txt` for `ItemPersonalization` errors. | |
| 57 | SP | **Clothing variants keep markings.** Embroider `Bob` on `Base.HoodieDOWN_WhiteTINT`, put it on, and switch the hood up and down: the line stays. | |
| 58 | SP | **Used up keeps markings.** Embroider `Flood` on a sandbag and empty it (vanilla's empty option): the empty sack shows the line. Etch `Shed` on a red paint can and paint with it until it's empty: the empty paint bucket shows the line. | |
| 59 | SP | **Towel drying.** Embroider `Bob` on a bath towel. Get wet, then Dry Yourself with it until it turns wet: the wet towel shows the line. Carry it until it dries: the dry towel shows the line (within a game minute of drying). Drying away from you: cases 62 to 67. | |
| 60 | MP | **Replaced items sync.** A dries off with an embroidered towel: A sees the line on the wet towel within a few seconds, without a relog. A drops it: B sees the line. Search the server's `console.txt` for `carry scan failed`. | |
| 61 | SP | **Item types.** Bunny ears, bunny tail, Plumpabug, Eye of Cthulhu, dish cloth, sandbag, and empty sack: Embroider options, no Etch. Bug keyring and insect specimen case: Etch options. | |
| 62 | SP | **Floor drying.** Drop an unmarked dry bath towel, then a wet towel embroidered `Floor` (case 59) on the same square. Wait until it dries without picking it up: the dry towel from it shows `Floor`; the other towel shows nothing. | |
| 63 | SP | **Container drying.** Put an unmarked dry bath towel and a wet towel embroidered `Crate` in a crate. Put a wet dish cloth embroidered `Bag` in a school bag and drop the bag. Wait until both dry: the new towel in the crate shows `Crate`, the old one nothing; the dish cloth in the bag shows `Bag`. | |
| 64 | SP | **Clothes dryer.** Powered dryer (generator or debug power). Put a wet towel embroidered `Dryer` in it and turn it on: the dry towel shows `Dryer` within a game minute of drying. | |
| 65 | SP | **Save, reload, and unload.** Put a wet towel embroidered `Saved` in a crate. Save and quit before it dries, load, wait until it dries: it shows `Saved`. Again with a new towel, but walk or teleport far enough away for the area to unload (well over 100 squares), come back, and wait: it shows the line. | |
| 66 | SP | **Vehicle.** Put a wet towel embroidered `Trunk` in a car's trunk and stay nearby until it dries: it shows `Trunk`. Take a wet marked towel out of the trunk before it dries: it keeps the line in your inventory. | |
| 67 | MP | **Drying away from players syncs.** A puts a wet towel embroidered `Crate` in a crate. When it dries, B opens the crate: B sees the line without a relog. A drops a wet towel embroidered `Floor` and it dries; B picks it up: B sees the line within a game minute. Restart the server while a marked wet towel is in a crate, then wait until it dries: it shows the line. Search the server's `console.txt` for `carry scan failed` and `drying sync failed`. | |
| 68 | SP | **Strips and rags.** Leather strips and dirty leather strips: Score, Embroider, and Paint options, no Etch; with only a clay tool, Score greyed out (`Needs a knife, awl, screwdriver, or chisel.`). Score one: Tailoring XP. Denim strips, dirty denim strips, rags, dirty rags, sterilized rags, bandages, dirty bandages, and sterilized bandages: Embroider and Paint options, no Etch or Score. An adhesive bandage: Rename... only. | |
| 69 | SP | **Bundles.** Leather strip bundle, rag bundle, twigs bundle, rope stack, wire stack, two-log stack, firewood bundle, and money bundle: Personalize has Rename... and nothing else. | |
| 70 | SP | **Hand washing.** Score `Belt` on dirty leather strips, embroider `Ma` on dirty rags, `Jo` on dirty denim strips, and `Gauze` on a dirty bandage. Wash each at a sink (right-click the sink → Wash): the clean strips, rags, and bandage show their lines straight away. Wash an unmarked dirty rag next to a clean marked rag: only the marked one's lines exist afterwards. | |
| 71 | SP | **Washing machine.** Powered washing machine with water. Put dirty rags embroidered `Machine` and an unmarked dirty rag in it and turn it on. After the cycle (and up to a game minute more), one clean rag shows `Machine`, the other none. Save and reload during the cycle: same result. | |
| 72 | MP | **Washing syncs.** A washes dirty rags embroidered `Sink` by hand: A sees the line on the clean rag without a relog; A drops it and B sees it. A puts dirty strips embroidered `Washer` in a washing machine; after the cycle B opens it: B sees the line on the clean strips without a relog. | |
| 73 | SP | **Placeables and traps.** Pick up a chair, a bookshelf, and a curtain from the world, and spawn `Base.TvBlack`, `Base.WalkieTalkie1`, `Base.TentBlue`, `Base.SleepingBag_Spiffo`, `Base.DeerLeather_Fur_Tan`, `Base.Generator`, `Base.TrapBox`, and `Base.TrapSnare`: no Personalize option at all (no Rename either). `Base.CDplayer` still has Rename... and the Etch and Paint options. | |
| 74 | SP | **Craft-used items.** Spawn `Base.TentBlue_Packed`, `Base.ImprovisedTentKit_Packed`, `Base.SleepingBag_Spiffo_Packed`, `Base.Lantern_Hurricane`, `Base.Candle`, `Base.NailsBox`, `Base.BandageBox`, and a seed packet: Personalize has Rename... and nothing else. | |

## Results

| Build | Date | Pass / fail | Notes |
|---|---|---|---|
| | | | |

## Known limits

- Markings are text only; nothing changes on the item's icon or 3D model.
- Scratched-out and painted-over markings keep their slot for good. Raise Personalization slots if that's too strict.
- Restore Original Name uses the script's display name, so generated names (e.g. cooked food) come back as the base
  name. Items with no display name and no `ItemName` translation don't offer it.
- Rename follows vanilla's write lock, which only exists on literature. The check runs on the client, like vanilla's.
- Rename isn't offered on placeable items (`isRenamable`): picking one up gives a fresh item with its default name.
- Crafting loses custom names, and markings except in kiln firing. Used-up items keep markings. A towel or dish cloth keeps them through drying
  carried, on the floor, in a container, or a dryer, also across reloads. Gaps:
  - In a vehicle, on a character, or on a corpse, nothing records a square, so the towel must dry before its area
    unloads or the game reloads. Otherwise it loses them, unless someone carries it again first.
  - A towel that is put down and dries in the same game minute loses them.
  - Two marked towels of one type drying in the same spot in the same minute may swap markings. An unmarked dry towel
    of that type put there in that minute can take them instead.
  - Multiplayer: a towel that dried on the floor shows its markings to players only once someone picks it up
    (vanilla's floor update packet carries no mod data).
  - The list forgets a towel not seen for an in-game year (`AWAY_MAX_HOURS`).
- Scoring picks items by type, class, and tag, because B42 items have no material. Wood stays with etching. A soft
  material from another mod gets scoring only if added to `SCORING_TYPES`.
- Etching checks the item's class and display category. Odd items in an allowed category can be etched; add the
  category to `EXCLUDED_CATEGORIES` if that matters. Soft goods (rags, sheets, towels, pillows, plushies) take
  embroidery instead.
- Embroidery covers clothing, `FabricType` items, bags, and the `SOFT_TYPES` list. A soft item
  outside those (from another mod, say) counts as a hard good and gets the etching options instead.
- Clothing without a `FabricType` takes both etching and embroidery unless its body location is in
  `SOFT_ONLY_LOCATIONS` (underwear, trousers, shirts, ...) or `HARD_ONLY_LOCATIONS` (jewelry, watches, glasses). A
  garment from another mod in a new body location takes both.
- Worn clothing can't be marked: take it off first.
- Vanilla spray paint has no color in this build, so spray paintings are black.
- Paint colors are exact. Black paint, a black marker, and plain spray paint get a grey band behind the line to stay
  readable; very dark paint from other mods gets it too.
