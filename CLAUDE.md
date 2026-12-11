# RP Item Manipulation

## Scope
- Roleplay item personalization: rename any item; etch, embroider or paint image descriptions or text onto items;
  scratch out, unpick, paint over or scrub off markings. Markings live in item mod data (`RPIM_Marks`) and show in an
  extra box under the item tooltip.
- Server and client. Rules live in `shared/RPItemManipulation/Core.lua` so the server re-checks what the client offered.
- "Carving" in code and text means only vanilla's Carving skill, which etching trains. The marking is "etching".

## Multiplayer rules (Build 42)
- `syncItemModData()` only sends from the server. Item changes from the client go through `item:syncItemFields()`
  (vanilla Rename does this; it carries name, custom-name flag, condition and mod data).
- Markings change in the `complete()` of `RPItemManipulationEtchAction`, `...EmbroiderAction` and `...PaintAction`
  (server in MP). B42 rebuilds the action on the server by calling `new()` with fields named like its parameters
  (`NetTimedAction.set`): keep parameter and field names equal. A nil field is sent as a null marker and arrives as nil,
  so nil parameters are safe.
- Character visuals changed on the server (`addDirt`) don't reach clients: finger-paint dirt goes on in `perform()`.
- Removals pass the marking's `markKey` with its index, because unpicking and scrubbing shift later lines up.
- Which items take what: `isEtchable`, `isEmbroiderable` (an item can be both: clothing without a `FabricType`, minus
  `SOFT_ONLY_LOCATIONS` / `HARD_ONLY_LOCATIONS`), `isPaintable` = either. All markings share `PersonalizationSlots`.
- Tooltip: `ISToolTipInv.render` is wrapped; the Java tooltip has no Lua hook. Don't use mod data `Tooltip`
  (`InventoryItem.setTooltip`): it replaces the item's script tooltip.
- After a game update, check in the bytecode dump: `NetTimedAction.set`, `InventoryItem.syncItemFields`,
  `SyncItemFieldsPacket` (still carries mod data?), `InventoryItem.DoTooltipEmbedded`, `IsoGameCharacter.addDirt`, the
  `ItemTag` constants and body locations in `Core.lua`, and the paint item types in `PAINTS`.

## Testing
- `tests/run-tests.ps1` runs the offline tests (LuaJIT with stubs for the game API).
- In-game checks are in `TESTING.md`.
