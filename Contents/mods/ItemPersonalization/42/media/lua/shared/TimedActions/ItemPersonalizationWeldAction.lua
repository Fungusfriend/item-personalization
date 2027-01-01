-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: weld an image or text onto a metal item, or remove a weld.

    Shared, so a multiplayer server rebuilds the same action from its Type and the values of its
    fields named like the parameters of new() (see ItemPersonalizationEtchAction for the details).
    Parameter and field names must match. A nil field arrives as nil, so rods can be nil.

      weld (KIND_IMAGE)              uses 1 of the torch and 1 of the rods, gives Welding XP
      ACTION_UNWELD                  uses 1 of the torch, rods = nil, may cost the item 1 condition

    Both need a welder mask. The menu puts it on first, as vanilla does. Like vanilla's welding, the
    action itself only checks that the character has one.

    complete() runs on the server in multiplayer and on the client in single player.
]]

require "TimedActions/ISBaseTimedAction"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

ItemPersonalizationWeldAction = ISBaseTimedAction:derive("ItemPersonalizationWeldAction")

local function inInventory(character, item)
    if not item then return false end
    if isClient() then
        return character:getInventory():containsID(item:getID())
    end
    return character:getInventory():contains(item)
end

function ItemPersonalizationWeldAction:isRemoval()
    return self.kind == IPers.ACTION_UNWELD
end

function ItemPersonalizationWeldAction:suppliesFit()
    if not IPers.isUsableTorch(self.torch) or not IPers.findWeldingMask(self.character, self.item) then return false end
    return self:isRemoval() or IPers.isUsableRods(self.rods)
end

function ItemPersonalizationWeldAction:perkLevel()
    return self.character:getPerkLevel(Perks.MetalWelding)
end

function ItemPersonalizationWeldAction:isValid()
    local chr = self.character
    if IPers.stoppedByDark(chr) then return false end
    if not inInventory(chr, self.item) or not inInventory(chr, self.torch) then return false end
    if self.rods and not inInventory(chr, self.rods) then return false end
    if IPers.isWorn(chr, self.item) or not self:suppliesFit() then return false end
    if self:isRemoval() then
        return IPers.canRemove(self.item, IPers.ACTION_UNWELD, self.index, self.text) ~= nil
    end
    return IPers.canWeld(self.item, self.part, self.material)
end

function ItemPersonalizationWeldAction:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightWork)
end

function ItemPersonalizationWeldAction:start()
    if isClient() then
        local inv = self.character:getInventory()
        self.item = inv:getItemById(self.item:getID()) or self.item
        self.torch = inv:getItemById(self.torch:getID()) or self.torch
        if self.rods then self.rods = inv:getItemById(self.rods:getID()) or self.rods end
    end
    self.item:setJobType(getText(self:isRemoval() and "ContextMenu_IPers_RemovingWeld" or "ContextMenu_IPers_Welding"))
    self.item:setJobDelta(0.0)
    -- Animation, sound, and torch model of vanilla's in-hand welding recipes (timedAction Welding).
    self:setActionAnim("Welding")
    self:setOverrideHandModels("Base.CraftingWeldingTorch", self.item)
    self.sound = self.character:playSound("CraftWelding")
end

function ItemPersonalizationWeldAction:stopSound()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
        self.sound = nil
    end
end

function ItemPersonalizationWeldAction:stop()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function ItemPersonalizationWeldAction:perform()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.perform(self)
end

function ItemPersonalizationWeldAction:complete()
    local item, chr = self.item, self.character
    if not item or IPers.isWorn(chr, item) or not self:suppliesFit() then return false end

    local changed
    if self:isRemoval() then
        changed = IPers.unweld(item, self.index, self.text)
    else
        changed = IPers.addWeld(item, self.kind, self.text, self:perkLevel(), self.part, self.material)
    end
    if not changed then
        IPers.log("complete: nothing changed (kind " .. tostring(self.kind) .. ")")
        return false
    end

    self.torch:UseAndSync()
    if self:isRemoval() then
        local chance = IPers.weldDamageChance(self:perkLevel(), chr:getPerkLevel(Perks.Maintenance))
        if ZombRandFloat(0, 100) < chance and IPers.wear(item) then
            IPers.log("item lost condition from weld removal")
        end
    else
        self.rods:UseAndSync()
        local xp = IPers.option("WeldingXp")
        if xp > 0 then addXp(chr, Perks.MetalWelding, xp) end
    end
    item:syncItemFields()
    return true
end

function ItemPersonalizationWeldAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    return IPers.weldDuration(self.kind, self:isRemoval() and 0 or #self.text, self:perkLevel())
end

-- kind: IPers.KIND_IMAGE or IPers.ACTION_UNWELD.
-- text: the weld, or for a removal the marking's IPers.markKey. index: the marking to remove (0 otherwise).
-- part and material: where a new weld goes (IPers.findSpot), nil for a removal.
function ItemPersonalizationWeldAction:new(character, item, torch, rods, kind, text, index, part, material)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.torch = torch
    o.rods = rods
    o.kind = kind
    o.text = text or ""
    o.index = index or 0
    o.part = part
    o.material = material
    o.maxTime = o:getDuration()
    return o
end
