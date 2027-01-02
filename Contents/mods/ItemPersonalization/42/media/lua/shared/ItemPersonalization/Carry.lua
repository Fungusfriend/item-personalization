-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: markings on items the game replaces.

    Vanilla already copies the markings when an item is used up and replaced (the data key starts
    with "condition:"; see Core.lua, "Items the game replaces"). This scan fills the gaps, once
    per game minute, in single player and on the server (never on a multiplayer client):
      * a marked wet towel or dish cloth that dried into a new dry item, or a dirty strip or rag a
        washing machine turned into a clean one, gets its markings copied over: carried ones by
        IPers.carryScan, ones put down, in a container, a dryer, a washer, or a vehicle by
        IPers.awayUpdate (see Core.lua, "Drying away from players"). Hand washing: Wash.lua;
      * an emptied sack, pot, mug, or other container gets its own name back (IPers.restoreName);
      * in multiplayer, each marked item is synced once, so the owner sees markings vanilla copied
        after it had already sent the new item.

    Wet items away from players are kept in global mod data (DATA_TABLE), so they're found again
    after a save and reload or once their area loads again. The live object is followed while it's
    valid; after that, the item is looked up by ID on the square it was last seen on.
]]

require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local DATA_TABLE = "ItemPersonalization_Drying"

local state = IPers.newCarryState()
local entries -- global mod data: awayKey(item ID) -> entry (server and single player only)
local live = {} -- awayKey -> the wet item's live object, while it's valid
local spot = {} -- awayKey -> the container it was last in, when that spot moves (vehicle, character)

