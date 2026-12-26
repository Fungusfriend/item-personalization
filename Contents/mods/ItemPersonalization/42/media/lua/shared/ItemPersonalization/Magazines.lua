-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: a magazine keeps its name and markings while it's in a gun.

    Inserting a magazine (ISInsertMagazine:loadAmmo) deletes it, and leaves only its round count on the gun.
    Ejecting it (ISEjectMagazine:unloadAmmo) makes a new one and sends it with sendAddItemToContainer. The
    server runs both in multiplayer. So:
      * loadAmmo is wrapped to put the magazine's name and markings in the gun's mod data first. Vanilla then
        sends the gun, mod data included (syncHandWeaponFields).
      * unloadAmmo is wrapped to take them out of the gun again, and sendAddItemToContainer to give them to
        the new magazine before vanilla sends it.
    Every insert overwrites what the gun holds, so nothing passes from one magazine to the next.
]]

require "TimedActions/ISInsertMagazine"
require "TimedActions/ISEjectMagazine"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local ejecting -- { container, identity } while a personalized magazine is being ejected

local function carry(container, item)
    if container ~= ejecting.container then return end
    local identity = ejecting.identity
    ejecting = nil
    if IPers.applyIdentity(item, identity) then
        IPers.log("magazine: name or markings back on " .. tostring(item:getFullType()))
    end
end

if ISInsertMagazine and ISInsertMagazine.loadAmmo and ISEjectMagazine and ISEjectMagazine.unloadAmmo
        and sendAddItemToContainer then
    local vanillaSendAdd = sendAddItemToContainer
    function sendAddItemToContainer(container, item, ...)
        if ejecting and item then
            local ok, err = pcall(carry, container, item)
            if not ok then IPers.log("magazine: " .. tostring(err)) end
        end
        return vanillaSendAdd(container, item, ...)
    end

    local vanillaLoad = ISInsertMagazine.loadAmmo
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISInsertMagazine:loadAmmo(...)
        local ok, err = pcall(IPers.storeMagazine, self.gun, self.magazine)
        if not ok then IPers.log("magazine: " .. tostring(err)) end
        return vanillaLoad(self, ...)
    end

    local vanillaUnload = ISEjectMagazine.unloadAmmo
    ---@diagnostic disable-next-line: duplicate-set-field
    function ISEjectMagazine:unloadAmmo(...)
        ejecting = nil
        if self.gun and self.gun:isContainsClip() then
            local identity = IPers.takeMagazine(self.gun)
            if identity then ejecting = { container = self.character:getInventory(), identity = identity } end
        end
        local result = vanillaUnload(self, ...)
        ejecting = nil
        return result
    end
end
