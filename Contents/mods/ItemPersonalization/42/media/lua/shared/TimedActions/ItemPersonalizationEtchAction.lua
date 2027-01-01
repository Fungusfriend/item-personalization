-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: etch or score an image or text onto an item, or scratch out an etching,
    scoring, or painting.

    Shared, so a multiplayer server rebuilds the same action: Build 42 sends the action's Type and
    the values of its fields named like the parameters of new() (NetTimedAction.set), then calls
    ItemPersonalizationEtchAction.new with them on the server. So every new() parameter must be
    stored under the same name. A nil field is sent as a null marker and arrives as nil
    (PZNetKahluaTableImpl type 27); text and index still default to "" and 0 to keep the checks simple.

    method is IPers.METHOD_ETCH or IPers.METHOD_SCORE: which marking is added, and for a scratch which
    tools count and whether anything wears (it must be the marking's IPers.scratchMethod). Both train the material's skill:
    etching by IPers.etchingPerk (Blacksmithing, Masonry, Glassmaking, Pottery, or Carving), scoring by IPers.scoringPerk
    (Pottery, Cooking, Carving, or Tailoring).

    complete() runs on the server in multiplayer and on the client in single player. It re-checks
    the rules, changes the item, grants XP, rolls condition loss, and syncs.
]]

require "TimedActions/ISBaseTimedAction"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

ItemPersonalizationEtchAction = ISBaseTimedAction:derive("ItemPersonalizationEtchAction")

local ETCH_SOUND = "CraftWeaponSpearWood"
local SCORE_SOUND = "ShaveRazor" -- a light scrape, about 3 seconds long

local function inInventory(character, item)
    if not item then return false end
    if isClient() then
        return character:getInventory():containsID(item:getID())
    end
    return character:getInventory():contains(item)
end

function ItemPersonalizationEtchAction:isScratch()
    return self.kind == IPers.ACTION_SCRATCH
end

function ItemPersonalizationEtchAction:isScoring()
    return self.method == IPers.METHOD_SCORE
end

-- What's cut, as an item to ask about its material (PartList.lua), and the material, or nil for its default.
function ItemPersonalizationEtchAction:target()
    if not self:isScratch() then
        local spot, material = IPers.findSpot(self.item, self.method, self.part, self.material)
        return spot and spot.item or self.item, material
    end
    local index = IPers.findMarkIndex(self.item, IPers.ACTION_SCRATCH, self.index, self.text)
    local mark = index and IPers.getMarks(self.item)[index]
    if not mark then return self.item, nil end
    return IPers.markTarget(self.item, mark), IPers.markMaterial(self.item, mark)
end

-- "sharp", "dull", or nil if the tool can't do this.
function ItemPersonalizationEtchAction:grade()
    local target, material = self:target()
    return IPers.toolGrade(self.tool, self.method, target, self:isScratch(), material)
end

function ItemPersonalizationEtchAction:isDull()
    return self:grade() == "dull"
end

-- The material's skill, which speeds this up and gets the XP.
function ItemPersonalizationEtchAction:perk()
    local target, material = self:target()
    if self:isScoring() then return IPers.scoringPerk(target, material) end
    return IPers.etchingPerk(target, material)
end

function ItemPersonalizationEtchAction:perkLevel()
    local perk = self:perk()
    return perk and self.character:getPerkLevel(perk) or 0
end

-- Can the marking be scratched out, and with this method? An item can have both etchings and scorings.
function ItemPersonalizationEtchAction:canScratch()
    local index = IPers.canRemove(self.item, IPers.ACTION_SCRATCH, self.index, self.text)
    return index ~= nil and IPers.scratchMethod(self.item, IPers.getMarks(self.item)[index]) == self.method
end

function ItemPersonalizationEtchAction:isValid()
    if IPers.stoppedByDark(self.character) then return false end
    if not inInventory(self.character, self.item) or not inInventory(self.character, self.tool) then
        return false
    end
    if not self:grade() then return false end
    if IPers.isWorn(self.character, self.item) then return false end
    if self:isScratch() then return self:canScratch() end
    if self:isScoring() then return IPers.canScore(self.item, self.part, self.material) end
    return IPers.canEtch(self.item, self.part, self.material)
