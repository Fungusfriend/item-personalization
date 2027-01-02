-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: markings on the parts of an item, such as the head and handle of a spear. Which parts an item
    has, for a player to pick from, is in PartList.lua.

    When a craft puts items together into one that can come apart again (isSeparable), each marking remembers
    the part it's on (mark.part), and the item shows them all. When it breaks (Breaking.lua) or is taken apart
    (CraftRules.lua), each part that comes back gets its own markings back. Those of parts that don't come back,
    such as a used-up leather strip, are gone with them.

    mark.part is a string: "<role>:<full type>" of the part, with "#2" and so on after it if there are several
    alike. The role is "head", "handle", "left", "right", or empty. A part can have parts of its own: a marking on the handle of a
    knife that's bound to a spear has "head:Base.LargeKnife/handle:Base.SmallHandle", and gets its
    "handle:Base.SmallHandle" back with the knife. A marking without a part was made on the whole item: one in one piece,
    or any item before 0.27.0.
]]

local IPers = ItemPersonalization

-- Items that come apart without an OnBreak function in their script, or parts in PartList.lua. The vanilla ones can be
-- dismantled. Other mods can
-- add theirs, and give the parts their markings with IPers.giveBackMarks.
IPers.SEPARABLE_TYPES = {
    ["Base.CrudeKnife"] = true, ["Base.LongCrudeKnife"] = true, ["Base.StoneKnifeLong"] = true,
    ["Base.Scythe"] = true, ["Base.ScytheForged"] = true,
}

-- Lua patterns on the full type for handles, whole or broken. For crafts that take an item apart, which don't say
-- which product is which, and for recipes that put one together (DetectedParts.lua).
IPers.HANDLE_PATTERNS = { "Handle$", "Handle_Broken$", "^Base%.LongStick", "^Base%.Branch_Broken$", "^Base%.ShortBat$" }

function IPers.isHandleType(fullType)
    for _, pattern in ipairs(IPers.HANDLE_PATTERNS) do
        if fullType:match(pattern) then return true end
    end
    return false
end

function IPers.isHandle(item) return IPers.isHandleType(item:getFullType()) end

-- Can the item break or be taken apart into its parts?
function IPers.isSeparable(item)
    if IPers.SEPARABLE_TYPES[item:getFullType()] or IPers.directParts(item) then return true end
    local onBreak = item.getOnBreak and item:getOnBreak()
    return onBreak ~= nil and onBreak ~= ""
end

-- A copy of the marking with another part, or none.
local function withPart(mark, part)
    return { method = mark.method, kind = mark.kind, text = mark.text, color = mark.color, skill = mark.skill,
        part = part, material = mark.material }
end

-- The markings without their parts, for an item that can't come apart. keep(mark): true for those that keep theirs.
function IPers.withoutParts(marks, keep)
    local out = {}
    for i, mark in ipairs(marks) do out[i] = withPart(mark, keep and keep(mark) and mark.part or nil) end
    return out
end

