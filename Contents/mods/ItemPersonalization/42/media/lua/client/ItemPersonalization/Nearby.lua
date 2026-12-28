-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: tools and materials outside the main inventory.

    The same items are in reach as in vanilla's crafting: those in the containers that the inventory and loot windows
    list, such as equipped bags, the floor, open containers, and vehicle parts. Bags that aren't listed there, like an
    unequipped one or one inside another, aren't searched. What's needed is moved to the main inventory first, and put
    back afterward (vanilla skips that for the Disorganized trait).
]]

require "ISUI/ISInventoryPaneContextMenu"
require "ISUI/ISCraftingUI"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization
IPers.Nearby = IPers.Nearby or {}
local Nearby = IPers.Nearby

-- Every item in reach that could be a tool or material (an ArrayList), the character's own first. For the IPers.find...
-- functions. It goes through everything in reach, so call it once and pass the list on.
function Nearby.items(playerObj)
    local all = CraftRecipeManager.getAllItemsFromContainers(ISInventoryPaneContextMenu.getContainers(playerObj),
        ArrayList.new())
    local supplies = ArrayList.new()
    for i = 0, all:size() - 1 do
        local item = all:get(i)
        if IPers.maybeSupply(item) then supplies:add(item) end
    end
    return supplies
end

-- Where a queued action will put an item that's in the main inventory now, or nil.
local function pendingHome(playerObj, item)
    local inventory = playerObj:getInventory()
    local home
    for _, action in ipairs(ISTimedActionQueue.getTimedActionQueue(playerObj).queue) do
        if action.item == item and action.srcContainer == inventory then home = action.destContainer end
    end
    return home
end

-- Queues moving the item to the main inventory, if it isn't there or won't be by then: an earlier marking may put
-- its tool back first. Returns the container it came from, for putBack, or nil if it stays where it is.
function Nearby.fetch(playerObj, item)
    local inventory = playerObj:getInventory()
    local home = item:getContainer()
    if home and home ~= inventory then
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
        return home
    end
    home = pendingHome(playerObj, item)
    if home then
        ISTimedActionQueue.add(ISInventoryTransferUtil.newInventoryTransferAction(playerObj, item, home, inventory))
    end
    return home
end

-- Queues moving a fetched item back to where it was. Vanilla's function copes with one that's used up by then.
function Nearby.putBack(playerObj, item, home)
    if home then ISCraftingUI.ReturnItemToContainer(playerObj, item, home) end
end
