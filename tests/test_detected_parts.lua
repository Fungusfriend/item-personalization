-- Copyright (C) 2027 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Checks how the mod works out the parts of other mods' items (DetectedParts.lua), with stubs for the items, recipes, and
-- break functions. What it finds for real mods shows in the item dump (TESTING.md). Run tests/run-tests.ps1.
local root = arg[1]
package.path = root .. "/shared/?.lua;" .. package.path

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
Perks = {}
local function list(values)
    return { size = function() return #values end, get = function(_, i) return values[i + 1] end }
end

-- { [full type] = { weight, OnBreak } }. All but Base items come from a mod, and so does Base.ModSpear.
local ITEMS = {}
local function add(names, weight, onBreak)
    for name in names:gmatch("%S+") do ITEMS[name] = { weight = weight, onBreak = onBreak } end
end
add("Base.Splinters Base.Shard", 0.1)
add("Base.Handle Base.SmallHandle Base.LongStick Base.LongStick_Broken Base.LongHandle Base.Sapling Base.Hammer", 1)
add("Base.Branch_Broken Base.Blade Base.Blade_NoTang Base.HammerHead", 1)
add("My.Blade My.Kukri_NoTang My.AxeHead My.Spike My.Ball", 1)
add("Base.Spear", 2, "OnBreak.Spear")
add("Base.ModSpear My.PlainSpear", 2, "OnBreak.Spear")
add("My.Knife", 1, "My_OnBreak.Knife")
add("My.Kukri", 1, "My_OnBreak.Kukri")
add("My.KnifeSpear", 2, "My_OnBreak.KnifeSpear")
add("My.Tang", 1, "My_OnBreak.Tang")
add("My.Sword", 2, "My_OnBreak.Sword")
add("My.ScrapSword", 2, "My_OnBreak.ScrapSword")
add("My.ScrapSword_Broken", 1)
add("My.Bat", 2, "My_OnBreak.Bat")
add("My.Hatchet", 2, "My_OnBreak.Hatchet")
add("My.NoFunction", 2, "OnBreak.Missing")
add("My.NoTable", 2, "Missing_OnBreak.Spear")
add("My.NeedsPlayer", 2, "My_OnBreak.NeedsPlayer")
add("My.LatePlayer", 2, "My_OnBreak.LatePlayer")
add("My.UnknownPiece", 2, "My_OnBreak.UnknownPiece")
add("My.Ring", 2, "My_OnBreak.Ring")
add("My.Counted", 2, "My_OnBreak.Counted")
add("My.Global", 2, "MyGlobalBreak")
for name in ("Meddler Calls Wrapped Rerolls Waits Compares OnServer Joins Helped NotLua"):gmatch("%S+") do
    add("My." .. name, 2, "My_OnBreak." .. name)
end
add("My.Axe My.Flail My.Kit My.Double My.Disputed My.Agreed My.Choice My.Tool My.Statue My.Stated My.Mapped1 My.Mapped2", 2)

local function scriptItem(fullType)
    return ITEMS[fullType] and { getFullName = function() return fullType end } or nil
end
---@return any
instanceItem = function(item)
    local def = ITEMS[item]
    return def and {
        getFullType = function() return item end,
        getOnBreak = function() return def.onBreak end,
        isVanilla = function() return item:match("^Base%.") ~= nil and item ~= "Base.ModSpear" end,
        weight = def.weight,
    } or nil
end

-- An input line: its items, and "head", "sharp", "keep", or "any".
local function input(names, flag)
    local items = {}
    for name in names:gmatch("%S+") do items[#items + 1] = scriptItem(name) end
    return {
        getPossibleInputItems = function() return list(items) end,
        isHeadPart = function() return flag == "head" end,
        inheritSharpness = function() return flag == "sharp" end,
        isKeep = function() return flag == "keep" end,
        isAcceptsAnyItem = function() return flag == "any" end,
    }
end
-- products: { { product, the item the mapper ties it to or nil } }
local function output(products)
    local items, tied = {}, {}
    for i, p in ipairs(products) do
        items[i] = scriptItem(p[1])
        tied[items[i]] = p[2] and { scriptItem(p[2]) } or {}
    end
    local mapper = { getResultItems = function() return list(items) end,
                     getPatternForResult = function(_, result) return list(tied[result]) end }
    return { getOutputMapper = function() return mapper end }
end
local function recipe(inputs, ...)
    local outputs = { ... }
    return { getInputs = function() return list(inputs) end, getOutputs = function() return list(outputs) end,
             getXPAwardCount = function() return 0 end }
end
local stick = function() return input("Base.Sapling Base.LongStick") end
local RECIPES = {
    recipe({ input("Base.Hammer", "keep"), input("My.AxeHead", "head"), input("Base.LongHandle") }, output({ { "My.Axe" } })),
    recipe({ input("My.Blade My.Spike", "sharp"), stick() }, output({ { "My.Mapped1", "My.Blade" }, { "My.Mapped2", "My.Spike" } })),
    -- The stick breaks: the recipe has the whole one.
    recipe({ input("My.AxeHead", "head"), input("Base.Handle") }, output({ { "My.Hatchet" } })),
    recipe({ input("My.Ball My.Spike", "head"), input("Base.Handle") }, output({ { "My.Choice" } })),
    recipe({ input("My.Ball", "head"), input("My.Spike", "head"), input("Base.Handle") }, output({ { "My.Flail" } })),
    recipe({ input("My.Ball"), input("Base.Handle") }, output({ { "My.Kit" } })),
    recipe({ input("My.Ball", "head"), input("Base.Handle"), input("Base.LongStick") }, output({ { "My.Double" } })),
    recipe({ input("My.Ball", "head"), input("Base.Handle") }, output({ { "My.Disputed" } })),
    recipe({ input("My.Spike", "head"), input("Base.Handle") }, output({ { "My.Disputed" } })),
    recipe({ input("My.Ball", "head"), input("Base.Handle") }, output({ { "My.Disputed" } })),
    recipe({ input("My.Ball", "head"), input("Base.Handle") }, output({ { "My.Agreed" } })),
    recipe({ input("My.Ball", "head"), input("Base.Handle"), input("Base.Hammer", "any") }, output({ { "My.Agreed" } })),
    recipe({ input("My.Ball", "head"), input("Base.Handle", "keep") }, output({ { "My.Tool" } })),
    recipe({ input("My.Ball", "head"), input("Base.Handle") }, output({ { "My.Statue" } }), output({ { "Base.Splinters" } })),
    recipe({ input("My.Ball", "head"), input("Base.Handle") }, output({ { "My.Stated" } })),
    -- A line for a fluid has no mapper.
    recipe({ input("My.Ball", "head"), input("Base.Handle") }, { getOutputMapper = function() return nil end }),
}
local worldLoaded, reads = false, 0
getScriptManager = function()
    return { getItem = function(_, name) return scriptItem(name) or scriptItem("Base." .. name) end,
             getAllCraftRecipes = function() reads = reads + 1 return list(RECIPES) end }
end

local real = 0
OnBreak = {}
for _, name in ipairs({ "HeadHandler", "HandleHandler", "GroundHandler" }) do
    OnBreak[name] = function(_item, _player, _newItemString, ...) real = real + 1 end
end
local headHandler, realOnBreak = OnBreak.HeadHandler, OnBreak
ZombRand = function(...) return 0 end
local rand = ZombRand
local function breaksInto(head, handle)
    return function(item, player)
        OnBreak.GroundHandler(item, player, "Base.Splinters")
        if head then OnBreak.HeadHandler(item, player, head, true) end
        OnBreak.HandleHandler(item, player, handle, false)
    end
end
OnBreak.Spear = breaksInto("Base.Blade", "Base.LongStick_Broken")
local runs = 0
My_OnBreak = {
    Knife = breaksInto("My.Blade", "SmallHandle"), -- without the module
    Kukri = breaksInto("My.Kukri_NoTang", "Base.SmallHandle"),
    KnifeSpear = breaksInto("My.Knife", "Base.LongStick_Broken"),
    Tang = breaksInto("Base.Blade_NoTang", "Base.SmallHandle"),
    ScrapSword = breaksInto("Base.Shard", "My.ScrapSword_Broken"),
    Bat = breaksInto(nil, "Base.LongStick_Broken"),
    Hatchet = breaksInto("My.AxeHead", "Base.Branch_Broken"),
    UnknownPiece = breaksInto("My.Nowhere", "Base.Handle"),
    Ring = breaksInto("My.Ring", "Base.Handle"),
    Sword = function(item, player)
        local roll = ZombRand(3)
        local head = roll == 1 and "My.Blade" or "Base.Shard"
        OnBreak.HeadHandler(item, player, head, true)
        OnBreak.HandleHandler(item, player, roll == 0 and "Base.LongStick" or "Base.SmallHandle", false)
    end,
    NeedsPlayer = function(_item, player) return player:getInventory() end,
    LatePlayer = function(item, player)
        OnBreak.HeadHandler(item, player, "My.Spike")
        OnBreak.HandleHandler(item, player, "Base.Handle", true)
        player:playSound("Snap")
    end,
    Counted = function(item, _player)
        runs = runs + 1
        ItemPersonalization.partsOf(item)
    end,
}
MyGlobalBreak = breaksInto("My.Spike", "Base.Handle")

-- Functions that do more than call the handlers. touched counts what reaches the game.
local touched, handlersKept = 0, true
---@return any
getPlayer = function() touched = touched + 1 return nil end
addSound = function(...) touched = touched + 1 end
isServer = function() return true end
function My_OnBreak.Meddler(item, player)
    handlersKept = handlersKept and realOnBreak.HeadHandler == headHandler
    getPlayer():getInventory():AddItem("Base.Hammer")
    getPlayer():getModData().broken = (getPlayer():getModData().broken + 1) * 2 - 1
    addSound(player, 0, 0, 0, 10, 10)
    brokenSoFar = 1
    My_OnBreak.total = 1
    for _ = 0, getPlayer():getInventory():getItems():size() - 1 do addSound() end
    for _ in pairs(getPlayer()) do addSound() end
    OnBreak.HeadHandler(item, player, "My.Spike")
    OnBreak.HandleHandler(item, player, "Base.Handle")
end
function My_OnBreak.Calls(item, player) OnBreak.Spear(item, player) end
local inWrapper = 0
local function wrappedBreak(item, player)
    OnBreak.HeadHandler(item, player, "My.Spike")
    OnBreak.HandleHandler(item, player, "Base.Handle")
end
function My_OnBreak.Wrapped(item, player)
    inWrapper = inWrapper + 1
    wrappedBreak(item, player)
end
local attempts = 0
function My_OnBreak.Rerolls(item, player)
    attempts = attempts + 1
    OnBreak.HeadHandler(item, player, "My.Spike")
    OnBreak.HandleHandler(item, player, "Base.Handle")
    repeat local roll = ZombRand(10) until roll == 7
end
function My_OnBreak.Waits(item, player)
    OnBreak.HeadHandler(item, player, "My.Spike")
    OnBreak.HandleHandler(item, player, "Base.Handle")
    while getPlayer():isAlive() do end
end
function My_OnBreak.Compares(item, player)
    OnBreak.HeadHandler(item, player, "My.Spike")
    OnBreak.HandleHandler(item, player, "Base.Handle")
    if getPlayer():getX() > 5 then addSound() end
end
function My_OnBreak.OnServer(item, player)
    OnBreak.HeadHandler(item, player, isServer() and "My.Ball" or "My.Spike")
    OnBreak.HandleHandler(item, player, "Base.Handle")
end
function My_OnBreak.Joins(item, player)
    OnBreak.HeadHandler(item, player, My_OnBreak.HEAD)
    OnBreak.HandleHandler(item, player, "" .. My_OnBreak.HANDLE)
end
My_OnBreak.Helped = function(item, player) My_OnBreak.Knife(item, player) end
My_OnBreak.NotLua = print -- setfenv refuses it, like a Java function in the game

ItemPersonalization = {
    log = function(_msg) end,
    getMarks = function(_item) return {} end,
    hasStatedMaterials = function(item) return item:getFullType() == "My.Stated" end,
    typeWeight = function(item) return item.weight end,
    isFood = function(_item) return false end,
    recipesReady = function() return worldLoaded end,
}
require "ItemPersonalization/PartList"
require "ItemPersonalization/Parts"
require "ItemPersonalization/DetectedParts"
local IPers = ItemPersonalization
IPers.breakWrappers[My_OnBreak.Wrapped] = wrappedBreak

local function partsOf(fullType)
    local names = {}
    for i, part in ipairs(IPers.partsOf(instanceItem(fullType)) or {}) do names[i] = part.id end
    return table.concat(names, " ")
end

-- Before a world is loaded ----------------------------------------------------
eq("no world: no parts yet", partsOf("My.Axe"), "")
eq("no world: recipes not read", reads, 0)
worldLoaded = true

-- What the item breaks into -----------------------------------------------------
for _, case in ipairs({
    { "a function in the mod's own table, a piece without its module", "My.Knife", "head:My.Blade handle:Base.SmallHandle" },
    { "vanilla's function, and the whole handle", "My.PlainSpear", "head:Base.Blade handle:Base.LongStick" },
    { "a mod's item in module Base", "Base.ModSpear", "head:Base.Blade handle:Base.LongStick" },
    { "a global function", "My.Global", "head:My.Spike handle:Base.Handle" },
    { "a blade without tang that has no other form", "My.Kukri", "head:My.Kukri_NoTang handle:Base.SmallHandle" },
    { "a blade without tang is the blade", "My.Tang", "head:Base.Blade handle:Base.SmallHandle" },
    { "parts of parts", "My.KnifeSpear", "head:My.Knife/head:My.Blade head:My.Knife/handle:Base.SmallHandle handle:Base.LongStick" },
    { "of several outcomes, the whole blade", "My.Sword", "head:My.Blade handle:Base.SmallHandle" },
    { "only a shard breaks off", "My.ScrapSword", "" },
    { "only a handle", "My.Bat", "" },
    { "no such function", "My.NoFunction", "" },
    { "no such table", "My.NoTable", "" },
    { "a function that needs a player", "My.NeedsPlayer", "" },
    { "a function that fails after making the pieces", "My.LatePlayer", "head:My.Spike handle:Base.Handle" },
    { "a piece that doesn't exist", "My.UnknownPiece", "" },
    { "a piece that's the item itself", "My.Ring", "" },
    { "a function that meddles with the game", "My.Meddler", "head:My.Spike handle:Base.Handle" },
    { "a function that calls one of vanilla's", "My.Calls", "head:Base.Blade handle:Base.LongStick" },
    { "a function that Breaking.lua wrapped", "My.Wrapped", "head:My.Spike handle:Base.Handle" },
    { "a loop that waits for another number", "My.Rerolls", "head:My.Spike handle:Base.Handle" },
    { "a loop that waits for the game", "My.Waits", "head:My.Spike handle:Base.Handle" },
    { "a function that fails comparing", "My.Compares", "head:My.Spike handle:Base.Handle" },
    { "never on a server", "My.OnServer", "head:My.Spike handle:Base.Handle" },
    { "pieces with names from the mod's own tables", "My.Joins", "" },
    { "a helper in the mod's own table", "My.Helped", "" },
    { "not a Lua function", "My.NotLua", "" },
    -- What it's made from
    { "recipe: one product", "My.Axe", "head:My.AxeHead handle:Base.LongHandle" },
    { "recipe: the head by the mapper, the handle by its name", "My.Mapped1", "head:My.Blade handle:Base.LongStick" },
    { "recipe: another product of it", "My.Mapped2", "head:My.Spike handle:Base.LongStick" },
    { "recipe: the whole handle for a broken one", "My.Hatchet", "head:My.AxeHead handle:Base.Handle" },
    { "recipe: a choice of heads", "My.Choice", "" },
    { "recipe: two heads", "My.Flail", "" },
    { "recipe: no head", "My.Kit", "" },
    { "recipe: two handles", "My.Double", "" },
    { "recipe: a kept tool is no part", "My.Tool", "" },
    { "recipe: several outputs", "My.Statue", "" },
    { "recipes disagree, also when a third agrees with the first", "My.Disputed", "" },
    { "recipes agree, and a line for any item", "My.Agreed", "head:My.Ball handle:Base.Handle" },
    -- What comes first
    { "vanilla's items go by the list only", "Base.Spear", "" },
    { "an item with stated materials is one piece", "My.Stated", "" },
}) do eq(case[1], partsOf(case[2]), case[3]) end
IPers.setParts("My.Knife", "head:My.Spike", "handle:Base.LongStick")
eq("setParts goes first", partsOf("My.Knife"), "head:My.Spike handle:Base.LongStick")
IPers.setParts("My.Axe")
eq("setParts: one piece", partsOf("My.Axe"), "")
IPers.ITEM_PARTS["My.PlainSpear"] = { { role = "head", type = "My.Ball" } }
eq("the list goes first", partsOf("My.PlainSpear"), "head:My.Ball")

-- Side effects --------------------------------------------------------------------
eq("no piece was made", real, 0)
eq("the game wasn't reached", touched, 0)
eq("no globals or fields were set", tostring(rawget(_G, "brokenSoFar")) .. tostring(My_OnBreak.total), "nilnil")
eq("the game's handlers stayed in place", handlersKept and OnBreak.HeadHandler == headHandler and ZombRand == rand, true)
local outside = 0
for _, functions in ipairs({ OnBreak, My_OnBreak, { MyGlobalBreak, wrappedBreak } }) do
    for _, fn in pairs(functions) do if type(fn) == "function" and getfenv(fn) ~= _G then outside = outside + 1 end end
end
eq("all functions have their own globals back", outside, 0)
eq("the wrapper itself didn't run", inWrapper, 0)
eq("a function that fails isn't run again", attempts, 1)
eq("recipes are read only once", reads, 1)
partsOf("My.Counted")
partsOf("My.Counted")
eq("the function runs once per outcome", runs, 3)
eq("findFunction: not a function", IPers.findFunction("ItemPersonalization.ITEM_PARTS"), nil)
eq("findFunction: nothing", tostring(IPers.findFunction(nil)) .. tostring(IPers.findFunction("")), "nilnil")

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
