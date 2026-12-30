-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: the sheen on masterful markings in the item tooltip.

    The sheen is a light passing over the letters from left to right, then a pause. Around the brightest letter, the ones
    beside it are less bright the farther away they are.

    Its letters are drawn in white over the finished line, more see-through the less bright they are. So the
    line itself is always drawn whole, as the game spaces it. White text can't get brighter: there, only the light
    around the letters shows.
]]

require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local Shine = {}
IPers.Shine = Shine

Shine.LETTERS_PER_SECOND = 30
Shine.REACH = 3 -- letters: how far from the brightest one the light ends
Shine.PAUSE = 2000 -- ms between two passes

-- The light around a letter: copies of it, at these x and y offsets in pixels, and their opacity.
local AROUND = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
local AROUND_ALPHA = 0.3

-- Where the brightest spot is, in letters (1 is the first, and it can be between two), or nil during the pause. It
-- starts before the first letter and ends after the last. letters: the length of the longest line, so that several
-- lines stay in step.
function Shine.position(elapsed, letters)
    local pass = (letters + 2 * Shine.REACH) / Shine.LETTERS_PER_SECOND * 1000
    local time = elapsed % (pass + Shine.PAUSE)
    if time >= pass then return nil end
    return 1 - Shine.REACH + time / 1000 * Shine.LETTERS_PER_SECOND
end

-- How bright a letter is, 0-1.
function Shine.strength(letter, position)
    return math.max(0, 1 - math.abs(letter - position) / Shine.REACH)
end

local function drawSheen(ui, text, x, y, position, font)
    local tm = getTextManager()
    local first = math.max(1, math.ceil(position - Shine.REACH))
    local last = math.min(#text, math.floor(position + Shine.REACH))
    for i = first, last do
        local letter, strength = text:sub(i, i), Shine.strength(i, position)
        if letter ~= " " and strength > 0 then
            -- The text up to and with the letter, minus the letter: its start, kerning included.
            local letterX = x + tm:MeasureStringX(font, text:sub(1, i)) - tm:MeasureStringX(font, letter)
            for _, o in ipairs(AROUND) do
                ui:drawText(letter, letterX + o[1], y + o[2], 1, 1, 1, AROUND_ALPHA * strength, font)
            end
            ui:drawText(letter, letterX, y, 1, 1, 1, strength, font)
        end
    end
end

-- Draws a masterful line (from IPers.tooltipLines) in its color. position: from Shine.position.
function Shine.draw(ui, line, x, y, color, position, font)
    ui:drawText(line.text, x, y, color.r, color.g, color.b, color.a or 1, font)
    if position then drawSheen(ui, line.text, x, y, position, font) end
end

-- How long the tooltip has shown this item, in ms, so that the first pass starts at the first letter. A gap means it was
-- hidden in between. The time is kept on the tooltip, since split-screen players each have their own.
local HIDDEN_AFTER = 500
function Shine.elapsed(tooltip, item)
    local now = getTimestampMs()
    local shown = tooltip.ipersShown
    if not shown or shown.item ~= item or now - shown.last > HIDDEN_AFTER then
        shown = { item = item, start = now }
        tooltip.ipersShown = shown
    end
    shown.last = now
    return now - shown.start
end
