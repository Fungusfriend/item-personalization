-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Checks how markings are drawn in the item tooltip, with a stub that records what's drawn: colors, the glow and sheen
-- of masterful ones, and that every marking text exists. How it looks needs TESTING.md. Run tests/run-tests.ps1.
local root = arg[1]
local repo = (arg[0]:gsub("\\", "/"):match("^(.*)/tests/[^/]+$")) or "."
package.path = root .. "/shared/?.lua;" .. root .. "/client/?.lua;" .. package.path

local count, fails = 0, 0
local function eq(name, got, want)
    count = count + 1
    if got == want then
        print("ok   " .. name)
    else
        fails = fails + 1
        print("FAIL " .. name .. ": got " .. tostring(got) .. ", want " .. tostring(want))
    end
end

-- Stubs ---------------------------------------------------------------------
local texts = {}
do
    local path = repo .. "/Contents/mods/ItemPersonalization/42/media/lua/shared/Translate/EN/Tooltip.json"
    local file = assert(io.open(path, "rb"))
    for key, text in file:read("*a"):gmatch('"([%w_]+)"%s*:%s*"([^\r\n]*)"') do texts[key] = text end
    file:close()
end
getText = function(key, a, ...)
    local text = texts[key] or key
    if a ~= nil then text = text:gsub("%%1", (tostring(a):gsub("%%", "%%%%"))) end
    return text
end
SandboxVars = {}
isDebugEnabled = function() return false end
UIFont = { Small = "Small" }
ISContextMenu = {}
getCore = function() return { getScreenHeight = function() return 1080 end, getScreenWidth = function() return 1920 end } end
local now = 5000
getTimestampMs = function() return now end
-- Every letter is 7 px wide, and 1 px closer to an "a" before it, like a font's kerning.
local function width(text)
    local _, pairsWithA = text:gsub("a%f[^a]", "")
    if text:sub(-1) == "a" then pairsWithA = pairsWithA - 1 end
    return #text * 7 - pairsWithA
end
getTextManager = function()
    return { getFontHeight = function(_, font) return 15 end, MeasureStringX = function(_, font, str) return width(str) end }
end
package.preload["ISUI/ISToolTipInv"] = function() return true end

local drawn = {}
ISToolTipInv = { width = 100, height = 50, backgroundColor = { r = 0, g = 0, b = 0, a = 1 },
                 borderColor = { r = 1, g = 1, b = 1, a = 1 } }
