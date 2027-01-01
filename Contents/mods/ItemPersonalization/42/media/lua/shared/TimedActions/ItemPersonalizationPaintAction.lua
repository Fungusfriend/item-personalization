-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: paint an image or text onto an item, paint over a painting, or scrub one off.

    Shared, so a multiplayer server rebuilds the same action from its Type and the values of its
    fields named like the parameters of new() (see ItemPersonalizationEtchAction for the details).
    Parameter and field names must match. A nil field arrives as nil, so tool can be nil.

      paint (KIND_IMAGE)              supply = paint, tool = brush or nil
      ACTION_PAINT_OVER               supply = paint (not a marker), tool = brush or nil
      ACTION_SCRUB                    supply = container with gasoline, tool = scrubber

    A paint can without a brush is applied with the fingers: twice as slow, and both hands (or the
    gloves) get dirty. Spray paint and markers apply themselves and ignore the brush. Cans and spray
    paint use 1 use per painting or paint-over; markers never run out. Scrubbing uses
    SCRUB_GASOLINE liters of gasoline. The painting's text takes the paint's color. A painting gives
    Carpentry XP; painting over and scrubbing don't.

    complete() runs on the server in multiplayer and on the client in single player. The dirt goes on
    in perform(), which runs on the acting client: addDirt on the server sends nothing to clients.
]]

require "TimedActions/ISBaseTimedAction"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization

ItemPersonalizationPaintAction = ISBaseTimedAction:derive("ItemPersonalizationPaintAction")

local function inInventory(character, item)
    if not item then return false end
    if isClient() then
        return character:getInventory():containsID(item:getID())
    end
    return character:getInventory():contains(item)
end

function ItemPersonalizationPaintAction:isScrub()
    return self.kind == IPers.ACTION_SCRUB
end

function ItemPersonalizationPaintAction:isPaintOver()
    return self.kind == IPers.ACTION_PAINT_OVER
end

-- "brush", "fingers", or "self" for painting and painting over; nil for scrubbing.
function ItemPersonalizationPaintAction:method()
    if self:isScrub() then return nil end
    return IPers.paintMethod(self.supply, self.tool)
end

function ItemPersonalizationPaintAction:suppliesFit()
    if self:isScrub() then
        return IPers.isScrubber(self.tool) and IPers.isGasoline(self.supply)
    end
    if self.tool and not IPers.isBrush(self.tool) then return false end
    if self:isPaintOver() then return IPers.canCoverWith(self.supply) end
    return IPers.isUsablePaint(self.supply)
end

function ItemPersonalizationPaintAction:isValid()
    local chr = self.character
    if IPers.stoppedByDark(chr) then return false end
    if not inInventory(chr, self.item) or not inInventory(chr, self.supply) then return false end
    if self.tool and not inInventory(chr, self.tool) then return false end
    if IPers.isWorn(chr, self.item) or not self:suppliesFit() then return false end
    if self:isScrub() or self:isPaintOver() then
        return IPers.canRemove(self.item, self.kind, self.index, self.text) ~= nil
    end
    return IPers.canPaint(self.item, self.part, self.material)
end

function ItemPersonalizationPaintAction:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightDomestic)
end

function ItemPersonalizationPaintAction:start()
    if isClient() then
        local inv = self.character:getInventory()
        self.item = inv:getItemById(self.item:getID()) or self.item
        self.supply = inv:getItemById(self.supply:getID()) or self.supply
        if self.tool then self.tool = inv:getItemById(self.tool:getID()) or self.tool end
    end
    local job = "ContextMenu_IPers_Painting"
    if self:isScrub() then
        job = "ContextMenu_IPers_Scrubbing"
    elseif self:isPaintOver() then
        job = "ContextMenu_IPers_PaintingOver"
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
    if IPers.paintStyle(self.supply) == "can" then
        self.sound = self.character:playSound("Painting")
    end
end

function ItemPersonalizationPaintAction:stopSound()
    if self.sound and self.sound ~= 0 then
        self.character:stopOrTriggerSound(self.sound)
        self.sound = nil
    end
end

function ItemPersonalizationPaintAction:stop()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

-- Paint on bare fingers (or gloves) shows as dirt on both hands.
function ItemPersonalizationPaintAction:dirtyHands()
    if not BloodBodyPartType then return end
    self.character:addDirt(BloodBodyPartType.Hand_L, nil, false)
    self.character:addDirt(BloodBodyPartType.Hand_R, nil, false)
end

function ItemPersonalizationPaintAction:perform()
    self:stopSound()
    self.item:setJobDelta(0.0)
    if self:method() == "fingers" then self:dirtyHands() end
    ISBaseTimedAction.perform(self)
end

function ItemPersonalizationPaintAction:complete()
    local item, supply = self.item, self.supply
    if not item or not supply or IPers.isWorn(self.character, item) or not self:suppliesFit() then
        return false
    end

    local changed
    if self:isScrub() then
        changed = IPers.scrubOff(item, self.index, self.text)
        if changed then
            local fc = supply:getFluidContainer()
            fc:adjustAmount(fc:getAmount() - IPers.SCRUB_GASOLINE)
            sendItemStats(supply)
        end
    else
        local color = IPers.paintColor(supply)
        if self:isPaintOver() then
            changed = IPers.paintOver(item, self.index, self.text, color)
        else
            local skill = self.character:getPerkLevel(Perks.Woodwork)
            changed = IPers.addPainting(item, self.kind, self.text, color, skill, self.part, self.material)
            local xp = IPers.option("PaintingXp")
            if changed and xp > 0 then addXp(self.character, Perks.Woodwork, xp) end
        end
        if changed and IPers.paintUsesUp(supply) then supply:UseAndSync() end
    end
    if not changed then
        IPers.log("complete: nothing changed (kind " .. tostring(self.kind) .. ")")
        return false
    end
    item:syncItemFields()
    return true
end

function ItemPersonalizationPaintAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    local len = (self:isScrub() or self:isPaintOver()) and 0 or #self.text
    return IPers.paintDuration(self.kind, len, self:method(), IPers.paintStyle(self.supply))
end

-- kind: IPers.KIND_IMAGE, IPers.ACTION_PAINT_OVER, or IPers.ACTION_SCRUB.
-- text: the painting, or for a paint-over or scrub the marking's IPers.markKey. index: the marking to
-- paint over or scrub (0 otherwise). supply and tool: see the header. part and material: where a new painting goes
-- (IPers.findSpot), nil for the others.
function ItemPersonalizationPaintAction:new(character, item, kind, text, index, supply, tool, part, material)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.kind = kind
    o.text = text or ""
    o.index = index or 0
    o.supply = supply
    o.tool = tool
    o.part = part
    o.material = material
    o.maxTime = o:getDuration()
    return o
end
