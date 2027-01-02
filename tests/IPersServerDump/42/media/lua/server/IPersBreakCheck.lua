-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Compares the mod's list of parts (PartList.lua) with what the game's items break into. The game's OnBreak functions run
-- with handlers that only note which pieces they'd make, so nothing breaks. Prints a line for each difference. Some are
-- meant: most handles come back as a broken one, and some heads as a shard.

local function piecesOf(item, onBreak)
    local found = { head = {}, handle = {} }
    local saved = { ZombRand = ZombRand }
    for _, name in ipairs({ "HeadHandler", "HandleHandler", "GroundHandler" }) do saved[name] = OnBreak[name] end
    local function note(role)
        return function(_item, _player, newItemString, ...) found[role][newItemString] = true end
    end
    OnBreak.HeadHandler, OnBreak.HandleHandler = note("head"), note("handle")
    ---@diagnostic disable-next-line: duplicate-set-field
    OnBreak.GroundHandler = function(_item, _player, _newItemString, ...) end
    local ok, err
    -- A few functions roll for one of three outcomes.
    for roll = 0, 2 do
        ZombRand = function(...) return roll end
        ok, err = pcall(onBreak, item, nil)
        if not ok then break end
    end
    ZombRand = saved.ZombRand
    for name, handler in pairs(saved) do
        if name ~= "ZombRand" then OnBreak[name] = handler end
    end
    return ok and found or nil, err
end

-- The game's Lua has no next(), so an empty set is one whose names are "".
local function names(set)
    local out = {}
    for name in pairs(set) do out[#out + 1] = name end
    table.sort(out)
    return table.concat(out, " ")
end

function IPersBreakCheck()
    local IPers = ItemPersonalization
    local all, checked, lines = getScriptManager():getAllItems(), 0, {}
    local function say(text) lines[#lines + 1] = text end
    for i = 0, all:size() - 1 do
        local script = all:get(i)
        local fullType = script:getFullName()
        local item = not script:getObsolete() and instanceItem(fullType)
        local name = item and item:getOnBreak()
        local onBreak = name and OnBreak[name:match("^OnBreak%.([%w_]+)$") or ""]
        local parts = IPers.ITEM_PARTS[fullType]
        if onBreak then
            local found, err = piecesOf(item, onBreak)
            if not found then
                -- Some functions need a player. They make their pieces without the handlers, so they have no parts.
                say(fullType .. (parts and "" or " not listed") .. ": can't be checked, " .. tostring(err))
            elseif parts then
                checked = checked + 1
                for _, part in ipairs(parts) do
                    local pieces = found[part.role]
                    if pieces and not pieces[part.type] and not pieces[part.type .. "_Broken"] then
                        say(fullType .. " " .. part.role .. ": listed " .. part.type .. ", gives "
                            .. (names(pieces) ~= "" and names(pieces) or "nothing"))
                    end
                end
            elseif names(found.head) ~= "" and names(found.handle) ~= "" then
                say(fullType .. " not listed: gives " .. names(found.head) .. " and " .. names(found.handle))
            end
        end
    end
    for fullType, parts in pairs(IPers.ITEM_PARTS) do
        if not instanceItem(fullType) then say(fullType .. ": no such item") end
        for _, part in ipairs(parts) do
            if not instanceItem(part.type) then say(fullType .. ": no such part, " .. part.type) end
        end
    end
    table.sort(lines)
    for _, line in ipairs(lines) do print("[IPersBreakCheck] " .. line) end
    print("[IPersBreakCheck] " .. checked .. " listed items break, " .. #lines .. " differences")
end
