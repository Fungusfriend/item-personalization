-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: markings on unfired pottery survive the kiln, and names on candles and lanterns
    survive being lit, put out, or refilled by crafting.

    Kilns are craft benches: firing runs ISHandcraftAction:performRecipe() (the server's complete()
    in multiplayer, perform() in single player). It makes the fired piece as a new item, hands it to
    Actions.addOrDropItem (which sends it to the client), and copies no mod data. So:
      * performRecipe is wrapped to note which craft is running;
      * Actions.addOrDropItem is wrapped to copy the markings onto each item that craft made before
        vanilla adds and sends it, so the client gets the item with its markings.
    The copy only happens for an item among the running craft's created outputs, so a stale note
    (vanilla's performRecipe throwing) can't touch other items. IPers.carryFiringMarks decides, and
    IPers.carryCraftLightName for names on light sources, which are crafts too.
]]

require "Entity/TimedActions/ISHandcraftAction"
require "ActionManager"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local running -- HandcraftLogic of the craft being performed, or nil

-- Nil checks are explicit: Kahlua turns calls on nil into Java exceptions that pcall may not catch.
local function contains(list, item)
    for i = 0, list:size() - 1 do
        if list:get(i) == item then return true end
    end
    return false
end

local function addAll(to, from)
    if not from then return end
    for i = 0, from:size() - 1 do
        local it = from:get(i)
        if it and not contains(to, it) then to:add(it) end
    end
end

local function carry(logic, item)
    local data = logic.getRecipeData and logic:getRecipeData()
    if not data then return end
    local outputs = ArrayList.new()
    logic:getCreatedOutputItems(outputs)
    if not contains(outputs, item) then return end
    local inputs = ArrayList.new()
    addAll(inputs, data:getAllInputItems())
    addAll(inputs, data:getAllConsumedItems())
    if IPers.carryFiringMarks(inputs, item, outputs:size()) then
        IPers.log("firing: markings moved to " .. tostring(item:getFullType()))
    end
    if IPers.carryCraftLightName(inputs, item, outputs:size()) then
        IPers.log("light source: name moved to " .. tostring(item:getFullType()))
    end
end

if ISHandcraftAction and ISHandcraftAction.performRecipe and Actions and Actions.addOrDropItem then
    local vanillaAddOrDrop = Actions.addOrDropItem
    function Actions.addOrDropItem(character, item, ...)
        if running and item then
            local ok, err = pcall(carry, running, item)
            if not ok then IPers.log("firing: " .. tostring(err)) end
        end
        return vanillaAddOrDrop(character, item, ...)
    end

    local vanillaPerformRecipe = ISHandcraftAction.performRecipe
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISHandcraftAction:performRecipe(...)
        running = self.logic
        local result = vanillaPerformRecipe(self, ...)
        running = nil
        return result
    end
end
