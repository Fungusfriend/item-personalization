-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: a sack keeps its markings and name when it's filled.

    Shoveling dirt, gravel, sand, or clay into an empty sack (ISShovelGround), or compost (ISGetCompost),
    removes the empty sack, adds a new filled one, sends it with sendAddItemToContainer, and copies nothing.
    The server runs both in multiplayer. So:
      * each complete is wrapped to note the empty sack and the inventory it's in;
      * sendAddItemToContainer is wrapped to hand the sack's markings and name to the filled one before
        vanilla sends it.
    The note is used once, only for that inventory, only after vanilla has taken the empty sack out, and
    only for a filled sack, so a stale note (vanilla's complete throwing) can't touch other items.

    Topping up a sack keeps the item. Emptying one is vanilla's copy of the "condition:" keys, plus
    IPers.restoreName for the name (see Core.lua).
]]

require "BuildingObjects/TimedActions/ISShovelGround"
require "TimedActions/ISGetCompost"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local filling -- { sack, container } while a sack is being filled

local function carry(container, item)
    local f = filling
    if not f or container ~= f.container or f.sack == item or f.sack:getContainer() ~= nil then return end
    if not IPers.CONTENTS_NAMES[item:getFullType()] then return end
    filling = nil
    if IPers.carryFilled(f.sack, item) then
        IPers.log("sack: markings and name moved to " .. tostring(item:getFullType()))
    end
end

-- sackField: the field of the action that holds the sack.
local function wrap(action, sackField)
    if not action or not action.complete then return end
    local vanillaComplete = action.complete
    function action:complete(...)
        filling = nil
        local sack = self[sackField]
        if sack and self.character then filling = { sack = sack, container = self.character:getInventory() } end
        local result = vanillaComplete(self, ...)
        filling = nil
        return result
    end
end

if sendAddItemToContainer then
    local vanillaSendAdd = sendAddItemToContainer
    function sendAddItemToContainer(container, item, ...)
        if filling and item then
            local ok, err = pcall(carry, container, item)
            if not ok then IPers.log("sack: " .. tostring(err)) end
        end
        return vanillaSendAdd(container, item, ...)
    end
    wrap(ISShovelGround, "emptyBag")
    wrap(ISGetCompost, "item")
end
