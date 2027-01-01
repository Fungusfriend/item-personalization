-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: markings on the parts of an item, such as the head and handle of a spear.

    When a craft puts items together into one that can come apart again (isSeparable), each marking remembers
    the part it's on (mark.part), and the item shows them all. When it breaks (Breaking.lua) or is taken apart
    (CraftRules.lua), each part that comes back gets its own markings back. Those of parts that don't come back,
    such as a used-up leather strip, are gone with them.

    mark.part is a string: "<role>:<full type>" of the part, with "#2" and so on after it if there are several
    alike. The role is "head", "handle", or empty. A part can have parts of its own: a marking on the handle of a
    knife that's bound to a spear has "head:Base.LargeKnife/handle:Base.SmallHandle", and gets its
    "handle:Base.SmallHandle" back with the knife. A marking without a part was made on the whole item.
]]

local IPers = ItemPersonalization

IPers.ROLE_HEAD = "head"
IPers.ROLE_HANDLE = "handle"

-- Items that come apart without an OnBreak function in their script. The vanilla ones can be dismantled. Other mods can
-- add theirs, and give the parts their markings with IPers.giveBackMarks.
IPers.SEPARABLE_TYPES = {
    ["Base.CrudeKnife"] = true, ["Base.LongCrudeKnife"] = true, ["Base.StoneKnifeLong"] = true,
    ["Base.Scythe"] = true, ["Base.ScytheForged"] = true,
}

-- Lua patterns on the full type for handles, whole or broken. For crafts that take an item apart, which don't say
-- which product is which.
IPers.HANDLE_PATTERNS = { "Handle$", "Handle_Broken$", "^Base%.LongStick", "^Base%.Branch_Broken$", "^Base%.ShortBat$" }

function IPers.isHandle(item)
    local fullType = item:getFullType()
    for _, pattern in ipairs(IPers.HANDLE_PATTERNS) do
        if fullType:match(pattern) then return true end
    end
    return false
end

-- Can the item break or be taken apart into its parts?
function IPers.isSeparable(item)
    if IPers.SEPARABLE_TYPES[item:getFullType()] then return true end
    local onBreak = item.getOnBreak and item:getOnBreak()
    return onBreak ~= nil and onBreak ~= ""
end

-- A copy of the marking with another part, or none.
local function withPart(mark, part)
    return { method = mark.method, kind = mark.kind, text = mark.text, color = mark.color, skill = mark.skill, part = part }
end

-- The markings without their parts, for an item that can't come apart.
function IPers.withoutParts(marks)
    local out = {}
    for i, mark in ipairs(marks) do out[i] = withPart(mark, nil) end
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

-- The outermost part a marking is on, and the part of that part, or nil.
local function splitPart(part)
    local first, rest = part:match("^([^/]*)/(.+)$")
    return first or part, rest
end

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

-- Where a marking on the whole item goes: to the heaviest piece that takes that kind of marking, if it isn't much
-- smaller than the item was. nil if there's none.
local function pieceFor(mark, source, made)
    local method, best = IPers.methodOf(mark), nil
    for _, m in ipairs(made) do
        if m.role and not IPers.isMuchSmaller(source, m.item)
            and (not IPers.MARKING_RULES[method] or IPers.takesMarking(m.item, method))
            and (not best or m.item:getActualWeight() > best:getActualWeight()) then
            best = m.item
        end
    end
    return best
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
