-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: walkie-talkies keep their markings when they're placed and picked up again.

    Placing one turns it into a world object, and vanilla copies the item's mod data, markings included, to the
    object (ISMoveableSpriteProps:placeMoveableInternal). Picking it up (pickUpMoveableInternal) makes a new item
    with instanceItem and copies none of it back. So pickUpMoveableInternal is wrapped to note the object, and
    instanceItem to give the new item its markings before vanilla adds and sends it. The server runs both in
    multiplayer, the client in single player.
]]

require "Moveables/ISMoveableSpriteProps"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local pickedUp -- the world object being picked up, or nil

local function carry(object, item)
    if IPers.isWalkieTalkie(item) and IPers.copyMarks(object, item) then
        IPers.log("radio: markings moved to " .. tostring(item:getFullType()))
    end
end

if ISMoveableSpriteProps and ISMoveableSpriteProps.pickUpMoveableInternal and ISMoveableSpriteProps.instanceItem then
    local vanillaInstanceItem = ISMoveableSpriteProps.instanceItem
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISMoveableSpriteProps:instanceItem(...)
        local item = vanillaInstanceItem(self, ...)
        if pickedUp and item then
            local ok, err = pcall(carry, pickedUp, item)
            if not ok then IPers.log("radio: " .. tostring(err)) end
        end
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
