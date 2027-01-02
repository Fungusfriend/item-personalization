-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: radios, walkie-talkies, ham radios, TVs, and mounted heads (IPers.keepsMarksPlaced) keep
    their name and markings when they're placed as furniture and picked up again.

    Placing one turns it into a world object, and vanilla copies the item's mod data, markings included, to the
    object (ISMoveableSpriteProps:placeMoveableInternal), but not its name. Picking it up (pickUpMoveableInternal)
    makes a new item with instanceItem and copies none of it back. So placeMoveableInternal is wrapped to put the
    name in the mod data first, pickUpMoveableInternal to note the object, and instanceItem to give the new item its
    name and markings before vanilla adds and sends it. The server runs them in multiplayer, the client in single
    player.

    One put on the floor as an item stays the same item, so it needs none of this.
]]

require "Moveables/ISMoveableSpriteProps"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local pickedUp -- the world object being picked up, or nil

local function carry(object, item)
    if IPers.carryPlaced(object, item) then
        IPers.log("placed item: name and markings moved to " .. tostring(item:getFullType()))
    end
end

-- Vanilla goes on, whatever goes wrong here.
local function try(f, ...)
    local ok, err = pcall(f, ...)
    if not ok then IPers.log("placed item: " .. tostring(err)) end
end

if ISMoveableSpriteProps and ISMoveableSpriteProps.placeMoveableInternal
    and ISMoveableSpriteProps.pickUpMoveableInternal and ISMoveableSpriteProps.instanceItem then
    local vanillaPlace = ISMoveableSpriteProps.placeMoveableInternal
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISMoveableSpriteProps:placeMoveableInternal(character, square, item, ...)
        if item then try(IPers.holdPlacedName, item) end
        return vanillaPlace(self, character, square, item, ...)
    end

    local vanillaInstanceItem = ISMoveableSpriteProps.instanceItem
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISMoveableSpriteProps:instanceItem(...)
        local item = vanillaInstanceItem(self, ...)
        if pickedUp and item then try(carry, pickedUp, item) end
        return item
    end

    local vanillaPickUp = ISMoveableSpriteProps.pickUpMoveableInternal
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISMoveableSpriteProps:pickUpMoveableInternal(character, square, object, ...)
        pickedUp = object
        local item = vanillaPickUp(self, character, square, object, ...)
        pickedUp = nil
        return item
    end
end
