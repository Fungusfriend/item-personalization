# Item Personalization

## Scope
- Roleplay item personalization: rename any item; etch, score, weld-mark, embroider, or paint image descriptions or text
  onto items; scratch out, unpick, paint over, scrub off, or (welds) take off markings. Markings live in item mod data
  (`condition:ItemPersonalization_Marks`) and show in an extra box under the item tooltip.
- Server and client. Rules live in `shared/ItemPersonalization/`, so the server re-checks what the client offered:
  `Materials.lua` for which markings an item takes, `Core.lua` for the rest.
- One menu option per marking type: the player describes the marking, with words in double quotes. All are stored as
  `KIND_IMAGE`.
- "Carving" in code and text means only vanilla's Carving skill. The marking is "etching".
- Etching trains the material's skill (`etchingPerk`, `ETCHING_PERKS`), which also sets its speed, wear, and wording.
  `etchingMaterial` is only for that, and kept apart from `materialsOf`, which decides the markings: a car door is metal to
  the first and `hard` to the second, so it isn't weld-marked. Fix a wrong skill in `ETCHING_TYPES` / `ETCHING_PATTERNS`.
- `ITEM_MATERIALS` lists vanilla items whose hard material vanilla doesn't name, or with several materials, and both functions
  go by it. The order counts: the first material that fits a marking type decides its skill and tools, so the main one comes
  first. Naming a metal allows weld-marking: rule it out in the `NOT_WELDABLE_` lists where a torch would ruin the item. Leave
  out parts too small to mark. Items of one soft material go in `MATERIAL_TYPES`; an item is in one list only (a test checks).
- Armor is told by its hit sound (`ARMOR_SOUNDS`), so don't list armor that has one, unless the sound is wrong: the lists go
  first. `knownMaterials` is the list or the sound: use it, not `ITEM_MATERIALS`, to ask what an item is made of. `BreakSound`
  only counts for Kevlar, and is wrong for some others.
- `RecipeMaterials.lua` reads the recipes' XP once per session. Recipes have no products until a world loads
  (`ScriptManager.PostWorldDictionaryInit`), so don't ask it earlier, such as in `OnGameBoot`: an empty result isn't kept.
  Ingredients aren't used: they're too mixed to tell the material, and in electrical recipes they include tin cans.
- Scoring is etching for softer material (unfired clay, dough, wax, cardboard, leather, plastic, rubber, flesh, plant). It shares
  `ItemPersonalizationEtchAction` (`method = "score"`) and trains the material's skill (`SCORING_PERKS`). An item
  takes both only where its hard part is stated (`ITEM_MATERIALS`, `setMaterials`): don't go by `hasMetal` for a scorable
  item, except armor that sounds like leather or padding (`ARMOR_SOUNDS_WITH_METAL`). Scratch Out goes by the marking (`scratchMethod`), and the action refuses another method. Wood stays with etching.
- Weld-marking (what players see; the code says weld) is for etchable items with metal (`isWeldable`: vanilla's
  `hasMetal`, minus aerosol cans and the `NOT_WELDABLE_` lists), next to etching. Only welding removes a weld
  (`ACTION_UNWELD`): keep it out of the other removals' `PREDICATES`. The menu puts the welder mask on; `ItemPersonalizationWeldAction` only checks
  that the character has one, since worn state may reach the client late. No welding or removing welds on filled tanks,
  or items holding gasoline or strong alcohol (`weldRisk`).
- Parts and materials (`PartList.lua`): `IPers.spots(item, method)` is the one answer to where a marking can go (part, and
  materials with the default first). `takesMarking`, the menu, and the server's check (`findSpot`) all go by it. A part is asked
  as an item of its own type (`sampleOf`), so fix a wrong part in `ITEM_PARTS` and a wrong material in `Materials.lua`. Tools,
  skill, and delicacy go by the marking's target and material (`markTarget`, `markMaterial`), never by the whole item. Wear,
  `weldRisk`, and worn state go by the whole item.
- `ITEM_PARTS` is from `OnBreak.lua` and the recipes. After a game update, run `tests/Dump-Items.ps1`: its `Parts:` lines say
  where the list differs from what the game's `OnBreak` functions give. Expected are broken handles, blades without a tang, and
  heads that only a recipe gives back.
