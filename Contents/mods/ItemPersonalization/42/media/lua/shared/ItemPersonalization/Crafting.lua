-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: the hook into crafting. It works out which items a craft uses up and hands their
    markings and names to what it makes, by the rules in CraftRules.lua.

    A craft, kilns, furnaces, and coffee machines included, runs ISHandcraftAction:performRecipe() (the
    server's complete() in multiplayer, perform() in single player). It makes the new items, hands each to
    Actions.addOrDropItem (which sends it to the client), and copies no mod data. The used-up items are
    taken away after that. So:
      * performRecipe is wrapped to note which craft is running;
      * Actions.addOrDropItem is wrapped to copy the markings and name onto each item that craft made
        before vanilla adds and sends it, so the client gets the item with them.
    The copy only happens for an item among the running craft's created outputs, so a stale note
    (vanilla's performRecipe throwing) can't touch other items.

    Not covered: drying racks (DryingCraftLogic) make their items in Java, with no Lua to hook.
]]

require "Entity/TimedActions/ISHandcraftAction"
require "ActionManager"
require "ItemPersonalization/Core"
require "ItemPersonalization/CraftRules"

local IPers = ItemPersonalization

local running -- { logic, plans } of the craft being performed, or nil. plans is made for its first product.

-- Nil checks are explicit: Kahlua turns calls on nil into Java exceptions that pcall may not catch.
local function toArray(list)
    local array = {}
    if list then
        for i = 0, list:size() - 1 do array[#array + 1] = list:get(i) end
    end
    return array
end

local function contains(array, item)
    for _, it in ipairs(array) do
        if it == item then return true end
    end
    return false
end

-- Does an input take charcoal or coke? Then whatever is put in it is fuel, a log in a kiln included.
local function takesFuel(input)
    if not ItemTag or not ItemTag.CHARCOAL then return false end
    for _, script in ipairs(toArray(input:getPossibleInputItems())) do
        if script:hasTag(ItemTag.CHARCOAL) then return true end
    end
    return false
end

-- Does the craft leave an item in this input alone, or only take uses from it? input: an InputScript.
local function isKeptOrFuel(input, item)
    if input:isKeep() then return true end
    if input:isDestroy() then return false end
    if input:isItemCount() then return false end
    -- The craft takes the fluid, not the container.
    if input:hasConsumeFromItem() or item:getFluidContainer() then return true end
    -- Thread, tape, wire, a sack of sand, food: uses are taken. When the last one goes, vanilla copies the
    -- markings to the empty container, if there is one.
    return input:isUsesPartialItem(item:getScriptItem())
end

-- What the input's items become in the product. The recipe marks heads, but not the blades of knives and swords: those
-- are the ones that pass on their sharpness. The part that passes on its condition is the handle.
local function roleOf(input, item)
    if input:isHeadPart() or input:inheritSharpness() then return IPers.ROLE_HEAD end
    if input:inheritCondition() or IPers.isHandle(item) then return IPers.ROLE_HANDLE end
    return nil
end

-- The items the craft uses up, without fuel, and their roles ({ [item] = role }). data: the craft's CraftRecipeData.
local function usedUpItems(data)
    local used, roles = {}, {}
    for _, input in ipairs(toArray(data:getRecipe():getInputs())) do
        local slot = data:getDataForInputScript(input)
        local count = slot and slot:getAppliedItemsCount() or 0
        if count > 0 and not input:isKeep() and not takesFuel(input) then
            for i = 0, count - 1 do
                local item = slot:getAppliedItem(i)
                if item and not isKeptOrFuel(input, item) and not contains(used, item) then
                    used[#used + 1] = item
                    roles[item] = roleOf(input, item)
                end
            end
        end
    end
    return used, roles
end

local function carry(craft, item)
    local logic = craft.logic
    local data = logic and logic.getRecipeData and logic:getRecipeData()
    if not data then return end
    local list = ArrayList.new()
    logic:getCreatedOutputItems(list)
    local outputs = toArray(list)
    if not contains(outputs, item) then return end
    if not craft.plans then
        local used, roles = usedUpItems(data)
        craft.plans = IPers.planCraft(used, outputs, { roles = roles, tags = toArray(data:getRecipe():getTags()) })
    end
    if IPers.applyCraft(craft.plans[item], item) then
        IPers.log("crafting: markings or name moved to " .. tostring(item:getFullType()))
    end
end

if ISHandcraftAction and ISHandcraftAction.performRecipe and Actions and Actions.addOrDropItem then
    local vanillaAddOrDrop = Actions.addOrDropItem
    function Actions.addOrDropItem(character, item, ...)
        if running and item then
            local ok, err = pcall(carry, running, item)
            if not ok then IPers.log("crafting: " .. tostring(err)) end
        end
        return vanillaAddOrDrop(character, item, ...)
    end

    local vanillaPerformRecipe = ISHandcraftAction.performRecipe
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISHandcraftAction:performRecipe(...)
        running = { logic = self.logic }
        local result = vanillaPerformRecipe(self, ...)
        running = nil
        return result
    end
end
