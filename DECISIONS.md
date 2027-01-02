# Decisions

Why Item Personalization is the way it is: the reason, what was rejected, and who decided. What the mod does is in the
README. Decisions that apply to every Fungusfriend mod (licensing, layout, testing) are in
[pz-tools `DECISIONS.md`](https://github.com/Fungusfriend/pz-tools/blob/main/DECISIONS.md).

One entry per decision. Add new entries at the end. When a decision changes, add a new entry and mark the old one
superseded rather than editing it. "By" is "Fungusfriend" for Fungusfriend's own instructions. Entries up to
2026-12-08 were backfilled from a review of the work sessions; where the review gave no date, the range of possible
dates is shown.

A superseded entry gets a strikethrough on its heading and, as its first line, a **Status:** line saying when and by
what it was superseded, with a link. Don't otherwise change the heading: GitHub builds the anchor from the heading
text, so an emoji or added word would break links to the entry.

```markdown

### ~~Old decision~~

- **Status:** ❌ Superseded 2026-12-08 by [New decision](#new-decision).
- **Date:** ...
```

---

### ~~Rename and carve~~

- **Status:** ❌ Superseded 2026-12-10 by [Carving becomes etching](#carving-becomes-etching).
- **Date:** 2026-12-07
- **Decision:** Players can rename any item, and carve onto items either as an image description ("Engraved with …") or
  as text ("Engraving: …").
- **Reason:** This enables creative use of items and personalization of items.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Only hard goods can be carved

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Carving is limited to hard goods.
- **Reason:** Realism.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Carving tools

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Sharp knives, awls and screwdrivers, chisels, and dull knives can carve.
- **Reason:** RP features should be highly accessible, and all of these make at least some sense.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Three carvings per item

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** An item holds up to 3 carvings. A carving can be scratched out, but it keeps its slot.
- **Reason:** Many carvings would make an item's tooltip too long, and it may be unrealistic for small items to have
  many carvings.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Carving is a timed action with XP

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Carving is a timed action and gives Carving XP.
- **Reason:** Realistic, fun, and rewarding. Carving sometimes uses resources, so it should carry rewards.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Carving can cost condition

- **Status:** Partly superseded 2026-12-27 by
  [Etching wears things as crafting does](#etching-wears-things-as-crafting-does): a dull tool isn't riskier for being
  dull. The rest stands.
- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Carving can lower the item's condition. Carving and Maintenance skill lower the chance. A dull knife is
  slower and riskier.
- **Reason:** Realistic, and it rewards skilled carvers.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Sandbox options control the details

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Sandbox options control the details of carving.
- **Reason:** Server owners and single player players may wish to tweak things.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Embroidery with needle and thread

- **Date:** 2026-12-10
- **Decision:** Alongside carving, players can embroider text or images onto an item with a needle and thread.
- **Reason:** Another realistic way to customize items.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### ~~Embroidery on all clothing, fabric, and soft goods~~

- **Status:** ❌ Superseded 2026-12-10 by [Items with hard and soft parts take etching and embroidery](#items-with-hard-and-soft-parts-take-etching-and-embroidery).
- **Date:** 2026-12-10
- **Decision:** Every clothing item, fabric items, and soft goods can be embroidered.
- **Reason:** Most clothing items, including hard hats, have at least some soft parts (such as the strap), so they can
  realistically be embroidered.
- **Rejected:** Only items with a vanilla FabricType (excludes shoes and hard hats); FabricType items plus a list of
  soft goods without all clothing; all clothing and bags only.
- **By:** Fungusfriend, answering Claude's question

### One thread per embroidery

- **Date:** 2026-12-10
- **Decision:** Each embroidery uses one use of thread.
- **Reason:** This keeps things simple and avoids situations where a long embroidery is rejected because the player
  doesn't have enough thread.
- **Rejected:** Thread use scaling with text length; no thread used.
- **By:** Fungusfriend, answering Claude's question

### Unpicking removes embroidery and frees its slot

- **Date:** 2026-12-10
- **Decision:** Embroidery can be unpicked; the line is removed and its slot freed. Embroideries share the 3-per-item
  limit.
- **Reason:** Realistic and convenient mod behavior.
- **Rejected:** Unpicking that leaves a mark and keeps the slot (like Scratch Out); no removal.
- **By:** Fungusfriend, answering Claude's question

### Embroidery wording, Tailoring XP, no condition loss

- **Status:** Partly superseded 2026-12-27 by [One option per marking type](#one-option-per-marking-type): no
  more "Embroidery: …" lines. The rest stands.
- **Date:** 2026-12-10
- **Decision:** Tooltip lines read "Embroidered with …" and "Embroidery: …". Embroidery gives Tailoring XP, and
  Tailoring speeds it up. It never costs the item condition.
- **Reason:** Consistent with Carving. Patching never wears the needle anyway, and many soft goods don't have a
  meaningful condition. The only way condition could apply to clothing is via holes, and embroideries don't apply
  to specific clothing parts, so there's no realistic way to choose where a hole would be.
- **Rejected:** The same with a small chance of condition loss, lowered by Tailoring.
- **By:** Fungusfriend, answering Claude's question

### Unpicking with knives, scissors, and the like

- **Date:** 2026-12-10
- **Decision:** Besides a sewing needle, scissors, razors, sharp knives, and awls can unpick embroidery. Embroidering
  still needs a needle.
- **Reason:** Makes the actions accessible and realistic.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### No Clothing/Armor Workshop tag

- **Date:** 2026-12-10
- **Decision:** The Workshop page doesn't use the `Clothing/Armor` tag.
- **Reason:** That tag implies the mod adds or changes the way clothing or armor works, which this mod doesn't. The
  focus is on personalization of items.
- **Rejected:** Tagging `Clothing/Armor` because embroidery applies to clothing.
- **By:** Fungusfriend

### Personalization slots and length

- **Status:** Partly superseded 2026-12-25 by [Slots scale with item size](#slots-scale-with-item-size): the limit is no
  longer one number in a "Personalization slots" option. The rest stands.
- **Date:** 2026-12-10
- **Decision:** The shared per-item limit is the sandbox option "Personalization slots", and the text limit is
  "Personalization length", covering carving and embroidery. Their internal names follow
  (`PersonalizationSlots`, `PersonalizationLength`).
- **Reason:** More personalization types may be added. The internal names could change without migrating settings
  because the mod isn't published yet, so no server has them customized.
- **Rejected:** "Carvings or embroideries per item" and "Carving and embroidery length"; keeping the old internal
  names `MaxCarvings` and `MaxEngravingLength`.
- **By:** Fungusfriend

### Carving becomes etching

- **Status:** Partly superseded 2026-12-27 by [One option per marking type](#one-option-per-marking-type): no
  more "Etching: …" lines. The rest stands.
- **Date:** 2026-12-10
- **Decision:** Carving is renamed etching in every form (Carve → Etch, Carving → Etching, carved → etched). Tooltip
  lines read "Etched with …" and "Etching: …". XP still goes to vanilla's Carving skill.
- **Reason:** The action "Carve" could be confusing, because in vanilla it refers to crafting actions. Etching is
  clearer.
- **Rejected:** Keeping the tooltip lines "Engraved with …" and "Engraving: …".
- **By:** Fungusfriend, answering Claude's question

### Items with hard and soft parts take etching and embroidery

- **Status:** Partly superseded 2027-01-01 by
  [Vanilla items without a hard part aren't etched](#vanilla-items-without-a-hard-part-arent-etched): shoes are scored. The rest
  stands.
- **Date:** 2026-12-10
- **Decision:** An item can be both etched and embroidered when it fits both: clothing without a vanilla FabricType
  (shoes, hard hats, helmets, belts). Jewelry, watches, and glasses have no soft part and take etching only.
- **Reason:** Realism and accessibility. Players may want to do one, the other, or both where appropriate.
- **Rejected:** The same rule with jewelry, watches, and glasses taking both; only hats and shoes taking both.
- **By:** Fungusfriend, answering Claude's question

### Painting

- **Date:** 2026-12-10
- **Decision:** Players can paint images or text onto items. It needs paint and uses 1 use per marking. Players can
  paint with their fingers, which takes longer and dirties their hands; a brush or similar is quicker and keeps them
  clean. The painted line shows in the paint's color.
- **Reason:** Fun and accessible.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Paint cans, spray paint, and markers

- **Date:** 2026-12-10
- **Decision:** Paint cans, spray paint, and the colored markers all count as paint.
- **Reason:** Maximum accessibility and usability. Spray paint is iffy because it has no color in vanilla, but it's
  fun, so we roll with it.
- **Rejected:** Paint cans only; paint cans and spray paint.
- **By:** Fungusfriend, answering Claude's question

### Paint Over, Scrub Off, and Scratch Out for paintings

- **Status:** Partly superseded 2026-12-25 by [Scrub Off needs gasoline](#scrub-off-needs-gasoline): no longer water. The rest stands.
- **Date:** 2026-12-10
- **Decision:** Paint Over keeps the slot, costs 1 paint, and the line becomes "A painted-over marking." Scrub Off
  frees the slot and needs a scrubbing item and water. Paintings can also be scratched out if the item can be etched.
- **Reason:** Maximum accessibility and usability. All realistic.
- **Rejected:** Only Paint Over; only Scrub Off; no removal.
- **By:** Fungusfriend, answering Claude's question

### Grey band behind black paint

- **Date:** 2026-12-10
- **Decision:** A painted line too dark to read on the tooltip (black paint, black marker, uncolored spray paint) gets
  a grey background band behind it. The text keeps the exact paint color.
- **Reason:** Black text might be impossible to read against the tooltip's dark background.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Rename follows vanilla's write lock

- **Date:** 2026-12-10
- **Decision:** Rename and Restore Original Name are greyed out, with a "Locked." tooltip, on literature someone else
  locked: a journal locked by another player, or a written blank ID card (vanilla locks it for everyone). The player
  who locked it and admins can still use them, as in vanilla's journal and Project Writing.
- **Reason:** The mod would otherwise work around vanilla's locking mechanism, which is unintended. Found in the
  compatibility check against Project Writing: Rename skipped the lock that vanilla and Project Writing respect.
- **Rejected:** Hiding the options.
- **By:** Fungusfriend, answering Claude's question

### Restore Original Name only for items with a name

- **Date:** 2026-12-10
- **Decision:** Restore Original Name isn't offered for items with no `DisplayName` and no `ItemName` translation.
- **Reason:** Restoring such an item would set its name to the raw full type (e.g. Project Writing's annotated maps).
  Raw types look like debug code and shouldn't be displayed to players.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Scoring

- **Date:** 2026-12-10
- **Decision:** A new marking, scoring: the same as etching, for softer materials that can't be etched.
- **Reason:** It doesn't make sense to etch soft materials the same way hard materials are etched. Scoring has
  different mechanics as well as different labeling.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Scoring materials

- **Date:** 2026-12-10
- **Decision:** Unfired clay (clay and unfired pottery), dough, paper (literature and maps), and leather (leather clothing,
  hides, and tanned leather) take scoring. Unfired clay switches from etching to scoring.
- **Reason:** Realism.
- **Rejected:** None recorded (all four offered materials were chosen).
- **By:** Fungusfriend, answering Claude's question

### Wood stays with etching

- **Date:** 2026-12-10
- **Decision:** Wooden items keep etching and don't take scoring.
- **Reason:** Build 42 items have no material field, so scoring wood would need a hand-made list of wooden items that
  misses some vanilla and all modded items (the recommendation in Claude's question, accepted).
- **Rejected:** Wood takes both etching and scoring; scoring replaces etching for listed wooden items.
- **By:** Fungusfriend, answering Claude's question

### Scoring XP by material

- **Date:** 2026-12-10
- **Decision:** Scoring gives XP in the material's skill: Pottery for clay, Cooking for dough, Carving for paper,
  Tailoring for leather.
- **Reason:** Realism and fun. Materials related to one's craft would naturally be easier to work with, and working
  with a given material should count as skill experience.
- **Rejected:** Carving for every material, like etching.
- **By:** Fungusfriend, answering Claude's question

### Markings survive kiln firing

- **Date:** 2026-12-10
- **Decision:** Markings on unfired pottery carry over to the fired piece when it's fired in a kiln.
- **Reason:** Realism. Markings are made more permanent this way. Fired pottery is not soft and can't be scored.
- **Rejected:** Accepting the loss and documenting it as a known limit.
- **By:** Fungusfriend, answering Claude's question

### Hides and tanned leather are scored, not etched

- **Date:** 2026-12-10
- **Decision:** Hides and tanned leather (the `LEATHER_*` tags) take scoring only; they no longer take etching.
- **Reason:** Makes more sense and is simpler.
- **Rejected:** Keeping etching on them alongside scoring.
- **By:** Fungusfriend, answering Claude's question

### Paper can be painted

- **Date:** 2026-12-10
- **Decision:** Books, papers, and maps take painting (and markers) as well as scoring. Dough still can't be painted.
- **Reason:** Players may want to customize journals, notebooks, etc or paint on pieces of paper. They were left out
  earlier because painting followed etching and embroidery, and paper takes neither.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Corpses stay unpaintable

- **Date:** 2026-12-10
- **Decision:** Corpses can't be painted.
- **Reason:** A carried human corpse is rebuilt from a snapshot of the body taken when it was picked up, so paint
  added while carrying it would vanish when it's put down, and a corpse on the ground shows no tooltip. Making it work
  needs hooks on dropping and a new way to show markings on world objects.
- **Rejected:** Painting carried corpses anyway (markings lost on drop).
- **By:** Claude, at Fungusfriend's request ("Add that if it's feasible")

### Scoring wears nothing

- **Date:** 2026-12-10
- **Decision:** Scoring never costs condition: neither the scored item nor the tool.
- **Reason:** Scoring only applies to soft material, so the tool shouldn't wear.
- **Rejected:** The tool rolling the etching condition loss chance.
- **By:** Fungusfriend

### Markings survive items being used up

- **Date:** 2026-12-10
- **Decision:** Markings carry over when an item is used up and turns into another: towels and dish cloths turning wet,
  and containers that empty (paint cans, buckets, crucibles, sacks). Crafting other than kiln firing still loses them.
- **Reason:** Necessary for consistency and realism. Claude's estimate put this narrow version well below carrying
  markings through crafting, where it's unclear which output should get which input's markings.
- **Rejected:** Carrying markings through crafting as well; accepting the loss.
- **By:** Fungusfriend, answering Claude's question

### Carry markings with vanilla's condition copy

- **Date:** 2026-12-10
- **Decision:** The markings' mod data key starts with `condition:`, so vanilla's own copy (`copyConditionModData`) moves
  them to the new item. That covers every used-up item, not only the list in the entry above.
- **Reason:** Vanilla runs this copy on every use-up swap, also when crafting uses up a drainable, and needs no hook.
  Every vanilla swap of a markable item is the same object in a new state, so the wider coverage only adds right
  cases (gardening sprays, rags, leather, and denim strips). Vanilla reads only its own `condition:<item type>` keys.
- **Rejected:** Wrapping each action that uses these items up (many paths, some in Java, and still misses some).
- **By:** Claude

### ~~Markings survive drying while carried~~

- **Status:** ❌ Superseded 2026-12-11 by [Markings survive drying anywhere](#markings-survive-drying-anywhere).
- **Date:** 2026-12-10
- **Decision:** Every game minute, in single player and on the server, carried items are scanned: a marked wet towel or
  dish cloth that dried into a new item has its markings copied over, and each marked item is synced once in
  multiplayer.
- **Reason:** Drying makes a fresh item in Java with no Lua hook. The scan covers the usual case, a towel drying in the
  player's inventory; towels drying in a dryer, on the floor, or in a container still lose their markings.
- **Rejected:** Accepting the loss and documenting it.
- **By:** Fungusfriend, answering Claude's question

### Sacks and dish cloths take embroidery

- **Date:** 2026-12-10
- **Decision:** Sacks (sandbags, gravel, dirt, clay, feed, compost, and grass bags, and the empty sack) and dish cloths
  are soft goods: embroidery and painting, no etching.
- **Reason:** They counted as hard goods because their display categories (Material, Container, Gardening, Household)
  don't mark them as soft.
- **Rejected:** None recorded.
- **By:** Claude

### Costume ears, tails, plush toys, and bug items are markable

- **Date:** 2026-12-10
- **Decision:** The `Ears`, `Tail`, `Eye`, and `Bug` display categories are no longer excluded. Bunny and furry ears,
  tails, the Plumpabug, and Eye of Cthulhu plushes take embroidery; the bug keyring and insect specimen cases take
  etching. Wounds, zombie damage, worn bandages, stubble, and makeup stay excluded.
- **Reason:** Those four categories hold real loot, not body parts, and were excluded by mistake.
- **Rejected:** None recorded.
- **By:** Claude

### Renamed to Item Personalization

- **Date:** 2026-12-10
- **Decision:** The mod is renamed from RP Item Manipulation to Item Personalization, everywhere: the GitHub repo
  (`item-personalization`), mod ID `ItemPersonalization`, Workshop and in-game title, Lua global and file names, the
  `IPers` prefix for translation keys and the local alias, the sandbox namespace, and the mod data key
  (`condition:ItemPersonalization_Marks`). Entries above keep the old names.
- **Reason:** The new name is a more precise description of the mod's intended purpose. Roleplay is its main intent,
  but that's not the only reason to use it, so the 'RP' part of the name was dropped. Done before the first Workshop
  upload, so the mod ID and mod data key change breaks no saves but my own test saves.
- **Rejected:** Renaming only the visible names; renaming only the repo and docs; keeping "RP" in the title.
- **By:** Fungusfriend, answering Claude's question

### Markings survive drying anywhere

- **Date:** 2026-12-11
- **Decision:** A marked wet towel or dish cloth that leaves the carried inventories keeps its markings when it dries on
  the floor, in a container, a dryer, or a vehicle. The minute scan follows the item while it's loaded, and a list in
  global mod data (item ID, square, the dry towels already there) finds it again after a save and reload, a server
  restart, or an unloaded area.
- **Reason:** Towels left to dry on the floor or in a dryer often sit through a save and quit or a server restart, so
  following the item only while it's loaded isn't enough.
- **Rejected:** Following the item only while it's loaded, with no saved list; scanning containers near players every
  minute.
- **By:** Fungusfriend, answering Claude's question

### Restore markings even when the dried towel is ambiguous

- **Date:** 2026-12-11
- **Decision:** When two marked towels of one type dry in the same spot in the same game minute, or an unmarked dry
  towel of that type is put there in that minute, markings are restored anyway, even though they may land on the wrong
  towel.
- **Reason:** Players won't notice if the markings are swapped to a different towel. Towels are indistinguishable from
  each other aside from their markings. If another mod makes towels distinguishable, this won't be true.
- **Rejected:** Skipping the restore when the match is ambiguous.
- **By:** Fungusfriend, answering Claude's question

### ~~Clay tool scores clay and dough only~~

- **Status:** ❌ Superseded 2027-01-01 by
  [The clay tool scores every scorable material](#the-clay-tool-scores-every-scorable-material).
- **Date:** 2026-12-15
- **Decision:** The clay tool scores, and scratches out scorings on, clay (`Base.Clay`, unfired pottery and other mods'
  types scored as clay) and dough, not paper or leather. Those take only the etching tools. Scoring tools beyond the
  etching tools are listed per material (`SCORING_TOOL_TAGS`).
- **Reason:** Clay tools are dull and wouldn't work well on paper or leather.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Screwdrivers are dull tools

- **Status:** Partly superseded 2026-12-27 by
  [Etching wears things as crafting does](#etching-wears-things-as-crafting-does): the wear chance goes by the
  tool's own resilience, not doubled. The rest stands.
- **Date:** 2026-12-15
- **Decision:** Screwdrivers still etch and score, but count as dull (like a dull knife) instead of sharp: half again
  as long, double the etching wear chance, and a sharp tool is picked over one.
- **Reason:** Screwdrivers are dull by design.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Leather strips are scored

- **Date:** 2026-12-15
- **Decision:** Any item that isn't clothing and has `FabricType` Leather is leather, like leather clothing: it's
  scored and keeps embroidery (in vanilla, leather strips). `LEATHER_TYPES` lists leather without a `FabricType`,
  starting with `Base.LeatherStripsDirty`.
- **Reason:** The fabric check covers other mods' leather items that have a fabric type without naming them, and
  `LEATHER_TYPES` keeps vanilla types out of `SCORING_TYPES`, the table for other mods.
- **Rejected:** A `^Base%.LeatherStrips` pattern (it also catches the bundles); adding the types to `SCORING_TYPES`.
- **By:** Fungusfriend, accepting Claude's recommendation

### Dirty and sterilized strips and rags take what clean ones take

- **Date:** 2026-12-15
- **Decision:** Dirty leather and denim strips, dirty rags, and sterilized rags have no `FabricType`, so they were
  etched as hard goods. They're listed in `SOFT_TYPES` and take embroidery like the clean ones; dirty leather strips
  are scored too (`LEATHER_TYPES`).
- **Reason:** An item's dirtiness doesn't affect its material.
- **Rejected:** None recorded.
- **By:** Fungusfriend; listing dirty leather strips in `SOFT_TYPES` too, so they keep embroidery like clean ones, by
  Claude

### Bundles are never markable

- **Date:** 2026-12-15
- **Decision:** Bundles of items can't be etched, scored, embroidered, or painted, whatever other rule matches, even
  `SCORING_TYPES`. A bundle is a type ending in `Bundle`, `Stack`, or `Stacks` and a number (`BUNDLE_PATTERNS`): strip,
  rag, twig, and sheet rope bundles, rope and wire stacks, log stacks, firewood, and money.
- **Reason:** Marking a whole clump of items at a time doesn't make sense.
- **Rejected:** None recorded.
- **By:** Fungusfriend; the type patterns by Claude

### Markings survive washing

- **Date:** 2026-12-15
- **Decision:** Markings on a dirty strip or rag move to the clean one it turns into when it's washed, by hand
  (`Wash.lua` wraps `ISWashClothing:complete` and `sendAddItemToContainer`) or in a washing machine (the drying scan,
  which now follows `ItemAfterCleaning` as well as `ItemWhenDry`).
- **Reason:** Washing an item shouldn't realistically remove its markings.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Bandages are treated like rags

- **Date:** 2026-12-15
- **Decision:** Gauze bandages (`Base.Bandage`, `Base.BandageDirty`, `Base.AlcoholBandage`) have no `FabricType`, so
  they were etched as hard goods. They're listed in `SOFT_TYPES` and take embroidery, like rags, and their markings
  survive washing.
- **Reason:** Bandages are made of similar material to rags as far as marking methods are concerned.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Adhesive bandages are never markable

- **Date:** 2026-12-15
- **Decision:** Adhesive bandages (`Base.Bandaid`) can't be etched, scored, embroidered, or painted, whatever other rule
  matches (`UNMARKABLE_TYPES`, checked with bundles by `isUnmarkable`).
- **Reason:** They aren't hard, so etching doesn't make sense. Embroidery could technically work, since the material
  is thin enough to poke a needle through, but it might compromise the bandage's effectiveness, which is already low.
  And they're a temporary item.
- **Rejected:** Etching (they were hard goods before); embroidery.
- **By:** Fungusfriend

### Placeable items and traps are never markable

- **Status:** Partly superseded 2026-12-26 by
  [Plastic and rubber are scored, bone is etched](#plastic-and-rubber-are-scored-bone-is-etched): walkie-talkies can be
  marked; and by [Radios and TVs keep their names and markings](#radios-and-tvs-keep-their-names-and-markings): so can
  radios and TVs. The rest stands.
- **Date:** 2026-12-15
- **Decision:** Placeable items (the `Moveable` class, `Radio` included, with a world sprite: furniture, appliances,
  curtains, TVs, radios, walkie-talkies, placed tents, unpacked sleeping bags, hide rugs) and animal traps can't be
  etched, scored, embroidered, or painted (`isPlaceable`, `UNMARKABLE_TYPES`).
- **Reason:** Placing and picking these up loses their markings (traps, TVs, and other non-thumpable objects) or hides
  them in nested mod data (solid furniture), and nothing shows markings on a placed object. Doing furniture right
  needs a way to show markings on placed items; it may come in a future update, with crafting that merges markings
  from the items crafted together.
- **Rejected:** Carrying markings through placing and picking up (wrapping moveable pickup, trap placement and removal,
  and tent packing); carrying them for furniture and TVs only and leaving traps and packed tents unmarkable.
- **By:** Fungusfriend, answering Claude's question

### Items used or moved through crafting are never markable

- **Status:** Partly superseded 2026-12-25 by [Candles and lanterns are markable](#candles-and-lanterns-are-markable):
  candles and lanterns take markings; and 2026-12-26 by
  [Seed packets keep their personalizations](#seed-packets-keep-their-personalizations). The rest stands.
- **Date:** 2026-12-15
- **Decision:** Items that have to go through crafting to be used or moved can't be etched, scored, embroidered, or
  painted (`isCraftUsed`): items with a double-click recipe (candles and lanterns, which are lit and put out by
  crafting; boxes, cartons, packs, and seed packets, which are opened by crafting) and packed tents and sleeping bags,
  which are unpacked by crafting (`CRAFT_USE_PATTERNS`). Generators join the placeable items.
- **Reason:** For a release, unexpected behavior should be limited as much as possible. Crafting makes a new item and
  copies no mod data, so these items would frequently lose their markings. Carrying markings through crafting, and
  merging them from items crafted together (such as a handle and a tool head), may come in a future update.
- **Rejected:** Not recorded.
- **By:** Fungusfriend

### Placeable items can't be renamed

- **Date:** 2026-12-15
- **Decision:** Rename and Restore Original Name aren't offered on placeable items (`isRenamable`).
- **Reason:** Placing one and picking it up gives a fresh item with its default name, so the name would be lost.
- **Rejected:** Not recorded.
- **By:** Fungusfriend

### ~~Craft-used items can still be renamed~~

- **Status:** ❌ Superseded 2026-12-25 by [Craft-used items: names stay or aren't offered, unless opened](#craft-used-items-names-stay-or-arent-offered-unless-opened)
- **Date:** 2026-12-15
- **Decision:** Items that have to go through crafting to be used or moved (`isCraftUsed`) still offer Rename, though
  lighting, opening, packing, or unpacking them makes a new item with its default name.
- **Reason:** Renaming is free, so the loss is small, and excluding craft-used items would exclude a lot of common
  items.
- **Rejected:** Hiding Rename on craft-used items; vanilla's `InheritName` recipe flag (it copies the input's name even
  when it isn't custom, so outputs would lose their own default names, and Lua can't add it to recipes).
- **By:** Fungusfriend, answering Claude's question

### Placeable items stay unrenamable

- **Status:** Partly superseded 2026-12-26 by
  [Radios and TVs keep their names and markings](#radios-and-tvs-keep-their-names-and-markings): radios and TVs can be
  renamed. The rest stands.
- **Date:** 2026-12-25
- **Decision:** [Placeable items can't be renamed](#placeable-items-cant-be-renamed) stands, after trying the opposite on
  a branch. Most packed sleeping bags have a world sprite, so they count as placeable and can't be renamed either.
- **Reason:** Players should be able to trust that their personalizations stay. Names that are lost as soon as an item is
  placed detract from that, even though renaming costs little.
- **Rejected:** Renaming everything, since renaming is free and allows creative and unorthodox uses of items. It also
  needed a wrapper around vanilla's `ISMoveableSpriteProps:findInInventoryMultiSprite`, which finds sleeping bags, cots,
  and hide rugs to place by their default name, and the game never shows a custom name on ordinary furniture.
- **By:** Fungusfriend

### Craft-used items: names stay or aren't offered, unless opened

- **Status:** Partly superseded 2026-12-25 by [Candles and lanterns are markable](#candles-and-lanterns-are-markable):
  their markings are kept too; and 2026-12-26 by
  [Seed packets keep their personalizations](#seed-packets-keep-their-personalizations). The rest stands.
- **Date:** 2026-12-25
- **Decision:** What happens to a custom name depends on what the craft does:
  - Items that are opened or taken apart (boxes, packs, seed packets, bundles) can still be renamed, and lose the name.
  - Packed tents and sleeping bags can't be renamed (`isPacked`), until there's a good way to keep names through placing
    and picking up.
  - Candles and hurricane lanterns keep their name when lit, put out, or refilled (`carryLightName`). Markings on them
    aren't offered yet.
- **Reason:** Players should be able to trust that their personalizations stay. They'd expect a name to go away when one
  item becomes many, but not when an item only changes state.
- **Rejected:** Not recorded.
- **By:** Fungusfriend

### Renamed light sources show "(Lit)" while lit

- **Date:** 2026-12-25
- **Decision:** A renamed candle or hurricane lantern shows "(Lit)" after its name while it's lit. Putting it out removes
  it, and the Rename box leaves it out.
- **Reason:** Lit and unlit lanterns have the same icon, and only vanilla's default name says "(Lit)", so a renamed one
  gave no sign in the inventory list. This matches vanilla and shows everywhere the name does.
- **Rejected:** A "Lit" line in the tooltip, which only shows on hover; leaving it as it was.
- **By:** Fungusfriend, choosing from Claude's options

### Scrub Off needs gasoline

- **Date:** 2026-12-25
- **Decision:** Scrub Off needs 0.25 L of gasoline instead of water.
- **Reason:** Closer to how the base game treats cleaning: gasoline is its built-in way to remove graffiti. Removal
  should have a real cost, so that markings have permanence.
- **Rejected:** Bleach or cleaning liquid, which vanilla uses for blood and grime, not paint. Vanilla's 1.25 L for
  graffiti wasn't used: 0.25 L was settled on while the fluid was still bleach, and Claude kept it.
- **By:** Fungusfriend

### Crafting carries names and markings

- **Date:** 2026-12-25
- **Decision:** Crafting passes on names and markings, instead of losing them outside kiln firing (as
  [Markings survive items being used up](#markings-survive-items-being-used-up) had it):
  - Items a recipe keeps, and fuel, pass nothing on. Items that only lose uses count as fuel.
  - Markings of used-up items merge onto the product. Heavier items go first, and chance decides ties.
  - An item loses both if it becomes many smaller ones, or one of less than 60% of its encumbrance (configurable).
  - A product that's one of the inputs with a different number of uses, or filled or emptied, keeps that input's.
- **Reason:** It's an important factor for the mod to be considered complete, and a big update would mean testing again,
  so it comes before testing.
- **Rejected:** Not recorded.
- **By:** Fungusfriend

### Details of the crafting rules

- **Date:** 2026-12-25
- **Decision:** Where the rules left room:
  - The size threshold compares the product with each used-up item, not with all of them together.
  - With several products, the markings go to the heaviest one, or one to one if the counts match.
  - A name passes on only from one item to one item. Merged items don't name the product.
  - Products that can't be marked, such as bundles, get no markings from merging either.
- **Reason:** Per item, a small part can still mark a product that a large part is too big for. Bundles lose markings
  when they're taken apart anyway.
- **Rejected:** Not recorded.
- **By:** Claude

### Sacks and pots keep their markings, filled and emptied

- **Date:** 2026-12-25
- **Decision:** Sacks and buckets keep their markings when filled and emptied, and a renamed one shows its contents:
  "Black Hole of Dirt", "Old Pail of Concrete". The items evolved recipes start with keep and show their markings
  through the whole recipe and after.
- **Reason:** Same as for [Crafting carries names and markings](#crafting-carries-names-and-markings).
- **Rejected:** Not recorded.
- **By:** Fungusfriend. Claude added that crucibles, gardening spray cans, bowls of brain tan, and pipes show their
  contents like sacks, and that a dish keeps vanilla's name while the pot's own waits until it's empty.

### Thin items are never markable

- **Date:** 2026-12-25
- **Decision:** Thread, twine, and fishing line can't be marked. Claude added string, yarn, sinew, and wire (barbed and
  electrical too).
- **Reason:** They're too thin.
- **Rejected:** Not recorded.
- **By:** Fungusfriend

### Tiny items are never markable

- **Date:** 2026-12-25
- **Decision:** Nails, screws, paper clips, seeds, fishing hooks, needles, gold and silver scrap, golf tees, cut gems,
  and single cigarettes and cigarillos can't be marked. Ammo isn't on the list, but took no markings before this
  either. It's a list of types and tags, not a weight limit.
- **Reason:** They're too small for markings to make sense. Keys, coins, and business cards weigh as little, but players
  would want to mark them.
- **Rejected:** A weight limit.
- **By:** Fungusfriend; the list was Claude's proposal. Claude added suture needles.

### Ammo stays unmarkable

- **Date:** 2026-12-25
- **Decision:** Loose rounds can't be marked.
- **Reason:** Loading a round deletes it and adds 1 to a count, and unloading makes a new one, so a marking would be
  lost. Keeping it would mean tracking each round's place in every magazine and gun, and hooking about eight vanilla
  actions. The game would still pick which round to load.
- **Rejected:** Tracking marked rounds.
- **By:** Fungusfriend

### Magazines are markable, and keep it all in a gun

- **Date:** 2026-12-25
- **Decision:** Gun magazines can be marked, though the game puts them in the same category as loose rounds. A
  magazine's custom name and markings wait in the gun's mod data and go to the magazine that's ejected.
- **Reason:** The game deletes an inserted magazine and makes a new one, so a renamed one lost its name.
- **Rejected:** Not recorded.
- **By:** Fungusfriend

### Slots scale with item size

- **Status:** Partly superseded 2027-01-01 by [Each part has its own slots](#each-part-has-its-own-slots): items made of
  parts. The rest stands.
- **Date:** 2026-12-25
- **Decision:** Items under 0.3 encumbrance hold the number in "Minimum personalization slots" (1 by default). From 0.3,
  1, and 4 encumbrance they hold one more each. With "Scale personalization slots by item size" off, every item holds
  the minimum. Text length doesn't scale.
- **Reason:** Larger items naturally have more space for markings. Weight is the only size the game gives. Rejected
  scaling text length because it would be hard for players to predict, and a long description isn't necessarily a larger
  marking - it might just be more detailed.
- **Rejected:** Scaling text length too; an option for a normal-sized item's slots, with the other sizes as shares
  of it.
- **By:** Fungusfriend; the tiers' weights were Claude's proposal. Claude added that an item over
  its limit keeps its markings, and that a merge's limit is the product's.

### Candles and lanterns are markable

- **Date:** 2026-12-25
- **Decision:** Candles and hurricane lanterns can be etched and painted, and keep their markings when lit, put out,
  refilled, dropped, or moved. Boxes of candles stay unmarkable.
- **Reason:** Now that their crafting process is handled, their markings can be kept.
- **Rejected:** Not recorded.
- **By:** Fungusfriend

### Spray paint has the can's own color

- **Date:** 2026-12-25
- **Decision:** Spray paint writes in the color of its can, which vanilla picks at random when it makes the can.
- **Reason:** Vanilla cans do have a color, which wasn't known when
  [spray paint became a paint](#paint-cans-spray-paint-and-markers).
- **Rejected:** Letting players pick any color, which was built and removed before release.
- **By:** Fungusfriend; the can's icon in the paint menus, to tell cans apart, was Claude's addition.

### Admins can add and remove any marking

- **Date:** 2026-12-25
- **Decision:** An Admin submenu adds any marking to any item, and removes markings for good, without tools, materials,
  slots, or sandbox options. It's for roles with the `EditItem` capability on a server, and for debug mode, like
  vanilla's Edit Item. The text limit still applies.
- **Reason:** This feature will be helpful for admins wishing to set up items conveniently. Claude followed Edit Item's
  rule because it already lets the same people change an item freely, and made a separate submenu so that admins can
  still play by the normal rules.
- **Rejected:** Not recorded.
- **By:** Fungusfriend; the submenu, who counts as an admin, and the text limit were Claude's choice.

### Paint can't be scrubbed off delicate items

- **Date:** 2026-12-25
- **Decision:** Scrub Off is greyed out on items that gasoline and scrubbing would ruin (`isDelicate`): paper, unfired
  clay, other paper goods such as money and gifts, candles, and soap. Paint Over and Scratch Out still work.
- **Reason:** Pouring gasoline on such an item and scrubbing it would ruin it.
- **Rejected:** Not recorded.
- **By:** Fungusfriend; the items beyond paper and unfired clay were Claude's choice.

### A whole stack can be renamed at once

- **Date:** 2026-12-25
- **Decision:** Rename Stack renames all selected items that have the same type and name, and Restore Original Names
  puts them all back. Rename still changes one item.
- **Reason:** Convenience.
- **Rejected:** Not recorded.
- **By:** Fungusfriend; restoring a whole stack was Claude's addition.

### Cooked food keeps vanilla's name

- **Date:** 2026-12-25
- **Decision:** A named pot, pan, mug, or bowl keeps showing vanilla's name for the dish while there's food in it, and
  its own name comes back once it's empty. Sacks and buckets still show theirs with the contents ("Black Hole of Dirt").
- **Reason:** Players may think the name is lost the first time, but cooking in a pot is common, so they'll see it come
  back and learn quickly. They'll accept that evolved recipes work differently from sacks and buckets.
- **Rejected:** Adding the contents to the container's name, as for sacks: "Greg's Dish of Stew", or with the full name
  of the dish.
- **By:** Fungusfriend, following Claude's recommendation

### Marking needs light

- **Date:** 2026-12-26
- **Decision:** Adding and removing markings is blocked when it's too dark to read, by vanilla's own check. Renaming
  still works in the dark, and so do the Admin options.
- **Reason:** Vanilla restricts reading and writing in the dark, so marking follows the same rule.
- **Rejected:** Not recorded.
- **By:** Fungusfriend; leaving the Admin options out was Claude's choice, since they bypass the usual requirements.

### Seed packets keep their personalizations

- **Date:** 2026-12-26
- **Decision:** A seed packet keeps its name and markings when it's opened and when it's filled again, and full packets
  can be marked, as empty ones already could (`isSeedPacket`).
- **Reason:** A packet doesn't turn into seeds when it's opened. It turns into an empty packet, and the seeds come with
  it, so it isn't one item becoming many.
- **Rejected:** Not recorded.
- **By:** Fungusfriend, correcting how the mod treated packets; making full ones markable was Claude's conclusion.

### Renamed empty seed packets show "(Empty)"

- **Date:** 2026-12-26
- **Decision:** A renamed seed packet shows "(Empty)" after its name while it's empty. Filling it removes it.
- **Reason:** Full and empty packets have the same icon, and only vanilla's default name says "Empty", so a renamed one
  would look the same either way.
- **Rejected:** Showing only the player's name, which is shorter.
- **By:** Fungusfriend, following Claude's recommendation

### Files scratch markings out

- **Date:** 2026-12-26
- **Decision:** Files (vanilla's `File` tag: the file and the small file set) can scratch out etchings, scorings, and
  paintings, but can't etch or score (`SCRATCH_TOOL_TAGS`). They count as sharp, so they're as fast as a knife.
- **Reason:** One could feasibly file down an etching.
- **Rejected:** Not recorded.
- **By:** Fungusfriend; counting files as sharp was Claude's choice.

### Metalworking punches etch and score

- **Date:** 2026-12-26
- **Decision:** The metalworking punch counts as a sharp tool. Ice picks and sharp flint flakes already did, by
  vanilla's `Awl` and `SharpKnife` tags.
- **Reason:** It's a sensible tool for etching.
- **Rejected:** Not recorded.
- **By:** Fungusfriend; counting it as sharp was Claude's choice.

### Plastic and rubber are scored, bone is etched

- **Status:** Partly superseded 2026-12-26 by
  [Radios and TVs keep their names and markings](#radios-and-tvs-keep-their-names-and-markings): walkie-talkies can be
  renamed. The rest stands.
- **Date:** 2026-12-26
- **Decision:** Plastic and rubber items, such as bleach bottles, gas cans, and walkie-talkies, are scored instead of
  etched, and train Carving. Large animal bones, skulls, tusks, jawbones, and bone clubs can be etched and painted.
  Walkie-talkies are placeable, so their markings are carried through placing and picking up (`Radios.lua`). They still
  can't be renamed.
- **Reason:** This matches the mod's definitions for what etching and scoring are. Carrying the markings follows from
  [Placeable items stay unrenamable](#placeable-items-stay-unrenamable): players should be able to trust that their
  personalizations stay.
- **Rejected:** Not recorded.
- **By:** Fungusfriend. Claude chose the lists of items (hard hats, plastic helmets, flashlights, and tires among them),
  Carving as the skill, and leaving out bone pieces, teeth, and thin plastic.

### Radios and TVs keep their names and markings

- **Date:** 2026-12-26
- **Decision:** Radios, walkie-talkies, ham radios, and TVs can be marked and renamed, though they're placeable. Their
  names and markings are carried through placing and picking up (`Radios.lua`). Radios and newer TVs are scored as
  plastic; ham radios and the antique TV are etched. All other placeable items stay blocked.
- **Reason:** New code made walkies keep their personalizations, and it turned out the same could be applied to more
  items (Radios and TVs), so now they do too.
- **Rejected:** Not recorded.
- **By:** Fungusfriend; which ones are scored and which are etched was Claude's choice.

### The Rename box starts with the plain name

- **Date:** 2026-12-26
- **Decision:** The Rename box leaves out what the game adds to a name, such as "(On)" or "(Worn)", for every item. A
  typed "(On)" is taken off a radio's name, as "(Lit)" is off a lantern's.
- **Reason:** The added text became part of the name, so an item could show "(On) (On)", or "(On)" while off.
- **Rejected:** Not recorded.
- **By:** Fungusfriend, on Claude's proposal

### Which radio is placed is left to vanilla

- **Date:** 2026-12-26
- **Decision:** Of several radios that look the same, vanilla may place or rotate another one than the one picked. The
  fix goes in Reishi Balm, for all single-tile furniture. This mod doesn't require Reishi Balm, and lists it as a known
  limit.
- **Reason:** It's a vanilla bug that has nothing to do with markings. Names and markings stay on their own radio
  without the fix.
- **Rejected:** Fixing it here, for radios and TVs only (built, but never committed); requiring Reishi Balm.
- **By:** Fungusfriend, who raised moving it; not requiring it was Claude's proposal.

### Metal items can be welded

- **Status:** Partly superseded 2026-12-27 by
  [Ten skill levels in total prevent condition loss](#ten-skill-levels-in-total-prevent-condition-loss): Maintenance
  lowers the damage chance, too. The rest stands.
- **Date:** 2026-12-26
- **Decision:** Welding is a marking type of its own. A weld takes one use of a welding torch and one of welding rods.
  It can't be scratched out: only welding removes it, which takes one use of the torch and will likely damage the item
  without a high Welding skill. Both need a welder mask, as vanilla's welding does.
- **Reason:** Welders now have a way to add markings that can't easily be removed.
- **Rejected:** Not recorded.
- **By:** Fungusfriend. Claude chose which items count (vanilla's `hasMetal` among the etchable ones, minus a list),
  that a removed weld frees its slot, the 90% chance of losing 1 condition (10% less of it per Welding level), the XP
  and times, and that a carried mask is put on first.

### Filled tanks and items holding flammable liquids can't be welded

- **Status:** Partly superseded 2026-12-29 by
  [Options a marking type can never use are hidden](#options-a-marking-type-can-never-use-are-hidden): aerosol cans have
  no option, instead of a tooltip that says why. The rest stands.
- **Date:** 2026-12-26
- **Decision:** Sturdy metal items that hold fuel or pressurized gas, such as propane tanks, can be welded, but only
  while they're empty. Containers can't be while they hold gasoline or a liquid with an alcohol stat of 0.4 or more:
  anything a Molotov cocktail can be made with, other spirits, perfume, and cologne. Aerosol cans can't be welded at
  all. The tooltip says why.
- **Reason:** Fire and explosion risk.
- **Rejected:** Never welding tanks and torches (built, but never committed).
- **By:** Fungusfriend. Claude chose the list, which includes hurricane lanterns, that any amount of gasoline counts,
  that a mixture's alcohol goes by its average, as in vanilla's disinfecting, that aerosol cans go by vanilla's tag, and
  that the rule also applies to removing welds.

### Spray cans take every marking but welds

- **Date:** 2026-12-26
- **Decision:** Hairspray can be etched and painted, as insect repellent and spray paint already could. None of them can
  be welded.
- **Reason:** For not making them weldable while empty: there are no empty spray paint or hairspray cans in this version
  of the game, since used-up ones are deleted.
- **Rejected:** Making them weldable while empty.
- **By:** Fungusfriend; going by vanilla's aerosol tag was Claude's choice.

### Welding is called weld-marking

- **Date:** 2026-12-27
- **Decision:** What players see calls this marking type "weld-marking" and a marking a "weld-mark". The code keeps
  "weld", and so do the sandbox options' internal names.
- **Reason:** To tell it apart from the base game's welding mechanics.
- **Rejected:** Not recorded.
- **By:** Fungusfriend. Keeping "Welded with …" in the item tooltip and the names in the code was Claude's choice.

### ~~Dull tools cost more condition~~

- **Status:** ❌ Superseded 2026-12-27 by [Etching wears things as crafting does](#etching-wears-things-as-crafting-does)
- **Date:** 2026-12-27
- **Decision:** Etching with a dull knife or a screwdriver adds 5% to the condition loss chance before it's doubled.
  Skill reduces the 5%, too.
- **Reason:** It takes more effort and force to etch with a dull tool, which naturally results in a higher chance to
  cause damage.
- **Rejected:** Adding it for screwdrivers only; adding it after skill is taken off, so that a screwdriver always has
  some risk (both built, but never committed).
- **By:** Fungusfriend. Claude chose that setting the sandbox chance to 0 still turns all wear off.

### One option per marking type

- **Date:** 2026-12-27
- **Decision:** Each marking type has one menu option instead of an Image and a Text one. Its line reads "Etched with …"
  (or "Scored with …", and so on). Players put words in double quotes: `Etched with bold text: "Righteous Fury".`
- **Reason:** The two options were barely different, so having both added bulk with little benefit.
- **Rejected:** Keeping both options.
- **By:** Fungusfriend. Claude chose that no period is added when the words in quotes already end in one, or in `!` or
  `?`.

### Ten skill levels in total prevent condition loss

- **Status:** Partly superseded 2026-12-27 by [Etching wears things as crafting
  does](#etching-wears-things-as-crafting-does): it no longer applies to etching. Removing a weld-mark still works this
  way.
- **Date:** 2026-12-27
- **Decision:** Carving and Maintenance levels, added together, bring the chance of losing condition from etching down
  to 0% at 10 levels, each taking off a tenth of the starting chance. Removing a weld-mark works the same way with
  Welding and Maintenance.
- **Reason:** Needing to reach level 10 in two skills is too much to ask to avoid causing damage when personalizing an
  item.
- **Rejected:** Needing 20 levels in total for etching; Welding skill alone for removing a weld-mark.
- **By:** Fungusfriend.

### Tools and materials can be nearby

- **Date:** 2026-12-27
- **Decision:** Markings can use tools and materials near the player, not only carried ones, with the same reach as
  vanilla's crafting and vanilla's own item list. Bags that can't be taken from normally are left out: unequipped ones
  in the inventory, and ones inside other bags.
- **Reason:** Vanilla's crafting counts items near the player as accessible, so personalizing should too. Taking items
  from inventories that aren't accessible would be unexpected.
- **Rejected:** Searching the containers with the mod's own code, and every carried bag at any depth, as before (built,
  but never committed for nearby items).
- **By:** Fungusfriend. Claude chose to put tools and leftover materials back afterward, as vanilla's crafting does, to
  prefer a carried tool over an equally sharp one nearby, and to leave the marked item in the inventory.

### Etching wears things as crafting does

- **Date:** 2026-12-27
- **Decision:** Tools used for etching lose condition the same way as in vanilla's crafting. The etched item does too,
  by the same value: its resilience, the script's `ConditionLowerChanceOneIn`. If the script sets none, the game's own
  fallback counts. Etched items that don't have condition, like toolboxes, never lose any, but tools always wear as in
  crafting, the stone chisel included. The option for the chance of losing condition is gone.
- **Reason:** Keeps it close to vanilla. The value represents how resistant something is to losing condition.
- **Rejected:** Claude's suggestion to use the tool's value as a base chance, with 10 skill levels still bringing it to
  0%; a sandbox option for the resilience of items without a value (built, but never committed).
- **By:** Fungusfriend. Claude chose vanilla's `MayDegradeLight` multiplier, which 70 of the 75 cutting-tool inputs in
  carving recipes that wear the tool have, that the etched item doesn't lose sharpness, to leave the chance for removing
  weld-marks as it was, and how to tell which items have condition.

### Weak dull tools only score

- **Date:** 2026-12-27
- **Decision:** A dull tool can only etch if it's a weapon or metal. Others, such as the plastic knife, can still score.
  Sharp tools aren't checked.
- **Reason:** A plastic knife is too weak for etching.
- **Rejected:** A list of item types with only the plastic knife on it (built, but never committed); going by metal
  alone, which would also block the bone tools.
- **By:** Fungusfriend, from a rule Claude suggested. Claude chose that a weak tool can't scratch anything out of an
  item that takes etching either.

### The menu filters nearby items first

- **Date:** 2026-12-27
- **Decision:** The menu goes through the items in reach once and keeps only those that could be a tool or material. The
  searches for tools and materials run on that short list.
- **Reason:** With thousands of items nearby, right-clicking an item caused a noticeable hitch: small with 6,100 nails,
  about half a second with 18,000.
- **Rejected:** Only listing the items once per menu, which would save little, since the time goes into the checks on
  each item.
- **By:** Fungusfriend, from a fix Claude suggested. Claude chose to remember the answer per item type, except for fluid
  containers, which picked-up furniture can bring along.

### Embroidery takes the thread's color

- **Date:** 2026-12-27
- **Decision:** Embroidered lines show in the color of the thread. If threads of several types or colors are in reach,
  the player picks one from a list, with ordinary thread first and heavy thread (aramid, sinew, and premium fishing
  line) last. Aramid thread, sinew thread, dental floss, and fishing lines sew in the color of their icons.
  In the list, a spool has its color's name in parentheses, such as "Thread (Navy)".
- **Reason:** Spools of thread have a color in vanilla.
- **Rejected:** Using the first thread found, without a choice (built, but never committed).
- **By:** Fungusfriend. Claude suggested the list and putting heavy thread last, and chose to put plain Thread before
  other light thread, as vanilla's clothing repair does, to skip the list when there's nothing to pick, and light blue,
  as before, for thread without a color. Claude also chose the game's own color names ("Ecru" for flax), the closest one
  since saving rounds an item's color, and to list spools with the same name once.

### The grey band goes by how bright a color looks

- **Date:** 2026-12-27
- **Decision:** Paint and thread get the grey band when the color looks too dark to read (relative luminance), not when
  its strongest channel is weak.
- **Reason:** Dark blues and reds, such as navy and maroon, had no band and were hard to read. Most spools and spray
  cans get a random color, which can be one of those.
- **Rejected:** Keeping the strongest channel.
- **By:** Fungusfriend, from Claude's suggestion. Claude chose the limit: under it, text reads better on the band than
  on the tooltip's background. Brown paint gets the band now, too.

### Overlapping test cases are merged

- **Date:** 2026-12-27
- **Decision:** 46 of the 122 cases in `TESTING.md` are merged into others, which leaves 76. The old numbers aren't used
  again, and a table there says where each case went.
- **Reason:** Many cases repeated the same setup, restarts, or waits.
- **Rejected:** None recorded.
- **By:** Fungusfriend, from Claude's suggestion. Claude chose which cases to merge.

### Tooltips don't repeat the item the option names

- **Date:** 2026-12-27
- **Decision:** An option that is itself the item to be used, such as a thread or a spray can in a list, has no "Using:"
  line in its tooltip.
- **Reason:** The line is redundant there.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Test items are spawned per case or shared set

- **Date:** 2026-12-28
- **Decision:** `TESTING.md` has a short spawn command for each case that needs specific items, and one for each set of
  cases that can use the same few, instead of one command for everything.
- **Reason:** The single large command filled the inventory with so many items, it was cumbersome to find the ones the
  test needed.
- **Rejected:** None recorded.
- **By:** Fungusfriend. Claude chose which cases share a set, and the `spawnItems` function that the commands use.

### Broken items can be etched

- **Date:** 2026-12-28
- **Decision:** Etching works on a broken item. It can't lose more condition: the mod only wears an item that has some
  left, and the game keeps condition at 0 or above.
- **Reason:** It's still realistic enough, and there's little harm in it. Players should be able to scratch out, paint
  over, scrub out, etc. on broken items, and if they could do that but not etch, it would seem inconsistent.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Painting gives Carpentry XP

- **Date:** 2026-12-28
- **Decision:** Each finished painting gives Carpentry XP, 3 by default, with a sandbox option. Painting over and
  scrubbing off give none.
- **Reason:** This is preparation for a feature that will show how skillful a given marking was. Painting had no skill,
  so it couldn't have been affected by the feature without this.
- **Rejected:** None recorded.
- **By:** Fungusfriend. Claude chose the default, the same as for embroidery, and the sandbox option, which every other
  marking type has.

### Admins can add custom markings

- **Date:** 2026-12-28
- **Decision:** Admin ▸ has an option for a marking of any text in any color, without a prefix such as "Etched with".
- **Reason:** Enables admins to create special, unique markings that wouldn't otherwise be possible, such as
  "Encrusted with diamonds." or "Gold-plated."
- **Rejected:** None recorded.
- **By:** Fungusfriend. Claude chose that no period is added, and that players can't remove one.

### Admins can rename any item

- **Date:** 2026-12-28
- **Decision:** Admin ▸ has Rename..., which also works on items that players can't rename, such as furniture.
- **Reason:** Admins can use the built-in debug feature to rename items, but the mod's Rename feature marks the name
  as a custom one, which enables the "Restore Original Name" feature and the features that preserve custom names
  through crafting, lighting a lantern, filling a sack, and so on.
- **Rejected:** None recorded.
- **By:** Fungusfriend. Claude added Restore Original Name next to it, since those items have no other way back.

### Markings can be 80 characters long by default

- **Date:** 2026-12-28
- **Decision:** The default of Personalization length is 80 characters instead of 60.
- **Reason:** This allows for more creative and detailed markings, and the tooltip with 80 characters is still no
  wider than a standard inventory panel.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### The sandbox options have a Reset to Defaults button

- **Date:** 2026-12-28
- **Decision:** A button under the mod's sandbox options sets them all to their defaults, on each of the game's three
  screens that show them.
- **Reason:** Similar usefulness to a mod's client mod options. Helps admins go back to normal after experimenting.
- **Rejected:** None recorded.
- **By:** Fungusfriend. Claude chose that it changes only what the page shows, so it can still be canceled.

### A marking's line shows its maker's skill

- **Status:** Partly superseded 2026-12-29 by
  [Masterful markings have a sheen but no glow](#masterful-markings-have-a-sheen-but-no-glow): no glow. And 2027-01-01 by
  [Admins choose the part and a skill word](#admins-choose-the-part-and-a-skill-word): admin markings can have a word. The
  rest stands.
- **Date:** 2026-12-29
- **Decision:** The line starts with a word for the maker's level: Crudely (0 to 2), none (3 to 6), Expertly (7 to 9),
  or Masterfully (10). At level 10, it also glows, and a light passes over its letters from left to right.
- **Reason:** Adds character to each marking, and the skill words and level 10 sheen reward players who achieve high
  skill levels.
- **Rejected:** Stars, a number out of 10, a skill bar, a glow at several levels, fading at low skill, and a skill word
  without a glow. Why: not recorded.
- **By:** Fungusfriend (the word and glow, from options by Claude; the levels, Expertly, and the light). Claude chose the
  words Crudely and Masterfully, that the level is stored when the marking is made, and that admin markings and older
  ones have no word.

### ~~Items that can't be weld-marked say why~~

- **Status:** ❌ Superseded 2026-12-29 by
  [Options a marking type can never use are hidden](#options-a-marking-type-can-never-use-are-hidden)
- **Date:** 2026-12-29
- **Decision:** Metal items that a torch would ruin or set off show Weld-mark greyed out, and the tooltip says which,
  as Scrub Off does on delicate items. Before, they had no option. Other mods pick the reason by the value they set in
  the `NOT_WELDABLE_` lists: `"ruin"` or `"fire"`. `true` still means no option.
- **Reason:** Players may wonder why they can't weld-mark an item that seems suitable.
- **Rejected:** Leaving the option hidden, and saying so in the README. Why: not recorded.
- **By:** Fungusfriend, from a proposal by Claude. Claude chose each vanilla item's reason, the texts, and that items
  with only a small metal part stay without the option.

### Masterful markings have a sheen but no glow

- **Date:** 2026-12-29
- **Decision:** At level 10, a marking's line has only the light that passes over its letters.
- **Reason:** The glow made the words look a little blurry. The markings look better without it.
- **Rejected:** Keeping the glow (tried in game).
- **By:** Fungusfriend

### Options a marking type can never use are hidden

- **Date:** 2026-12-29
- **Decision:** An item that is never suitable for a marking type doesn't show that option. So cameras, lighters, car
  batteries, and the like have no Weld-mark option, and neither do aerosol cans, which had a greyed-out one. An option is
  greyed out only for something that can change, such as a filled tank or a missing tool.
- **Reason:** Players would question why the option shows up if it's not applicable.
- **Rejected:** Greying the option out with the reason in its tooltip (tried in game).
- **By:** Fungusfriend. Claude applied it to aerosol cans.

### Materials decide which markings an item takes

- **Date:** 2026-12-29
- **Decision:** The mod will be refactored so that one place says which materials an item has, and each marking type
  goes by those, with exceptions on top. It's done in three pull requests: a debug command that lists what every item
  takes, the refactor without a change in behavior, then functions for other mods.
- **Reason:** It makes the mod more readable, and it's easier for mod-makers to make their items compatible.
- **Rejected:** Leaving it as it is, and only adding the functions over today's tables. Why: not recorded.
- **By:** Fungusfriend. Claude proposed the order, and the list of items first, because the offline tests only cover a
  few sample items.

### Metadata instead of lists where vanilla has it

- **Date:** 2026-12-30
- **Decision:** Pillows and sacks are told by their tags, full sacks by the empty sack they leave, bandages by whether they
  can bandage a wound, and tires by their tag. Leather tags are built from their parts in a loop. Plush toys and the
  other plastic and rubber items stay listed. Three teddy bears and 11 sacks that could be etched are now embroidered.
- **Reason:** Listing each item misses some. Vanilla has no tag or field for plush toys, plastic, or rubber.
- **Rejected:** A regular expression for the leather tags: Lua patterns have no alternation, and the game looks a tag up by
  its exact name, so there's no list to match against.
- **By:** Fungusfriend. Claude found the metadata.

### Steel wool can't be marked

- **Date:** 2026-12-30
- **Decision:** Steel wool counts as a thin item, like thread and wire, and takes no markings.
- **Reason:** It isn't a solid item but a flexible mesh.
- **Rejected:** Not recorded.
- **By:** Fungusfriend

### More items can't be weld-marked

- **Date:** 2026-12-30
- **Decision:** Calculators can't be weld-marked, and neither can 38 other items like them: watches and pocket watches,
  flashlights, scopes, magnifying glasses, a radio, and a few single types, such as the stethoscope, compass, and
  welding rods. Vanilla's tags and classes decide, not only the display category.
- **Reason:** Welding would ruin a calculator. It was missed because only the display category Electronics was checked, and
  vanilla lists it as Household.
- **Rejected:** Not recorded.
- **By:** Fungusfriend for the calculator and the search for others. Claude chose the others.

### Remade items pass on no markings or names

- **Date:** 2026-12-30
- **Decision:** An item that a craft turns into something very different passes on neither its markings nor its name:
  limestone, clay, raw fibers, and charcoal in any craft, everything in a furnace, charcoal pit, mill, or loom, metal at a
  forge, and whatever is taken apart for scrap. Carving, knapping, tanning, and metal worked cold still pass them on.
  This changes [Details of the crafting rules](#details-of-the-crafting-rules).
- **Reason:** Quicklime is a powder, so markings on the limestone wouldn't be visible, and it's a very different thing:
  the item has been transformed, not combined, so its name is no longer relevant.
- **Rejected:** Not recorded.
- **By:** Fungusfriend for limestone and the principle. Claude chose the other crafts.

### Markings stay linked to the parts of an item

- **Status:** Partly superseded 2027-01-01 by
  [Players choose the part and the material of a marking](#players-choose-the-part-and-the-material-of-a-marking): a new
  marking is on a part, not on the whole product. The rest stands.
- **Date:** 2026-12-30
- **Decision:** Markings are merged for good only when the product can't reasonably come apart into its parts. Otherwise each
  stays linked to its part, all of them show on the product, and each part gets its own back when the product breaks or
  is taken apart. Where that left room:
  - All of them stay, even if that's more than the product has slots for. It takes no new ones until there's room.
  - Markings of parts that don't come back are lost. Those made on the whole product go to the heaviest part that
    takes them.
  - A part's name doesn't come back.
  This changes [Crafting carries names and markings](#crafting-carries-names-and-markings) for such products.
- **Reason:** Merging is strange once the item is split, or one of the parts breaks or is used up. It came up in
  Raffle-Rouser, where the bowl given back after a raffle still has the markings of the paper that was used up.
- **Rejected:** Not recorded.
- **By:** Fungusfriend. Claude chose what the sub-points say.

### Quicklime is tiny

- **Date:** 2026-12-30
- **Decision:** Quicklime counts as a tiny item, and takes no markings. This adds to
  [Tiny items are never markable](#tiny-items-are-never-markable).
- **Reason:** It's a pile made of tiny particles.
- **Rejected:** Not recorded.
- **By:** Fungusfriend

### Fire starters and tinder are told by their tags

- **Date:** 2026-12-31
- **Decision:** Items with the tags `START_FIRE`, `LIGHTER_FLUID`, or `IS_FIRE_TINDER` can't be weld-marked. This replaces
  the listed lighters, lighter fluid, and magnesium items, and covers other mods' items with these tags.
  `BBQStarterFluid` stays listed, since it has no such tag. This adds to
  [Metadata instead of lists where vanilla has it](#metadata-instead-of-lists-where-vanilla-has-it).
- **Reason:** Reduced hard-coding. Other mod items that use these tags will be handled automatically instead of
  needing to be handled individually by name.
- **Rejected:** The tag `IS_FIRE_FUEL` (weldable items such as nailed bats have it), the category `FireSource` (it misses
  the magnesium items and the fluids), and the tag `LIGHTER` (every vanilla item with it also has `START_FIRE`).
- **By:** Fungusfriend, from a proposal by Claude

### Functions for other mods' items

- **Date:** 2026-12-31
- **Decision:** Other mods say what their items are made of with `setMaterials` and `setMaterialsByTag`, and rule marking
  types out with `block` and `blockByTag`. This is the last part of
  [Materials decide which markings an item takes](#materials-decide-which-markings-an-item-takes). Where that left room:
  - The materials replace what the mod works out, and blocking everything takes the word `"all"`.
  - A call with a mistake prints why and changes nothing.
  - Only a mod's own tags can be used, not vanilla's.
  - `SCORING_TYPES`, which was only for other mods, is gone. The tables that the functions cover stay in the code for
    vanilla's items, but the README no longer lists them.
- **Reason:** It's easier for mod-makers to make their items compatible. Vanilla's tags would change the items of vanilla
  and of other mods, and an unregistered tag could match unrelated items. Two ways to do the same thing would confuse.
- **Rejected:** Letting an item be both etched and scored: it's a lot of change for a few items, and naming the main
  material covers them. Adding to the materials the mod works out: the result is harder to predict, and can't correct a
  wrong guess.
- **By:** Fungusfriend, from a proposal by Claude. Fungusfriend raised using a mod's own tags.

### Item dumps from a dedicated server

- **Date:** 2027-01-01
- **Decision:** `tests/Dump-Items.ps1` writes the item dump with a dedicated server, in a profile of its own next to the
  other dev profiles. A small mod that isn't shipped, `IPersServerDump`, calls `dumpItems` from `OnGameBoot`, and the
  script then stops the server. `ItemDump.lua` moved from `client` to `shared`, since a server doesn't run client files.
  The profile is a non-Steam one.
- **Reason:** Dumps can be made without playing, by Claude too. The server loads scripts and mods the way the game does. The
  separate profile lets its mods be managed with regular deployments and its setup be viewed. Without Steam, it needs no
  connection to Steam and doesn't download Workshop items.
- **Rejected:** A Java program that runs only the game's script and Lua loading: it needs a JDK, copies the game's startup
  order, and can break with any update. Only the in-game console: the user has to run every dump.
- **By:** Fungusfriend (the server dump, and the profile next to the others), from a proposal by Claude; Claude (non-Steam)

### Clothing without hard parts isn't etched

- **Status:** Partly superseded 2027-01-01 by
  [Vanilla items without a hard part aren't etched](#vanilla-items-without-a-hard-part-arent-etched),
  ice hockey gloves are scored, and by
  [Paper, film, and cord are only painted, cardboard is scored](#paper-film-and-cord-are-only-painted-cardboard-is-scored),
  foil and paper hats aren't scored. The rest stands.
- **Date:** 2027-01-01
- **Decision:** Soft clothing that vanilla gives no `FabricType` takes embroidery and painting, not etching: hats, caps,
  masks, gloves, slippers, hunting vests, aprons, eyepatches, and such. Leather and hide ones are scored. Newspaper, party,
  and tin foil hats, and aluminum foil, count as paper: scoring and painting, no etching or weld-marking. The hats keep
  embroidery. Ice hockey gloves stay etched. This narrows
  [Items with hard and soft parts take etching and embroidery](#items-with-hard-and-soft-parts-take-etching-and-embroidery).
- **Reason:** They have no hard part to etch. No badge is visible on the peaked caps, and the captain's hat's looks
  embroidered. An etching wouldn't show well on the Spiffo hat's eyes. Tin foil is thin and flexible like paper. Ice hockey
  gloves have hard outer parts.
- **Rejected:** Not recorded.
- **By:** Fungusfriend, from a list by Claude. Claude chose for the other hats that could go either way, such as cowboy
  hats and fedoras.

### Items with a stated hard part are both etched and scored

- **Status:** Partly superseded 2027-01-01 by
  [Belts and football shoulder pads have parts](#belts-and-football-shoulder-pads-have-parts) (the leather belt), and by
  [Players choose the part and the material of a marking](#players-choose-the-part-and-the-material-of-a-marking) (how a
  painting is scratched out). The rest stands.
- **Date:** 2027-01-01
- **Decision:** An item can be both etched and scored, and weld-marked if the hard part is metal, but only where the hard
  part is stated: by another mod's `setMaterials` or `setMaterialsByTag`, or in `METAL_PART_TYPES` for vanilla's leather
  belt, coolers, lunchboxes, flashlights, and spiked crash helmets. This changes
  [Functions for other mods' items](#functions-for-other-mods-items), which rejected it. Where that left room:
  - Each marking is scratched out its own way: an etching with etching tools and wear, a scoring without wear. A painting
    on such an item goes by scoring.
- **Reason:** One or the other is confusing for items of mixed materials, such as leather or plastic with metal parts,
  which then can't be weld-marked either.
- **Rejected:** Going by vanilla's metal flag for every scorable item: it would let tires, unfired clay, and cookie dough be
  etched, and it does nothing for leather clothing. Keeping them exclusive.
- **By:** Fungusfriend, from a proposal by Claude. Claude chose the vanilla items and how paintings are scratched out.

### Scoring has a razor's scraping sound

- **Date:** 2026-12-29
- **Decision:** Scoring, and scratching a scoring out, play vanilla's `ShaveRazor`. Etching keeps the wood carving sound
  that both had.
- **Reason:** The carving sound is like wood, which doesn't fit leather, plastic, and the like. `ShaveRazor` is quiet
  and sounds reasonable for leather, paper, and plastic.
- **Rejected:** A rustling sound (`CraftPackUnpack`), and a sound for each material. Why: not recorded.
- **By:** Fungusfriend, from options by Claude. Claude chose that it plays again until the action ends, since it lasts
  about 3 seconds.

### Etching trains the skill of the item's material

- **Date:** 2027-01-01
- **Decision:** Etching gives XP in the skill that fits the item: Blacksmithing for metal, Masonry for stone, Glassmaking for
  glass, and Carving for wood and bone. Where that left room:
  - Fired pottery trains Pottery.
  - That skill also sets the speed, the wear, and the wording ("Crudely", "Masterfully"), as scoring's does. Markings
    already made keep their wording.
  - Items of plastic, fabric, or nothing the mod can tell (445 vanilla types) stay on Carving for now.
- **Reason:** The XP should be appropriate for the material.
- **Rejected:** Not recorded.
- **By:** Fungusfriend; the points that were left open from a proposal by Claude.

### An item's etching material comes from the XP for crafting it

- **Date:** 2027-01-01
- **Decision:** What vanilla states (bone, its glass and stone tags, unfired versions of pottery) comes first, then the XP
  for crafting the item, then whether it contains metal. A short list covers what those get wrong or don't know. It's only
  used for the skill, not for which markings an item takes.
- **Reason:** Crafting XP settles 335 etchable vanilla items, and no two recipes disagree on one. It also covers other mods'
  items.
- **Rejected:** Working it out from the ingredients: 206 items came out as every material at once, and it adds only about
  30 useful ones.
- **By:** Fungusfriend (crafting XP), from a comparison by Claude. Claude chose the details of the list.

### Items whose crafting gives Electrical XP aren't weld-marked

- **Date:** 2027-01-01
- **Decision:** An item made by a recipe that gives Electrical XP can't be weld-marked. Only the products count.
- **Reason:** Electrical products would be ruined by welding, and this rule catches such items without relying on a
  hard-coded list. Ingredients don't count because they include tin cans and metal pipes. The 43 vanilla products were
  already ruled out, so it only changes other mods' items.
- **Rejected:** Counting the ingredients too.
- **By:** Fungusfriend; Claude (only the products)

### Vanilla items without a hard part aren't etched

- **Status:** Partly superseded 2027-01-01 by
  [Military, SWAT, pilot, and firefighter helmets are plastic](#military-swat-pilot-and-firefighter-helmets-are-plastic),
  they aren't etched anymore. The rest stands.
- **Date:** 2027-01-01
- **Decision:** The vanilla items that were etched only because the mod couldn't tell their material are sorted by it. Of 571,
  190 stay etched, and a jar of gunpowder is etched as glass. The others are scored as plastic, rubber, leather, or cardboard,
  embroidered as fabric, only painted ([next entry](#paper-film-and-cord-are-only-painted-cardboard-is-scored)), or take no
  markings (tape, raw fibers, charcoal, and such).
  Where that left room:
  - Shoes are leather, trainers included. This changes
    [Items with hard and soft parts take etching and embroidery](#items-with-hard-and-soft-parts-take-etching-and-embroidery),
    which has them etched.
  - Ice hockey gloves are scored as plastic, like the matching pads. This changes
    [Clothing without hard parts isn't etched](#clothing-without-hard-parts-isnt-etched), which kept them etched.
  - Bulletproof vests and the body armor made from them are fabric. Army, SWAT, flight, and firefighter helmets stay etched.
  - A bottle, tube, box, or bag of something goes by what holds it.
  - Empty mayonnaise and remoulade bottles are plastic, not glass, and fountain cups are plastic. Double and hide holsters
    and brown cowboy boots are leather. Spiked football shoulder pads and spiked leather vambraces are both etched and scored.
- **Reason:** They have nothing hard to etch. The vests' plates are inside. The bottles and the cups have vanilla's plastic sound when they're filled from a dispenser.
- **Rejected:** Keeping etching on the vests.
- **By:** Fungusfriend, from a list by Claude. Claude chose for the doubtful items, but for the ice hockey gloves, and
  Fungusfriend approved.

### Paper, film, and cord are only painted, cardboard is scored

- **Date:** 2027-01-01
- **Decision:** Three materials can be painted but not cut: `paper` (single sheets and other thin paper), `film` (plastic
  bags), and `cord` (rope). `cardboard` is scored: boxes, and books, magazines, and other thick paper. Other mods can use all
  four. Where that left room:
  - Literature is cardboard if its type weighs 0.3 or more, or has more than one page. That also covers other mods'
    literature. Maps are always paper.
  - Paint can be scrubbed off film and cord, but not off paper or cardboard.
  - ID cards and the press ID are plastic.
  - Aluminum foil and newspaper, party, and tin foil hats are paper, so they aren't scored anymore. This changes
    [Clothing without hard parts isn't etched](#clothing-without-hard-parts-isnt-etched).
- **Reason:** Scoring works on stacks of paper and cardboard, but would cut through single sheets and ruin them. Rope is thick
  enough to paint.
- **Rejected:** One label for all that's only painted (`paintonly`, `flimsy`, `flexible`): the first isn't a material, rope
  isn't flimsy, and leather and rubber are flexible too. No scoring for any paper: books take it well.
- **By:** Fungusfriend, who proposed not scoring paper and painting rope; the labels and the weight rule from a proposal by
  Claude.

### Other mods can name several materials that can be scored

- **Date:** 2027-01-01
- **Decision:** `setMaterials` and `setMaterialsByTag` no longer refuse more than one scorable material. The first in the
  order of `SCORABLE` decides the skill, speed, and tools, as it already did for an item with several tags.
- **Reason:** Mixed items can be described as they are, and scoring works like etching, which already took several materials.
  Letting players choose which material to mark, which Fungusfriend is considering as part of choosing the part to mark,
  would let them decide the skill.
- **Rejected:** Keeping the refusal. Going by the order of the names: tags have no order, so the two functions would differ.
- **By:** Fungusfriend, from options by Claude

### Vanilla items have listed materials, the main one first

- **Date:** 2027-01-01
- **Decision:** The vanilla items that were etched as `hard` get specific materials, often several, in one list
  (`ITEM_MATERIALS`). For each marking type, the first listed material that fits decides the skill, speed, and tools. The same
  list decides which markings the item takes. Only the pearl necklace and developer entries stay `hard`. Where that left room:
  - Parts too small to mark are left out, such as a pencil's ferrule and the metal parts of a fishing rod.
  - Glasses have glass or plastic lenses, some with metal frames. Antique TVs and picture frames are wood and glass.
    Umbrellas are metal and fabric, open or closed, so they can be embroidered.
  - Spears with a stone, glass, or bone head go by the head. Those with a metal head stay wood.
  - 26 items of bone, tusk, or teeth that counted as wood because crafting them gives Carving XP are bone, two of them bone
    and wood.
  - Glasses, umbrellas, the clipboard, and the fountain pen can't be weld-marked.
- **Reason:** A mostly wooden tool with a metal part shouldn't train Blacksmithing by default. Carving looks wrong for stone
  and glass spears. The list can also serve to let players choose the material.
- **Rejected:** Working the materials out from recipe ingredients, as in
  [An item's etching material comes from the XP for crafting it](#an-items-etching-material-comes-from-the-xp-for-crafting-it).
- **By:** Fungusfriend, from a list by Claude. Fungusfriend chose the materials of the hobby horse, chess pieces, fishing rods,
  TV, umbrellas, and picture frames. Claude applied the umbrellas' to the open ones.

### Candles and soap are wax, which is scored

- **Date:** 2027-01-01
- **Decision:** `wax` is a new material that can be scored and painted, also for other mods. Candles and soap have it, so they
  aren't etched anymore. Scoring it trains Carving, and paint can't be scrubbed off it, as before.
- **Reason:** Candles and soap are wax.
- **Rejected:** Leaving them `hard`.
- **By:** Fungusfriend; Claude (the skill, and no scrubbing for any wax item)

### Military, SWAT, pilot, and firefighter helmets are plastic

- **Date:** 2027-01-01
- **Decision:** The six helmets are scored as plastic, not etched. They can still be embroidered. This changes
  [Vanilla items without a hard part aren't etched](#vanilla-items-without-a-hard-part-arent-etched), which kept them etched.
- **Reason:** They have composite shells, and hard hats and riot helmets are plastic already.
- **Rejected:** Keeping them etched.
- **By:** Fungusfriend, from a proposal by Claude

### An open and a closed umbrella are the same item

- **Date:** 2027-01-01
- **Decision:** Opening or closing an umbrella keeps its name and markings at any size threshold, as lighting a candle does. The
  two are told by their type names (`Umbrella...` and `ClosedUmbrella...`), which also covers other mods' umbrellas named
  that way.
- **Reason:** A closed umbrella weighs two thirds of an open one, so a higher threshold would have wiped it on closing.
- **Rejected:** Leaving it to the threshold.
- **By:** Fungusfriend, from a proposal by Claude

### ~~The default size threshold is 67%~~

- **Status:** ❌ Superseded 2027-01-01 by [The default size threshold is 60% again](#the-default-size-threshold-is-60-again).
- **Date:** 2027-01-01
- **Decision:** An item used up in crafting keeps its name and markings on a product of 67% of its weight or more, instead of
  60%. The percentage is rounded to a whole number before it's compared, so a product of two thirds of the weight keeps them.
  This changes [Crafting carries names and markings](#crafting-carries-names-and-markings).
- **Reason:** Two thirds, 66.66%, rounds to 67%.
- **Rejected:** Not recorded.
- **By:** Fungusfriend; Claude (rounding in the comparison)

### The default size threshold is 60% again

- **Date:** 2027-01-01
- **Decision:** The default goes back to 60%, and the percentage isn't rounded anymore, as in
  [Crafting carries names and markings](#crafting-carries-names-and-markings). The 67% default was never merged.
- **Reason:** 60% gives products of two thirds of the weight some room to keep their markings. The default will matter less once
  players choose which part to mark, but it should still make sense.
- **Rejected:** 67%.
- **By:** Fungusfriend; Claude (dropping the rounding, which was only there for 67%)

### Players choose the part and the material of a marking

- **Date:** 2027-01-01
- **Decision:** The menu asks for the part first, and then for the material if the part has several that fit the marking type.
  There's no submenu for a single choice. The marking keeps its material: scratching it out takes the tools, speed, and skill
  from it, and scrubbing paint off goes by it. Markings without one use the default. The server checks that the item has the
  part and the material, and that the material takes the marking. This also settles items for which another mod names several
  scoring materials: the first in `SCORABLE` stays the default. Where that left room:
  - Only the innermost parts are listed: a spear made with a knife has the blade, the handle, and the stick. There's no choice
    for the whole item.
  - Each part takes what an item of its type takes, and nothing that the whole item never takes.
  - The lining of leather isn't asked for. Umbrellas and plastic or metal helmets do ask for the fabric.
  - Wear, the fire risk of welding, and being worn go by the whole item.
  - Markings from before this have no part. They count on the heaviest part that takes them.
- **Reason:** Players may want to pick where on the item a marking goes, or which skill they train.
- **Rejected:** Not recorded.
- **By:** Fungusfriend. Claude chose what the sub-points say, which Fungusfriend accepted with the design.

### The parts of vanilla items are listed

- **Date:** 2027-01-01
- **Decision:** `ITEM_PARTS` lists the parts of 113 vanilla items: 102 with a head and a handle, 8 belts, ammo straps, and
  holsters, and 3 pairs of shoulder pads. It includes items whose parts only a recipe gives back. A test-only script compares it
  with what the game's `OnBreak` functions give, by running them with handlers that only take notes.
- **Reason:** The game has no list of an item's parts. Some items come apart only by recipe, and some break into a random one of
  several sets of pieces, so the functions alone don't tell the parts.
- **Rejected:** Faking the `OnBreak` functions in the mod itself. A shorter list.
- **By:** Fungusfriend (the full list, and the idea of faking the functions), from a proposal by Claude

### Marked parts are named in the tooltip

- **Date:** 2027-01-01
- **Decision:** A line for a marking on a part ends with the part's name in parentheses, such as `(Long Stick)`, by the game's own
  item names. The lists to remove a marking do the same.
- **Reason:** Mostly relevant for debugging, but it tells players where a marking is.
- **Rejected:** Not recorded.
- **By:** Fungusfriend, from options by Claude

### Each part has its own slots

- **Date:** 2027-01-01
- **Decision:** On an item made of parts, each part has slots by its own weight, and the minimum counts for each. This changes
  [Slots scale with item size](#slots-scale-with-item-size) for those items: a hunting knife holds 5 markings instead of 3.
- **Reason:** Best for consistency.
- **Rejected:** Keeping one limit for the whole item.
- **By:** Fungusfriend, from options by Claude

### Belts and football shoulder pads have parts

- **Date:** 2027-01-01
- **Decision:** What can be cut up like a belt has a buckle and leather strips as parts, and football shoulder pads have a left
  and a right half. Both get their markings back when they come apart. Where that left room:
  - Ammo straps and holsters with a buckle can be etched now, on the buckle. The leather belt can't be weld-marked anymore,
    since a buckle can't be.
  - Giving the shoulder pads spikes keeps the sides. Markings from before this go to the left half.
- **Reason:** A belt can be separated into a buckle and leather strips, so those are parts. Players may want to choose which side a
  marking goes on.
- **Rejected:** Ice hockey shoulder pads, and vests.
- **By:** Fungusfriend, from a list by Claude. Claude chose what the sub-points say, and left out the vests.

### Other mods can state their items' parts

- **Date:** 2027-01-01
- **Decision:** `setParts` names the parts of an item type, each with a role and a full item type, or makes it one piece. An
  item another mod gave materials is one piece unless it also gets parts.
- **Reason:** Without it, items from other mods couldn't offer a choice of parts.
- **Rejected:** Not recorded.
- **By:** Claude, accepted by Fungusfriend with the design

### Parts of other mods' items are worked out in the game

- **Date:** 2027-01-01
- **Decision:** The mod finds the head and handle of a modded item by itself, from the item's `OnBreak` function, run with
  handlers that only take notes, and from the recipe that assembles it. For modded items, this reverses the rejection of faking
  `OnBreak` functions in [The parts of vanilla items are listed](#the-parts-of-vanilla-items-are-listed). Vanilla items
  still go by the list. Where that left room:
  - `setParts` and materials stated by a mod go first. An item that neither source settles is one piece.
  - A function runs on a throwaway item, without a player, and only once per type and outcome.
  - When both sources answer, the function decides. The recipe only replaces a broken handle with the whole one.
- **Reason:** Most mod-added items, weapons above all, should work without support for each mod. The functions find items that no
  recipe assembles, such as two machetes of Bushcraft Gear - Tools.
- **Rejected:** Recipes only, which runs no code of other mods but finds fewer items. A list for each supported mod.
- **By:** Fungusfriend, from options by Claude. Claude chose what the sub-points say.

### Markings survive when modded items break

- **Date:** 2027-01-01
- **Decision:** Every function that an item script names in `OnBreak` shares out the markings, not only those in vanilla's
  `OnBreak` table.
- **Reason:** Some mods keep their functions in a table of their own, and the markings on their items were lost.
- **Rejected:** Not recorded.
- **By:** Fungusfriend, from a finding by Claude

### Armor goes by the sound of a hit

- **Date:** 2027-01-01
- **Decision:** Armor's hit sound (`WeaponHitArmourSound`) says what it's made of, for vanilla's items and other mods'. The
  vanilla items it covers are no longer listed: 45 names and 12 patterns. Where that left room:
  - What a mod states, the lists, and the `FabricType` go first. A soft body location only goes before the padding sound.
  - Leather and padding that count as containing metal have metal parts too, so spiked shin guards can be scored as well as
    etched, like spiked football shoulder pads.
  - The break sound only counts for Kevlar, since bulletproof vests have no hit sound.
  - The leather elbow and knee pads stay listed: they sound like the plastic ones.
- **Reason:** It's useful data that names the material, and it makes the lists shorter.
- **Rejected:** Telling soft, scorable, and etchable clothing apart by its protection level: probably not worth it. In vanilla,
  plastic and leather protect as well as metal.
- **By:** Fungusfriend, from a finding by Claude. Claude chose what the sub-points say, and Fungusfriend approved.

### Item dumps are kept in the dump profile

- **Date:** 2027-01-01
- **Decision:** Claude makes item dumps in `PZ-Dev-Dump-NoSteam` by default, not in throwaway profiles. Dumps are named by
  date, topic, and before or after, and old ones are kept. `Dump-Items.ps1` adds the date, and
  refuses to overwrite a dump of the same name from the same day without `-Force`.
- **Reason:** A history of dumps in a predictable location. With the date added by the script, nobody has to type it, and
  dumps are less likely to be overwritten by accident. Without the refusal, a "before" dump rerun after the change is
  deployed would lose the baseline.
- **Rejected:** Throwaway profiles in Claude's scratchpad as the default: mostly fine, but they leave no history.
  The time in the name too: longer names, and files pile up.
- **By:** Fungusfriend (the profile, the date added by the script, and the refusal, from options by Claude); Claude (topic, and
  before or after)

### Other mods' break functions run in a sandbox

- **Date:** 2027-01-01
- **Decision:** When the mod works out [the parts of a modded item](#parts-of-other-mods-items-are-worked-out-in-the-game), the
  item's `OnBreak` function gets its own globals (`setfenv`), instead of the game's with the handlers and `ZombRand` replaced
  for the time being. Where that left room:
  - Any other global is an object that does nothing. Raising an error instead was the first plan, but the game logs each one
    with a stack trace, also when it's caught.
  - A function is stopped after 100 rolls or 1,000 uses of that object. What it made before that counts.
  - Other functions in `OnBreak` run in the sandbox too, since vanilla's call each other. Helpers and tables of the mod itself
    do nothing, so such an item goes by its recipe, or is one piece. A `local` helper can't be reached, and sees the real game.
- **Reason:** It makes running other mods' code safer. A function could freeze the game by rolling until it gets another
  number, or change something in the game, though none seen so far does. Two checks in the Lua console showed that it works in
  the game (42.23.0).
- **Rejected:** Only the limit for rolls, which leaves side effects possible. Recipes first, and the function only without one:
  less of other mods' code runs, but that isn't safer. Reading the function's Lua file as text, which breaks on variables and
  helpers. Recipes only, which find fewer items.
- **By:** Fungusfriend, from options by Claude. Claude chose what the sub-points say.

### Offline tests have a time limit

- **Date:** 2027-01-01
- **Decision:** `run-tests.ps1` stops a test file after 20 seconds and counts it as failed. Each takes well under a second.
- **Reason:** If a limit of [the sandbox](#other-mods-break-functions-run-in-a-sandbox) breaks, its test never ends. Without a
  time limit, the run would hang there instead of reporting a failure.
- **Rejected:** Not recorded.
- **By:** Fungusfriend, from a suggestion by Claude. Claude chose the 20 seconds.

### The clay tool scores every scorable material

- **Date:** 2027-01-01
- **Decision:** The clay tool scores, and scratches out scorings on, wax, cardboard, leather, plastic, and rubber too, not only
  clay and dough. It counts as sharp for all of them. `SCORING_TOOL_TAGS` keeps a list per material, so other mods can still
  add a tool for one material.
- **Reason:** Clay sculpting tools generally are sharp.
- **Rejected:** Not recorded.
- **By:** Fungusfriend. Claude chose that it counts as sharp for the new materials too, and to keep the lists.

### Admins choose the part and a skill word

- **Date:** 2027-01-01
- **Decision:** Admin ▸ asks for the part and the material, as the normal options do. Its text box has a list to add a skill word,
  and the one for custom markings a tick box for the sheen of level 10. Where that left room:
  - Every part is listed, also full ones and those that don't normally take the marking type, since admins bypass those rules.
    There's no choice for the whole item, as for players.
  - Custom markings ask for the part too, but their line doesn't name it: they're shown as written.
  - No word and no sheen are the defaults. Masterfully comes with the sheen, as on players' markings.
  - The marking stores a level that gives the word: 2, 7, or 10.
- **Reason:** Admins should be able to add any kind of marks that are possible and play with all the existing features.
- **Rejected:** Not recorded.
- **By:** Fungusfriend. Claude chose what the sub-points say.

### XP options go by skill

- **Date:** 2027-01-02
- **Decision:** The sandbox has one XP option per skill, 11 in all, instead of one per marking type: Agriculture,
  Blacksmithing, Butchering, Carpentry, Carving, Cooking, Glassmaking, Masonry, Pottery, Tailoring, and Welding. All default
  to 5, but Carpentry (painting) to 3. Where that left room:
  - Embroidery gives 5 Tailoring XP by default instead of 3, since it shares the option with scoring leather.
  - No marking trains Agriculture or Butchering yet. Their options are there anyway, and their tooltips say that they have no
    effect for now.
  - Values set for the old options are lost, except Welding's, whose option keeps its internal name. The mod isn't on the
    Workshop yet, so that's a MINOR version.
- **Reason:** This is more sensible for balancing, which is what the options are for. A future update will take advantage
  of the Agriculture and Butchering skills, and those affect food items, which are often plentiful and may be unbalanced
  if the same as the other options (which was the only option when they would have fallen under scoring).
- **Rejected:** Leaving out Agriculture and Butchering until a marking trains them, or making some markings train them.
- **By:** Fungusfriend (the options, their defaults, and keeping the two without effect). Claude chose the names and the
  tooltips.

### Food takes the markings of its container

- **Date:** 2027-01-02
- **Decision:** Canned food, pots of soup, cake pans, and other food in a container can be marked as the container can. The
  markings are on the container, so they're on the empty one afterward. Food in a container can be painted, but not
  weld-marked. Where that left room:
  - It has the empty container's slots, not more for the food's weight.
  - What's cooked with a can or a bottle doesn't get its markings.
  - An opened can or home-canned jar keeps its name, and so does an emptied water ration can. Emptied dishes still don't name
    their container.
- **Reason:** Keeps to the mod's priorities: markings are permanent, and what happens to them is predictable.
- **Rejected:** Weld-marking canned food.
- **By:** Fungusfriend (the containers, painting, no weld-marking, and that opened cans keep name and markings). Claude chose the
  slots, no weld-marking for all food instead of only cans, that meals get no markings, and the rest of the last point.

### How canned food is told apart

- **Date:** 2027-01-02
- **Decision:** A sealed can is food that the game calls `CannedFood`. For other mods' cans, either its opened version says what
  it leaves (a tin or a jar), or vanilla has to count it as containing metal. Other food from mods takes markings only if it
  leaves a container or has the tag of home-canned jars. Caviar counts as canned food too.
- **Reason:** Only vanilla food should be included, except what's easy to identify, like modded canned food. Mods also use `CannedFood` for
  candy packs and glass jars. Vanilla's name for caviar is "Tin of Caviar".
- **Rejected:** Going by `CannedFood` or by containing metal alone.
- **By:** Fungusfriend accepted the combination that Claude proposed, and added caviar.

### Home-canned jars and cookie trays have parts

- **Date:** 2027-01-02
- **Decision:** A home-canned jar has a glass jar and a metal lid, and cookie dough on a tray a metal tray and dough. Markings on the
  dough are gone when it's baked or the tray is emptied. The tray keeps its own. Bread still keeps the scorings on its dough.
- **Reason:** Cookies don't keep their shape when cooked, so realistically, their scorings go away.
- **Rejected:** Keeping the dough's markings until the cookies are taken off.
- **By:** Fungusfriend. Claude chose that the vegetables' markings don't go to the jar, and that
  burnt cookies lose theirs too.

### Materials of sauce and seasoning containers

- **Date:** 2027-01-02
- **Decision:** Plastic: BBQ sauce, balsamic, rice, and plain vinegar (also the jug), vegetable and sesame oil, soy sauce, marinara,
  maple syrup, tomato paste, nacho cheese, ranch, salsa, peanut butter, margarine, sour cream, yogurt, honey, mustard,
  ketchup, mayonnaise, remoulade, powdered garlic and onion, seasoning salt, and the other seasonings. Glass: olive oil, hot
  sauce, jam, marmalade, salt, and pepper. Ceramic: gravy. Wasabi, guacamole, lard, and icing can't be marked.
- **Reason:** Looked at each of the items and based each choice of material on what their 3D model and icon looks like.
- **Rejected:** Not recorded.
- **By:** Fungusfriend.

### Flesh and plants can be scored

- **Status:** Partly superseded 2027-01-02 by [Dried, fried, and prepared food can be scored too](#dried-fried-and-prepared-food-can-be-scored-too):
  most of the food that's also left out below can be scored.
- **Date:** 2027-01-02
- **Decision:** Meat, fish, dead animals, and severed heads can be scored, which trains Butchering, and so can fruit, vegetables,
  mushrooms, and tofu, which trains Agriculture. They can't be painted. Live animals, insects, herbs, berries, beans, flowers, and
  seeds can't be marked. Where that left room:
  - Also left out: ground, breaded, fried, dried, and smashed food, thin slices, loose leaves such as kale and spinach, bait fish, shellfish, and guts.
  - Their tools are those of other scorings.
- **Reason:** Painting would ruin them. Lettuce is in though it's leafy, because it's a thick head, like cabbage. Herbs, berries, and the like are too thin to be marked. Severed heads could be good for RP.
- **Rejected:** Not recorded.
- **By:** Fungusfriend (the materials, skills, no painting, severed heads, and lettuce). Claude chose the full lists from the examples given, and the last two
  points.

### ~~Only listed flesh and plants~~

- **Status:** ❌ Superseded 2027-01-02 by [Flesh and plants go by vanilla's data](#flesh-and-plants-go-by-vanillas-data).
- **Date:** 2027-01-02
- **Decision:** Vanilla's flesh and plants are a list. Other mods' food takes scorings only if a mod names its material
  (`setMaterials`), or it's a severed head with vanilla's tag.
- **Reason:** Food varies widely, and mostly has no properties that tell which marking fits. That would be too much to manage, especially with
  other mods' food.
- **Rejected:** A rule by `FoodType`, which would have included other mods' food and accepted some wrong matches.
- **By:** Fungusfriend.

### Flesh and plants hand no markings on, but trophies and carved pumpkins keep them

- **Date:** 2027-01-02
- **Decision:** Scorings on flesh and plants are gone when they're skinned, sliced, or cooked into something else. A mounted stag
  head keeps its head's name and markings, and none from the planks. It can be marked and renamed, and keeps both on the wall, like radios. A
  pumpkin carved into a jack-o'-lantern keeps its own, and an eaten pumpkin's seeds have none.
- **Reason:** Trophies work like radios when they're placed, so they get the same exception. The rest keeps to the mod's priorities:
  markings are permanent, and what happens to them is predictable.
- **Rejected:** Not recorded.
- **By:** Fungusfriend (the trophy keeps the head's markings, and the exception). Claude chose the rest.

### Dried, fried, and prepared food can be scored too

- **Date:** 2027-01-02
- **Decision:** Dried, fried, breaded, and prepared flesh can be scored, and so can dried, smashed, and fried plants. Where that left room:
  - Also in: beef patties, hot dogs, corndogs, meat dumplings, calamari, pumpkin chunks, fries, and potato pancakes.
  - Still out: loose ground beef, bacon strips and other thin slices, dried beans and herbs, bags of vegetables, sandwiches, burgers, and
    other dishes, and shellfish, also fried.
  - Kale, spinach, grape leaves, dandelions, seaweed, green onions, and Brussels sprouts stay out.
- **Reason:** It's still fleshy.
- **Rejected:** Not recorded.
- **By:** Fungusfriend (the rule, and the greens that stay out). Claude chose the first two points.

### Flesh and plants go by vanilla's data

- **Date:** 2027-01-02
- **Decision:** Vanilla's flesh and plants are told by the fish tag, the sound of eating a dead animal, and `FoodType`, instead of by a list.
  14 exceptions and 18 items that vanilla gives no fitting type are still listed. The tag and the sound also count for other mods'
  food, and `FoodType` doesn't: the rest of their food takes scorings only if a mod names its material (`setMaterials`), or it's a severed
  head with vanilla's tag.
- **Reason:** Tags and metadata can take the place of most of the lists. In the mods checked, all 7 foods with the tag or the sound
  were flesh, but only about half of the `FoodType` matches in Build 42 mods were right: soup packets, bags of wings, and packaged
  berries have the same food types.
- **Rejected:** The sound `EatingFruit`, which berries have too. `FoodType` for other mods' food, also without packaged items, where
  about 1 in 4 would still be wrong. Using only the tag, the sound, and
  the food types with few exceptions, which would have left more items listed.
- **By:** Fungusfriend asked for tags and metadata in place of the lists. Claude proposed which ones, and Fungusfriend opened the tag and the sound to all mods.
