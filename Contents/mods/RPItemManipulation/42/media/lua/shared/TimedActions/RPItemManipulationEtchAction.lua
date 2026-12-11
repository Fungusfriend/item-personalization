-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    RP Item Manipulation: etch an image or text onto an item, or scratch out an etching or painting.

    Shared, so a multiplayer server rebuilds the same action: Build 42 sends the action's Type and
    the values of its fields named like the parameters of new() (NetTimedAction.set), then calls
    RPItemManipulationEtchAction.new with them on the server. So every new() parameter must be
    stored under the same name. A nil field is sent as a null marker and arrives as nil
    (PZNetKahluaTableImpl type 27); text and index still default to "" and 0 to keep the checks simple.

    XP goes to vanilla's Carving skill, which etching trains.

    complete() runs on the server in multiplayer and on the client in single player. It re-checks
    the rules, changes the item, grants XP, rolls condition loss, and syncs.
]]

require "TimedActions/ISBaseTimedAction"
require "RPItemManipulation/Core"

local RPIM = RPItemManipulation

RPItemManipulationEtchAction = ISBaseTimedAction:derive("RPItemManipulationEtchAction")

local SOUND = "CraftWeaponSpearWood"

local function inInventory(character, item)
    if not item then return false end
    if isClient() then
        return character:getInventory():containsID(item:getID())
    end
    return character:getInventory():contains(item)
end

function RPItemManipulationEtchAction:isScratch()
    return self.kind == RPIM.ACTION_SCRATCH
end

function RPItemManipulationEtchAction:isDull()
    return RPIM.toolGrade(self.tool) == "dull"
end

function RPItemManipulationEtchAction:isValid()
    if not inInventory(self.character, self.item) or not inInventory(self.character, self.tool) then
        return false
    end
    if not RPIM.toolGrade(self.tool) then return false end
    if RPIM.isWorn(self.character, self.item) then return false end
    if self:isScratch() then
        return RPIM.canRemove(self.item, RPIM.ACTION_SCRATCH, self.index, self.text) ~= nil
    end
    return RPIM.canEtch(self.item)
end

function RPItemManipulationEtchAction:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightDomestic)
end

function RPItemManipulationEtchAction:start()
    if isClient() then
        -- Same as vanilla's shared actions: use this client's copies of the items.
        local inv = self.character:getInventory()
        self.item = inv:getItemById(self.item:getID()) or self.item
        self.tool = inv:getItemById(self.tool:getID()) or self.tool
    end
    local job = self:isScratch() and "ContextMenu_RPIM_ScratchingOut" or "ContextMenu_RPIM_Etching"
    self.item:setJobType(getText(job))
    self.item:setJobDelta(0.0)
    -- Vanilla's stake-whittling animation (AnimSets SharpenStick / SharpenStick_Sat for sitting).
    self:setActionAnim("SharpenStake")
    self:setOverrideHandModels(self.tool, self.item)
    self.sound = self.character:playSound(SOUND)
end

function RPItemManipulationEtchAction:stopSound()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
        self.sound = nil
    end
end

function RPItemManipulationEtchAction:stop()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function RPItemManipulationEtchAction:perform()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.perform(self)
end

function RPItemManipulationEtchAction:complete()
    local item, tool, chr = self.item, self.tool, self.character
    if not RPIM.toolGrade(tool) or RPIM.isWorn(chr, item) then return false end

    local changed
    if self:isScratch() then
        changed = RPIM.scratchOut(item, self.index, self.text)
    else
        changed = RPIM.addEtching(item, self.kind, self.text)
        if changed then
            local xp = RPIM.option("EtchingXp")
            if xp > 0 then addXp(chr, Perks.Carving, xp) end
        end
    end
    if not changed then
        RPIM.log("complete: nothing changed (kind " .. tostring(self.kind) .. ")")
        return false
    end

    local chance = RPIM.conditionLossChance(chr:getPerkLevel(Perks.Carving),
        chr:getPerkLevel(Perks.Maintenance), self:isDull())
    if chance > 0 then
        if ZombRandFloat(0, 100) < chance and RPIM.wear(item) then RPIM.log("etched item lost condition") end
        if ZombRandFloat(0, 100) < chance and RPIM.wear(tool) then
            RPIM.log("tool lost condition")
            tool:syncItemFields()
        end
    end
    item:syncItemFields()
    return true
end

function RPItemManipulationEtchAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    local len = self:isScratch() and 0 or #self.text
    return RPIM.duration(self.kind, len, self.character:getPerkLevel(Perks.Carving), self:isDull())
end

-- kind: RPIM.KIND_IMAGE, RPIM.KIND_TEXT or RPIM.ACTION_SCRATCH.
-- text: the etching, or for a scratch the marking's RPIM.markKey. index: the marking to scratch out
-- (0 otherwise).
function RPItemManipulationEtchAction:new(character, item, tool, kind, text, index)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.tool = tool
    o.kind = kind
    o.text = text or ""
    o.index = index or 0
    o.maxTime = o:getDuration()
    return o
end
