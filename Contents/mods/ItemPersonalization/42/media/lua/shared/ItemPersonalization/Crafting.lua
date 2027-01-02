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

    Opening a jar or a can without a label makes its lid or its food in Java (RecipeCodeOnCreate), which puts it in the
    player's inventory and sends it. Those are found there once performRecipe is done, and sent again with their markings.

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

-- The newest items in the inventory, the newest first. New ones are always added at the end (ItemContainer.AddItem), so what
-- comes after these later is new. Enough of them that a craft doesn't use them all up.
local NEWEST = 50

local function newestItems(character)
    local items = character and character:getInventory():getItems()
    local newest = { all = items ~= nil and items:size() <= NEWEST }
    for i = items and items:size() - 1 or -1, 0, -1 do
        if #newest == NEWEST then break end
        newest[#newest + 1] = items:get(i)
    end
    return newest
end

-- What was added to the inventory since newestItems. Empty if that can't be told.
local function addedSince(character, newest)
    local known, added = {}, {}
    for _, item in ipairs(newest) do known[item] = true end
    local items = character:getInventory():getItems()
    for i = items:size() - 1, 0, -1 do
        local item = items:get(i)
        if known[item] then return added end
        added[#added + 1] = item
    end
    return newest.all and added or {}
end

-- Gives the items that Java made from a used-up can or jar its markings and name.
local function carryMade(logic, character, newest)
    local data = character and logic and logic.getRecipeData and logic:getRecipeData()
    if not data then return end
    local opened = {}
    for _, item in ipairs(toArray(data:getAllConsumedItems())) do
        if item:getContainer() == nil and IPers.isSealed(item)
            and (item:isCustomName() or #IPers.getMarks(item) > 0) then opened[#opened + 1] = item end
    end
    if #opened == 0 then return end
    local list = ArrayList.new()
    logic:getCreatedOutputItems(list)
    local outputs, done = toArray(list), {}
    local added = addedSince(character, newest)
    for _, source in ipairs(opened) do
        for _, made in ipairs(added) do
            if not done[made] and not contains(outputs, made) and IPers.carryOpened(source, made) then
                done[made] = true
                if isServer() then made:syncItemFields() end
                IPers.log("crafting: markings or name moved to " .. tostring(made:getFullType()))
                break
            end
        end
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
        local noted, newest = pcall(newestItems, self.character)
        local result = vanillaPerformRecipe(self, ...)
        running = nil
        if noted then
            local ok, err = pcall(carryMade, self.logic, self.character, newest)
            if not ok then IPers.log("crafting: " .. tostring(err)) end
        end
        return result
    end
end