---@diagnostic disable-next-line: duplicate-set-field
function ISToolTipInv:render() end
function ISToolTipInv:getAbsoluteX() return 10 end
function ISToolTipInv:getAbsoluteY() return 10 end
function ISToolTipInv:drawRect(x, y, w, h, a, r, g, b) end
function ISToolTipInv:drawRectBorder(x, y, w, h, a, r, g, b) end
function ISToolTipInv:drawText(str, x, y, r, g, b, a, font)
    drawn[#drawn + 1] = { text = str, x = x, y = y, r = r, g = g, b = b, a = a }
end

require "ItemPersonalization/Tooltip"
local IPers = ItemPersonalization
local Shine = IPers.Shine

local function marked(...)
    local data = { [IPers.DATA_KEY] = { ... } }
    return { hasModData = function() return true end, getModData = function() return data end }
end
local tooltip = setmetatable({}, { __index = ISToolTipInv })
local function render(item)
    drawn = {}
    tooltip.item = item
    tooltip:render()
    return drawn
end

-- Texts ---------------------------------------------------------------------
for method, word in pairs({ etch = "etched", score = "scored", weld = "welded", embroider = "embroidered",
    paint = "painted" }) do
    local function line(skill) return IPers.formatMark({ method = method, kind = "image", text = "a star", skill = skill }) end
    eq(method .. ": crude", line(0), "Crudely " .. word .. " with a star.")
    eq(method .. ": no word", line(5):lower(), word .. " with a star.")
    eq(method .. ": expert", line(7), "Expertly " .. word .. " with a star.")
    eq(method .. ": masterful", line(10), "Masterfully " .. word .. " with a star.")
end

-- The sheen's place and strength ------------------------------------------------
eq("sheen: starts before the first letter", Shine.strength(1, Shine.position(0, 20)), 0)
do
    local pass = (20 + 2 * Shine.REACH) / Shine.LETTERS_PER_SECOND * 1000
    eq("sheen: ends after the last letter", Shine.strength(20, Shine.position(pass - 0.001, 20)) < 0.001, true)
    eq("sheen: pause", Shine.position(pass + 1, 20), nil)
    eq("sheen: passes again", Shine.position(pass + Shine.PAUSE, 20), Shine.position(0, 20))
end
eq("sheen: brightest letter", Shine.strength(5, 5), 1)
eq("sheen: less bright beside it", Shine.strength(4, 5) < 1 and Shine.strength(4, 5) > Shine.strength(3, 5), true)
eq("sheen: the same on both sides", Shine.strength(4, 5), Shine.strength(6, 5))

-- Drawing -------------------------------------------------------------------
local red = { r = 0.8, g = 0.1, b = 0.1 }
local plain = { method = "paint", kind = "image", text = "a cat", color = red, skill = 9 }
local best = { method = "paint", kind = "image", text = "a cat", color = red, skill = 10 }
local dark = { method = "paint", kind = "image", text = "a cat", color = { r = 0, g = 0, b = 0 }, skill = 10 }

eq("a line below level 10 is drawn once", #render(marked(plain)), 1)
eq("... and starts no clock", tooltip.ipersShown, nil)

local item = marked(best)
render(item)
local text = "Masterfully painted with a cat."
do
    local full, faint = 0, 0
    for _, d in ipairs(drawn) do
        if d.text == text and d.r == red.r then
            if d.a == 1 then full = full + 1 elseif d.a < 0.3 then faint = faint + 1 end
        end
    end
    eq("glow: the line once, in its color", full, 1)
    eq("glow: faint copies around it", faint, #drawn - 1)
    eq("glow: there are some", faint > 0, true)
end

-- 10 letters in: the light is on the 10th, "l".
now = now + (9 + Shine.REACH) / Shine.LETTERS_PER_SECOND * 1000
render(item)
do
    local bright, lineAt = {}, nil
    for _, d in ipairs(drawn) do
        if d.text == text and d.a == 1 then lineAt = d.x end
    end
    for _, d in ipairs(drawn) do
        if #d.text == 1 and d.r == 1 and d.a > 0.3 then bright[#bright + 1] = d end
    end
    local letters, best2 = "", nil
    for _, d in ipairs(bright) do
        letters = letters .. d.text
        if not best2 or d.a > best2.a then best2 = d end
    end
    eq("sheen: the letters around it", letters, "ully")
    eq("sheen: the middle one is brightest", best2 and best2.text == "l" and best2.a > 0.99, true)
    -- "Masterfull": 10 letters, 1 px less after the "a", minus the letter itself.
    eq("sheen: right over its letter", best2 and best2.x - lineAt, 9 * 7 - 1)
end

now = now + 60000
render(item)
eq("sheen: starts over after the tooltip was hidden", tooltip.ipersShown.start, now)
now = now + 100
render(item)
eq("sheen: goes on while it shows", Shine.elapsed(tooltip, item), 100)
render(marked(best))
eq("sheen: starts over on another item", tooltip.ipersShown.start, now)

render(marked(dark))
do
    local whiteGlow, black = 0, 0
    for _, d in ipairs(drawn) do
        if d.text == text and d.r == 1 then whiteGlow = whiteGlow + 1 end
        if d.text == text and d.r == 0 then black = black + 1 end
    end
    eq("dark line: a white glow", whiteGlow, #drawn - 1)
    eq("dark line: drawn once in its color", black, 1)
end

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
