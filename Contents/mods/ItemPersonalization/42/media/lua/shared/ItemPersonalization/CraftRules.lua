-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: which markings and names a craft hands on, and to which of its products.

    Crafting.lua works out what a craft used up and calls IPers.planCraft once per craft. The rules:
      * Items a craft keeps, and fuel, hand nothing on. Crafting.lua leaves them out.
      * A product that's one of the used-up items again (IPers.relationOf: a crucible with more iron in it,
        a lit candle, a fired bowl, an opened seed packet or umbrella), or the container one of them came in, takes the
        markings and name of that item only. A sealed can or jar is the same one opened. A jar takes its lid's markings too,
        since the lid comes off again.
      * Food hands the markings on its container on to nothing else: the mustard's bottle isn't in the sandwich. Flesh and plants
        hand nothing on either, as they're cut up or skinned. A carved pumpkin and a mounted head are the same item again.
      * An item that's remade (isRemade: melted, forged, ground, spun, burned) hands nothing on.
      * The rest hand their markings on to the heaviest product, or one to one if there are as many products
        of one type as items of one type.
      * If the product can come apart again (Parts.lua), it takes them all, and each stays linked to its part.
        Otherwise they're merged: markings of heavier items go first when they don't all fit, and chance decides
        between equally heavy ones.
      * Taking an item apart gives each part its own markings back. Cutting a belt up and dividing a pair of shoulderpads
        count as that, too.
      * An item hands nothing on to a product of less than CraftSizeThreshold percent of its weight. Parts always
        keep theirs.
      * A name is handed on only when the craft turns one item into one other. Merged items don't name the
        product.
]]

require "ItemPersonalization/Core"
require "ItemPersonalization/Parts"

local IPers = ItemPersonalization

-- Does output weigh so little compared to source that source's markings and name are lost? Exactly at the
-- threshold they're kept; the 0.0001 is for rounding.
function IPers.isMuchSmaller(source, output)
    local percent = IPers.option("CraftSizeThreshold")
    if percent <= 0 then return false end
    return output:getActualWeight() < source:getActualWeight() * percent / 100 - 0.0001
end

-- Crafts that turn an item into something so different that nothing on its surface is left ---------------------------
-- Recipe tags, as in the recipe scripts. Everything used up is remade:
IPers.REMAKING_RECIPE_TAGS = {
    Furnace = true, PrimitiveFurnace = true, AdvancedFurnace = true, -- melted
    WoodCharcoal = true, -- burned
    Stone_Mill = true, Stone_Quern = true, -- ground
    Weaving = true, SpinningWheel = true, Heckling = true, Scutching = true, Rippling = true, -- fibers
}
-- In a forge craft, only metal ingredients are remade, since they're heated and hammered. Others keep their markings,
-- such as a wooden handle, or a glove that armor is added to.
IPers.FORGE_RECIPE_TAGS = { Forge = true, PrimitiveForge = true, AdvancedForge = true }
-- Raw materials that are remade in any craft: limestone is burned to quicklime or used as flux, fibers and dried tobacco
-- are twisted or shredded, wool and cotton become stuffing, and charcoal becomes coke.
IPers.REMADE_TAGS = { "LIMESTONE" }
IPers.REMADE_TYPES = {
    ["Base.FlaxScutched"] = true, ["Base.FlaxTow"] = true, ["Base.HempScutched"] = true, ["Base.Dogbane"] = true,
    ["Base.TobaccoDried"] = true, ["Base.WoolRaw"] = true, ["Base.CottonBalls"] = true,
    ["Base.Charcoal"] = true, ["Base.CharcoalCrafted"] = true,
}
-- Lua patterns on the full type of products that are what's left of a destroyed item: Base.ElectronicsScrap,
-- Base.CopperScrap. Not Base.Sword_Scrap, a sword made of scrap.
IPers.SCRAP_PATTERNS = { "%aScrap$" }