local function players()
    local list = {}
    if isServer() then
        local online = getOnlinePlayers()
        for i = 0, online:size() - 1 do list[#list + 1] = online:get(i) end
    else
        for i = 0, getNumActivePlayers() - 1 do
            local p = getSpecificPlayer(i)
            if p then list[#list + 1] = p end
        end
    end
    return list
end

local function addAll(container, out, seen)
    if not container then return end
    local all = container:getAllEvalRecurse(function() return true end, ArrayList.new())
    for i = 0, all:size() - 1 do
        local it = all:get(i)
        if not seen[it] then
            seen[it] = true
            out[#out + 1] = it
        end
    end
end

local function carriedItems()
    local items, seen = {}, {}
    for _, p in ipairs(players()) do addAll(p:getInventory(), items, seen) end
    return items
end

-- Every item on a square: in its objects' containers (crates, dryers, ...) and on the floor, bags
-- and their contents included.
local function squareItems(sq)
    local out, seen = {}, {}
    local objects = sq:getObjects()
    for i = 0, objects:size() - 1 do
        local o = objects:get(i)
        for j = 0, o:getContainerCount() - 1 do addAll(o:getContainerByIndex(j), out, seen) end
    end
    local floor = sq:getWorldObjects()
    for i = 0, floor:size() - 1 do
        local it = floor:get(i):getItem()
        if it and not seen[it] then
            seen[it] = true
            out[#out + 1] = it
            if instanceof(it, "InventoryContainer") then addAll(it:getItemContainer(), out, seen) end
        end
    end
    return out
end

local function containerItems(container)
    local out = {}
    addAll(container, out, {})
    return out
end

-- The square an item is on, climbing out of bags, and whether that spot moves (a vehicle, a
-- character, a corpse: their containers' parent is an IsoMovingObject).
local function locate(item)
    local cur = item
    for _ = 1, 16 do
        local w = cur:getWorldItem()
        if w then return w:getSquare(), false end
        local c = cur:getContainer()
        if not c then return nil, false end
        local holder = c:getContainingItem()
        if holder then
            cur = holder
        else
            local parent = c:getParent()
            if parent then return parent:getSquare(), instanceof(parent, "IsoMovingObject") end
            return c:getSourceGrid(), false
        end
    end
    return nil, false
end

-- The square still loaded and the same object: a live item whose area unloaded is a stale copy.
local function isLoaded(sq)
    return sq ~= nil and getSquare(sq:getX(), sq:getY(), sq:getZ()) == sq
end

local function exists(item)
    return item:getContainer() ~= nil or item:getWorldItem() ~= nil
end

local function observeLive(key, it)
    local sq, moving = locate(it)
    if not sq or not isLoaded(sq) then return nil end
    if moving then
        spot[key] = it:getContainer()
        return { present = true, items = containerItems(spot[key]) }
    end
    spot[key] = nil
    return { present = true, items = squareItems(sq), x = sq:getX(), y = sq:getY(), z = sq:getZ() }
end

-- What happened to an entry's wet item this minute, for IPers.awayUpdate.
local function observe(key, e, carriedIds)
    if carriedIds[key] then return { carried = true } end
    local recorded = e.x ~= nil and getSquare(e.x, e.y, e.z) or nil

    local it = live[key]
    if it then
        if exists(it) then
            local o = observeLive(key, it)
            if o then return o end
            live[key] = nil -- its area unloaded: find it again by ID once it's back
        else
            -- Dried or destroyed since the last scan. Look where it was.
            live[key] = nil
            local last = spot[key]
            spot[key] = nil
            if last then return { present = false, items = containerItems(last) } end
            if recorded then return { present = false, items = squareItems(recorded) } end
            return nil
        end
    end

    if not recorded then return nil end
    local items = squareItems(recorded)
    for _, x in ipairs(items) do
        if x:getID() == e.id then
            if x:getFullType() == e.dryType then break end -- dried on the floor: same ID
            live[key] = x
            return observeLive(key, x)
        end
    end
    return { present = false, items = items }
end

-- Multiplayer: send a restored item away from players to the clients. The replace packet carries
-- the whole item, mod data included; with the same item as old and new, clients swap in the copy.
-- syncItemFields can't do this: on the server it only sends items in a player's inventory. Items on
-- the floor have no such packet; they're synced by carryScan once someone picks them up.
local function syncAway(it)
    local c = it:getContainer()
    if c then sendReplaceItemInContainer(c, it, it) end
end

local function awayScan(items, left)
    local now = getGameTime():getWorldAgeHours()
    for _, l in ipairs(left) do
        local key = IPers.awayKey(l.item:getID())
        entries[key] = IPers.newAwayEntry(l.item, l.dryType, l.marks, now)
        live[key], spot[key] = l.item, nil
    end

    local carriedIds = {}
    for _, it in ipairs(items) do carriedIds[IPers.awayKey(it:getID())] = true end
    local obs = {}
    for key, e in pairs(entries) do obs[key] = observe(key, e, carriedIds) end

    local restored = IPers.awayUpdate(entries, obs, now)
    for key in pairs(live) do if not entries[key] then live[key] = nil end end
    for key in pairs(spot) do if not entries[key] then spot[key] = nil end end
    if isServer() then
        for _, it in ipairs(restored) do
            local ok, err = pcall(syncAway, it)
            if not ok then IPers.log("drying sync failed: " .. tostring(err)) end
        end
    end
end

local function scan()
    if isClient() then return end
    local ok, err = pcall(function()
        local items = carriedItems()
        local toSync, left = IPers.carryScan(state, items)
        for _, it in ipairs(items) do
            local left = IPers.dropEatenMarks(it)
            if IPers.restoreName(it) or left then toSync[#toSync + 1] = it end
        end
        if isServer() then
            for _, it in ipairs(toSync) do it:syncItemFields() end
        end
        if entries then awayScan(items, left) end
    end)
    if not ok then IPers.log("carry scan failed: " .. tostring(err)) end
end

local function initData()
    if isClient() then return end
    entries = ModData.getOrCreate(DATA_TABLE)
end

Events.OnInitGlobalModData.Add(initData)
Events.EveryOneMinute.Add(scan)
