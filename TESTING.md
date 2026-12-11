# Testing RP Item Manipulation

## Offline tests

```powershell
.\tests\run-tests.ps1
```

They cover text cleanup, tooltip line formatting, tool grading and picking (sharp over dull, condition, broken, the
carved item never its own tool, a missing `ItemTag` constant), which items are carvable, the carvings list (limit,
scratch-out keeps its slot, sandbox overrides, server-side truncation), the time and wear formulas, and the action's
`isValid` / `complete` (XP, condition rolls, syncs, no nil constructor arguments). For embroidery: which items qualify
(and that none is both carvable and embroiderable), needle and thread picking, the shared limit, unpicking (slot freed,
a stale index found again by its text), old carvings without a `method` field, the time formula, and the action (thread
used and synced, Tailoring XP, no condition loss, worn items refused, unpick without thread). All with the game API
stubbed out. They don't prove the game calls behave as expected: that's what the in-game cases are for.

## Setup

- Deploy with [pz-tools](https://github.com/Fungusfriend/pz-tools)'
  [`Deploy-PzMods.ps1`](https://github.com/Fungusfriend/pz-tools/blob/main/scripts/Deploy-PzMods.ps1).
- Single player: `Deploy-PzMods.ps1 rp-item-manipulation`, enable the mod, new sandbox game.
- Multiplayer: follow [`MP-TWO-CLIENTS.md`](https://github.com/Fungusfriend/pz-tools/blob/main/docs/MP-TWO-CLIENTS.md).
  Deploy with `-NoSteam`, server `servertest.ini`: `Mods=RPItemManipulation`. **A** carves, **B** looks.
- Sandbox values: restart the game after changing them (see
  [`PZ-NOTES.md`](https://github.com/Fungusfriend/pz-tools/blob/main/docs/PZ-NOTES.md): Apply Changes is unreliable).
- Spawn test items with the debug item list: `Base.BaseballBat`, `Base.KitchenKnife`, `Base.ButterKnife`,
  `Base.Screwdriver`, `Base.Toolbox`, `Base.Bag_Schoolbag`, an apple, a T-shirt, a book. For embroidery: `Base.Needle`,
  `Base.Thread`, `Base.Hat_HardHat`, `Base.RippedSheets`, `Base.Spiffo`, `Base.KeyRing_BlueFox`.
- Debug logging: with `-debug`, `[RPItemManipulation] ...` lines appear in `console.txt` when a carving changes nothing
  or wear is rolled.

## In-game cases

| # | Mode | Case | Pass |
|---|---|---|---|
| 1 | SP | **Menu.** Right-click a bat → Personalize: Rename..., Carve Image..., Carve Text.... No Scratch Out yet. On an apple or a book: Rename... only. On a T-shirt or school bag: Rename... and the Embroider options, no Carve options. | [ ] |
| 2 | SP | **Rename.** Rename the bat `Old Faithful`: inventory row and tooltip title change. Restore Original Name appears; it puts `Baseball Bat` back. Text box refuses empty text and text over 32 characters. | [ ] |
| 3 | SP | **Rename from a container.** Bat on the floor or in a crate: Rename walks/transfers it to the inventory first, then opens the box. | [ ] |
| 4 | SP | **No tool.** No knife etc. in inventory: Carve options greyed out, tooltip `Needs a knife, awl, screwdriver or chisel.` | [ ] |
| 5 | SP | **Carve image.** With a kitchen knife: Carve Image... → `a stylized image of an orchid`. Action plays (carving animation, sound, progress bar on the bat), then tooltip shows `Engraved with a stylized image of an orchid.` in a joined box under the tooltip. Option tooltip said `Using: Kitchen Knife`. | [ ] |
| 6 | SP | **Carve text.** Carve Text... → `Bitch Stick`: line `Engraving: Bitch Stick`, no period added. | [ ] |
| 7 | SP | **Limit.** Third carving works; then Carve options greyed out with `No room for more (3 at most).` | [ ] |
| 8 | SP | **Scratch out.** Scratch Out lists the readable carvings (long ones cut with `...`). Pick one: line becomes grey `A scratched-out engraving.`; it's gone from the Scratch Out list; carving is still full. | [ ] |
| 9 | SP | **XP and wear.** Carving XP goes up by the sandbox amount per carving (check skills panel / debug). Set Condition loss chance to 100, restart: each carving takes 1 condition from the bat and the knife. Set to 0: never. | [ ] |
| 10 | SP | **Dull knife.** Only a butter knife: options available, tooltip mentions the dull blade; action visibly ~1.5× longer. | [ ] |
| 11 | SP | **Tool in a bag.** Knife inside a backpack: carving moves knife (and bat, if elsewhere) to the main inventory first, then carves. | [ ] |
| 12 | SP | **Interrupt.** Esc during the action: no carving added, sound stops, progress bar clears. | [ ] |
| 13 | SP | **Save/load.** Quit and reload: names and carvings still shown. | [ ] |
| 14 | SP | **Tooltip placement.** Hover a carved item at the bottom edge of the screen: box goes above the tooltip, not off-screen. Near the right edge with a long carving: box shifts left. Open a context menu: no extra box drawn. | [ ] |
| 15 | SP | **Sandbox off.** Allow carving off (restart): no Carve/Scratch options; existing carvings still show. Allow renaming off too: no Personalize menu at all. | [ ] |
| 16 | MP | **Carve syncs.** A carves the bat. A's tooltip shows it after the action (from the server's sync). A drops the bat; B hovers it on the floor: same line. B picks it up: still there. | [ ] |
| 17 | MP | **Rename syncs.** A renames the bat, drops it. B sees the new name. Server restart: name and carving still there. | [ ] |
| 18 | MP | **Wear syncs.** Chance 100: after a carving, A's bat and knife show 1 less condition; values survive relog. | [ ] |
| 19 | MP | **Trade.** A trades the carved bat to B: B's tooltip shows the carvings. | [ ] |
| 20 | MP | **Server rules win.** Server sandbox Carvings per item = 1, client has a stale menu: second carving's action completes but adds nothing (`complete: nothing changed` in server log with `-debug`). | [ ] |
| 21 | both | **No errors.** Search `console.txt` (client and server) for `RPItemManipulation`, `ERROR` and `tried to call nil`. | [ ] |
| 22 | SP | **Embroidery menu.** On a T-shirt, hard hat, rags, school bag and Spiffo plush: Embroider Image... and Embroider Text..., no Carve options. On the blue fox keyring and toolbox: Carve options, no Embroider options. | [ ] |
| 23 | SP | **No needle or thread.** No needle: Embroider options greyed out, `Needs a sewing needle.` Needle but no thread (or an empty spool): `Needs thread.` | [ ] |
| 24 | SP | **Worn.** Wear the T-shirt: Embroider options greyed out, `Take it off first.` Take it off: available. | [ ] |
| 25 | SP | **Embroider image.** Needle + thread: Embroider Image... → `a red rose`. Sewing animation and sound, progress bar on the shirt; tooltip shows `Embroidered with a red rose.` in light blue (carvings are tan). Thread has one use less. Tailoring XP up by 3. Shirt condition unchanged. | [ ] |
| 26 | SP | **Embroider text.** Embroider Text... → `Property of Bob`: `Embroidery: Property of Bob`, no period added. | [ ] |
| 27 | SP | **Limit and unpick.** Third embroidery works, then options greyed out (`No room for more (3 at most).`). Unpick ▸ lists all three; pick the first: its line disappears, the others move up, options are available again. Unpick needs no thread (empty the spool first). No XP for unpicking. | [ ] |
| 28 | SP | **Queued unpicks.** Open Unpick, pick line 1; before it finishes, open Unpick again and pick (old) line 2. Both lines you picked are gone; the third stays. | [ ] |
| 29 | SP | **Sandbox off.** Allow embroidery off (restart): no Embroider/Unpick options; existing embroidery still shows. All three Allow options off: no Personalize menu. | [ ] |
| 30 | MP | **Embroidery syncs.** A embroiders a shirt: A sees the line after the action, A's thread shows one use less (after relog too). A drops the shirt; B hovers it: same line. B picks it up and wears it: still there. | [ ] |
| 31 | MP | **Unpick syncs.** A unpicks a line: gone for A, and for B after A drops it. Server log has no `nothing to unpick`. | [ ] |
| 32 | SP | **Unpick tools.** Remove the needle. With only scissors, then only a razor, then only a kitchen knife, then only an awl: Unpick works, and its tooltip says `Using: <tool>`. With only a butter knife (dull) or nothing: Unpick entries greyed out, `Needs a needle, scissors, a razor, a knife or an awl.` Embroider options still need the needle. | [ ] |
| 33 | SP | **Sandbox labels.** Sandbox page shows `Personalization slots` and `Personalization length (characters)`, with tooltips covering carving and embroidery. | [ ] |

## Results

| Build | Date | Pass / fail | Notes |
|---|---|---|---|
| | | | |

## Known limits

- Carvings are text only; nothing changes on the item's icon or 3D model.
- A scratched-out carving keeps its slot for good. Raise Carvings per item if that's too strict.
- Restore Original Name uses the script's display name, so generated names (e.g. cooked food) come back as the base
  name.
- Carving checks the item's class and display category. Odd items in an allowed category can be carved; add the
  category to `EXCLUDED_CATEGORIES` if that matters. Soft goods (rags, sheets, towels, pillows, plushies) take
  embroidery instead.
- Embroidery covers clothing, `FabricType` items, bags, sleeping bags, curtains and the `SOFT_TYPES` list. A soft item
  outside those (from another mod, say) counts as a hard good and gets the carving options instead.
- Worn items can't be embroidered: take them off first.
