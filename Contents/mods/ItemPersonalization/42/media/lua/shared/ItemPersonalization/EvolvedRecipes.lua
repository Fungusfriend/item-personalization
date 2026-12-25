-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: the item an evolved recipe starts with keeps its markings.

    Adding the first ingredient to a pot, pan, mug, bowl, slice of bread, or tortilla runs
    ISAddItemInRecipe:complete() (the server's in multiplayer), which swaps it for the dish in Java
    (EvolvedRecipe.addItem), copies no mod data, and sends the dish to the client itself. Later ingredients
    keep the item. So complete is wrapped to hand the markings to the dish afterwards, and to sync it.

    A dish keeps the name vanilla gives it. The container's own name waits, and comes back when the dish is
    eaten or poured out (IPers.carryName, IPers.restoreName).
]]

require "TimedActions/ISAddItemInRecipe"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local function carry(base, dish)
    if not IPers.carryFilled(base, dish) then return end
    if isServer() then dish:syncItemFields() end
    IPers.log("evolved recipe: markings moved to " .. tostring(dish:getFullType()))
end

if ISAddItemInRecipe and ISAddItemInRecipe.complete then
    local vanillaComplete = ISAddItemInRecipe.complete
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISAddItemInRecipe:complete(...)
        local base = self.baseItem
        local result = vanillaComplete(self, ...)
        local dish = self.baseItem
        if base and dish and dish ~= base then
            local ok, err = pcall(carry, base, dish)
            if not ok then IPers.log("evolved recipe: " .. tostring(err)) end
        end
        return result
    end
end
