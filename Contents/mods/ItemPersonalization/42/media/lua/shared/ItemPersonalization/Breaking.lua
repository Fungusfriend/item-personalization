-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: markings on an item that breaks.

    When an item breaks, Java (InventoryItem.setBroken) calls the function that OnBreak in its script names, such as
    OnBreak.SpearLong(item, player), or one in a mod's own table: in single player, or on the server in multiplayer. That
    calls OnBreak.HeadHandler, HandleHandler, and GroundHandler, which each make a new item, and copies no mod data. So:
      * the functions named in scripts are wrapped to note the breaking item and share out its markings at the end;
      * the three handlers are wrapped to find the item each one made. They don't return it, so it's the item of that
        type that wasn't there before.
    A handler has already sent its item to the clients by then, so in multiplayer it's sent again with its markings.

    Java looks each function up once and keeps it, so they have to be wrapped before anything breaks.
]]

require "Items/OnBreak"
require "ItemPersonalization/Core"
require "ItemPersonalization/CraftRules"
require "ItemPersonalization/Parts"

local IPers = ItemPersonalization

local breaking -- the pieces of the item that's breaking: Lua array of { item, role, zombie }, or nil
local breakingItem

-- Calls visit(item, zombie) for every item of the type where a handler may put one: with the breaking item, in the
-- player's inventory, on the ground there, or stuck in the zombie that was hit (zombie is nil for all others).
local function visitPlaces(item, player, fullType, visit)
    local function visitItem(it, zombie)
        if it and it:getFullType() == fullType then visit(it, zombie) end
    end
    local function visitContainer(container)
        if not container then return end
        local items = container:getItems()
        for i = 0, items:size() - 1 do visitItem(items:get(i)) end
    end
    local function visitSquare(square)
        if not square then return end
        local objects = square:getWorldObjects()
        for i = 0, objects:size() - 1 do visitItem(objects:get(i):getItem()) end
    end
    visitContainer(item:getContainer())
    local worldItem = item:getWorldItem()
    if worldItem then visitSquare(worldItem:getSquare()) end
    if not player then return end
    visitContainer(player:getInventory())
    visitSquare(player:getSquare())
    local hit = player:getLastHitCharacter()
    if not hit or not instanceof(hit, "IsoZombie") then return end
    visitSquare(hit:getSquare())
    local attached = hit:getAttachedItems()
    if not attached then return end
    for i = 0, attached:size() - 1 do visitItem(attached:getItemByIndex(i), hit) end
end

local function wrapHandler(name, role)
    local vanilla = OnBreak[name]
    if not vanilla then return end
    OnBreak[name] = function(item, player, newItemString, ...)
        if not breaking or not item or not newItemString then return vanilla(item, player, newItemString, ...) end
        local pieces, before = breaking, {}
        local function see(it) before[it] = true end
        local seen, err = pcall(visitPlaces, item, player, newItemString, see)
        -- HandleHandler takes the broken item away, so note now where it was.
        local container, worldItem = item:getContainer(), item:getWorldItem()
        local square = worldItem and worldItem:getSquare()
        vanilla(item, player, newItemString, ...)
        if seen then
            local was = {
                getContainer = function() return container end,
                getWorldItem = function() return square and { getSquare = function() return square end } or nil end,
            }
            local function add(it, zombie)
                if before[it] then return end
                before[it] = true
                pieces[#pieces + 1] = { item = it, role = role, zombie = zombie }
            end
            seen, err = pcall(visitPlaces, was, player, newItemString, add)
        end
        if not seen then IPers.log("breaking: " .. tostring(err)) end
    end
end

-- Multiplayer: sends a piece to the clients again.
local function resend(piece)
    local item = piece.item
    if piece.zombie then
        sendAttachedItem(piece.zombie, piece.zombie:getAttachedItems():getLocation(item), item)
        return
    end
    local worldItem = item:getWorldItem()
    local square = worldItem and worldItem:getSquare()
    if square then
        -- No packet updates an item on the ground, so it's taken away and put back in the same spot.
        local x, y, z = worldItem:getOffX(), worldItem:getOffY(), worldItem:getOffZ()
        square:transmitRemoveItemFromSquare(worldItem)
        item:setWorldItem(nil)
        square:AddWorldInventoryItem(item, x, y, z)
        return
    end
    local container = item:getContainer()
    if not container then return end
    local holder = container:getParent()
    if holder and instanceof(holder, "IsoPlayer") then
        item:syncItemFields()
    else
        sendReplaceItemInContainer(container, item, item)
    end
end

local function shareOut(item, marks, pieces)
    local shares = IPers.shareMarks(item, marks, pieces)
    for _, piece in ipairs(pieces) do
        local share = shares[piece.item]
        if share and IPers.giveMarks(piece.item, share) then
            IPers.log("breaking: markings moved to " .. tostring(piece.item:getFullType()))
            if isServer() then resend(piece) end
        end
    end
end

local HANDLERS = { HeadHandler = IPers.ROLE_HEAD, HandleHandler = IPers.ROLE_HANDLE, GroundHandler = false }
local wrapped = IPers.breakWrappers -- so none is wrapped again, and for DetectedParts.lua

local function wrapBreak(vanilla)
    local function onBreak(item, player, ...)
        local marks = item and IPers.getMarks(item) or {}
        -- A function that calls another one for the same item: the outer one shares out.
        if #marks == 0 or (breaking and breakingItem == item) then return vanilla(item, player, ...) end
        local pieces = {}
        breaking, breakingItem = pieces, item
        vanilla(item, player, ...)
        breaking, breakingItem = nil, nil
        local ok, err = pcall(shareOut, item, marks, pieces)
        if not ok then IPers.log("breaking: " .. tostring(err)) end
    end
    wrapped[onBreak] = vanilla
    return onBreak
end

local function wrapAll()
    local names = {}
    for name, fn in pairs(OnBreak) do
        if type(fn) == "function" and HANDLERS[name] == nil and not wrapped[fn] then names[#names + 1] = name end
    end
    for _, name in ipairs(names) do OnBreak[name] = wrapBreak(OnBreak[name]) end
end

-- The functions that item scripts name. Mods may keep theirs in a table of their own, such as MyMod_OnBreak.Spear.
local function wrapNamed()
    local all = getScriptManager():getAllItems()
    for i = 0, all:size() - 1 do
        local holder, key = IPers.findFunction(all:get(i):getOnBreak())
        if holder and not wrapped[holder[key]] and not (holder == OnBreak and HANDLERS[key] ~= nil) then
            holder[key] = wrapBreak(holder[key])
        end
    end
end

if OnBreak then
    for name, role in pairs(HANDLERS) do wrapHandler(name, role or nil) end
    wrapAll()
    -- Functions that mods loaded after this one added.
    Events.OnInitGlobalModData.Add(function()
        wrapAll()
        wrapNamed()
    end)
end