- Parts of other mods' items (`DetectedParts.lua`) are worked out once per type, from the item's `OnBreak` function and the
  recipes. `ITEM_PARTS`, `setParts`, and stated materials go first, and vanilla's own items never get here (`isVanilla`): fix
  those in the list. Rather no answer than a guess: if sources are ambiguous, the item is one piece.
- It runs other mods' code, so keep it to a throwaway item without a player, in the sandbox (`tryBreak`: `setfenv`, `BASICS`), and
  always put the function's globals back. Never replace the game's own globals for it. A caught error still goes in the
  game's log, with a stack trace, so a global that's missing in the sandbox does nothing instead of failing. Give functions
  that may fail a name: without one, the error's message is lost. A `local` helper of the function keeps the real globals.
- The sandbox needs the mod's function, not `Breaking.lua`'s wrapper around it: `breakWrappers` leads from one to the other.
- `OnBreak` in a script can name a function in any global table (`findFunction`), not only in `OnBreak`. `Breaking.lua` wraps
  all that scripts name.
- A part has one name on an item, the one its markings already have (`collect`), or `shareMarks` would give back only some.
- Food goes by what it's in: `heldIn` gives the empty container, and `materialsOf`, `etchingMaterial`, `materialChoices`, and
  `slotsOf` ask that instead, so nothing changes when it's emptied. `containerType` is the one answer to which container
  that is, also for `relationOf`. Don't go by `hasMetal` or `CannedFood` alone: mods set the flag for candy packs and glass
  jars. Packaging that leaves nothing is listed by type. Food is never weld-marked (`isNeverWeldable`).
- Sealed jars and cookie dough on a tray have parts (`foodParts`). Filling, opening, and emptying one goes through
  `containerMarks`, which links the container's markings to its part and back. Packed food, flesh, and plants hand nothing on in a craft
  (`losesMarksInCraft`), except to what `SAME_FOOD` names, which is the same item again. Baked cookies keep only the tray's: baking keeps the item and has no hook, so `getMarks` leaves out the
  dough's (`isBakedCookies`). Never read `DATA_KEY` past it. What Java makes in `OnCreate` (jar lids, unlabeled cans) is found at the end of the inventory
  (`carryMade` in `Crafting.lua`).
- Vanilla's flesh and plants go by the fish tag, `CustomEatSound`, and `FoodType` (`foodMaterial`), and heads by tag. Wrong answers go in
  `NOT_FLESH_OR_PLANT`, missing ones in `MATERIAL_TYPES`. The tag and the sound count in all mods. Keep `FoodType` to
  vanilla items (`getExistsAsVanilla`; `isVanilla` is false once a mod changes the item): in other mods, it's often wrong, and they name
  theirs with `setMaterials`. Weigh the type, not the item,
  which gets lighter as it's eaten. What's a plant isn't tiny (`isWholePlant`), though vanilla tags potatoes and corn as seeds.
  Pumpkin seeds get an eaten pumpkin's markings from vanilla, so `dropEatenMarks` takes them off.
- An item that can never take a marking type gets no option for it. Grey an option out, with the reason in its tooltip,
  only for what the player can change: missing tools, no room, darkness, a filled tank.

## Multiplayer rules (Build 42)
- `syncItemModData()` only sends from the server. Item changes from the client go through `item:syncItemFields()`
  (vanilla Rename does this; it carries name, custom-name flag, condition, and mod data).
- Markings change in the `complete()` of `ItemPersonalizationEtchAction`, `...EmbroiderAction`, `...PaintAction`, and
  `...WeldAction` (server in MP). B42 rebuilds the action on the server by calling `new()` with fields named like its
  parameters (`NetTimedAction.set`): keep parameter and field names equal. A nil field is sent as a null marker and
  arrives as nil, so nil parameters are safe.
- Character visuals changed on the server (`addDirt`) don't reach clients: finger-paint dirt goes on in `perform()`.
- Removals pass the marking's `markKey` with its index, because unpicking, scrubbing, and removing welds shift later
  lines up.
