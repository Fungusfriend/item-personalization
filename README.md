# Item Personalization

> [!CAUTION]
> Work in progress: this mod has not been fully tested yet. Expect bugs.

Project Zomboid (Build 42) mod for roleplay. Players can rename any item and personalize it with etchings, scorings,
weld-marks, embroidery, and paintings: images or text that show in the item tooltip for every player.

```
Masterfully etched with a stylized image of an orchid.
Etched with bold text: "Righteous Fury".
Scored with a wheat sheaf.
Scored with "Grandma's Bowl".
Welded with a jagged lightning bolt.
Welded with "Unit 7".
Expertly embroidered with a red rose.            (in the thread's color)
Embroidered with "Property of Carl".             (in the thread's color)
Etched with a wolf's head. (Hunting Knife Blade) (on an item made of parts)
Crudely painted with a skull and crossbones.     (in the paint's color)
Painted with "MINDY EATS BUGS".                  (in the paint's color)
```

## What it adds

Right-click an item → **Personalize**. Each marking type has one option: the player describes the marking, and puts any
words in double quotes. A period is added unless the description ends with `.`, `!`, or `?` (also inside a closing
quote).

An item made of parts, such as a knife, axe, spear, or belt, asks where the marking goes: `Etch ▸ Hunting Knife Blade`. If
the part (or an item in one piece) has several materials that fit, it asks for the material next: `Paint ▸ Plastic`. That
decides the skill, tools, and speed, now and when the marking is scratched out. With one choice, there's no submenu, and the
option's tooltip names the part. See [Parts and materials](#parts-and-materials).

| Option | What it does |
|---|---|
| Rename... | Any item but placeable ones (radios, TVs, and deer head trophies can be), which come back from the world with their default name, and packed tents and sleeping bags, which unpack into placeable ones (`isRenamable`). Uses vanilla's name field (`setName` + `setCustomName`), so the name shows everywhere vanilla shows it. Greyed out (`Locked.`) on literature someone else locked. |
| Restore Original Name | Shown when the item has a custom name and its script has a display name. Puts that name back. Greyed out like Rename. |
| Rename Stack (n)... | Shown when several items of the same type and name are selected, such as a collapsed stack (`stackOf`). Moves them to the main inventory, then renames all of them. |
| Restore Original Names (n) | The same for Restore Original Name. |
| Etch... | Hard goods, and scorable items with a stated hard part, such as a leather belt or a plunger. Tooltip shows `Etched with <description>.` |
| Score... | Unfired clay, dough, wax (candles and soap), cardboard (with books and magazines), leather, plastic, rubber, flesh (meat, fish, and dead animals), and plants (fruit, vegetables, and mushrooms). Tooltip shows `Scored with <description>.` |
| Scratch Out ▸ | Items that can be etched or scored. Lists readable etchings, scorings, and paintings, each with its own tool (`scratchMethod`). The chosen one becomes `A scratched-out etching.` (or `scoring.`, `painting.`) and keeps its slot. |
| Weld-mark... | Metal hard goods. Tooltip shows `Welded with <description>.` |
| Remove Weld-mark ▸ | Lists weld-marks. The chosen one is taken off with the welding torch. The line is gone and its slot freed. It may damage the item. The only way to remove a weld-mark. It can't be scratched out, painted over, or scrubbed off. |
| Embroider... | Soft goods. Tooltip shows `Embroidered with <description>.` in the thread's color. With threads of several types or colors in reach, it's a list to pick from (`Embroider ▸`). |
| Unpick ▸ | Lists embroideries. The chosen one is pulled out: the line is gone and its slot freed. |
| Paint ▸ | Anything that takes etching, scoring, or embroidery, except dough, flesh, and plants. Pick a paint; tooltip shows `Painted with <description>.` in its color. |
| Paint Over ▸ | Lists paintings, then paints (not markers). The chosen one becomes `A painted-over marking.` in the new color and keeps its slot. |
| Scrub Off ▸ | Lists paintings (painted-over ones too). The chosen one is washed off: the line is gone and its slot freed. Greyed out on delicate items (`isDelicate`). |
| Admin ▸ | Admins only (`canEditMarks`). Renames any item, adds any marking to any item, with a skill word if they like, also a custom one (any text and color, shown as written, with or without the sheen), and removes any marking for good. |

### Parts and materials

- **Which items have parts (`ITEM_PARTS` in `PartList.lua`):** 113 vanilla items, from what they break into, are dismantled
  into, or are made from. 102 have a head and a handle: axes, hammers, knives, swords, spears, garden tools, maces, and bats
  and sticks with a blade on them. Seven ammo straps and holsters and the leather belt have a buckle and leather strips. Three
  pairs of football shoulder pads have a left and a right half.
- **Items from other mods (`DetectedParts.lua`):** the mod works out their head and handle from what the item's `OnBreak`
  function gives, and from the recipe that assembles it. That works for weapons and tools made the way vanilla's are. The
  function runs in a sandbox, to keep it from changing anything in the game. An item without either is one piece. A mod can
  state the parts with `setParts` instead.
- **Parts of parts:** a spear with a hunting knife has three: the knife's blade, its handle, and the long stick.
- **What a part takes:** what an item of the part's type takes (`IPers.spots`). So a spear can be weld-marked on its metal
  head, but not on the stick. What the whole item never takes, such as a weld-mark on electronics, its parts don't either.
  Wear, being worn, and the fire risk of welding go by the whole item.
- **Which materials it asks for (`materialChoices`):** those that fit the marking type, the default first. Leather's lining
  isn't asked for: a leather jacket is painted on the leather.
- **The tooltip** names the part after the line, in the viewer's language. The lists to remove a marking do too.
- **Older markings** have no part or material. They count on the heaviest part that takes them, and come off by the item's
  default, as before. On shoulder pads, that's the left half.
- **On a server**, the action sends the part and the material, and the server checks that the item has both, and that the
  material takes the marking (`findSpot`).
- **Admin options** ask for the part and the material too (`adminSpots`). They list every part, also full ones and those that
  don't normally take the marking type. They ask for a material only where several fit the marking type, and never for a
  custom marking. A custom marking's line doesn't name its part, but the marking goes with that part when the item comes apart.

### Which items take what

Which items take what (`Materials.lua`): each item has a set of materials (`materialsOf`), and each marking type goes by
those (`MARKING_RULES`). Some items never take a marking type, whatever they're made of (`isUnmarkable`, `NEVER_TAKES`).

| Marking | Needs one of | Never with |
|---|---|---|
| Etching | metal, stone, glass, ceramic, bone, wood, hard | |
| Scoring | clay, dough, wax, cardboard, leather, plastic, rubber, flesh, plant | |
| Weld-marking | metal | |
| Embroidery | cloth | |
| Painting | any material but dough, flesh, and plant | dough, flesh, plant |

"Hard" is anything hard that vanilla doesn't say more about. Wood, stone, glass, and ceramic are only stated for listed
items (`ITEM_MATERIALS`), by armor sounds (wood), and by other mods (`setMaterials`). For the rest, which skill an etching trains is
worked out separately (see the etching rules). "Cloth" is any part that can
be sewn. An item can have several materials: a leather jacket is leather and cloth, a metal helmet metal and cloth. One
that can be scored has a hard material too only where that's stated (`ITEM_MATERIALS`, its armor sound, or another mod's
`setMaterials`), since vanilla also counts tires and some cookie dough as containing metal. Paper (single sheets
and other thin paper), film (thin plastic, such as plastic bags), and cord (rope) can only be painted: cutting would ruin
them. Cardboard is also thick paper, such as books.

How the mod works out the materials, and what's left out:

- **Listed items (`ITEM_MATERIALS`):** about 180 vanilla items whose material vanilla's data doesn't give, or that have
  several: sports gear, wooden tools, instruments, glasses, umbrellas, picture frames, and so on. The list
  replaces what's worked out below, except that clothing with a soft part can still be embroidered. Each item's main
  material comes first, and the first that fits a marking type decides its skill and tools: a plunger (wood, rubber) is
  etched as wood and scored as rubber. Spears and axes with a head of stone, glass, or bone go by the head, spears with
  a metal one by the shaft, but that only counts for older markings, since these ask for the part now. Parts too small to mark are left out, such as a pencil's ferrule or a fishing rod's reel.
