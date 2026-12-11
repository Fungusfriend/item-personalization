-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    RP Item Manipulation: carve (or scratch out) an engraving on an item.

    Shared, so a multiplayer server rebuilds the same action: Build 42 sends the action's Type and
    the values of its fields named like the parameters of new() (NetTimedAction.set), then calls
    RPItemManipulationCarveAction.new with them on the server. So every new() parameter must be
    stored under the same name. A nil field is sent as a null marker and arrives as nil
    (PZNetKahluaTableImpl type 27); text and index still default to "" and 0 to keep the checks simple.

    complete() runs on the server in multiplayer and on the client in single player. It re-checks
    the rules, changes the item, grants XP, rolls condition loss, and syncs.
]]

require "TimedActions/ISBaseTimedAction"
require "RPItemManipulation/Core"

local RPIM = RPItemManipulation

RPItemManipulationCarveAction = ISBaseTimedAction:derive("RPItemManipulationCarveAction")

local SOUND = "CraftWeaponSpearWood"

local function inInventory(character, item)
    if not item then return false end
    if isClient() then
        return character:getInventory():containsID(item:getID())
    end
    return character:getInventory():contains(item)
end

function RPItemManipulationCarveAction:isDull()
    return RPIM.toolGrade(self.tool) == "dull"
end

function RPItemManipulationCarveAction:isValid()
    if not inInventory(self.character, self.item) or not inInventory(self.character, self.tool) then
        return false
    end
    if not RPIM.toolGrade(self.tool) then return false end
    if self.kind == RPIM.ACTION_SCRATCH then
        return RPIM.canScratch(self.item, self.index)
    end
    return RPIM.canCarve(self.item)
end

function RPItemManipulationCarveAction:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightDomestic)
end

function RPItemManipulationCarveAction:start()
    if isClient() then
        -- Same as vanilla's shared actions: use this client's copies of the items.
        local inv = self.character:getInventory()
        self.item = inv:getItemById(self.item:getID()) or self.item
        self.tool = inv:getItemById(self.tool:getID()) or self.tool
    end
    local job = self.kind == RPIM.ACTION_SCRATCH and "ContextMenu_RPIM_ScratchingOut" or "ContextMenu_RPIM_Carving"
    self.item:setJobType(getText(job))
    self.item:setJobDelta(0.0)
    -- Vanilla's stake-whittling animation (AnimSets SharpenStick / SharpenStick_Sat for sitting).
    self:setActionAnim("SharpenStake")
    self:setOverrideHandModels(self.tool, self.item)
    self.sound = self.character:playSound(SOUND)
end

function RPItemManipulationCarveAction:stopSound()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
        self.sound = nil
    end
end

function RPItemManipulationCarveAction:stop()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function RPItemManipulationCarveAction:perform()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.perform(self)
end

function RPItemManipulationCarveAction:complete()
    local item, tool, chr = self.item, self.tool, self.character
    if not RPIM.toolGrade(tool) then return false end

    local changed
    if self.kind == RPIM.ACTION_SCRATCH then
        changed = RPIM.scratchOut(item, self.index)
    else
        changed = RPIM.addCarving(item, self.kind, self.text)
        if changed then
            local xp = RPIM.option("CarvingXp")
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
        if ZombRandFloat(0, 100) < chance and RPIM.wear(item) then RPIM.log("carved item lost condition") end
        if ZombRandFloat(0, 100) < chance and RPIM.wear(tool) then
            RPIM.log("tool lost condition")
            tool:syncItemFields()
        end
    end
    item:syncItemFields()
    return true
end

function RPItemManipulationCarveAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    return RPIM.duration(self.kind, #self.text, self.character:getPerkLevel(Perks.Carving), self:isDull())
end

-- kind: RPIM.KIND_IMAGE, RPIM.KIND_TEXT or RPIM.ACTION_SCRATCH.
-- text: the engraving ("" for a scratch). index: the carving to scratch out (0 otherwise).
function RPItemManipulationCarveAction:new(character, item, tool, kind, text, index)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.tool = tool
    o.kind = kind
    o.text = text or ""
    o.index = index or 0
    o.maxTime = o:getDuration()
    return o
end
