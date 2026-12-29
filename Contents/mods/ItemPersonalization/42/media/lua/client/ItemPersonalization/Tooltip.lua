-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: markings in the item tooltip.

    The item tooltip is drawn in Java (InventoryItem.DoTooltipEmbedded) and has no Lua hook. Its one
    free-text slot is mod data "Tooltip" (InventoryItem.setTooltip), but that replaces the item's own
    script tooltip and holds a single line, so it isn't used. Instead, after vanilla's
    ISToolTipInv.render, a matching box is drawn joined to the bottom of the tooltip (or the top, if
    there is no room below) with one line per marking. Paintings are drawn in their paint's color, and
    masterful markings with a glow and a sheen (Shine.lua).

    Every client draws this from the item's mod data, so other players see markings on items they
    hover (on the floor, in containers, while trading) as long as the item's data reached them.
]]

require "ISUI/ISToolTipInv"
require "ItemPersonalization/Core"
require "ItemPersonalization/Shine"

local IPers = ItemPersonalization
local Shine = IPers.Shine

local PAD_X, PAD_Y = 5, 4
local COLOR_ETCHED = { r = 0.92, g = 0.84, b = 0.66, a = 1 }
local COLOR_SCRATCHED = { r = 0.6, g = 0.6, b = 0.6, a = 1 }
local COLOR_EMBROIDERED = { r = 0.72, g = 0.84, b = 0.95, a = 1 } -- for thread without a color
local COLOR_SCORED = { r = 0.86, g = 0.68, b = 0.55, a = 1 }
local COLOR_WELDED = { r = 1, g = 0.72, b = 0.25, a = 1 }

local vanillaRender = ISToolTipInv.render

---@diagnostic disable-next-line: duplicate-set-field
function ISToolTipInv:render()
    vanillaRender(self)

    -- Vanilla draws nothing while a context menu is open; follow it.
    if ISContextMenu.instance and ISContextMenu.instance.visibleCheck then return end
    local item = self.item
    if not item then return end
    local lines = IPers.tooltipLines(item)
    if #lines == 0 then return end

    local font = UIFont.Small
    local tm = getTextManager()
    local lineH = tm:getFontHeight(font)
    local w = self.width
    local longest = 0 -- masterful line, in letters
    for _, line in ipairs(lines) do
        if line.masterful then longest = math.max(longest, #line.text) end
        w = math.max(w, tm:MeasureStringX(font, line.text) + PAD_X * 2)
    end
    local h = #lines * lineH + PAD_Y * 2

    -- Join below the tooltip, overlapping its bottom border; above it if the screen ends first.
    local core = getCore()
    local y = self.height - 1
    if self:getAbsoluteY() + y + h > core:getScreenHeight() then
        y = -h + 1
    end
    local x = 0
    local overflow = self:getAbsoluteX() + w - core:getScreenWidth()
    if overflow > 0 then x = -overflow end

    local bg, border = self.backgroundColor, self.borderColor
    self:drawRect(x, y, w, h, bg.a, bg.r, bg.g, bg.b)
    self:drawRectBorder(x, y, w, h, border.a, border.r, border.g, border.b)
    local sheen = longest > 0 and Shine.position(Shine.elapsed(self, item), longest) or nil
    local band = IPers.BACKDROP
    for i, line in ipairs(lines) do
        local c = line.color or (line.style == "scratched" and COLOR_SCRATCHED)
            or (line.style == "embroidered" and COLOR_EMBROIDERED) or (line.style == "scored" and COLOR_SCORED)
            or (line.style == "welded" and COLOR_WELDED) or COLOR_ETCHED
        local lineY = y + PAD_Y + (i - 1) * lineH
        if line.backdrop then
            -- Grey band the width of the box, inside its border, so dark paint or thread stays readable.
            self:drawRect(x + 1, lineY, w - 2, lineH, band.a, band.r, band.g, band.b)
        end
        if line.masterful then
            Shine.draw(self, line, x + PAD_X, lineY, c, sheen, font)
        else
            self:drawText(line.text, x + PAD_X, lineY, c.r, c.g, c.b, c.a or 1, font)
        end
    end
end