end

function ItemPersonalizationEtchAction:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightDomestic)
    -- Scoring's sound is shorter than most scorings, so play it again when it ends. 0: it couldn't be played.
    if self:isScoring() and self.sound and self.sound ~= 0
        and not self.character:getEmitter():isPlaying(self.sound) then
        self.sound = self.character:playSound(SCORE_SOUND)
    end
end

function ItemPersonalizationEtchAction:start()
    if isClient() then
        -- Same as vanilla's shared actions: use this client's copies of the items.
        local inv = self.character:getInventory()
        self.item = inv:getItemById(self.item:getID()) or self.item
        self.tool = inv:getItemById(self.tool:getID()) or self.tool
    end
    local job = "ContextMenu_IPers_Etching"
    if self:isScratch() then
        job = "ContextMenu_IPers_ScratchingOut"
    elseif self:isScoring() then
        job = "ContextMenu_IPers_Scoring"
    end
    self.item:setJobType(getText(job))
    self.item:setJobDelta(0.0)
    -- Vanilla's stake-whittling animation (AnimSets SharpenStick / SharpenStick_Sat for sitting).
    self:setActionAnim("SharpenStake")
    self:setOverrideHandModels(self.tool, self.item)
    self.sound = self.character:playSound(self:isScoring() and SCORE_SOUND or ETCH_SOUND)
end

function ItemPersonalizationEtchAction:stopSound()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
        self.sound = nil
    end
end

function ItemPersonalizationEtchAction:stop()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function ItemPersonalizationEtchAction:perform()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.perform(self)
end

function ItemPersonalizationEtchAction:complete()
    local item, tool, chr = self.item, self.tool, self.character
    if not self:grade() or IPers.isWorn(chr, item) then return false end

    -- Before the change: a scratched-out marking no longer says what it was made in.
    local perk, level = self:perk(), self:perkLevel()
    local changed
    if self:isScratch() then
        changed = self:canScratch() and IPers.scratchOut(item, self.index, self.text)
    else
        local xp
        if self:isScoring() then
            changed = IPers.addScoring(item, self.kind, self.text, perk and level, self.part, self.material)
            xp = IPers.option("ScoringXp")
        else
            changed = IPers.addEtching(item, self.kind, self.text, level, self.part, self.material)
            xp = IPers.option("EtchingXp")
        end
        if changed and perk and xp > 0 then addXp(chr, perk, xp) end
    end
    if not changed then
        IPers.log("complete: nothing changed (kind " .. tostring(self.kind) .. ")")
        return false
    end

    -- Scoring wears nothing: the material is soft enough that neither the item nor the tool loses
    -- condition.
    if self:isScoring() then
        item:syncItemFields()
        return true
    end
    if IPers.wearItem(item, chr, level) then IPers.log("etched item lost condition") end
    if IPers.wearTool(tool, chr, level) then
        IPers.log("tool lost condition or sharpness")
        tool:syncItemFields()
    end
    item:syncItemFields()
    return true
end

function ItemPersonalizationEtchAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    local len = self:isScratch() and 0 or #self.text
    return IPers.duration(self.kind, len, self:perkLevel(), self:isDull())
end

-- kind: IPers.KIND_IMAGE or IPers.ACTION_SCRATCH.
-- text: the marking, or for a scratch the marking's IPers.markKey. index: the marking to scratch out
-- (0 otherwise). method: IPers.METHOD_ETCH (default) or IPers.METHOD_SCORE. part and material: where a new marking goes
-- (IPers.findSpot), nil for a scratch.
function ItemPersonalizationEtchAction:new(character, item, tool, kind, text, index, method, part, material)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.tool = tool
    o.kind = kind
    o.text = text or ""
    o.index = index or 0
    o.method = method or IPers.METHOD_ETCH
    o.part = part
    o.material = material
    o.maxTime = o:getDuration()
    return o
end
