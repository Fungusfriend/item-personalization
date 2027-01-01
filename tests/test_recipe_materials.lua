-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Checks what the mod reads from the crafting recipes (RecipeMaterials.lua), with stubs for the recipes. That the game's
-- own recipes give the right answers shows in the item dump (TESTING.md). Run tests/run-tests.ps1.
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
for _, name in ipairs({ "Woodwork", "Carving", "Masonry", "FlintKnapping", "Glassmaking", "Blacksmith", "MetalWelding",
    "Pottery", "Electricity", "Tailoring" }) do Perks[name] = { name = name } end

local function list(values)
    return { size = function() return #values end, get = function(_, i) return values[i + 1] end }
end

local worldLoaded, reads = false, 0
-- Skills that give XP, and the products of each output line. false: a line for a fluid, which has no mapper.
local RECIPES = {
    { { "Masonry" }, { { "Base.StoneBlock" } } },
    { { "FlintKnapping" }, { { "Base.StoneBlade" } } },
    { { "Tailoring", "Carving" }, { { "Base.Boots" } } },
    { { "Carving" }, { { "Base.Plank", "Base.Handle" }, false, { "Base.Splinters" } } },
    { { "Woodwork" }, { { "Base.Plank" } } },
    { { "Blacksmith" }, { { "Base.Axe", "MyMod.Odd" } } },
    { { "Glassmaking" }, { { "MyMod.Odd" } } },
    { { "Blacksmith" }, { { "MyMod.Odd" } } },
    { { "Blacksmith", "Glassmaking" }, { { "MyMod.Lamp" } } },
    { { "MetalWelding", "Electricity" }, { { "MyMod.Radar" } } },
    { { "Tailoring" }, { { "Base.Shirt" } } },
    { {}, { { "Base.Salad" } } },
}
getScriptManager = function()
    return { getAllCraftRecipes = function()
        reads = reads + 1
        local recipes = {}
        for i, def in ipairs(RECIPES) do
            local outputs = {}
            for o, products in ipairs(def[2]) do
                local items = {}
                for n, fullType in ipairs(worldLoaded and products or {}) do
                    items[n] = { getFullName = function() return fullType end }
                end
                local mapper = products and { getResultItems = function() return list(items) end } or nil
                outputs[o] = { getOutputMapper = function() return mapper end }
            end
            recipes[i] = {
                getXPAwardCount = function() return #def[1] end,
                getXPAward = function(_, a) return { getPerk = function() return Perks[def[1][a + 1]] end } end,
                getOutputs = function() return list(outputs) end,
            }
        end
        return list(recipes)
    end }
end

ItemPersonalization = {}
require "ItemPersonalization/RecipeMaterials"
local IPers = ItemPersonalization

-- Before a world is loaded, recipes have no products ------------------------
eq("no world: not ready", IPers.recipesReady(), false)
eq("no world: no material", IPers.craftedMaterial("Base.StoneBlock"), nil)
eq("no world: not electrical", IPers.isElectricalProduct("MyMod.Radar"), false)
worldLoaded = true
eq("world loaded: ready", IPers.recipesReady(), true)

-- Materials -----------------------------------------------------------------
reads = 0
for fullType, want in pairs({
    ["Base.StoneBlock"] = "stone", ["Base.StoneBlade"] = "stone", ["Base.Axe"] = "metal", ["Base.Handle"] = "wood",
    ["Base.Splinters"] = "wood", ["Base.Boots"] = "wood", ["Base.Plank"] = "wood", ["MyMod.Radar"] = "metal",
}) do eq("material: " .. fullType, IPers.craftedMaterial(fullType), want) end
eq("recipes disagree, also when a third agrees with the first", IPers.craftedMaterial("MyMod.Odd"), nil)
eq("one recipe with two materials", IPers.craftedMaterial("MyMod.Lamp"), nil)
eq("another skill", IPers.craftedMaterial("Base.Shirt"), nil)
eq("no XP", IPers.craftedMaterial("Base.Salad"), nil)
eq("not crafted", IPers.craftedMaterial("Base.Rock"), nil)
eq("electrical", IPers.isElectricalProduct("MyMod.Radar"), true)
eq("not electrical", IPers.isElectricalProduct("Base.Axe"), false)
eq("recipes are read only once", reads, 0)

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