-- The markings of the items put together, each with the part it's on. roles: { [item] = role }.
function IPers.linkMarks(items, roles)
    local out, seen = {}, {}
    for _, item in ipairs(items) do
        local name = (roles[item] or "") .. ":" .. item:getFullType()
        seen[name] = (seen[name] or 0) + 1
        if seen[name] > 1 then name = name .. "#" .. seen[name] end
        for _, mark in ipairs(IPers.getMarks(item)) do
            out[#out + 1] = withPart(mark, mark.part and (name .. "/" .. mark.part) or name)
        end
    end
    return out
end

-- The markings on one of the item's parts, by its full type, as markings of that part by itself.
function IPers.marksOnPart(item, fullType)
    local parts, out = IPers.partsOf(item) or {}, {}
    for _, mark in ipairs(IPers.getMarks(item)) do
        local part = IPers.partOfMark(parts, mark)
        if part and part.item:getFullType() == fullType then out[#out + 1] = withPart(mark, nil) end
    end
    return out
end

-- The markings that output, a container that was filled, emptied, or opened, gets from source, the same one before that. One
-- with parts, such as a sealed jar, has the container's markings on that part, and only those come back.
-- also (optional): other used-up items that are parts of output: the jar's lid.
function IPers.containerMarks(source, output, also)
    local from, to = IPers.containerPart(source), IPers.containerPart(output)
    if from and not to then return IPers.marksOnPart(source, from) end
    if not to or from then return IPers.getMarks(source) end
    local out = {}
    for _, mark in ipairs(IPers.getMarks(source)) do out[#out + 1] = withPart(mark, ":" .. to) end
    for _, mark in ipairs(IPers.linkMarks(also or {}, {})) do out[#out + 1] = mark end
    return out
end

-- When food on a tray with markings of its own is eaten, vanilla copies all of them to the empty tray. This leaves only the
-- tray's. Eating a pumpkin copies its markings to the seeds, which keep none. Returns true if it changed any.
function IPers.dropEatenMarks(item)
    local marks = IPers.getMarks(item)
    if #marks == 0 then return false end
    if IPers.isFood(item) then
        local left = {}
        for _, mark in ipairs(marks) do
            local eaten = mark.part == nil and (mark.material == "flesh" or mark.material == "plant")
                and not IPers.hasMaterial(item, mark.material)
            if not eaten then left[#left + 1] = mark end
        end
        if #left == #marks then return false end
        IPers.replaceMarks(item, left)
        return true
    end
    local own, dough = ":" .. item:getFullType(), ":" .. IPers.DOUGH_TYPE
    local kept, changed = {}, false
    for _, mark in ipairs(marks) do
        if mark.part == dough or (mark.material == "dough" and not IPers.hasMaterial(item, "dough")) then
            changed = true
        elseif mark.part == own then
            kept[#kept + 1] = withPart(mark, nil)
            changed = true
        else
            kept[#kept + 1] = mark
        end
    end
    return changed and (IPers.replaceMarks(item, kept) or #kept == 0)
end

local splitPart = IPers.splitPart

-- Which of the made items is each part? The same type first, then the one with the same role: a long stick comes back as
-- a broken one, and a forged knife as a plain one. Returns { [part] = item }.
local function matchParts(parts, made)
    local itemOf, taken = {}, {}
    for _, byType in ipairs({ true, false }) do
        for _, part in ipairs(parts) do
            local role, fullType = part:match("^(%a*):([^#]*)")
            for _, m in ipairs(made) do
                local fits
                if byType then
                    fits = m.item:getFullType() == fullType
                else
                    fits = role ~= nil and role ~= "" and m.role == role
                end
                if fits and not itemOf[part] and not taken[m.item] then
                    itemOf[part] = m.item
                    taken[m.item] = true
                end
            end
        end
    end
    return itemOf
end

-- The role of a piece that an item was taken apart into: as the part of its type has in PartList.lua, else handle or head.
-- Whether it's listed is the second result.
function IPers.roleOfPiece(source, piece)
    for _, part in ipairs(IPers.directParts(source) or {}) do
        if part.type == piece:getFullType() then return part.role, true end
    end
    return IPers.isHandle(piece) and IPers.ROLE_HANDLE or IPers.ROLE_HEAD, false
end

-- Where a marking on the whole item goes: to the heaviest piece that takes that kind of marking, if it isn't much
-- smaller than the item was. nil if there's none. The size doesn't count for the halves of a pair, and the buckle and
-- leather of a belt: none of them is the main part.
local function pieceFor(mark, source, made)
    local method, best = IPers.methodOf(mark), nil
    for _, m in ipairs(made) do
        local main = m.role == IPers.ROLE_HEAD or m.role == IPers.ROLE_HANDLE
        if m.role and not (main and IPers.isMuchSmaller(source, m.item))
            and (not IPers.MARKING_RULES[method] or IPers.takesMarking(m.item, method))
            and (not best or m.item:getActualWeight() > best:getActualWeight()) then
            best = m.item
        end
    end
    return best
end

-- A handle can come back with a stump of the blade: then the piece isn't the part itself, but has it. Returns the part's
-- name within the piece, or nil if the piece is the part.
local function partWithin(part, piece)
    for _, p in ipairs(IPers.directParts(piece) or {}) do
        local name = p.role .. ":" .. p.type
        if name == part then return name end
    end
    return nil
end

-- Shares out the markings of an item that came apart. source: the item. marks: its markings. made: Lua array of
-- { item, role } for the pieces; one without a role (splinters) only gets the markings of a part of its own type.
-- Returns { [item] = markings }.
function IPers.shareMarks(source, marks, made)
    local parts, known = {}, {}
    for _, mark in ipairs(marks) do
        local part = mark.part and splitPart(mark.part)
        if part and not known[part] then
            known[part] = true
            parts[#parts + 1] = part
        end
    end
    local itemOf = matchParts(parts, made)
    local shares = {}
    for _, mark in ipairs(marks) do
        local item, rest
        if mark.part then
            local part
            part, rest = splitPart(mark.part)
            item = itemOf[part]
            if item and not rest then rest = partWithin(part, item) end
        else
            item = pieceFor(mark, source, made)
        end
        if item then
            shares[item] = shares[item] or {}
            table.insert(shares[item], withPart(mark, rest))
        end
    end
    return shares
end

-- For other mods that take an item apart on their own: gives item, one of the parts that source was made of, the
-- markings that are on that part, and those made on the whole item, in place of its own. Returns true if it got any. Add
-- source's type to SEPARABLE_TYPES, or crafting it merges the markings for good.
function IPers.giveBackMarks(source, item)
    if not source or not item then return false end
    local shares = IPers.shareMarks(source, IPers.getMarks(source), { { item = item, role = IPers.ROLE_HEAD } })
    return IPers.replaceMarks(item, shares[item] or {})
end
