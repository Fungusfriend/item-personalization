-- Copyright (C) 2027 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: the head and handle of items from other mods, worked out in the game.

    The vanilla items' parts are listed (PartList.lua), and a mod can state its own (setParts). For any other item that a
    mod adds, this asks two sources, once per type:
      * the function that OnBreak in its script names. It runs on a throwaway item, without a player, with stand-ins for
        vanilla's three handlers that only note the pieces. So nothing is made, unless the function does it by itself;
      * the recipe that puts it together from a head and a handle.
    The first says what the item comes apart into, but often names a broken handle. Then the recipe has the whole one. An
    item without both a head and a handle is one piece.

    Core.lua loads this file.
]]

local IPers = ItemPersonalization

local function scriptOf(fullType) return getScriptManager():getItem(fullType) end

-- The name with its module, as scripts may leave out Base, or nil if there's no such item.
local function fullName(name)
    local script = name and scriptOf(name)
    return script and script:getFullName() or nil
end

-- The type of a piece without the ending, if that's an item too, and not the one that broke. Else the piece's own.
local function without(ending, piece, source)
    local whole = piece:sub(-#ending) == ending and fullName(piece:sub(1, -#ending - 1))
    return whole and whole ~= source and whole or piece
end

-- Recipes ----------------------------------------------------------------------------------------------------
-- { [full type] = { head, handle }, or false if recipes disagree }
local assembled

-- The full types an input line takes: one the mapper ties to the product, else all.
local function typesOf(input, tied)
    local all, items = {}, input:getPossibleInputItems()
    for i = 0, (items and items:size() or 0) - 1 do
        local fullType = items:get(i):getFullName()
        if tied[fullType] then return { fullType } end
        all[#all + 1] = fullType
    end
    return all
end

-- The head and handle that the product is made from, or nil. Of several handles, such as a long stick or a sapling, the
-- first that's named like one. A head has to be the only one that fits.
local function readAssembly(inputs, tied)
    local head, handle
    for i = 0, inputs:size() - 1 do
        local input = inputs:get(i)
        if not input:isKeep() and not input:isAcceptsAnyItem() then
            local types = typesOf(input, tied)
            if input:isHeadPart() or input:inheritSharpness() then
                if head or #types ~= 1 then return nil end
                head = types[1]
            else
                for _, fullType in ipairs(types) do
                    if IPers.isHandleType(fullType) then
                        if handle then return nil end
                        handle = fullType
                        break
                    end
                end
            end
        end
    end
    return head and handle and { head = head, handle = handle } or nil
end

-- Adds the parts of each product of the recipe to found.
local function readProducts(recipe, mapper, found)
    local products = mapper:getResultItems()
    for p = 0, products:size() - 1 do
        local product, tied = products:get(p), {}
        local pattern = mapper:getPatternForResult(product)
        for i = 0, pattern:size() - 1 do tied[pattern:get(i):getFullName()] = true end
        local parts = readAssembly(recipe:getInputs(), tied)
        local fullType = product:getFullName()
        local earlier = found[fullType]
        if parts and earlier == nil then
            found[fullType] = parts
        elseif parts and earlier and (earlier.head ~= parts.head or earlier.handle ~= parts.handle) then
            found[fullType] = false
        end
    end
end

local function readAssemblies()
    local found = {}
    local recipes = getScriptManager():getAllCraftRecipes()
    for r = 0, recipes:size() - 1 do
        local recipe = recipes:get(r)
        local outputs = recipe:getOutputs()
        -- Only an output line for items has a mapper. It also has the product of a line without one in the script.
        local mapper = outputs:size() == 1 and outputs:get(0):getOutputMapper()
        if mapper then readProducts(recipe, mapper, found) end
    end
    return found
end

-- Breaking ---------------------------------------------------------------------------------------------------
-- The table that holds the function a script names, such as OnBreak.Spear or MyMod_OnBreak.Spear, and its key in it. nil
-- if there's no such function. The game looks it up the same way (LuaManager.getFunctionObject, build 27379912).
function IPers.findFunction(name)
    local holder, key = _G, nil
    for word in tostring(name or ""):gmatch("[^%.]+") do
        if key then holder = holder[key] end
        if type(holder) ~= "table" then return nil end
        key = word
    end
    if not key or type(holder[key]) ~= "function" then return nil end
    return holder, key
end

local HANDLERS = { HeadHandler = "head", HandleHandler = "handle", GroundHandler = false }

-- What the function makes, for each roll: a list of { head, handle }. Functions may roll for one of several outcomes, three
-- at most in vanilla.
local function outcomesOf(onBreak, fullType)
    local outcomes, outcome, roll = {}, {}, 0
    local saved, savedRand = {}, ZombRand
    for name, role in pairs(HANDLERS) do
        saved[name] = OnBreak[name]
        OnBreak[name] = function(_item, _player, newItemString, ...)
            if role and not outcome[role] then outcome[role] = newItemString end
        end
    end
    ---@diagnostic disable-next-line: duplicate-set-field
    ZombRand = function(min, max)
        if max == nil then min, max = 0, min end
        return math.max(min, math.min(min + roll, max - 1))
    end
    for r = 0, 2 do
        roll, outcome = r, {}
        -- One that needs a player fails, but what it made before that counts.
        local ok, err = pcall(function() onBreak(instanceItem(fullType), nil) end)
        outcomes[#outcomes + 1] = outcome
        if not ok then
            IPers.log("parts of " .. fullType .. ": its OnBreak function can't be read: " .. tostring(err))
            break
        end
    end
    ZombRand = savedRand
    for name, handler in pairs(saved) do OnBreak[name] = handler end
    return outcomes
end

-- The head and handle the item breaks into, or nil. Of several outcomes, the one with the heaviest head: a whole blade
-- rather than a shard. One that leaves the item itself with a broken head, such as a sword, doesn't tell its parts.
local function readBreak(fullType, name)
    local holder, key = IPers.findFunction(name)
    if not holder or not OnBreak then return nil end
    local best, bestWeight
    for _, outcome in ipairs(outcomesOf(holder[key], fullType)) do
        local head, handle = fullName(outcome.head), fullName(outcome.handle)
        if head and handle and handle ~= fullType and handle ~= fullType .. "_Broken" then
            local sample = IPers.sampleOf(head)
            local weight = sample and IPers.typeWeight(sample)
            if weight and (not best or weight > bestWeight + 0.0001) then
                best, bestWeight = { head = head, handle = handle }, weight
            end
        end
    end
    if best then
        -- A head that comes off without its tang, or a broken handle, is still that part.
        best.head = without("_NoTang", best.head, fullType)
        best.handle = without("_Broken", best.handle, fullType)
    end
    return best
end

-- Both -------------------------------------------------------------------------------------------------------
local detected = {} -- { [full type] = list of { role, type }, or false }

local function detect(item, fullType)
    assembled = assembled or readAssemblies()
    local made, broken = assembled[fullType] or nil, readBreak(fullType, item:getOnBreak())
    local parts = broken or made
    if broken and made and broken.handle:match("_Broken$") then
        parts = { head = broken.head, handle = made.handle }
    end
    if not parts or parts.head == parts.handle or parts.head == fullType or parts.handle == fullType then return false end
    return { { role = IPers.ROLE_HEAD, type = parts.head }, { role = IPers.ROLE_HANDLE, type = parts.handle } }
end

-- The parts of an item that another mod adds: a list of { role, type }, or nil. Recipes have no products before a world is
-- loaded, so there's no answer until then.
function IPers.detectedParts(item)
    local fullType = item:getFullType()
    if detected[fullType] == nil then
        if item:isVanilla() then
            detected[fullType] = false
        elseif IPers.recipesReady() then
            detected[fullType] = false -- in case the function asks for the parts itself
            local ok, parts = pcall(detect, item, fullType)
            if ok then detected[fullType] = parts else IPers.log("parts of " .. fullType .. ": " .. tostring(parts)) end
        end
    end
    return detected[fullType] or nil
end
