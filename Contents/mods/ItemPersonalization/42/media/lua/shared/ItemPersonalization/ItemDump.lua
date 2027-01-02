-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: a debug command that writes which markings every item type takes to a file.

    In the Lua console, with the game in debug mode:  ItemPersonalization.dumpItems("before")
    That writes items-before.csv to the mod's storage folder. Comparing two dumps shows which items a change to the
    rules affects.

    It needs a loaded world: the recipes have no products before that, and some answers come from them.

    It asks the rules in Materials.lua about a new item of each type, and leaves out what differs from one item to the next,
    such as the liquid in a bottle. So two dumps with the same mods and rules are the same.
]]

require "ItemPersonalization/Core"

local IPers = ItemPersonalization

-- All of the item's materials, in the order of MATERIALS.
local function materials(item)
    local set, names = IPers.materialsOf(item), {}
    for _, name in ipairs(IPers.MATERIALS) do
        if set[name] then names[#names + 1] = name end
    end
    return table.concat(names, " ")
end

-- The innermost parts a player can pick from.
local function parts(item)
    local names = {}
    for i, part in ipairs(IPers.partsOf(item) or {}) do names[i] = part.id end
    return table.concat(names, " ")
end

-- The materials the marking can be made in: the default of each part that takes it, and "default/other" for a part that has
-- several.
local function spotMaterials(method)
    return function(item)
        local names = {}
        for i, spot in ipairs(IPers.spots(item, method)) do names[i] = table.concat(spot.materials, "/") end
        return table.concat(names, " ")
    end
end

-- Name and value of each column after the type. A value is text, or true or false (yes, or empty).
local COLUMNS = {
    { "category", function(item) return item:getDisplayCategory() end },
    { "metal", function(item) return item:hasMetal() end },
    { "unmarkable", IPers.isUnmarkable },
    { "rename", IPers.isRenamable },
    { "etch", IPers.isEtchable },
    { "etchmaterial", spotMaterials(IPers.METHOD_ETCH) },
    { "score", spotMaterials(IPers.METHOD_SCORE) },
    { "weld", function(item)
        if not IPers.isWeldable(item) then return false end
        return IPers.WELD_WHEN_EMPTY_TYPES[item:getFullType()] and "when empty" or true
    end },
    { "embroider", IPers.isEmbroiderable },
    { "paint", IPers.isPaintable },
    { "scrub", function(item) return IPers.isPaintable(item) and not IPers.isDelicate(item) end },
    { "materials", materials },
    { "parts", parts },
    { "container", IPers.containerType },
}

local function cell(value)
    if value == true then return "yes" end
    if not value then return "" end
    return (tostring(value):gsub("[,\r\n]", " "))
end

-- The line for one item type, without the type.
local function describe(fullType)
    local item = instanceItem(fullType)
    if not item then return "no item" end
    local cells = {}
    for i, column in ipairs(COLUMNS) do cells[i] = cell(column[2](item)) end
    return table.concat(cells, ",")
end

-- The lines of the file, sorted by type, and how many types couldn't be read. Obsolete types are left out: the game
-- makes no items of them.
function IPers.itemDumpLines()
    local types = {}
    local all = getScriptManager():getAllItems()
    for i = 0, all:size() - 1 do
        local script = all:get(i)
        if not script:getObsolete() then types[#types + 1] = script:getFullName() end
    end
    table.sort(types)

    local header = { "type" }
    for _, column in ipairs(COLUMNS) do header[#header + 1] = column[1] end
    local lines, failed = { table.concat(header, ",") }, 0
    for _, fullType in ipairs(types) do
        -- One broken item, such as another mod's, shouldn't stop the rest.
        local ok, text = pcall(describe, fullType)
        if not ok then text = "error" end
        if not ok or text == "no item" then failed = failed + 1 end
        lines[#lines + 1] = fullType .. "," .. text
    end
    return lines, failed
end

-- name: letters, digits, - and _, to tell dumps apart. Returns true if the file was written.
function IPers.dumpItems(name)
    if not isDebugEnabled() then return false end
    if not getModStorage then
        IPers.log("item dump: needs game version 42.23 or later")
        return false
    end
    name = tostring(name or "dump")
    if not name:match("^[%w_-]+$") then
        IPers.log("item dump: use only letters, digits, - and _ in the name")
        return false
    end
    if not IPers.recipesReady() then
        IPers.log("item dump: load a game first")
        return false
    end
    local lines, failed = IPers.itemDumpLines()
    local file = "items-" .. name .. ".csv"
    local writer = getModStorage():writer(file)
    if not writer then
        IPers.log("item dump: can't write " .. file)
        return false
    end
    for _, line in ipairs(lines) do writer:write(line .. "\n") end
    writer:close()
    IPers.log("item dump: " .. (#lines - 1) .. " item types, " .. failed .. " unreadable, written to " .. file)
    return true
end
