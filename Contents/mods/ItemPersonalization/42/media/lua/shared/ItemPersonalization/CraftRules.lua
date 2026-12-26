-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: which markings and names a craft hands on, and to which of its products.

    Crafting.lua works out what a craft used up and calls IPers.planCraft once per craft. The rules:
      * Items a craft keeps, and fuel, hand nothing on. Crafting.lua leaves them out.
      * A product that's one of the used-up items again (IPers.relationOf: a crucible with more iron in it,
        a lit candle, a fired bowl, an opened seed packet), or the container one of them came in, takes the
        markings and name of that item only.
      * The rest hand their markings on to the heaviest product, or one to one if there are as many products
        of one type as items of one type. Markings of heavier items go first when they don't all fit, and
        chance decides between equally heavy ones.
      * An item hands nothing on to a product of less than CraftSizeThreshold percent of its weight.
      * A name is handed on only when the craft turns one item into one other. Merged items don't name the
        product.
]]

require "ItemPersonalization/Core"

local IPers = ItemPersonalization

-- Does output weigh so little compared to source that source's markings and name are lost? Exactly at the
-- threshold they're kept; the 0.0001 is for rounding.
function IPers.isMuchSmaller(source, output)
    local percent = IPers.option("CraftSizeThreshold")
    if percent <= 0 then return false end
    return output:getActualWeight() < source:getActualWeight() * percent / 100 - 0.0001
end

-- The markings of several items, at most as many as output can hold: the heaviest items' first, by chance
-- between equally heavy ones. Those that made it keep the order they came in. If only one item has markings,
-- nothing competes for the slots, and all of them stay.
function IPers.mergeMarks(sources, output)
    local all, marked = {}, 0
    for _, source in ipairs(sources) do
        local weight = source:getActualWeight()
        local own = IPers.getMarks(source)
        if #own > 0 then marked = marked + 1 end
        for _, mark in ipairs(own) do
            all[#all + 1] = { mark = mark, weight = weight, chance = ZombRandFloat(0, 1), order = #all + 1 }
        end
    end
    table.sort(all, function(a, b)
        if a.weight ~= b.weight then return a.weight > b.weight end
        if a.chance ~= b.chance then return a.chance < b.chance end
        return a.order < b.order
    end)
    local kept = {}
    local limit = marked > 1 and IPers.maxMarks(output) or #all
    for i = 1, math.min(#all, limit) do kept[i] = all[i] end
    table.sort(kept, function(a, b) return a.order < b.order end)
    local marks = {}
    for i, k in ipairs(kept) do marks[i] = k.mark end
    return marks
end

local function countType(items, fullType)
    local n = 0
    for _, it in ipairs(items) do
        if it:getFullType() == fullType then n = n + 1 end
    end
    return n
end

local function oneType(items)
    return countType(items, items[1]:getFullType()) == #items
end

-- Pairs each product with the used-up item it is again. Returns { [output] = { source, relation } } and the
-- sources and outputs without a match. Same types match first: the hacksaw that got a new blade is the old
-- hacksaw. One item cut into more of its own type (a fillet into two) has no match.
local function pairUp(sources, outputs)
    local pairsByOutput, used = {}, {}
    for _, wantExact in ipairs({ true, false }) do
        for _, output in ipairs(outputs) do
            for _, source in ipairs(sources) do
                if not pairsByOutput[output] and not used[source] then
                    local relation, exact = IPers.relationOf(source, output)
                    local fullType = output:getFullType()
                    if exact and countType(outputs, fullType) > countType(sources, fullType) then relation = nil end
                    if relation and (exact or false) == wantExact then
                        pairsByOutput[output] = { source = source, relation = relation }
                        used[source] = true
                    end
                end
            end
        end
    end
    local restSources, restOutputs = {}, {}
    for _, source in ipairs(sources) do
        if not used[source] then restSources[#restSources + 1] = source end
    end
    for _, output in ipairs(outputs) do
        if not pairsByOutput[output] then restOutputs[#restOutputs + 1] = output end
    end
    return pairsByOutput, restSources, restOutputs
end

-- The one heaviest item, or nil if several are equally heavy.
local function heaviest(items)
    local best, bestWeight, tie
    for _, it in ipairs(items) do
        local weight = it:getActualWeight()
        if not best or weight > bestWeight + 0.0001 then
            best, bestWeight, tie = it, weight, false
        elseif weight > bestWeight - 0.0001 then
            tie = true
        end
    end
    if tie then return nil end
    return best
end

-- sources: Lua array of the items a craft used up, without fuel. outputs: Lua array of all its products.
-- Returns { [output] = plan } for applyCraft. A plan has source and relation (the same item again), or marks
-- and perhaps nameFrom.
function IPers.planCraft(sources, outputs)
    local plans, restSources, restOutputs = pairUp(sources, outputs)
    if #restSources == 0 or #restOutputs == 0 then return plans end

    if #restSources > 1 and #restSources == #restOutputs and oneType(restSources) and oneType(restOutputs) then
        for i, output in ipairs(restOutputs) do
            local source = restSources[i]
            if not IPers.isMuchSmaller(source, output) then plans[output] = { marks = IPers.getMarks(source) } end
        end
        return plans
    end

    local output = heaviest(restOutputs)
    -- Working unfired pottery back into clay wipes it.
    if not output then return plans end
    local toClay = IPers.CLAY_TYPES[output:getFullType()]
    local big = {}
    for _, source in ipairs(restSources) do
        if not IPers.isMuchSmaller(source, output) and not (toClay and IPers.isUnfired(source)) then
            big[#big + 1] = source
        end
    end
    local plan = { marks = IPers.mergeMarks(big, output) }
    if #sources == 1 and #outputs == 1 and #big == 1 and not instanceof(output, "Food") then
        plan.nameFrom = big[1]
    end
    plans[output] = plan
    return plans
end

-- Carries out the plan for one product. Returns true if it got markings or a name.
function IPers.applyCraft(plan, output)
    if not plan then return false end
    if plan.source then return IPers.carryAll(plan.source, output, plan.relation) end
    local marked = IPers.giveMarks(output, plan.marks)
    local named = plan.nameFrom ~= nil and IPers.carryName(plan.nameFrom, output, IPers.SAME)
    return marked or named
end