local function hasTagIn(recipeTags, list)
    for _, tag in ipairs(recipeTags) do
        if list[tag] then return true end
    end
    return false
end

local function isClay(item)
    return IPers.materialsOf(item).clay == true
end

-- Does the craft remake source, so that output can't show its markings and isn't what it was? recipeTags: Lua array.
function IPers.isRemade(source, output, recipeTags)
    if IPers.REMADE_TYPES[source:getFullType()] or IPers.hasAnyTag(source, IPers.REMADE_TAGS) then return true end
    if hasTagIn(recipeTags, IPers.REMAKING_RECIPE_TAGS) then return true end
    if source:hasMetal() and hasTagIn(recipeTags, IPers.FORGE_RECIPE_TAGS) then return true end
    -- Shaping clay, and working unfired pottery back into clay.
    if isClay(source) and isClay(output) then return true end
    for _, pattern in ipairs(IPers.SCRAP_PATTERNS) do
        if output:getFullType():match(pattern) then return true end
    end
    return false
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

-- Are all the products parts that source is listed with (PartList.lua)?
local function arePartsOf(source, outputs)
    for _, output in ipairs(outputs) do
        local _, listed = IPers.roleOfPiece(source, output)
        if not listed then return false end
    end
    return true
end

-- Does the item have a head or a handle, as far as anyone knows? Not a belt or a pair.
local function hasMainPart(item)
    local parts = IPers.directParts(item)
    for _, part in ipairs(parts or {}) do
        if part.role == IPers.ROLE_HEAD or part.role == IPers.ROLE_HANDLE then return true end
    end
    return parts == nil
end

-- Does the craft take source apart? Then the products are its listed parts, a handle and something else (a knife off a
-- spear), or one part that can't come apart further (the head of a hammer).
local function isTakenApart(source, outputs)
    if not IPers.isSeparable(source) then return false end
    if arePartsOf(source, outputs) then return true end
    if not hasMainPart(source) then return false end
    if #outputs == 1 then return not IPers.isSeparable(outputs[1]) end
    local handles = 0
    for _, output in ipairs(outputs) do
        if IPers.isHandle(output) then handles = handles + 1 end
    end
    return handles > 0 and handles < #outputs
end

-- Plans for the pieces of an item that's taken apart.
local function planPieces(source, outputs)
    local made = {}
    for i, output in ipairs(outputs) do
        made[i] = { item = output, role = (IPers.roleOfPiece(source, output)) }
    end
    local shares = IPers.shareMarks(source, IPers.getMarks(source), made)
    local plans = {}
    for _, output in ipairs(outputs) do plans[output] = { marks = shares[output] or {} } end
    return plans
end

-- Does the craft put the items together so that output can come apart into them again?
local function isAssembly(sources, output, roles)
    if #sources < 2 or not IPers.isSeparable(output) then return false end
    if IPers.SEPARABLE_TYPES[output:getFullType()] then return true end
    for _, source in ipairs(sources) do
        if roles[source] or arePartsOf(output, { source }) then return true end
    end
    return false
end

-- The item that a craft with other ingredients takes apart, or nil: dividing shoulderpads uses up leather strips.
local function dividedItem(sources, outputs)
    if #outputs < 2 then return nil end
    for _, source in ipairs(sources) do
        if arePartsOf(source, outputs) then return source end
    end
    return nil
end

-- A marking on one side of a pair stays there when the pair is changed: spikes on shoulderpads.
local function staysOnSide(mark, output)
    local role = mark.part and mark.part:match("^(%a*):")
    for _, part in ipairs(role and IPers.isSide(role) and IPers.directParts(output) or {}) do
        if part.role == role then return true end
    end
    return false
end