- Which items take what (`Materials.lua`): `materialsOf` says what an item is made of, `MARKING_RULES` which materials each
  marking type needs or is ruled out by, and `isUnmarkable` and `NEVER_TAKES` what never takes one whatever it's made
  of. Other mods add to those with `setMaterials`, `setMaterialsByTag`, `block`, and `blockByTag`, which must refuse a tag
  that isn't registered: `hasTag(nil)` is true for items whose script names one. Change those, not the answers built on them: `isEtchable`, `isScorable` (`scoringMaterial`), `isEmbroiderable` (an item can be etched and
  embroidered: clothing without a `FabricType`, minus `SOFT_ONLY_LOCATIONS` / `HARD_ONLY_LOCATIONS`, `SOFT_TYPES`, and `SOFT_PATTERNS`; leather clothing is
  scored and embroidered), `isPaintable` (any material but dough, flesh, and plant).
  Bundles (`BUNDLE_PATTERNS`), placeable items (`isPlaceable`: `Moveable` with a world sprite, a script world sprite
  such as generators, `PLACED_TYPES` traps), craft-used items (`isCraftUsed`: a double-click recipe or
  `CRAFT_USE_PATTERNS`, packed tents and sleeping bags; not candles and lanterns, `isFlameSource`, or seed packets,
  `isSeedPacket`, which leave an `_Empty` packet), thin items (`isThin`: thread, line, twine, wire, steel wool), tiny ones
  (`isTiny`: seeds, needles, nails, quicklime), and adhesive bandages (`UNMARKABLE_TYPES`) take nothing, whatever else matches
  (`isUnmarkable`). Placing and picking up, or taking apart, would lose or hide markings (`ISMoveableSpriteProps`,
  `ISTakeGenerator`, `TrapBO`, `ISRemoveTrapAction`), and nothing shows them in the world. Placeable items other than
  radios, TVs, and trophies can't be renamed either (`isRenamable`): they come back with their default name. Nor can packed tents
  and sleeping bags (`isPacked`), which unpack into placeable ones. All markings share the slots of the item, or of
  the part they're on (`maxMarks`: `MinimumSlots`, plus one per `SLOT_WEIGHTS` size reached).
- Plastic and rubber have no vanilla tag: they're listed in `MATERIAL_TYPES` and `MATERIAL_PATTERNS`, with leather clothing
  without a `FabricType`, cardboard, paper, film (plastic bags), and cord (rope). The last three are only painted: cutting
  would ruin them. Literature is `cardboard` if it's thick (`isThickPaper`), else `paper`. Bone is etched
  though its categories are excluded (`isBone`). Radios, walkie-talkies, ham radios, and TVs are placeable but
  markable and renamable (`keepsMarksPlaced`), and so is the Deer Head Trophy (`isTrophy`, by its tiles): `Radios.lua` carries their names and markings through placing and picking
  up. The game adds "(On)" to their names itself, also in `getDisplayName`: read names with `customName` or
  `nameToEdit`.
- Tools and materials come from vanilla's crafting list, `CraftRecipeManager.getAllItemsFromContainers` (`Nearby.items`,
  client only), which the menu passes to the `find...` functions. Don't search bags recursively: only what the inventory
  and loot windows list is in reach. By the time an action runs, everything is in the main inventory.
- `Nearby.items` keeps only what passes `IPers.maybeSupply`, and `Menu.fill` calls it once, since Lua checks on thousands
  of items make the menu hitch. A new tool or material has to pass it too: add its tag list to `supplyTagLists`, or its
  type to the check. The answer is remembered per type, but not for fluid containers: picking up furniture moves its
  container to the item (`GameEntityFactory.TransferComponents`).
- Adding and removing markings needs light (`isTooDark`, vanilla's `tooDarkToRead`; always false on the server, so only
  the client checks). Renaming and the Admin options don't.
- Paint can't be scrubbed off delicate items (`isDelicate`). Spray paint has the can's own color (`paintColor`). Admins
  (`canEditMarks`: the `EditItem` capability, or debug mode) bypass every rule but the text limits (`adminAddMark`,
  `adminRemoveMark`, `Menu.onAdminRename`), on the client, like Rename. Custom markings (`METHOD_CUSTOM`) are theirs
  only: shown as written, and in no removal's `PREDICATES`. Where an admin's marking can go is `adminSpots`, not `spots`:
  every part, whatever it takes. `skill` is the level of the word they picked (`ADMIN_SKILLS`), or of the sheen on a custom
  marking, and nil for neither.
