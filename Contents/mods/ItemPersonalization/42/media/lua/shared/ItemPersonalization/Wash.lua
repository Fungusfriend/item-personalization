-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: markings on dirty strips and rags survive hand washing.

    Washing a dirty strip or rag at a water source runs ISWashClothing:complete() (the server's in
    multiplayer). For an item with an ItemAfterCleaning type it removes the item, adds a new clean
    one to the character's inventory, sends it with sendAddItemToContainer, and copies no mod data.
    So:
      * complete is wrapped to note which item is being washed, and into which inventory;
      * sendAddItemToContainer is wrapped to copy the markings onto the new item before vanilla
        sends it, so the client gets the item with its markings.
    The note is used once, only after vanilla has taken the washed item out of its container, only
    for that inventory and only for an item of the washed item's clean type (IPers.carryWashMarks
    decides), so a stale note (vanilla's complete throwing) can't touch other items. Washing machines are covered by Carry.lua's scan instead (see Core.lua, "Items the
    game replaces").
]]

require "TimedActions/ISWashClothing"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local washing -- { item, container } while a marked item that turns into another is being washed

local function carry(container, item)
    local w = washing
    if not w or container ~= w.container or w.item:getContainer() ~= nil then return end
    if IPers.carryWashMarks(w.item, item) then
        washing = nil
        IPers.log("washing: markings moved to " .. tostring(item:getFullType()))
    end
end

if ISWashClothing and ISWashClothing.complete and sendAddItemToContainer then
    local vanillaSendAdd = sendAddItemToContainer
    function sendAddItemToContainer(container, item, ...)
        if washing and item then
            local ok, err = pcall(carry, container, item)
            if not ok then IPers.log("washing: " .. tostring(err)) end
        end
        return vanillaSendAdd(container, item, ...)
    end

    local vanillaComplete = ISWashClothing.complete
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISWashClothing:complete(...)
        washing = nil
        local item = self.item
        if item and self.character and IPers.cleanType(item) and #IPers.getMarks(item) > 0 then
            washing = { item = item, container = self.character:getInventory() }
        end
        local result = vanillaComplete(self, ...)
        washing = nil
        return result
    end
end
