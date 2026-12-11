-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: markings on items the game replaces.

    Vanilla already copies the markings when an item is used up and replaced (the data key starts
    with "condition:"; see Core.lua, "Items the game replaces"). This scan fills the two gaps, once
    per game minute, in single player and on the server (never on a multiplayer client):
      * a marked wet towel or dish cloth that dried into a new dry item gets its markings copied over;
      * in multiplayer, each marked item is synced once, so the owner sees markings vanilla copied
        after it had already sent the new item.
    Only carried items are scanned (every player's inventory and bags).
]]

require "ItemPersonalization/Core"

local IPers = ItemPersonalization

local state = IPers.newCarryState()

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

local function carriedItems()
    local items = {}
    for _, p in ipairs(players()) do
        local all = p:getInventory():getAllEvalRecurse(function() return true end, ArrayList.new())
        for i = 0, all:size() - 1 do items[#items + 1] = all:get(i) end
    end
    return items
end

local function scan()
    if isClient() then return end
    local ok, err = pcall(function()
        local toSync = IPers.carryScan(state, carriedItems())
        if isServer() then
            for _, it in ipairs(toSync) do it:syncItemFields() end
        end
    end)
    if not ok then IPers.log("carry scan failed: " .. tostring(err)) end
end

Events.EveryOneMinute.Add(scan)
