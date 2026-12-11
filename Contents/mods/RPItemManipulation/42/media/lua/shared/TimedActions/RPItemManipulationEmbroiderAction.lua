-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    RP Item Manipulation: embroider an image or text onto clothing or soft goods, or unpick one.

    Shared, so a multiplayer server rebuilds the same action from its Type and the values of its
    fields named like the parameters of new() (see RPItemManipulationEtchAction for the details).
    Parameter and field names must match. A nil field is sent as a null marker and arrives as nil
    (PZNetKahluaTableImpl type 27), so thread can be nil for an unpick.

    Embroidering needs a sewing needle; unpicking works with a needle, scissors, a razor, a sharp
    knife or an awl. Embroidering uses one use of thread (as a vanilla patch does) and gives Tailoring XP. It never
    costs condition. The item can't be worn: take it off first (vanilla's own patch action skips its
    sync for worn clothing, so worn items aren't a path this mod relies on).

    complete() runs on the server in multiplayer and on the client in single player.
]]

require "TimedActions/ISBaseTimedAction"
require "RPItemManipulation/Core"

local RPIM = RPItemManipulation

RPItemManipulationEmbroiderAction = ISBaseTimedAction:derive("RPItemManipulationEmbroiderAction")

local SOUND = "Sewing"

local function inInventory(character, item)
    if not item then return false end
    if isClient() then
        return character:getInventory():containsID(item:getID())
    end
    return character:getInventory():contains(item)
end

function RPItemManipulationEmbroiderAction:isUnpick()
    return self.kind == RPIM.ACTION_UNPICK
end

-- Embroidering needs a needle; unpicking takes a needle, scissors, a razor, a knife or an awl.
function RPItemManipulationEmbroiderAction:toolFits()
    if self:isUnpick() then return RPIM.isUnpickTool(self.tool) end
    return RPIM.isNeedle(self.tool)
end

function RPItemManipulationEmbroiderAction:isValid()
    if not inInventory(self.character, self.item) or not inInventory(self.character, self.tool) then
        return false
    end
    if not self:toolFits() then return false end
    if RPIM.isWorn(self.character, self.item) then return false end
    if self:isUnpick() then
        return RPIM.canRemove(self.item, RPIM.ACTION_UNPICK, self.index, self.text) ~= nil
    end
    if not inInventory(self.character, self.thread) or not RPIM.isUsableThread(self.thread) then
        return false
    end
    return RPIM.canEmbroider(self.item)
end

function RPItemManipulationEmbroiderAction:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightDomestic)
end

function RPItemManipulationEmbroiderAction:start()
    if isClient() then
        local inv = self.character:getInventory()
        self.item = inv:getItemById(self.item:getID()) or self.item
        self.tool = inv:getItemById(self.tool:getID()) or self.tool
        if self.thread then self.thread = inv:getItemById(self.thread:getID()) or self.thread end
    end
    local job = self:isUnpick() and "ContextMenu_RPIM_Unpicking" or "ContextMenu_RPIM_Embroidering"
    self.item:setJobType(getText(job))
    self.item:setJobDelta(0.0)
    self:setActionAnim("SewingCloth") -- vanilla's patch animation
    self.sound = self.character:playSound(SOUND)
end

function RPItemManipulationEmbroiderAction:stopSound()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
        self.sound = nil
    end
end

function RPItemManipulationEmbroiderAction:stop()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function RPItemManipulationEmbroiderAction:perform()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.perform(self)
end

function RPItemManipulationEmbroiderAction:complete()
    local item, chr = self.item, self.character
    if not item or not self:toolFits() or RPIM.isWorn(chr, item) then return false end

    if self:isUnpick() then
        if not RPIM.unpick(item, self.index, self.text) then
            RPIM.log("complete: nothing to unpick")
            return false
        end
    else
        if not RPIM.isUsableThread(self.thread) then return false end
        if not RPIM.addEmbroidery(item, self.kind, self.text) then
            RPIM.log("complete: nothing changed (kind " .. tostring(self.kind) .. ")")
            return false
        end
        self.thread:UseAndSync()
        local xp = RPIM.option("EmbroideryXp")
        if xp > 0 then addXp(chr, Perks.Tailoring, xp) end
    end
    item:syncItemFields()
    return true
end

function RPItemManipulationEmbroiderAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    local len = self:isUnpick() and 0 or #self.text
    return RPIM.embroideryDuration(self.kind, len, self.character:getPerkLevel(Perks.Tailoring))
end

-- kind: RPIM.KIND_IMAGE, RPIM.KIND_TEXT or RPIM.ACTION_UNPICK.
-- text: the embroidery to sew, or for an unpick the RPIM.markKey of the one to remove.
-- index: the embroidery to unpick (0 otherwise). tool: a needle to embroider, any unpick tool
-- (RPIM.UNPICK_TOOL_TAGS) to unpick. thread: nil only for an unpick.
function RPItemManipulationEmbroiderAction:new(character, item, tool, kind, text, index, thread)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.tool = tool
    o.kind = kind
    o.text = text or ""
    o.index = index or 0
    o.thread = thread
    o.maxTime = o:getDuration()
    return o
end
