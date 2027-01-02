-- Copyright (C) 2027 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: the head and handle of items from other mods, worked out in the game.

    The vanilla items' parts are listed (PartList.lua), and a mod can state its own (setParts). For any other item that a
    mod adds, this asks two sources, once per type:
      * the function that OnBreak in its script names. It runs on a throwaway item, without a player, in a sandbox where
        vanilla's three handlers only note the pieces, and everything else in the game does nothing;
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

-- Breaking.lua's wrappers: { [wrapper] = the function in it }. The sandbox has to get the function itself.
IPers.breakWrappers = {}

-- A function that breaks an item runs in a sandbox: its globals are only these, stand-ins for vanilla's handlers and random
-- numbers, and an object that does nothing for all others, such as getPlayer. It gives itself back when it's called or read, so
-- that getPlayer():getInventory():AddItem("Base.Axe") runs and adds nothing. An error instead would be logged by the game, also
-- when it's caught. Left out is pcall, since a function could catch the errors that stop it with that.
-- Functions here have names, because the game can't show an error in one without (LuaClosure.toStackTraceElement, build 27379912).
local BASICS = { "ipairs", "pairs", "type", "tostring", "tonumber", "select", "unpack", "math", "string", "table",
                 "instanceItem", "instanceof" }
-- More than these, and the function is stopped: it's in a loop that waits for another number, or for the object to end it.
local MAX_ROLLS, MAX_USES = 100, 1000

-- The object that does nothing.
local function newNothing()
    local nothing, uses = {}, 0
    local function use()
        uses = uses + 1
        if uses > MAX_USES then error("it doesn't end") end
        return nothing
    end
    local function ignore() use() end
    local function zero() return 0 end
    local function empty() return "" end
    setmetatable(nothing, { __index = use, __newindex = ignore, __call = use, __concat = empty,
                            __add = zero, __sub = zero, __mul = zero, __div = zero, __mod = zero, __unm = zero })
    return use
end

-- Runs the function on a throwaway item, with that number for every roll. Returns what it makes, { head, handle }, and an error
-- if it failed: what it made before that counts.
local function tryBreak(onBreak, fullType, roll)
    local outcome, env, entered, rolls = {}, {}, {}, 0
    local use = newNothing()

    -- Puts a function in the sandbox until the end, and returns it.
    local function enter(fn)
        fn = IPers.breakWrappers[fn] or fn
        if not entered[fn] then
            local globals = getfenv(fn)
            setfenv(fn, env)
            entered[fn] = globals
        end
        return fn
    end

    local function note(role, piece)
        if type(piece) == "string" and piece ~= "" and not outcome[role] then outcome[role] = piece end
    end
    local function noteHead(_item, _player, piece, ...) note("head", piece) end
    local function noteHandle(_item, _player, piece, ...) note("handle", piece) end
    local function noteNothing(...) end
    -- One function in OnBreak may call another.
    local function otherBreak(_, name)
        local fn = OnBreak[name]
        if type(fn) == "function" then return enter(fn) end
        return use()
    end
    local function random(min, max)
        rolls = rolls + 1
        if rolls > MAX_ROLLS then error("it rolls without end") end
        if max == nil then min, max = 0, min end
        return math.max(min, math.min(min + roll, max - 1))
    end
    local function no() return false end

    for _, name in ipairs(BASICS) do env[name] = _G[name] end
    env.OnBreak = setmetatable({ HeadHandler = noteHead, HandleHandler = noteHandle, GroundHandler = noteNothing },
                               { __index = otherBreak })
    env.ZombRand, env.ZombRandFloat = random, random
    env.isServer, env.isClient = no, no
    setmetatable(env, { __index = use })

    local function attempt() enter(onBreak)(instanceItem(fullType), nil) end
    local ok, err = pcall(attempt)
    for fn, globals in pairs(entered) do setfenv(fn, globals) end
    return outcome, not ok and tostring(err) or nil
end

-- What the function makes, for each roll. Functions may roll for one of several outcomes, three at most in vanilla.
local function outcomesOf(onBreak, fullType)
    local outcomes = {}
    for roll = 0, 2 do
        local outcome, err = tryBreak(onBreak, fullType, roll)
        outcomes[#outcomes + 1] = outcome
        if err then
            IPers.log("parts of " .. fullType .. ": its OnBreak function can't be read: " .. err)
            break
        end
    end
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