- Controls added to vanilla's text box go in with `addControlRow` (`Menu.lua`), which also makes them work with a gamepad. It
  takes one per text box. After a game update, check that `ISTextBox` still has `yes`, `no`, and `entry`, and still uses
  `joypadIndexY` 1 for the text and 0 for the buttons.
- A new sandbox option goes in `sandbox-options.txt`, `IPers.DEFAULTS`, and `Sandbox.json`; a test compares them.
  `SandboxReset.lua` adds the Reset to Defaults button to the game's three option screens. It knows tick boxes and
  number boxes: another option type needs handling there.
- XP options go by skill, not by marking type: give XP with `IPers.giveXp`. A skill that a marking newly trains needs an
  entry in `XP_OPTIONS`, or it gives none.
- Embroidery takes the thread's color (`threadColor`): the spool's own, else `THREAD_COLORS`, which has the vanilla
  threads that have none. A mark without a color, as older ones, shows in light blue.
- Tooltip: `ISToolTipInv.render` is wrapped; the Java tooltip has no Lua hook. Don't use mod data `Tooltip`
  (`InventoryItem.setTooltip`): it replaces the item's script tooltip.
- A marking stores its maker's level as `skill`, read before the XP is given, in the skill that marking type trains.
  `formatMark` picks the text by it (`_Crude`, `_Expert`, `_Masterful` keys: whole texts, since word order differs by
  language), and `Shine.lua` draws the sheen of level 10. A new marking type needs all four texts. A field added
  to a marking has to be copied in `copyMarkList` and `withPart` (`Parts.lua`), or crafting and drying lose it.
- Crafting makes new items and copies no mod data. `Crafting.lua` wraps `ISHandcraftAction:performRecipe` and
  `Actions.addOrDropItem` to copy names and markings onto each product before vanilla adds and sends it. It finds what
  was used up; the rules (kept items, fuel, the same item again, remade items, size threshold, merging) are in
  `CraftRules.lua` and the README's Crafting section. `relationOf` in `Core.lua` tells the same item again. Drying racks have no Lua hook.
- Markings on an item made of parts have a `part` (`Parts.lua`), so each part gets its own back when the item is taken
  apart (`CraftRules.lua`) or breaks (`Breaking.lua`). `OnBreak` functions have to be wrapped before the first item
  breaks, because Java looks each one up once and keeps it.
