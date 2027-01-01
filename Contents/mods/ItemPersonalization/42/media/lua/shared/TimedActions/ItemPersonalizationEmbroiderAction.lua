-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: embroider an image or text onto clothing or soft goods, or unpick one.

    Shared, so a multiplayer server rebuilds the same action from its Type and the values of its
    fields named like the parameters of new() (see ItemPersonalizationEtchAction for the details).
    Parameter and field names must match. A nil field is sent as a null marker and arrives as nil
    (PZNetKahluaTableImpl type 27), so thread can be nil for an unpick.

    Embroidering needs a sewing needle; unpicking works with a needle, scissors, a razor, a sharp
    knife, or an awl. Embroidering uses one use of thread (as a vanilla patch does) and gives Tailoring XP. The
    text takes the thread's color. It never costs condition. The item can't be worn: take it off first (vanilla's own
    patch action skips its sync for worn clothing, so worn items aren't a path this mod relies on).

    complete() runs on the server in multiplayer and on the client in single player.
]]

require "TimedActions/ISBaseTimedAction"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

ItemPersonalizationEmbroiderAction = ISBaseTimedAction:derive("ItemPersonalizationEmbroiderAction")

local SOUND = "Sewing"

local function inInventory(character, item)
    if not item then return false end
    if isClient() then
        return character:getInventory():containsID(item:getID())
    end
    return character:getInventory():contains(item)
end

function ItemPersonalizationEmbroiderAction:isUnpick()
    return self.kind == IPers.ACTION_UNPICK
end

-- Embroidering needs a needle; unpicking takes a needle, scissors, a razor, a knife, or an awl.
function ItemPersonalizationEmbroiderAction:toolFits()
    if self:isUnpick() then return IPers.isUnpickTool(self.tool) end
    return IPers.isNeedle(self.tool)
end

function ItemPersonalizationEmbroiderAction:isValid()
    if IPers.stoppedByDark(self.character) then return false end
    if not inInventory(self.character, self.item) or not inInventory(self.character, self.tool) then
        return false
    end
    if not self:toolFits() then return false end
    if IPers.isWorn(self.character, self.item) then return false end
    if self:isUnpick() then
        return IPers.canRemove(self.item, IPers.ACTION_UNPICK, self.index, self.text) ~= nil
    end
    if not inInventory(self.character, self.thread) or not IPers.isUsableThread(self.thread) then
        return false
    end
    return IPers.canEmbroider(self.item, self.part, self.material)
end

function ItemPersonalizationEmbroiderAction:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightDomestic)
end

function ItemPersonalizationEmbroiderAction:start()
    if isClient() then
        local inv = self.character:getInventory()
        self.item = inv:getItemById(self.item:getID()) or self.item
        self.tool = inv:getItemById(self.tool:getID()) or self.tool
        if self.thread then self.thread = inv:getItemById(self.thread:getID()) or self.thread end
    end
    local job = self:isUnpick() and "ContextMenu_IPers_Unpicking" or "ContextMenu_IPers_Embroidering"
    self.item:setJobType(getText(job))
    self.item:setJobDelta(0.0)
    self:setActionAnim("SewingCloth") -- vanilla's patch animation
    self.sound = self.character:playSound(SOUND)
end

function ItemPersonalizationEmbroiderAction:stopSound()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
        self.sound = nil
    end
end

function ItemPersonalizationEmbroiderAction:stop()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function ItemPersonalizationEmbroiderAction:perform()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.perform(self)
end

function ItemPersonalizationEmbroiderAction:complete()
    local item, chr = self.item, self.character
    if not item or not self:toolFits() or IPers.isWorn(chr, item) then return false end

    if self:isUnpick() then
        if not IPers.unpick(item, self.index, self.text) then
            IPers.log("complete: nothing to unpick")
            return false
        end
    else
        if not IPers.isUsableThread(self.thread) then return false end
        local color, skill = IPers.threadColor(self.thread), chr:getPerkLevel(Perks.Tailoring)
        if not IPers.addEmbroidery(item, self.kind, self.text, color, skill, self.part, self.material) then
            IPers.log("complete: nothing changed (kind " .. tostring(self.kind) .. ")")
            return false
        end
        self.thread:UseAndSync()
        local xp = IPers.option("EmbroideryXp")
        if xp > 0 then addXp(chr, Perks.Tailoring, xp) end
    end
    item:syncItemFields()
    return true
end

function ItemPersonalizationEmbroiderAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    local len = self:isUnpick() and 0 or #self.text
    return IPers.embroideryDuration(self.kind, len, self.character:getPerkLevel(Perks.Tailoring))
end

-- kind: IPers.KIND_IMAGE or IPers.ACTION_UNPICK.
-- text: the embroidery to sew, or for an unpick the IPers.markKey of the one to remove.
-- index: the embroidery to unpick (0 otherwise). tool: a needle to embroider, any unpick tool
-- (IPers.UNPICK_TOOL_TAGS) to unpick. thread: nil only for an unpick.
-- part and material: where a new embroidery goes (IPers.findSpot), nil for an unpick.
function ItemPersonalizationEmbroiderAction:new(character, item, tool, kind, text, index, thread, part, material)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.tool = tool
    o.kind = kind
    o.text = text or ""
    o.index = index or 0
    o.thread = thread
    o.part = part
    o.material = material
    o.maxTime = o:getDuration()
    return o
end