-- The used-up items without a product of their own that are another part of output, one for each: the lid of a jar.
local function otherParts(output, sources)
    local container, found = IPers.containerPart(output), {}
    for _, part in ipairs(container and IPers.directParts(output) or {}) do
        for _, source in ipairs(part.type ~= container and sources or {}) do
            if source:getFullType() == part.type then
                found[#found + 1] = source
                break
            end
        end
    end
    return found
end

-- sources: Lua array of the items a craft used up, without fuel. outputs: Lua array of all its products.
-- craft (optional): { roles = { [source] = "head" or "handle" }, tags = Lua array of the recipe's tags }.
-- Returns { [output] = plan } for applyCraft. A plan has source, relation, and also (the same item again, and its
-- other parts), or marks and perhaps nameFrom.
function IPers.planCraft(sources, outputs, craft)
    local roles, recipeTags = craft and craft.roles or {}, craft and craft.tags or {}
    local plans, restSources, restOutputs = pairUp(sources, outputs)
    for product, plan in pairs(plans) do plan.also = otherParts(product, restSources) end
    if #restSources == 0 or #restOutputs == 0 then return plans end

    local output = heaviest(restOutputs)
    local kept = {}
    for _, source in ipairs(restSources) do
        if not IPers.losesMarksInCraft(source) and not IPers.isRemade(source, output or restOutputs[1], recipeTags) then
            kept[#kept + 1] = source
        end
    end
    if #kept == 0 then return plans end

    local apart = #restSources == 1 and isTakenApart(kept[1], restOutputs) and kept[1]
        or dividedItem(kept, restOutputs)
    if apart then
        for piece, plan in pairs(planPieces(apart, restOutputs)) do plans[piece] = plan end
    elseif #restSources > 1 and #restSources == #restOutputs and oneType(restSources) and oneType(restOutputs) then
        -- One to one, such as 2 planks into 2 painted planks. For other mods' recipes: no vanilla one gets here with
        -- markings to hand on (build 27379912). Fired bricks and bowls of soup are paired by pairUp.
        for i, product in ipairs(restOutputs) do
            local source = restSources[i]
            if not IPers.isMuchSmaller(source, product) then plans[product] = { marks = IPers.getMarks(source) } end
        end
        return plans
    elseif output and isAssembly(restSources, output, roles) then
        plans[output] = { marks = IPers.linkMarks(kept, roles) }
    elseif output then
        local big = {}
        for _, source in ipairs(kept) do
            if not IPers.isMuchSmaller(source, output) then big[#big + 1] = source end
        end
        local marks = IPers.mergeMarks(big, output)
        if #big > 1 or not IPers.isSeparable(output) then
            marks = IPers.withoutParts(marks, function(mark) return staysOnSide(mark, output) end)
        end
        plans[output] = { marks = marks }
    end
    if output and #sources == 1 and #outputs == 1 and not instanceof(output, "Food")
        and not IPers.isMuchSmaller(kept[1], output) then
        plans[output].nameFrom = kept[1]
    end
    return plans
end

-- Carries out the plan for one product. Returns true if it got markings or a name.
function IPers.applyCraft(plan, output)
    if not plan then return false end
    if plan.source then return IPers.carryAll(plan.source, output, plan.relation, plan.also) end
    local marked = IPers.giveMarks(output, plan.marks)
    local named = plan.nameFrom ~= nil and IPers.carryName(plan.nameFrom, output, IPers.SAME)
    return marked or named
end

-- Items that Java makes while a recipe runs, which no recipe lists: the lid of an opened jar, and the food in a can without a
-- label. source: the used-up can or jar. made: the new item. Returns true if it got markings or a name.
function IPers.carryOpened(source, made)
    if not IPers.isSealed(source) then return false end
    local container = IPers.containerPart(source)
    for _, part in ipairs(container and IPers.directParts(source) or {}) do
        if part.type ~= container and part.type == made:getFullType() then
            return IPers.giveMarks(made, IPers.marksOnPart(source, part.type))
        end
    end
    local relation = IPers.relationOf(source, made)
    return relation ~= nil and IPers.carryAll(source, made, relation)
end