- Other swaps: hand washing (`Wash.lua`), filling a sack (`Sacks.lua`), ejecting a magazine
  (`Magazines.lua`: its name and markings wait in the gun's mod data), the first ingredient of an evolved recipe
  (`EvolvedRecipes.lua`), and putting out, dropping, or moving a lit light source (`LightSources.lua`).
- `syncItemFields` sends a name only while the custom-name flag is on, and mod data only if there is some. So
  `clearCustomName` syncs the default name with the flag on first, and a stored name is dropped with `false`, not nil.
- Names: set them with `setCustomName`, never `item:setName` alone. Lit light sources, empty seed packets,
  and filled containers in `CONTENTS_NAMES` add to the name ("(Lit)", "(Empty)", "of Dirt"), and `NAME_KEY` keeps the
  player's part. A pot's name waits in `NAME_KEY` while it holds food. Vanilla copies the key to the emptied container,
  and `Carry.lua` puts the name back (`restoreName`).
- `DATA_KEY` starts with `condition:` so vanilla copies it when an item is used up and replaced
  (`copyConditionModData`). Never edit a stored list or entry in place: the old and new item share it until reload.
  `Carry.lua` scans carried items every game minute (SP and server): dried towels and machine-washed strips and rags
  (`replaceType`) get their markings back, and each marked item is synced once in MP, because the server sends the
  replacement before the copy. Marked wet or dirty items put down go on a list in global mod data (`ItemPersonalization_Drying`; `awayUpdate`), found again by item ID on their
  square after a reload. Keep Java calls in `Carry.lua` and the decisions in `Core.lua`. On the server,
  `syncItemFields` only reaches items in a player's inventory: restored items in containers go out with
  `sendReplaceItemInContainer(c, item, item)`.
- Rename and Restore follow vanilla's write lock (`Literature.getLockedBy`, `isLockedFor`); Restore needs a script
  display name that isn't the full type (`originalName`).
- Etching wear follows vanilla's crafting (`CraftRecipeData.processKeepInputItem`): `InventoryItem.damageCheck` rolls for
  the tool, and `itemWearOdds` copies its odds for the etched item. The game gives every item 10 condition and a
  `getConditionLowerChance` of 10, so check `IPers.hasCondition` for the marked item (not for tools, which wear as in
  crafting). After a game update, check `damageCheck`, `sharpnessCheck`, and `getMaintenanceMod`, that
  `processKeepInputItem` still passes 3 for `MayDegradeLight` (`WEAR_MULTIPLIER`: Lua can't read it), that
  `getLoadedScriptBodies` still holds pairs of mod ID and text, and that both defaults are still 10
  (`Item.conditionMax`, `Item.conditionLowerChance`).
- After a game update, compare item dumps from before and after it: a changed armor sound changes the item's material. Check
  that `InventoryItem.getWeaponHitArmourSound` and `getBreakSound` are still there.
- After a game update, check `OutputMapper.getPatternForResult`, `InputScript.getPossibleInputItems` / `isAcceptsAnyItem`,
  `InventoryItem.isVanilla`, and `LuaManager.getFunctionObject` (still splits the name at dots?) for `DetectedParts.lua`. Also
  that Lua still has `setfenv` and `getfenv` (`se.krka.kahlua.stdlib.BaseLib`): without them, `OnBreak` functions tell no parts.
- After a game update, check for food: `InventoryItem.getStringItemType` still gives `CannedFood`, `ItemTag.PRESERVED_FOOD` and
  the recipes `MakeJar` and `OpenJarOfFood` are still there, `RecipeCodeOnCreate` (`applyLidCondition`, `openMysteryCan`,
  `openDentedCan`, `openWaterCan`) still adds to the character's inventory, `ItemContainer.AddItem` still adds at the end,
  and `CraftRecipeData.getAllConsumedItems` still works after `performRecipe`. Also, in the item dumps, that new
  food is scorable only if it should be (`foodMaterial`), and that the trophy's tiles are still `camping_01_17` and `_18` with the `MoveType` `WallObject`: a `WallOverlay` is drawn into
  the wall, without an object to hold the markings.
- After a game update, check that `IsoWorld.init` still calls `PostWorldDictionaryInit` before it triggers
  `OnLoadMapZones`, and `CraftRecipe.getXPAward` / `getOutputs` and `OutputScript.getOutputMapper` (`RecipeMaterials.lua`).
- After a game update, check in the bytecode dump: `NetTimedAction.set`, `InventoryItem.syncItemFields`,
  `SyncItemFieldsPacket` (still carries mod data?), `InventoryItem.DoTooltipEmbedded`, `IsoGameCharacter.addDirt`,
  `IsoPlayer.tooDarkToRead` (still false for a player that isn't local?), `InventoryItem.hasMetal`, vanilla's timed
  action `Welding` (animation, sound, and torch model), the
  `ItemTag` constants (including `CLAY_TOOL` and `LEATHER_*`), and body locations in `Materials.lua`, the paint item types in
  `PAINTS`, `Literature.getLockedBy`, `Item.getDisplayName` (falls back to the full type?), and for crafting
  `HandcraftLogic.getRecipeData` / `getCreatedOutputItems`, `CraftRecipeData.getDataForInputScript` /
  `processDestroyAndUsedItems` (still skips fluid containers, still runs after the products are handed out?), and
  `InputScript.isUsesPartialItem`, `CraftRecipe.getTags` (still names such as `Forge` and `KilnSmall`?),
  `InputScript.isHeadPart` / `inheritSharpness` / `inheritCondition`, `InventoryItem.getOnBreak`, and
  `InventoryItem.setBroken` (still calls `OnBreak` except on a client?); for replaced items
  `InventoryItem.copyConditionModData` (still copies the `condition:`
  prefix?), `ItemUser.UseItem` (still calls `copyConditionStatesFrom`?), `InventoryItem.getItemWhenDry`, and
  `InventoryItem.update` (drying still makes a fresh item?), `IsoWorldInventoryObject.swapItem` (still keeps the item
  ID?), `ClothingDryerLogic.update` (dry item still in the dryer's container?), `ItemContainer.addItem` (still adds to
  the processed items?), `ClothingWasherLogic.update` (clean item still new in the washer's container?),
  `ItemContainer.Remove` (still clears the item's container?), item IDs still saved in `InventoryItem.save`/`load`,
  `ReplaceInventoryItemInContainerPacket` (client still removes by old ID, then adds the whole item?). In vanilla Lua:
  `ISWashClothing:complete` still removes an `ItemAfterCleaning` item, then adds the clean one and calls
  `sendAddItemToContainer`; bundle types still end in `Bundle` or `Stack(s)`; `ISHandcraftAction:performRecipe` still
  calls `Actions.addOrDropItem` for each output, and a fired item's type is still the unfired one's without `Unfired`.
  `OnBreak.HeadHandler`, `HandleHandler`, and `GroundHandler` still take the item, the player, and the new type first, and
  still put the piece in the item's container, on the ground, or in the zombie.
  `ISShovelGround` and `ISGetCompost` still call `sendAddItemToContainer` with the filled sack, and
  `ISAddItemInRecipe:complete` still puts the dish in `self.baseItem`.
  `ISInsertMagazine:loadAmmo` and `ISEjectMagazine:unloadAmmo` still move the magazine, the second still calls
  `sendAddItemToContainer`, and `SyncHandWeaponFieldsPacket` still sends the gun's mod data.
  `ISTextBox:enableColorPicker` still has `colorBtn`, `ISColorPickerHSB` still calls its picked function with a color,
  and `ISInventoryTransferAction` still merges transfers without a callback only.
  `ISInventoryPaneContextMenu.getContainers` still lists what crafting can reach,
  `CraftRecipeManager.getAllItemsFromContainers` still leaves out items in nested bags, and
  `ISCraftingUI.ReturnItemToContainer` still puts items back.
  For radios and TVs: `Moveable.getName` still adds "(On)" with `IGUI_ClothingNaming`,
  `ISMoveableSpriteProps:placeMoveableInternal` still copies the item's mod data to the object, and
  `pickUpMoveableInternal` still makes the item with `self:instanceItem`.
  For light sources: `ReplaceOnExtinguish` still set on every lit one, `ISLitCandleExtinguish` and
  `ISHurricaneLanternExtinguish` still call `sendReplaceItemInContainer`, `ISDropWorldItemAction:complete` still calls
  `sendAddItemToContainer` with the unlit item, and `ISTransferAction:transferItem` still returns it.

## Testing
- Before and after a change to which items take which markings, run `tests/Dump-Items.ps1 <name>` and compare the files. It
  writes the same dump as `ItemPersonalization.dumpItems` in game (`ItemDump.lua`, `TESTING.md` case 130), with a
  dedicated server and the mods deployed to the dump profile. Always compare: the offline tests only know a few sample
  items. A new rule about item types needs a column there. Leave out what differs between items of one type, such as
  liquids. The server writes it in `OnLoadMapZones`, once recipes have products.
- Make item dumps in `C:\Development\PZ-Dev-Dump-NoSteam`, the script's default profile, so their history stays in one
  place: `mod_storage\itempersonalization\items-<date>-<name>.csv` in it.
  - Don't pass `-DevRoot` to dump in a throwaway profile, unless the user asks for that or turns down the deploy.
  - Deploying there, or changing which other mods are in it, needs the user's OK: ask, with the exact command. The dump
    itself doesn't. Setup and commands are in `TESTING.md`, "Item dump without the game".
  - Name dumps `<topic>-<before or after>`, such as `armor-sounds-before`. The script puts the date in front, so leave it
    out. It stops if today's dump of that name exists: pass `-Force` only to replace a dump that's wrong or outdated, never
    a "before" dump once the change is deployed. Don't delete or rename old dumps.
  - The script dumps whatever is deployed there, not the working tree. Before each dump, check that the deployed version
    and the other mods (the script's `Mods:` line) are the ones you mean to compare.
- `tests/run-tests.ps1` runs the offline tests (LuaJIT with stubs for the game API). LuaJIT has `next()`, and the game's Lua
  doesn't.
- In-game checks are in `TESTING.md`.
