# RP Item Manipulation

## Scope
- Roleplay item personalization: rename any item; carve image descriptions or text onto hard goods; scratch carvings
  out. Carvings live in item mod data (`RPIM_Carvings`) and show in an extra box under the item tooltip.
- Server and client. Rules live in `shared/RPItemManipulation/Core.lua` so the server re-checks what the client offered.

## Multiplayer rules (Build 42)
- `syncItemModData()` only sends from the server. Item changes from the client go through `item:syncItemFields()`
  (vanilla Rename does this; it carries name, custom-name flag, condition and mod data).
- Carving and embroidery changes happen in `RPItemManipulationCarveAction:complete()` and
  `RPItemManipulationEmbroiderAction:complete()` (server in MP). B42 rebuilds the action on the server by calling
  `new()` with fields named like its parameters (`NetTimedAction.set`): keep parameter and field names equal. A nil
  field is sent as a null marker and arrives as nil, so nil parameters are safe.
- Carvable and embroiderable items never overlap: `isCarvable` returns false for anything `isEmbroiderable`.
- Tooltip: `ISToolTipInv.render` is wrapped; the Java tooltip has no Lua hook. Don't use mod data `Tooltip`
  (`InventoryItem.setTooltip`): it replaces the item's script tooltip.
- After a game update, check in the bytecode dump: `NetTimedAction.set`, `InventoryItem.syncItemFields`,
  `SyncItemFieldsPacket` (still carries mod data?), `InventoryItem.DoTooltipEmbedded`, and the `ItemTag` constants in
  `Core.lua`.

## Testing
- `tests/run-tests.ps1` runs the offline tests (LuaJIT with stubs for the game API).
- In-game checks are in `TESTING.md`.
