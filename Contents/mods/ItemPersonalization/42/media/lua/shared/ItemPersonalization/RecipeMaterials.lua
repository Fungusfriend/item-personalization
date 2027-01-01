-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: what the crafting recipes say about the items they make.

    A recipe that gives Masonry XP makes something of stone, one that gives Glassmaking XP something of glass, and so on.
    One that gives Electrical XP makes something a welding torch would ruin. Only the products count: ingredients of
    electrical recipes include tin cans and metal pipes.

    The recipes are read once, when the first answer is needed in a loaded world. The game fills in their products when a
    world loads (ScriptManager.PostWorldDictionaryInit, build 27379912), so before that there's nothing to read.

    Core.lua loads this file.
]]

local IPers = ItemPersonalization

-- Skill (Perks field name) -> material of what it makes. Carving makes things of wood and of bone. Bone is told by
-- isBone, and both train the same skill when they're etched.
IPers.XP_MATERIALS = {
    Woodwork = "wood", Carving = "wood", Masonry = "stone", FlintKnapping = "stone", Glassmaking = "glass",
    Blacksmith = "metal", MetalWelding = "metal", Pottery = "ceramic",
}

-- { materials = { [full type] = material, or false if recipes disagree }, electrical = { [full type] = true } }
local known

local function readRecipes()
    local materialOf = {}
    for name, material in pairs(IPers.XP_MATERIALS) do
        if Perks[name] then materialOf[Perks[name]] = material end
    end
    local found, products = { materials = {}, electrical = {} }, 0
    local recipes = getScriptManager():getAllCraftRecipes()
    for r = 0, recipes:size() - 1 do
        local recipe = recipes:get(r)
        local materials, electrical = {}, false
        for a = 0, recipe:getXPAwardCount() - 1 do
            local perk = recipe:getXPAward(a):getPerk()
            if perk == Perks.Electricity then electrical = true end
            if materialOf[perk] then materials[#materials + 1] = materialOf[perk] end
        end
        if electrical or #materials > 0 then
            local outputs = recipe:getOutputs()
            for o = 0, outputs:size() - 1 do
                -- Only an output line for items has a mapper, not one for a fluid or energy.
                local mapper = outputs:get(o):getOutputMapper()
                local items = mapper and mapper:getResultItems()
                for i = 0, (items and items:size() or 0) - 1 do
                    local fullType = items:get(i):getFullName()
                    products = products + 1
                    if electrical then found.electrical[fullType] = true end
                    for _, material in ipairs(materials) do
                        local earlier = found.materials[fullType]
                        found.materials[fullType] = (earlier == nil or earlier == material) and material
                    end
                end
            end
        end
    end
    return products > 0 and found or nil
end

-- Have the recipes been read, or can they be now? Not before a world is loaded.
function IPers.recipesReady()
    known = known or readRecipes()
    return known ~= nil
end

-- The material of an item type by the XP for crafting it, or nil if none gives any, or they disagree.
function IPers.craftedMaterial(fullType)
    return IPers.recipesReady() and known and known.materials[fullType] or nil
end

-- Does crafting the item type give Electrical XP?
function IPers.isElectricalProduct(fullType)
    return IPers.recipesReady() and known ~= nil and known.electrical[fullType] == true
end