- **Armor sounds (`ARMOR_SOUNDS`):** the sound that armor makes when it's hit (`WeaponHitArmourSound` in its script) says
  what it's made of, for vanilla's armor and other mods'. It counts for clothing that isn't listed and has no `FabricType`:

  | Sound | Material |
  |---|---|
  | `ArmourMeleeHitMetal`, `ArmourMeleeHitChainmail` | metal |
  | `ArmourMeleeHitBone` | bone |
  | `ArmourMeleeHitWood` | wood |
  | `ArmourMeleeHitLeather` | leather, and metal if vanilla counts it as containing metal (spikes) |
  | `ArmourMeleeHitSportsPadding` | plastic, and metal likewise. Not in a soft body location: the athletic cup sounds the same |
  | `ArmourMeleeHitRubber` | rubber |
  | `ArmourMeleeHitMagazine` | cardboard |
  | `ArmourMeleeHitKevlar`, or no such sound but `BreakSound` `ArmourBreakKevlar` | cloth only: the plates are inside |
- **Etching only:** hard goods. Not food (but what it's in, see "Food" below), books/paper/maps, worn bandages, loose ammo, animals, or body parts
  (`NO_HARD_PARTS_CLASSES`, `NO_HARD_PARTS_CATEGORIES`; gun magazines are in the `Ammo` category too, but allowed:
  `isMagazine`; so are large bones, skulls, tusks, jawbones, and bone clubs among the animal parts: `isBone`; and
  hairspray, which is in the `Appearance` category with worn makeup: `isAerosol`), nor what can be scored, but for the
  items under "Etching and scoring" below. Jewelry, watches, and
  glasses (`HARD_ONLY_LOCATIONS`) are clothing with no soft part.
- **Scoring (`scoringMaterial`):** softer material. Clay: `Base.Clay` and every type ending in `Unfired` (`CLAY_TYPES`,
  `UNFIRED_PATTERN`). Dough: food types ending in `Dough` (`DOUGH_PATTERN`; not doughnuts). Cardboard:
  `Literature` that's thick, which means that the type weighs 0.3 (`THICK_PAPER_WEIGHT`) or more, or has more than one
  page: books, magazines, newspapers, notebooks. Leather: any item with `FabricType` Leather (leather clothing and leather strips, which keep
  embroidery too), `LEATHER_TYPES` (leather without a `FabricType`: dirty leather strips), and items with a `LEATHER_*`
  tag (hides, tanned leather). Also listed in `MATERIAL_TYPES`: leather and hide clothing without a `FabricType`
  (fingerless leather gloves, cowhide hats, hide boots, leather gorgets), shoes, holsters, wallets, purses, and leather
  balls and pads; as cardboard, boxes, parcels, gifts, and card decks; and as wax, candles and soap. A bottle, tube, box,
  or bag of something goes by what holds it: glue is plastic, and a bag of plaster powder is paper.
  Plastic and rubber: `MATERIAL_TYPES` and `MATERIAL_PATTERNS`, since vanilla has no tag for them (bleach bottles, gas
  cans, coolers, walkie-talkies, radios, newer TVs, flashlights, plastic helmets, military, SWAT, pilot, and firefighter helmets, which have a composite
  shell, sunglasses, gun cases, goggles, ID cards; rubber boots, gas masks, basketballs), except for tires
  (`RUBBER_TAGS`). Other mods set theirs with `setMaterials` (see [For other mods](#for-other-mods)).
- **Etching and scoring:** listed items (`ITEM_MATERIALS`) with both a hard and a softer material, and spiked armor by its sound. With metal parts: the
  leather belt, coolers, lunchboxes, flashlights, the fountain pen, and spiked crash helmets, football shoulder pads, shin guards, and
  leather vambraces. All but the belt, flashlights, and the pen can be weld-marked too. Ammo straps and holsters with a buckle
  take both as well, each on its own part. Others: plungers, canoe paddles, rackets,
  the lacrosse stick, bowling pin, fishing rod, and bellows, and glasses with plastic frames or lenses. Scratch Out goes by the marking: an etching needs the etching tools and can cost
  condition, a scoring doesn't. A painting on such an item is scratched out like a scoring.
- **Weld-marking, besides etching (`isWeldable`; the code calls it welding):** etchable items that vanilla counts as
  containing metal (`InventoryItem.hasMetal`: a `MetalValue` or the `HasMetal` tag), so also wooden weapons with nails,
  blades, or other metal parts. Not items that count only for a small metal part, or that a torch would ruin or set off
  (`NOT_WELDABLE_CATEGORIES`, `NOT_WELDABLE_TAGS`, `NOT_WELDABLE_CLASSES`, `NOT_WELDABLE_TYPES`,
  `NOT_WELDABLE_PATTERNS`): electronics (by tag too, since vanilla lists a calculator as Household), watches and clocks,
  flashlights, cameras, scopes, magnifying glasses, glasses, umbrellas, car batteries, specimen jars, clay crucibles, electric guitars,
  lighters, fire starters, and tinder (by tag), and such. Nor aerosol cans (tag `Aerosol`, such as insect
  repellent), nor anything whose crafting gives Electrical XP (`isElectricalProduct`). They have no weld options at all.
  - **Fire and explosion risk (`weldRisk`):** welding torches, propane tanks and lantern bottles, propane and hurricane
    lanterns, oxygen tanks, and fire extinguishers (`WELD_WHEN_EMPTY_TYPES`) can be weld-marked only with no uses left.
    Any item with gasoline in it cannot be weld-marked, even if mixed. The same goes for an item whose contents are
    at least 40% alcohol (`FLAMMABLE_ALCOHOL`, by the formula vanilla uses for disinfecting wounds): rubbing alcohol,
    perfume, cologne, and spirits such as whiskey, vodka, gin, and rum, but not wine, beer, or spirits watered down
    below that. That goes for removing weld-marks too. The options are greyed out, and the tooltip says why. Vanilla
    deletes used-up extinguishers and propane lantern bottles, so neither can be weld-marked without a mod that changes
    that.
- **Embroidery only:** clothing with a vanilla `FabricType`, other items with one (rags, the test vanilla uses for
  patching), bags, sheets, towels, dish cloths, dolls, plush toys, and costume ears (`SOFT_CATEGORIES`, `SOFT_TYPES`),
  pillows and sacks (`SOFT_TAGS`; full ones by what's left of them when they're empty, `EMPTY_SACK_TYPES`), and garments
  without a `FabricType` that are still all soft: by body location, such as underwear, trousers, tails, hunting vests,
  aprons, and eyepatches (`SOFT_ONLY_LOCATIONS`), or by type, such as baseball caps, beanies, cowboy hats, balaclavas,
  surgical masks, boxing gloves, and slippers (`SOFT_TYPES`, `SOFT_PATTERNS`). Also fabric rolls, tarps, totes, pouches,
  car seats, and friendship bracelets, and bulletproof vests and the body armor made from them, whose plates are inside.
  Dirty strips and rags, sterilized rags, and gauze bandages have no `FabricType`, so anything that can bandage a wound
  counts too (`InventoryItem.isCanBandage`).
- **Both:** other clothing without a `FabricType`, such as metal or bone armor, and umbrellas. Etchings and
  embroidery then share the item's slots. Plastic, rubber, and leather ones, such as hard hats, rubber boots, and
  shoes, and armor made from magazines, are scored and embroidered.
- **Painting only:** what cutting would ruin. Paper: maps, and thin `Literature`, such as letters, cards, photos, seed
  packets, and schematics; and listed in `MATERIAL_TYPES` and `MATERIAL_PATTERNS`, such as paper bags, money, wallpaper,
  and aluminum foil. Film: plastic and garbage bags. Cord: rope. Paint can be scrubbed off film and cord, not off paper.
  Newspaper, party, and tin foil hats are paper that can also be embroidered.
- **Scoring flesh and plants (`foodMaterial`):** raw, cooked, dried, fried, breaded, smashed, or prepared.
  - Flesh: meat, fish, sausages, squid, and dead small animals, skinned or not. Also severed heads, by the tag `AnimalHead`, so
    other mods' too, and the Deer Head Trophy (`isTrophy`). Not loose ground beef, bacon strips and other thin slices, bait fish,
    shellfish, guts, or live animals and insects.
  - Plants: fruit, vegetables, mushrooms, and tofu. Heads of cabbage and lettuce too, but not loose leaves such as kale and
    spinach. Not herbs, berries, cherries, grapes, beans, peas, flowers, or seeds, which are too thin or small, or bags of
    vegetables. Vanilla tags potatoes, corn, onions, and garlic as seeds too, but they count as plants.
  - How they're told: the tag `FishMeat` or the eating sound `EatingDeadAnimal`, also in other mods, or for vanilla's food, its
    `FoodType` (`FOOD_TYPES`). Types lighter than 0.05
    (`MIN_FOOD_WEIGHT`) are too small. `NOT_FLESH_OR_PLANT` lists what that gets wrong, and `MATERIAL_TYPES` what it misses.
  - Other mods' food isn't told by its `FoodType`, which soup packets and bags of berries have too. They can name theirs with
    `setMaterials`.
  - Cooking, burning, freezing, rotting, and eating part of it keep the item, and so its scorings.
- **Painting:** also anything that takes etching, embroidery, or scoring. Not dough, flesh, or plants: paint would ruin them.
- **Food:** a marking on food is on what it's in, so food takes what its empty container takes, and has as many slots. Food in
  nothing takes only scorings, and only if it's dough, flesh, or a plant: a bag of chips takes none. No food can be weld-marked: a torch
  would burn the food. What food is in (`heldIn`, `containerType`):
  1. What it leaves when it's used up (`ReplaceOnUse`): a pot of soup is a pot, an open can a tin can, and so on. Not if that's
     food too, as a pumpkin's seeds.
  2. Home-canned food (tag `PreservedFood`, which other mods' jars have too) has two parts: the glass jar and the metal lid.
  3. Sealed cans, which vanilla calls `CannedFood`. Other mods also set that for candy packs and glass jars, so their opened
     version decides (`CannedCorn` and `CannedCornOpen`). Without one, it's a tin can if vanilla counts it as containing metal.
     The tin of caviar is a can too (`SEALED_IN`), though vanilla doesn't call it `CannedFood`, and leaves no tin when it's eaten.
  4. Bottles, tubs, and shakers that leave nothing behind are listed: plastic (such as vinegar, soy sauce, ketchup, peanut butter,
     and seasonings) in `MATERIAL_TYPES`, and glass (olive oil, hot sauce, jam, marmalade, salt, and pepper), ceramic
     (gravy) in `ITEM_MATERIALS`.

  Cookie dough on a baking tray has two parts, the tray and the dough, so the tray can be etched and the dough scored.
- **Nothing** (`isUnmarkable`): adhesive bandages, and what has nothing firm to mark, such as raw fibers, loose tobacco,
  cotton balls, poultices, sponges, charcoal, and fishing nets (`UNMARKABLE_TYPES`); thread, fishing line, twine,
  string, yarn, wire, steel wool, tape, zip ties, rubber bands, and twigs, which are too thin (`isThin`:
  `THIN_TAGS`, `THIN_TYPES`); seeds, needles, fishing hooks, nails, screws, paper clips, gold and silver scrap, golf
  tees, cut gems, buttons, splinters, glitter, quicklime, and single cigarettes and cigarillos, which are too small
  (`isTiny`: `TINY_TAGS`, `TINY_TYPES`; a list, not a weight limit, so keys and coins stay markable); placeable items
  (`isPlaceable`: the `Moveable` class with a world sprite, such as furniture, appliances, curtains, TVs, radios, placed
  tents, unpacked sleeping bags, and hide rugs; items with a script world sprite, such as generators; and traps,
  `PLACED_TYPES`; but not radios, walkie-talkies, ham radios, TVs, and deer head trophies, `keepsMarksPlaced`); items that have to go
  through crafting to be used or moved (`isCraftUsed`: a double-click recipe, such as boxes and cartons, or a
  `CRAFT_USE_PATTERNS` type, packed tents and sleeping bags; not candles and hurricane lanterns, which keep their
  markings when lit and put out, `isFlameSource`, or seed packets, which keep theirs when opened and filled again,
  `isSeedPacket`); and bundles, a clump of separate items (`BUNDLE_PATTERNS`: types ending in `Bundle`, `Stack`, or
  `Stacks` and a number, such as strip, rag, and twig bundles, rope and wire stacks, log stacks, firewood, and money).
  This beats every other rule, `setMaterials` included. Placing and picking up an item, or taking it apart, would lose
  or hide its markings, and nothing shows them on a placed object.
- Worn clothing must be taken off first, for every marking.

Adding or removing a marking takes enough light to read by, the same check as vanilla's reading and writing
(`IsoPlayer.tooDarkToRead`, `isTooDark`). In the dark, the options are greyed out, and an action already started stops:
`Too dark to see.` A light in hand or attached is enough. Renaming works in the dark.

Tools and materials are found as in vanilla's crafting, with its own item list (`Nearby.lua`): in the main inventory and
in the containers that the inventory and loot windows list, such as equipped bags, key rings, the floor, open
containers, vehicle parts, and bags on the floor or in a vehicle. What's in a bag that isn't listed there, such as an
unequipped one or one inside another bag or a crate, doesn't count. Tools and materials are moved to the main inventory
first and put back afterward, except by characters with the Disorganized trait, as in vanilla. A welder mask is put on
and stays on. The marked item stays in the inventory.

So that thousands of items nearby don't slow down the menu, it goes through them once and keeps only what could be a
tool or material (`IPers.maybeSupply`). Whether a type could be one is remembered. Fluid containers are checked per
item.

Not paintable, then: food that isn't in a container (dough, flesh, and plants included), loose ammo, animals, animal parts other than bone, and corpses. (Wounds,
zombie damage, worn bandages, stubble, and makeup are excluded too, but they are character visuals that never show in an
inventory.)

A marking's line says how skillfully it was made, going by its maker's level in the skill that marking type trains:

| Level | Line |
|---|---|
| 0 to 2 | `Crudely etched with <description>.` |
| 3 to 6 | `Etched with <description>.` |
| 7 to 9 | `Expertly etched with <description>.` |
| 10 | `Masterfully etched with <description>.`, with a sheen that passes over the letters |

The level is stored with the marking when it's made, so it doesn't change later. Markings from before 0.17.0, and
scratched-out and painted-over ones, don't say anything about skill. Nor do ones added by an admin, unless the admin picks a
word.

Etching rules:

- **Tools:** tags `SharpKnife`, `Awl`, `MetalworkingPunch`, and the four chisels count as sharp; `DullKnife` and
  `Screwdriver` as dull. The best tool in reach is picked (sharp first, then carried, then condition), never the item
  being etched. Broken tools don't count. Files (`SCRATCH_TOOL_TAGS`: tag `File`, also on the small file set) scratch
  markings out, as sharp, but can't etch or score. A dull tool that's neither a weapon nor metal
  (`InventoryItem.hasMetal`), such as the plastic knife, is too weak for etching or for scratching out on an item that
  takes etching, so it only works on what can be scored.
- **Skill (`etchingPerk`):** the one that fits the item's material (`ETCHING_PERKS`). It gets the XP, makes etching and
  scratching out faster, lowers the wear, and decides how well made the marking looks.

  | Material | Skill |
  |---|---|
  | metal | Blacksmithing |
  | stone | Masonry |
  | glass | Glassmaking |
  | ceramic (fired pottery) | Pottery |
  | wood, bone, and anything else | Carving |

  The material (`etchingMaterial`) is the first of these that says something:
  1. Another mod's `setMaterials` or `setMaterialsByTag`. Of several hard materials, the first in this order counts:
     metal, stone, glass, ceramic, bone, wood, hard.
  2. The item's own list (`ITEM_MATERIALS`), else its armor sound: the first material in it that can be etched.
  3. A list of items that vanilla's data gets wrong or says nothing about (`ETCHING_TYPES`, `ETCHING_PATTERNS`), such
     as car doors, mugs, and spears with a knife on them (wood).
  4. Large bones, skulls, tusks, and bone clubs (`isBone`).
  5. Vanilla's tags for glass and stone.
  6. Fired pottery: items that have an unfired version.
  7. The XP that crafting the item gives (`RecipeMaterials.lua`): Carpentry or Carving for wood, Masonry or Knapping for
     stone, Glassmaking for glass, Blacksmithing or Welding for metal. So a bat with nails is wood.
  8. Whether vanilla counts it as containing metal.

  It changes only the skill, not which markings an item takes: a car door can't be weld-marked, since vanilla doesn't
  count it as containing metal.
- **Time:** 120 ticks + 5 per character; scratching out 100. Each level of the skill is 4% faster. Dull ×1.5.
- **XP:** that skill's XP per marking for each finished etching ([sandbox](#sandbox-options), default 5). None for
  scratching out.
- **Wear:** the item and the tool each roll separately to lose 1 condition, as a tool does in vanilla's crafting. The
  chance is 1 in (resilience × 3 + the skill + Maintenance, plus half the weapon skill if it's a weapon), so skill never
  brings it to 0%.
  - **Resilience** is the script's `ConditionLowerChanceOneIn`, the value vanilla uses for wear in combat and crafting:
    2 for a kitchen knife, 6 for a screwdriver, 20 for a baseball bat. Without skill, that's 17%, 6%, and 2%.
  - **Without that value**, the game's own 10 counts: 3% without skill.
  - **Items without condition**, such as a toolbox, never wear when they're etched (`IPers.hasCondition`). The
    game gives every item 10 condition, so one counts as having it only if its script sets `ConditionMax` or
    `ConditionLowerChanceOneIn`, or if it has the tag `ShowCondition`. Tools wear either way, as in
    crafting: the stone chisel does.
  - **The ×3** (`WEAR_MULTIPLIER`) is that of vanilla's `MayDegradeLight` flag, which most carving recipes have.
  - **The tool** is rolled by vanilla's own check (`InventoryItem.damageCheck`), so sharp blades also get dull, and one
    with no sharpness left loses condition more often. The etched item doesn't lose sharpness.
  - The Etch and Scratch Out tooltips show both chances.

Scoring rules (same action as etching, `method = "score"`):

- **Tools:** the etching tools and weaker dull ones like the plastic knife, plus per material the tools in
  `SCORING_TOOL_TAGS` as sharp: the clay tool (tag `ClayTool`) for all of them.
- **Skill (`SCORING_PERKS`):** Pottery for clay, Cooking for dough, Carving for wax, cardboard, plastic, and
  rubber, Tailoring for leather, Butchering for flesh, and Agriculture (`Farming` in code) for plants. It counts in the
  etching time formula.
- **XP:** that skill's XP per marking for each finished scoring (sandbox, default 5). None for scratching out.
- **Wear:** none. The material is soft, so neither the scored item nor the tool loses condition.
- **Sound:** vanilla's razor scrape (`ShaveRazor`), as etching's sounds like wood. It lasts about 3 seconds, so
  `ItemPersonalizationEtchAction` plays it again until the action ends.
- **Firing:** a fired piece keeps the unfired one's name and markings (see [Crafting](#crafting)). Working a piece back
  into clay wipes it. Bread dough bakes in place (same item), so its scorings stay anyway. Cookies lose
  theirs when they're baked or burnt, since they don't keep their shape (`isBakedCookies`).

Weld-marking rules:

- **Needs:** a welding torch (tag `BlowTorch`) with a use left, a welder mask (tag `WeldingMask`), and welding rods
  (`WELDING_ROD_TYPES`) with a use left. Removing a weld-mark needs no rods. As before vanilla's welding, a carried mask
  is put on first, and stays on afterward.
- **Cost:** one use of the torch and one of the rods per weld-mark. Removing one takes one use of the torch.
- **Damage:** adding a weld-mark does none. Removing one may cost the item 1 condition: sandbox base (90%) × (1 − 10%
  per Welding + Maintenance level), so 45% at 5 levels total and none at 10. Items without condition can't be damaged.
- **Time:** 200 ticks + 5 per character; removing 150. Each Welding level is 4% faster.
- **XP:** Welding XP for each finished weld-mark (sandbox, default 5). None for removing one.

Embroidery rules:

- **Needs:** a sewing needle (tag `SewingNeedle`) and thread (tag `Thread`) with a use left. Unpicking needs no thread,
  only something to pick or cut stitches: tags `SewingNeedle`, `Scissors`, `Razor`, `SharpKnife`, or `Awl`, first found
  in that order (`UNPICK_TOOL_TAGS`), never the embroidered item itself. Broken tools don't count.
- **Which thread:** with one type and color in reach, that one. With more, the menu lists one of each: plain Thread
  first, as in vanilla's clothing repair, then others such as dental floss and fishing line, and heavy thread last (tag
  `HeavyThread`: aramid, sinew, and premium fishing line). Spools have their color's name behind them, such as
  `Thread (Navy)`: the closest of the game's named colors (`threadColorName`), always in English, or Ecru for flax.
- **Color:** the text takes the thread's color (`threadColor`). Spools have their own: vanilla gives most a random one,
  thread spun from wool is white, and from flax ecru. The others have none in vanilla, so `THREAD_COLORS` sets one:
  aramid yellowish, sinew a paler yellowish, dental floss light green, fishing line green, and premium fishing line
  gold, like their icons. Thread from other mods without a color sews in light blue.
- **Cost:** one use of thread per embroidery, like a vanilla patch. No condition loss.
- **Time:** 150 ticks + 5 per character; unpicking 80. Each Tailoring level is 4% faster.
- **XP:** Tailoring XP for each finished embroidery (sandbox, default 5). None for unpicking.

Painting rules:

- **Paint (`PAINTS`):** the 15 paint cans (vanilla's wall-paint colors), spray paint, and the four markers. Other mods'
  items tagged `Paint` count as cans, in their own color or grey. The Paint ▸ submenus list one entry per paint type and
  color.
- **Spray paint:** the can's own color. Vanilla makes each can dark gray, white, red, blue, or green at random
  (`onCreateSprayPaint`), and its Edit Item option can change it. The submenus show each paint's icon, which tells
  cans apart.
- **Cost:** one use of a can or spray paint per painting or paint-over. Markers never run out, and can't paint over.
- **Applying:** a can needs a paintbrush (tag `Paintbrush`); without one the player paints with their fingers, which
  takes twice as long and puts dirt on both hands (or gloves). Spray paint and markers don't need a brush.
- **Time:** 100 ticks + 4 per character; painting over 80; fingers ×2, spray ×0.75. No skill
  makes it faster.
- **XP:** Carpentry XP for each finished painting (sandbox, default 3), with any paint. None for painting over or scrubbing
  off.
- **Scrub Off:** needs a scrubber (tag `CleanStains`: sponges, brushes) and 0.25 L of gasoline (`isGasoline`),
  which vanilla uses to remove graffiti (`ISCleanGraffiti`, 1.25 L for a wall). The tooltip shows the amount as the game
  does (`FluidUtil.getAmountFormatted`). Takes 150 ticks. A scratched-out painting can't be scrubbed off.
- **Delicate items (`isDelicate`):** gasoline and scrubbing would ruin them, so paint can't be scrubbed off: paper,
  cardboard, unfired clay and pottery, and wax (`DELICATE_MATERIALS`), and `DELICATE_TYPES` (for other mods) and
  `DELICATE_PATTERNS` (framed pictures). It can still be painted over
  or, where the item can be cut, scratched out.
- No condition loss.

All markings share the item's slots, or those of the part they're on. Scratched-out and painted-over markings keep their slot, so a defaced item can't be
wiped clean for free; unpicking, scrubbing off, and removing a weld-mark free it.

How many slots an item has depends on its size (`IPers.maxMarks`, `SLOT_WEIGHTS`), going by the item type's own weight,
so what's in a pot or bag doesn't count:

| Encumbrance | Slots | By default | Examples |
|---|---|---|---|
| Under 0.3 | the minimum | 1 | rings, keys, mugs, gun magazines |
| 0.3 to under 1 | minimum + 1 | 2 | screwdrivers, notebooks, caps |
| 1 to under 4 | minimum + 2 | 3 | bats, shirts, pots |
| 4 and up | minimum + 3 | 4 | shotguns, logs |

On an item made of parts, each part has slots by its own weight, and the item has all of them together: 5 on a hunting knife,
6 on an axe, and 8 on a spear made with that knife. A full part is greyed out, while the others still take markings.

The minimum is the sandbox option Minimum personalization slots. With scaling off, every item has the minimum. An item
over its limit, such as a small one crafted from a big one, keeps its markings and takes no new ones.

Admin rules:

- **Who:** the same as vanilla's Edit Item option: a role with the `EditItem` capability on a server, or anyone in debug
  mode (`canEditMarks`). In single player, that means debug mode only.
- **What:** any kind of marking on any item, at once. No tools, materials, or skill, and no check of slots, the item's
  material, worn clothing, light, or the sandbox options. Only the text limit (Personalization length) still applies.
- **Skill word:** the text box has a list with no word (the default), Crudely, Expertly, and Masterfully, which comes with the
  sheen (`ADMIN_SKILLS`). The marking stores the level that gives the word: 2, 7, or 10.
- **Custom markings:** any text, such as `Encrusted with diamonds.`, in any color. It's shown exactly as written, with no
  "Etched with" before it and no period added. Instead of a skill word, its text box has a tick box for the sheen of
  level 10 (off by default). Players can't remove it: only Admin ▸ Remove ▸ does.
- **Rename:** any item, also placeable and locked ones, and with Allow renaming items off. Only the name's length limit
  applies. Placeable items other than radios and TVs still lose their name when they're placed and picked up.
- **Where it's lost:** a marking on an item that can't normally be marked goes the way it would without the mod: placing
  furniture or opening a box loses it.

## Crafting

Crafting makes new items. What they keep of the ones used up (`CraftRules.lua`):

- **Kept items** (tools, molds) keep their own name and markings and pass nothing on.
- **Fuel** passes nothing on: whatever goes in a slot that takes charcoal or coke (a log in a kiln too), and anything
  the recipe only takes uses from, such as thread, tape, wire, twine, or a sack of sand.
- **The same item again** keeps its name and markings, and gets none from the other ingredients: a crucible filled,
  topped up, or emptied, a mug filled by a coffee machine, a pot shared out into bowls (the bowls keep theirs too), a
  lit candle, a fired bowl, a saw with a new blade, a seed packet opened or filled again,
  an umbrella opened or closed, a can opened or emptied, and a home-canned jar filled or opened.
- **Food packed in something** (cans, jars, bottles, tubs) hands nothing on to what's cooked with it: the markings are on
  the packaging, not on the food.
- **Flesh and plants** hand nothing on (`losesMarksInCraft`): skinning, slicing, and cooking with them cuts the markings up, and a
  severed head's are gone with its skin. Two crafts leave it whole, so it keeps its name and markings (`SAME_FOOD`): a pumpkin
  carved into a jack-o'-lantern, and a stag's head made into a trophy, which gets nothing from the planks. An eaten pumpkin's seeds have none.
- **Home-canned jars and cookie trays** have parts. The jar and the lid keep their own markings while the jar is sealed, and
  each has them back when it's opened. Cookie dough's markings are gone once it's baked, eaten, or thrown out, and the tray
  keeps its own.
- **Remade items** pass nothing on, since nothing of their surface is left (`isRemade`): whatever is melted in a furnace,
  burned to charcoal, ground, or spun or woven, metal that's forged (a wooden handle in the same craft keeps its
  markings), and anything taken apart for scrap. In any craft: limestone (4 limestone into 4 quicklime), clay shaped into
  pottery, charcoal into coke, and raw fibers, wool, cotton balls, and dried tobacco.
- **Items made of parts** (`Parts.lua`): when the product can break or be dismantled, such as a spear, knife, or axe, each
  marking stays linked to the part it's on. The product shows them all, also more than it has slots for. When it
  breaks or is dismantled, each part gets its own markings back, and those of parts that are gone, such as the leather
  strips a spearhead is tied on with, are gone too. Markings made on the product have the part the player picked. Older ones and
  an admin's, which have none, go to the heaviest part that can take them. Cutting up a belt and dividing shoulder pads work
  the same way, and so does sewing a belt from a buckle and strips.
- **Other used-up items** merge their markings onto the product, or onto the heaviest one if there are several. If
  several items have markings and they don't all fit in the product's slots, those of heavier items go first, and chance
  decides between equally heavy ones.
  With as many products of one type as items of one type, it's one to one.
- **Much smaller products** get nothing: an item's name and markings are lost if the product weighs less than 60%
  of it (Marking preservation threshold). They're also lost when it's cut into several equal pieces. Parts of an item
  always get their own back.
- **Names** go to the product only when one item turns into one other. Several merged items don't name the product,
  and parts don't get a name of their own back.

A filled sack shows its name with what's in it: a sack named `Black Hole` becomes `Black Hole of Dirt`. So do crucibles
(`Hot Stuff with Iron`), buckets of concrete, clay cement, plaster, or wallpaper paste, gardening spray cans, bowls of
brain tan, and pipes with tobacco. A can or home-canned jar keeps its name when it's opened. A pot or mug used for cooking keeps showing its markings, but the dish has vanilla's
name. The pot's own name comes back when it's empty.

## Sandbox options

| Option | Default | Range |
|---|---|---|
| Allow renaming items | on | |
| Allow etching | on | |
| Allow scoring | on | |
| Allow weld-marking | on | |
| Allow embroidery | on | |
| Allow painting | on | |
| Scale personalization slots by item size | on | |
| Minimum personalization slots | 1 | 1–10 (all items have this many if scaling is off) |
| Personalization length (characters) | 80 | 10–200 |
| Item name length (characters) | 32 | 8–100 (vanilla Rename: 28) |
| Agriculture XP per marking | 5 | 0–100 |
| Blacksmithing XP per marking | 5 | 0–100 |
| Butchering XP per marking | 5 | 0–100 |
| Carpentry XP per marking | 3 | 0–100 |
| Carving XP per marking | 5 | 0–100 |
| Cooking XP per marking | 5 | 0–100 |
| Glassmaking XP per marking | 5 | 0–100 |
| Masonry XP per marking | 5 | 0–100 |
| Pottery XP per marking | 5 | 0–100 |
| Tailoring XP per marking | 5 | 0–100 |
| Welding XP per marking | 5 | 0–100 |
| Weld-mark removal damage chance (%) | 90 | 0–100 |
| Marking preservation threshold (%) | 60 | 0–100 (0: size never matters) |

The XP options go by the skill a marking trains, whatever its type (`IPers.XP_OPTIONS`, `IPers.giveXp`): Tailoring's
counts for embroidery and for scoring leather.

Reset to Defaults, below the options, sets them all back. It's on all three screens that show them: the admin panel (and
debug menu), a new single player game, and a hosted server's settings. Nothing changes until the page is applied or
saved.

## How it works

- **Data:** all markings share one list in the item's mod data, key `ItemPersonalization_Marks`:
  `{ method = "etch"|"score"|"weld"|"embroider"|"paint"|"custom", kind = "image"|"scratched"|"paintedover", text = "...",
  color = { r, g, b } (paint, thread, and custom), skill = 0-10 (the maker's level, or the one an admin's choice stands for),
  part = "handle:Base.LongStick", material = "wood" }`. `part` is a path for a part of a part:
  `"head:Base.HuntingKnife/handle:Base.SmallHandle"`.
  Only the raw text is stored; the prefix is added when drawn, so it follows each viewer's language. Mod data is saved
  with the item and goes with it between containers and players.
- **Multiplayer sync (B42):** `syncItemModData()` only sends from the server. So:
  - Rename runs on the client and calls `item:syncItemFields()`, exactly like vanilla's Rename (that packet carries
    name, custom-name flag, condition, and mod data). The Admin options do the same. The game accepts that packet from
    any client, so the admin check is the client's, as for Rename.
  - Etching and scoring, weld-marking, embroidery, and painting are shared timed actions
    (`ItemPersonalizationEtchAction`, `...WeldAction`, `...EmbroiderAction`, `...PaintAction`). Their `complete()` runs
    on the server in MP (on the client in SP), re-checks every rule with the server's sandbox values, then calls
    `item:syncItemFields()`. Thread, paint, the torch, and rods are used with `UseAndSync()`; gasoline is taken with
    `adjustAmount` + `sendItemStats`, as vanilla's graffiti cleaning does.
  - Finger-paint dirt goes on in `perform()`, on the acting client: `addDirt` on the server sends nothing to clients.
  - B42 rebuilds the action on the server by calling `new()` with the fields named like its parameters, so each
    parameter is stored under its own name. A nil field is sent as a null marker and arrives as nil.
  - Removals queued from a menu carry the marking's key (`markKey`: method, kind, part, material, and text) as well as its index.
    Unpicking, scrubbing, or removing a weld-mark shifts later lines up, so a removal queued from an older menu finds
    its line by key.
- **Tooltip:** the item tooltip is drawn in Java with no Lua hook. Vanilla's one free-text slot (mod data `Tooltip`)
  replaces the item's own script tooltip and holds a single line, so it's not used. `Tooltip.lua` wraps
  `ISToolTipInv.render` and draws a matching box joined below the tooltip (above it near the screen bottom). Etchings
  are tan, scorings terracotta, weld-marks amber, embroidery in its thread's color (light blue if it had none),
  paintings in their paint's color, scratched-out lines grey. Paint or thread too dark to read gets a grey band
  (`BACKDROP`) behind its line. It goes by how bright the color looks (relative luminance under `DARK_COLOR_LIMIT`,
  0.075): black and brown paint, a black marker, and dark spray paint and thread, such as navy or maroon.
  `Shine.lua` draws masterful lines: white letters over the text for the sheen, brightest in the middle and less so to
  the sides.
- **Names and markings on light sources:** a lit candle or hurricane lantern and its unlit version are two item types
  (`ReplaceOnExtinguish`), so lighting one, putting it out, or refilling a lantern makes a new item. The name and
  markings are copied to it before vanilla sends it (`carryLight`): crafts through `Crafting.lua`'s hook, the rest in
  `LightSources.lua`, which wraps `sendReplaceItemInContainer`, `ISDropWorldItemAction:complete` with
  `sendAddItemToContainer`, and `ISTransferAction:transferItem`. Light sources from other mods work too if the lit item
  has `ReplaceOnExtinguish`; refilling also needs vanilla's lantern tags. Lit and unlit lanterns share an icon, so a lit
  light source shows `<name> (Lit)`, like vanilla's default names (`setCustomName`, text `IGUI_IPers_LitName`). Its mod
  data keeps the name without it (`NAME_KEY`), for the Rename box and for putting it out. In multiplayer, the suffix is
  in the language of whoever added it: the server when it's lit, the player when it's renamed while lit.
- **Names on containers:** a filled sack, bucket, or crucible works like a lit light source: `CONTENTS_NAMES` lists the
  text for each type (`%1 of Dirt`), and `NAME_KEY` keeps the player's part. Cooked food keeps vanilla's name, and
  `NAME_KEY` holds the container's own (`carryName`). The key starts with `condition:`, so vanilla copies it to the
  empty container, and `Carry.lua`'s scan turns it back into a name within a game minute (`restoreName`).
- **Radios and TVs placed as furniture:** placing one copies its mod data to the world object, but not its name, and
  picking it up makes a new item with neither. `Radios.lua` wraps `ISMoveableSpriteProps:placeMoveableInternal` to put
  the name in the mod data (`NAME_KEY`), and `pickUpMoveableInternal` and `instanceItem` to give both back before
  vanilla sends the item. While it's placed, neither shows. One put on the floor as an item stays the same item.
- **Deer head trophies** go through the same code (`keepsMarksPlaced`). Taken off the wall, one is another item type than the
  crafted one (`Moveables.camping_01_17` or `_18`), so it's told by its tile (`TROPHY_SPRITES`).
- **Which radio is placed:** to vanilla, two radios are the same if they have the same world sprite, whatever their
  volume, channel, presets, name, or markings, and it places the first one in the inventory. So of several that look the
  same, another one than the one picked may be placed, or swapped in when rotating. Nothing is lost: names and markings
  stay on their own radio. It's a vanilla bug that this mod leaves alone; the fix is planned for
  [Reishi Balm](https://github.com/Fungusfriend/reishi-balm), which isn't required.
- **"(On)":** the game adds it to a radio's name itself (`Moveable.getName`), so the mod only keeps it out of the
  player's part (`withoutOn`). The Rename box starts with the plain name for every item, also without "(Worn)" and such.
- **Names on seed packets:** full and empty packets share an icon, so a renamed empty one shows `<name> (Empty)` (text
  `IGUI_IPers_EmptyName`), in the same way.
- **Names:** Rename and Restore Original Name follow vanilla's write lock (`Literature.getLockedBy`, `isLockedFor`):
  greyed out unless the player locked it or is an admin, as in vanilla's journal and Project Writing. A written blank
  ID card is locked to a random value, so only admins can rename it. Restore is offered only when the script has a
  display name (`originalName`). With no `DisplayName` and no `ItemName` translation, the game falls back to the full
  type (`Base.X`).
- **Items that turn into other items:** the game makes a new item, and mostly copies no mod data.
  - **Used up** (`ReplaceOnUse`, `ReplaceOnDeplete`: a towel turns wet, a paint can into an empty bucket, a sandbag
    into an empty sack, a crucible is poured): markings carry over. `DATA_KEY` starts with `condition:`, and vanilla
    copies mod data keys with that prefix to the new item (`InventoryItem.copyConditionModData`, called from
    `ItemUser.UseItem`, including when crafting uses a drainable up). Vanilla reads only its own
    `condition:<item type>` keys, which hold numbers. Every vanilla case is the same object in a new state, food
    included: a pot of soup that's eaten leaves the pot with its markings. That also copies the dough's markings to an
    emptied baking tray, so `Carry.lua`'s scan drops those within a game minute (`dropEatenMarks`).
  - **Opening jars and unlabeled cans:** the recipe makes the lid, or the food, in Java (`RecipeCodeOnCreate`) and puts it in the
    inventory. `Crafting.lua` finds it there after the craft: new items always go last.
  - **Drying and machine washing:** a wet towel or dish cloth turns dry in Java (`InventoryItem.update`, clothes
    dryers), and a washing machine turns a dirty strip or rag into a clean one (`ClothingWasherLogic.update`), as a
    fresh item with nothing copied and no Lua hook. `Carry.lua` scans carried items every game minute (single player
    and server), remembers marked items that turn into another (`replaceType`: `ItemWhenDry`, else
    `ItemAfterCleaning`), and when one is gone copies its markings to the new item of that type in the same container
    (`carryScan`). A marked wet or dirty item put down, in a container, a dryer, a washer, or a vehicle goes on a
    list in global mod data (`ItemPersonalization_Drying`), with its item ID, the square it's on, and the items of
    its new type already there (`awayUpdate`). The scan follows the item while it can, and after a reload or an
    unload finds it again by ID on that square. On the floor the dry item keeps the wet one's ID
    (`IsoWorldInventoryObject.swapItem`); in a container it's a new item in the same container, and the one that
    wasn't there a minute ago gets the markings. Drying and washing run only while the area is loaded, with no
    catch-up, so the wet or dirty item is always seen first. In multiplayer, a restored item in a container is resent whole with
    `sendReplaceItemInContainer`; `syncItemFields` on the server only reaches items in a player's inventory.
  - **Hand washing:** washing a dirty strip or rag at a water source (`ISWashClothing:complete`) removes it and adds a
    new clean one. `Wash.lua` wraps `complete` to note the washed item, and `sendAddItemToContainer` to copy its
    markings onto the new item before vanilla sends it (`carryWashMarks`): only into the washer's inventory, only an
    item of the clean type, and only after vanilla took the dirty one out.
  - **Multiplayer:** the server sends the new item to the client before vanilla copies the `condition:` keys, so the
    same scan syncs each marked carried item once (`carryScan`); the owner sees the markings within a game minute.
  - **Crafting** (kilns, furnaces, and coffee machines too): `Crafting.lua` wraps `ISHandcraftAction:performRecipe` and
    `Actions.addOrDropItem`. For a craft's first product it works out what was used up, input by input
    (`CraftRecipeData.getDataForInputScript`), plans what each product gets (`planCraft`), and copies that onto each
    product before vanilla adds and sends it (`applyCraft`). `relationOf` tells the same item again by its types:
    `ReplaceOnUse`, `ReplaceOnDeplete`, `ReplaceOnExtinguish`, and `Unfired`. `isRemade` goes by the recipe's `Tags` and
    the types.
  - **Items made of parts:** vanilla keeps only the condition and sharpness of a head and handle apart, so each
    marking has a `part` field, such as `head:Base.HuntingKnife` (`linkMarks`). A product counts as separable if its
    script has `OnBreak`, or if it's in `SEPARABLE_TYPES`. The recipe's input flags say which item is the head and
    which the handle (`IsHeadPart`, `InheritSharpness`, `InheritCondition`). When the item comes apart, `shareMarks`
    matches each part to a piece by type first, then by head or handle.
  - **Breaking:** vanilla's `OnBreak` functions make the pieces. `Breaking.lua` wraps them and their three handlers, looks
    for the item each handler made (it isn't returned), and shares out the markings. On a server the pieces were
    already sent by then, so they're sent again.
  - **Gun magazines:** inserting one deletes it, and ejecting makes a new one. `Magazines.lua` wraps
    `ISInsertMagazine:loadAmmo` to keep its name and markings in the gun's mod data (`MAGAZINE_KEY`), and
    `ISEjectMagazine:unloadAmmo` and `sendAddItemToContainer` to give them to the new one before it's sent. Loose
    rounds lose a custom name when loaded: the game keeps only a count.
  - **Filling a sack:** `Sacks.lua` wraps `ISShovelGround:complete` and `ISGetCompost:complete`, and
    `sendAddItemToContainer`, like `Wash.lua`. Topping one up keeps the item.
  - **Evolved recipes:** the first ingredient swaps the pot, mug, or bread for the dish in Java
    (`EvolvedRecipe.addItem`). `EvolvedRecipes.lua` wraps `ISAddItemInRecipe:complete`, copies the markings to the dish,
    and syncs it.
  - **Clothing variants** (`ISClothingExtraAction`: hood up/down) and `InventoryItemFactory.CreateItem(item, type)` copy
    all mod data themselves.
  - **Drying racks** (`DryingCraftLogic`: hides, herbs) make their items in Java with no Lua hook, so names and markings
    are lost there.

## Layout

| File | What it does |
|---|---|
| `shared/ItemPersonalization/Core.lua` | Sandbox access, tool and paint rules, marking and name data, text cleanup, time, and wear formulas. |
| `shared/ItemPersonalization/Materials.lua` | What each item is made of, which markings it takes, and which skill etching or scoring it trains. |
| `shared/ItemPersonalization/PartList.lua` | Which parts an item has, and on which part and in which material a marking can go. |
| `shared/ItemPersonalization/DetectedParts.lua` | Works out the head and handle of items from other mods. |
| `shared/ItemPersonalization/RecipeMaterials.lua` | What the crafting recipes say about the items they make, by the XP they give. |
| `shared/ItemPersonalization/CraftRules.lua` | Which markings and names a craft passes on, and to which product. |
| `shared/ItemPersonalization/Parts.lua` | Which part of an item each marking is on, and sharing them out when it comes apart. |
| `shared/ItemPersonalization/Breaking.lua` | Gives the pieces of a broken item their markings. |
| `shared/ItemPersonalization/Crafting.lua` | The hook into crafting: finds what a craft uses up and applies `CraftRules.lua`. |
| `shared/ItemPersonalization/Sacks.lua` | Carries the name and markings of a sack that's filled. |
| `shared/ItemPersonalization/Magazines.lua` | Keeps a magazine's name and markings while it's in a gun. |
| `shared/ItemPersonalization/EvolvedRecipes.lua` | Carries the markings of a pot, mug, or bread to the dish made with it. |
| `shared/ItemPersonalization/LightSources.lua` | Carries the name and markings of a candle or lantern that's put out, dropped, or moved. |
| `shared/ItemPersonalization/Radios.lua` | Keeps the name and markings of a radio, walkie-talkie, or TV that's placed as furniture and picked up. |
| `shared/ItemPersonalization/Carry.lua` | Every game minute: markings back onto dried towels and machine-washed strips and rags, carried or not, names back onto emptied containers, multiplayer sync of replaced items. |
| `shared/ItemPersonalization/Wash.lua` | Carries markings from a dirty strip or rag to the clean one when it's washed by hand. |
| `shared/TimedActions/ItemPersonalizationEtchAction.lua` | Etch / score / scratch-out action; authoritative changes in `complete()`. |
| `shared/TimedActions/ItemPersonalizationWeldAction.lua` | Weld-mark / remove-weld-mark action; uses the torch and rods, may damage the item. |
| `shared/TimedActions/ItemPersonalizationEmbroiderAction.lua` | Embroider / unpick action; uses thread. |
| `shared/TimedActions/ItemPersonalizationPaintAction.lua` | Paint / paint-over / scrub-off action; uses paint or gasoline, dirties hands. |
| `client/ItemPersonalization/Nearby.lua` | Tools and materials nearby: finding, fetching, and putting them back. |
| `client/ItemPersonalization/Menu.lua` | Personalize submenu, text boxes, color picker, rename, admin options. |
| `client/ItemPersonalization/SandboxReset.lua` | Reset to Defaults button under the sandbox options. |
| `client/ItemPersonalization/Tooltip.lua` | Markings under the item tooltip. |
| `client/ItemPersonalization/Shine.lua` | The sheen on masterful markings. |
| `shared/ItemPersonalization/ItemDump.lua` | Debug command that writes which markings every item type takes to a file. |

## For other mods

### Which markings your items take

The mod works out what an item is made of from vanilla's data, and that decides which markings it takes. If it gets one of
your items wrong, use these functions to say what the item is made of and/or block marking types for it. Put your
definitions in a file in `media/lua/shared` so the client and the server agree.

```lua
setMaterials("MyMod.Jug", "plastic")            -- set what an item type is made of, overriding what the mod works out
setMaterialsByTag("mymod:plastic", "plastic")   -- set what an item with the given tag is made of
setParts("MyMod.Trident", "head:MyMod.Prongs", "handle:Base.LongStick") -- set the parts a player can pick from
block("MyMod.Radar", "weld")                    -- block a marking type (or "all") for a given item
blockByTag("mymod:electronic", "weld")          -- block a marking type for items with a given tag
```

- **When:** `OnGameBoot` fires once every mod's Lua has loaded, so the order of the mods doesn't matter.
- **Materials:** `metal`, `stone`, `glass`, `ceramic` (fired pottery), `bone`, `wood`, `hard` (any other hard thing), `cloth`
  (any part that can be sewn), `clay` (unfired), `dough`, `wax` (also soap), `cardboard` (also books and other thick paper), `leather`,
  `plastic`, `rubber`, `flesh` (meat, fish, and dead animals), `plant` (fruit and vegetables), `paper` (single sheets, bags), `film` (thin plastic, such as a bag), and `cord` (rope, cables).
- **Painted only:** `paper`, `film`, and `cord`, which cutting would ruin. Paint can be scrubbed off `film` and `cord`, but
  not off `paper`, `cardboard`, or `wax`.
- **Food:** only what's easy to tell takes markings, such as fish with vanilla's tag `FishMeat`. Name the rest: `setMaterials("MyMod.Yam", "plant")`. That also
  works for food with a seed tag.
- **Scored, etched, or both:** `clay`, `dough`, `wax`, `cardboard`, `leather`, `plastic`, `rubber`, `flesh`, and `plant` can be
  scored. `metal`, `stone`, `glass`, `ceramic`, `bone`, `wood`, and `hard` can be etched, and `metal` weld-marked too. Name
  both kinds if the item has parts of each: `"leather", "metal"` can be scored, etched, and weld-marked. Leave out parts
  that are too small to mark. If you name no materials, the mod works them out, and an item of yours that it scores that way
  isn't etched or weld-marked, even if it contains metal, unless it's spiked armor with one of vanilla's armor sounds
  (see "Armor sounds" above). Otherwise, only some vanilla items, such as the leather belt and the plunger, are both scored
  and etched without being named here (see "Etching and scoring" above).
- **Scoring skill:** Pottery for `clay`, Cooking for `dough`, Tailoring for `leather`, Butchering for `flesh`, Agriculture for
  `plant`, and Carving for `wax`, `cardboard`, `plastic`, and `rubber`. With several, the first of `clay`, `dough`, `wax`,
  `cardboard`, `leather`, `plastic`, `rubber`, `flesh`, and `plant` counts, whatever order you name them in. Any `dough`, `flesh`, or
  `plant` rules out painting.
- **Etching skill:** goes by the material too: Blacksmithing for `metal`, Masonry for `stone`, Glassmaking for `glass`,
  Pottery for `ceramic`, and Carving for `bone`, `wood`, and `hard`. With several, the first in that order counts. To
  change only the skill, use `ETCHING_TYPES` below.
- **The order only sets the default:** players choose the material if several fit the marking type.
- **Parts without `setParts`:** the mod works out a head and a handle by itself if your item's `OnBreak` function calls
  `OnBreak.HeadHandler` and `OnBreak.HandleHandler`, or a recipe makes only your item from a head (an input with the flag `IsHeadPart`
  or `InheritSharpness`) and a handle (an item whose name ends in `Handle`, `LongStick`, or `ShortBat`). To find out, it runs
  your function up to three times on an item that nobody has, without a player, in a sandbox: the handlers make nothing, other
  functions in `OnBreak` work, and everything else from the game or your mod does nothing. So give the handlers the item types
  as text in the function itself, not from a global table or function of your own. Only a `local` function that it calls
  still reaches the game, and the pieces that one makes don't count. Use `setParts` if the result is wrong, or for other parts
  than a head and a handle.
- **Parts (`setParts`):** each is a role and a full item type: `head:`, `handle:`, `left:`, `right:`, or only `:`. Each part
  takes what an item of its type takes, and has its own slots. If your item comes apart into items of those types or roles,
  each gets its own markings back (see below for items your own code takes apart). A part can have parts of its own. Two parts
  with the same role and type can't be told apart when the item comes apart, so avoid that. Without any parts, `setParts` makes
  the item one piece. An item you gave materials with `setMaterials` is one piece unless you also give it parts.
- **Marking types:** `etch`, `score`, `weld`, `embroider`, `paint`, or `all`. When blocked, they get no option in the menu.
  Markings an item already has stay visible but can't be removed anymore.
- **Tags:** only your own, not vanilla's (`base:`). Register them in your mod's `media/registries.lua` with
  `ItemTag.register("mymod:plastic")`. An item with several such tags has all of their materials. `setMaterials` for the
  item's type overrides its tags.
- **What still counts:** exclusions built into the mod. Items that never take a marking, such as bundles, tiny items, and
  placeable items won't be affected by these specifications.
- **Safeguards:** a call with an unknown name or tag changes nothing, returns `false`, and says why in `console.txt`.
  Vanilla tags are refused.

**Example:**

```lua
Events.OnGameBoot.Add(function()
    if not (ItemPersonalization and ItemPersonalization.setMaterials) then return end
    ItemPersonalization.setMaterials("MyMod.Jug", "plastic")           -- plastic, can be scored and painted
    ItemPersonalization.setMaterials("MyMod.Helmet", "metal", "cloth") -- etch, weld-mark, embroider, and paint
    ItemPersonalization.setMaterials("MyMod.Sheath", "leather", "metal") -- score, etch, weld-mark, and paint
    ItemPersonalization.setMaterialsByTag("mymod:plastic", "plastic")  -- all items with your tag
    ItemPersonalization.setParts("MyMod.Trident", "head:MyMod.Prongs", "handle:Base.LongStick") -- two parts to pick from
    ItemPersonalization.block("MyMod.Radar", "weld")                   -- no weld-marks
    ItemPersonalization.block("MyMod.Sticker", "all")                  -- no markings at all
    ItemPersonalization.blockByTag("mymod:electronic", "weld")         -- all items with your tag
end)
```

### Other settings and functions

```lua
ItemPersonalization.getMarks(item)                           -- Read-only check of an item's markings
ItemPersonalization.NO_HARD_PARTS_CATEGORIES.Material = true -- stop etching for a category
table.insert(ItemPersonalization.SHARP_TOOL_TAGS, "SAW")     -- items with this vanilla tag can etch
table.insert(ItemPersonalization.SCRATCH_TOOL_TAGS, "SAW")   -- items with this vanilla tag can only scratch out
ItemPersonalization.WELD_WHEN_EMPTY_TYPES["MyMod.ButaneTank"] = true -- add an item that can only be welded once it's used up
ItemPersonalization.WELDING_ROD_TYPES["MyMod.Rods"] = true   -- add an item that works as welding rods
table.insert(ItemPersonalization.UNPICK_TOOL_TAGS, "SHEAR")  -- items with this vanilla tag can unpick
ItemPersonalization.ETCHING_TYPES["MyMod.Statue"] = "stone" -- the material that decides which skill etching trains
ItemPersonalization.PAINTS["MyMod.GoldPaint"] = { style = "can", r = 0.85, g = 0.7, b = 0.2 } -- add a paint
ItemPersonalization.DELICATE_TYPES["MyMod.Photo"] = true     -- mark an item as delicate (paint can't be scrubbed off)
table.insert(ItemPersonalization.SCORING_TOOL_TAGS.leather, "SAW") -- items with this vanilla tag can score this material
table.insert(ItemPersonalization.BUNDLE_PATTERNS, "Crate$")  -- add a Lua pattern of bundle types (never markable)
table.insert(ItemPersonalization.NOT_WELDABLE_TAGS, "SCREWDRIVER") -- items with this vanilla tag can't be weld-marked
ItemPersonalization.SEPARABLE_TYPES["MyMod.Kit"] = true      -- add a crafted item that can come apart but doesn't have OnBreak
ItemPersonalization.giveBackMarks(kit, part)                 -- gives a part you made its own markings back when separated
ItemPersonalization.REMADE_TYPES["MyMod.Ore"] = true         -- a raw material whose markings never survive a craft
```

Items with an `OnBreak` function in their script are already handled. Crafted from parts, they give the parts their markings
back when they break if the function makes them with vanilla's `OnBreak.HeadHandler` and `HandleHandler`. The function can be
in a table of your own. For an item
your mod takes apart in its own code, add it to `SEPARABLE_TYPES`, and call `giveBackMarks` for each part, before you send
the part to clients. It gives the part the markings it had, and those made on the whole item, in place of its own.

### Check your items

To see which markings your items take, load a game in debug mode (`-debug`) with your mod on, and run this in the Lua
console:

```lua
ItemPersonalization.dumpItems("mymod")
```

It writes one line per item type, vanilla's included, to `mod_storage\itempersonalization\items-mymod.csv` in the game's
profile folder (`Zomboid` in your user folder, unless you use `-cachedir`). The game may freeze for a moment. It needs
game version 42.23 or later.

| Column | What it says |
|---|---|
| `type`, `category`, `metal` | The item's full type, its display category, and whether vanilla counts it as containing metal. |
| `unmarkable` | It takes no markings, whatever else matches (bundles, placeable, tiny, or thin items, and such). |
| `rename`, `etch`, `embroider`, `paint` | Whether it can be renamed or take that marking. |
| `etchmaterial` | The materials it can be etched in, which decide the skill: one entry per part that can be etched, and `wood/glass` if a player can choose, the default first. |
| `score` | The same for scoring. |
| `weld` | `yes`, or `when empty` for `WELD_WHEN_EMPTY_TYPES`. Gasoline or strong alcohol in an item isn't considered. |
| `scrub` | Whether paint can be scrubbed off it. |
| `materials` | Everything the whole item is made of. |
| `parts` | The parts a player can pick from. |

A line with only `no item` or `error` is a type the game couldn't make an item of, or that the mod couldn't read.

## Versions

The Workshop item changes only when a version is released. Each release is tagged `vX.Y.Z` and listed under
[Releases](https://github.com/Fungusfriend/item-personalization/releases), with its notes in
[CHANGELOG.md](CHANGELOG.md). `main` can have changes that aren't released yet.

## Testing

See [TESTING.md](TESTING.md). Offline tests: `.\tests\run-tests.ps1` (needs LuaJIT).

## Removing the mod

Custom names stay (they're vanilla data). Markings stay in the item's mod data but stop showing.

## Contributing

Bug reports, fixes, and translations are welcome: see the shared
[contributing guide](https://github.com/Fungusfriend/.github/blob/main/CONTRIBUTING.md).

## License

Copyright (C) 2026 Fungusfriend. Licensed under the GNU General Public License v3.0 or later (GPL-3.0-or-later):
see [LICENSE](LICENSE). A copy ships with the mod in `Contents/mods/ItemPersonalization/LICENSE`.