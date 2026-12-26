-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: candles and hurricane lanterns keep their name and markings when put out.

    A lit light source and its unlit version are two item types, so lighting one or putting it out makes a
    new item with its default name and no markings. Lighting, putting out, and refilling by crafting are covered by
    Crafting.lua's hook. This file covers the timed actions (the server runs their complete() in multiplayer):
      * Putting it out (ISLitCandleExtinguish, ISHurricaneLanternExtinguish, also run when a lit one is
        unequipped): sendReplaceItemInContainer gets both items, so it's wrapped to carry them to the new one
        before vanilla sends it.
      * Dropping a lit one (ISDropWorldItemAction): complete is wrapped to note the lit item, and
        sendAddItemToContainer to carry them to the unlit one before vanilla
        sends it.
      * Moving a lit one to another container (ISTransferAction:transferItem, single player): it returns the
        unlit item, which gets them then. In multiplayer the server moves the item as it is, still lit.
    IPers.carryLight decides, and only for a lit item and its own unlit type.
]]

require "TimedActions/ISDropWorldItemAction"
require "TimedActions/ISTransferAction"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local dropping -- { item, container } while a lit light source is being dropped

local function carry(source, output)
    if IPers.carryLight(source, output) then
        IPers.log("light source: name or markings moved to " .. tostring(output:getFullType()))
    end
end

local function tryCarry(source, output)
    local ok, err = pcall(carry, source, output)
    if not ok then IPers.log("light source: " .. tostring(err)) end
end

if sendReplaceItemInContainer then
    local vanillaSendReplace = sendReplaceItemInContainer
    function sendReplaceItemInContainer(container, oldItem, newItem, ...)
        if oldItem and newItem then tryCarry(oldItem, newItem) end
        return vanillaSendReplace(container, oldItem, newItem, ...)
    end
end

if ISDropWorldItemAction and ISDropWorldItemAction.complete and sendAddItemToContainer then
    local vanillaSendAdd = sendAddItemToContainer
    function sendAddItemToContainer(container, item, ...)
        if dropping and item and container == dropping.container then tryCarry(dropping.item, item) end
        return vanillaSendAdd(container, item, ...)
    end

    local vanillaComplete = ISDropWorldItemAction.complete
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISDropWorldItemAction:complete(...)
        dropping = nil
        local item = self.item
        if item and self.character and IPers.unlitType(item) then
            dropping = { item = item, container = self.character:getInventory() }
        end
        local result = vanillaComplete(self, ...)
        dropping = nil
        return result
    end
end

if ISTransferAction and ISTransferAction.transferItem then
    local vanillaTransfer = ISTransferAction.transferItem
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISTransferAction:transferItem(character, item, ...)
        local result = vanillaTransfer(self, character, item, ...)
        if item and result and result ~= item then tryCarry(item, result) end
        return result
    end
end
