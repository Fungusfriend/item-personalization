-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    RP Item Manipulation: paint an image or text onto an item, paint over a painting, or scrub one off.

    Shared, so a multiplayer server rebuilds the same action from its Type and the values of its
    fields named like the parameters of new() (see RPItemManipulationEtchAction for the details).
    Parameter and field names must match. A nil field arrives as nil, so tool can be nil.

      paint (KIND_IMAGE / KIND_TEXT)  supply = paint, tool = brush or nil
      ACTION_PAINT_OVER               supply = paint (not a marker), tool = brush or nil
      ACTION_SCRUB                    supply = water container, tool = scrubber

    A paint can without a brush is applied with the fingers: twice as slow, and both hands (or the
    gloves) get dirty. Spray paint and markers apply themselves and ignore the brush. Cans and spray
    paint use 1 use per painting or paint-over; markers never run out. Scrubbing uses SCRUB_WATER
    litres of water. The painting's text takes the paint's color.

    complete() runs on the server in multiplayer and on the client in single player. The dirt goes on
    in perform(), which runs on the acting client: addDirt on the server sends nothing to clients.
]]

require "TimedActions/ISBaseTimedAction"
require "RPItemManipulation/Core"

local RPIM = RPItemManipulation

RPItemManipulationPaintAction = ISBaseTimedAction:derive("RPItemManipulationPaintAction")

local function inInventory(character, item)
    if not item then return false end
    if isClient() then
        return character:getInventory():containsID(item:getID())
    end
    return character:getInventory():contains(item)
end

function RPItemManipulationPaintAction:isScrub()
    return self.kind == RPIM.ACTION_SCRUB
end

function RPItemManipulationPaintAction:isPaintOver()
    return self.kind == RPIM.ACTION_PAINT_OVER
end

-- "brush", "fingers" or "self" for painting and painting over; nil for scrubbing.
function RPItemManipulationPaintAction:method()
    if self:isScrub() then return nil end
    return RPIM.paintMethod(self.supply, self.tool)
end

function RPItemManipulationPaintAction:suppliesFit()
    if self:isScrub() then
        return RPIM.isScrubber(self.tool) and RPIM.isWaterSupply(self.supply)
    end
    if self.tool and not RPIM.isBrush(self.tool) then return false end
    if self:isPaintOver() then return RPIM.canCoverWith(self.supply) end
    return RPIM.isUsablePaint(self.supply)
end

function RPItemManipulationPaintAction:isValid()
    local chr = self.character
    if not inInventory(chr, self.item) or not inInventory(chr, self.supply) then return false end
    if self.tool and not inInventory(chr, self.tool) then return false end
    if RPIM.isWorn(chr, self.item) or not self:suppliesFit() then return false end
    if self:isScrub() or self:isPaintOver() then
        return RPIM.canRemove(self.item, self.kind, self.index, self.text) ~= nil
    end
    return RPIM.canPaint(self.item)
end

function RPItemManipulationPaintAction:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightDomestic)
end

function RPItemManipulationPaintAction:start()
    if isClient() then
        local inv = self.character:getInventory()
        self.item = inv:getItemById(self.item:getID()) or self.item
        self.supply = inv:getItemById(self.supply:getID()) or self.supply
        if self.tool then self.tool = inv:getItemById(self.tool:getID()) or self.tool end
    end
    local job = "ContextMenu_RPIM_Painting"
    if self:isScrub() then
        job = "ContextMenu_RPIM_Scrubbing"
    elseif self:isPaintOver() then
        job = "ContextMenu_RPIM_PaintingOver"
    end
    self.item:setJobType(getText(job))
    self.item:setJobDelta(0.0)

    if self:isScrub() then
        self:setActionAnim("ScrubClothWithSoap") -- vanilla's wash-by-hand animation
        self.sound = self.character:playSound("CleanBloodScrub")
        return
    end
    self:setActionAnim("SewingCloth") -- hands working on a held item
    local method = self:method()
    if method == "brush" then
        self:setOverrideHandModels(self.tool, self.item)
    elseif method == "self" then
        self:setOverrideHandModels(self.supply, self.item)
    else
        self:setOverrideHandModels(nil, self.item)
    end
    if RPIM.paintStyle(self.supply) == "can" then
        self.sound = self.character:playSound("Painting")
    end
end

function RPItemManipulationPaintAction:stopSound()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
        self.sound = nil
    end
end

function RPItemManipulationPaintAction:stop()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

-- Paint on bare fingers (or gloves) shows as dirt on both hands.
function RPItemManipulationPaintAction:dirtyHands()
    if not BloodBodyPartType then return end
    self.character:addDirt(BloodBodyPartType.Hand_L, nil, false)
    self.character:addDirt(BloodBodyPartType.Hand_R, nil, false)
end

function RPItemManipulationPaintAction:perform()
    self:stopSound()
    self.item:setJobDelta(0.0)
    if self:method() == "fingers" then self:dirtyHands() end
    ISBaseTimedAction.perform(self)
end

function RPItemManipulationPaintAction:complete()
    local item, supply = self.item, self.supply
    if not item or not supply or RPIM.isWorn(self.character, item) or not self:suppliesFit() then
        return false
    end

    local changed
    if self:isScrub() then
        changed = RPIM.scrubOff(item, self.index, self.text)
        if changed then
            local fc = supply:getFluidContainer()
            fc:adjustAmount(fc:getAmount() - RPIM.SCRUB_WATER)
            sendItemStats(supply)
        end
    else
        local color = RPIM.paintColor(supply)
        if self:isPaintOver() then
            changed = RPIM.paintOver(item, self.index, self.text, color)
        else
            changed = RPIM.addPainting(item, self.kind, self.text, color)
        end
        if changed and RPIM.paintUsesUp(supply) then supply:UseAndSync() end
    end
    if not changed then
        RPIM.log("complete: nothing changed (kind " .. tostring(self.kind) .. ")")
        return false
    end
    item:syncItemFields()
    return true
end

function RPItemManipulationPaintAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    local len = (self:isScrub() or self:isPaintOver()) and 0 or #self.text
    return RPIM.paintDuration(self.kind, len, self:method(), RPIM.paintStyle(self.supply))
end

-- kind: RPIM.KIND_IMAGE, RPIM.KIND_TEXT, RPIM.ACTION_PAINT_OVER or RPIM.ACTION_SCRUB.
-- text: the painting, or for a paint-over or scrub the marking's RPIM.markKey. index: the marking to
-- paint over or scrub (0 otherwise). supply and tool: see the header.
function RPItemManipulationPaintAction:new(character, item, kind, text, index, supply, tool)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.kind = kind
    o.text = text or ""
    o.index = index or 0
    o.supply = supply
    o.tool = tool
    o.maxTime = o:getDuration()
    return o
end
