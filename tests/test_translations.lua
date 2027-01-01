-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Checks the percent signs in the mod's texts. The game formats every text (Translator.getText, build 27379912): %1 to
-- %9 are its arguments, and a percent sign to show has to be written %%. A single one still shows, but the game logs a
-- warning with the text's key each time. Run tests/run-tests.ps1.
local repo = (arg[0]:gsub("\\", "/"):match("^(.*)/tests/[^/]+$")) or "."
local folder = repo .. "/Contents/mods/ItemPersonalization/42/media/lua/shared/Translate/EN/"

local count, fails = 0, 0
local function check(name, ok)
    count = count + 1
    if ok then print("ok   " .. name) else fails = fails + 1; print("FAIL " .. name) end
end

local function percentsAreFine(text)
    return text:gsub("%%%%", ""):gsub("%%%d", ""):find("%", 1, true) == nil
end

-- The check itself.
for _, text in ipairs({ "Etch", "%1 of %2", "Chance (%%)", "%1%% full" }) do
    check("fine: " .. text, percentsAreFine(text))
end
for _, text in ipairs({ "Chance (%)", "75% or lower", "100%" }) do check("not fine: " .. text, not percentsAreFine(text)) end

for _, name in ipairs({ "ContextMenu", "IG_UI", "Sandbox", "Tooltip" }) do
    local file = io.open(folder .. name .. ".json", "rb")
    check(name .. ".json found", file ~= nil)
    if file then
        local texts = 0
        for key, text in file:read("*a"):gmatch('"([%w_%.]+)"%s*:%s*"([^\r\n]*)"') do
            texts = texts + 1
            if not percentsAreFine(text) then check(key .. ": write a percent sign as %%", false) end
        end
        file:close()
        check(name .. ".json has texts", texts > 0)
    end
end

-- Every material a player can pick (MATERIALS in Materials.lua) has its text.
local menuFile = assert(io.open(folder .. "ContextMenu.json", "rb"))
local menuTexts = menuFile:read("*a")
menuFile:close()
local rules = assert(io.open(repo .. "/Contents/mods/ItemPersonalization/42/media/lua/shared/ItemPersonalization/Materials.lua", "rb"))
local named = 0
for material in rules:read("*a"):match("IPers%.MATERIALS = (%b{})"):gmatch('"(%w+)"') do
    named = named + 1
    check("material has a text: " .. material,
        menuTexts:find('"ContextMenu_IPers_Material_' .. material .. '"', 1, true) ~= nil)
end
rules:close()
check("materials found", named > 10)

-- Every reason a weld option can be greyed out for (weldRisk in Materials.lua) has its text.
local tooltips = assert(io.open(folder .. "Tooltip.json", "rb"))
local tooltipTexts = tooltips:read("*a")
tooltips:close()
for _, reason in ipairs({ "Filled", "Gasoline", "Alcohol" }) do
    check("weld reason has a text: " .. reason,
        tooltipTexts:find('"Tooltip_IPers_WeldRisk' .. reason .. '"', 1, true) ~= nil)
end

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
