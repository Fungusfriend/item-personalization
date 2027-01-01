-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Checks tests/IPersServerDump, the mod that writes the item dump on a dedicated server: tests/Dump-Items.ps1 waits for
-- its log line. That the server gets this far needs a run of that script. Run tests/run-tests.ps1.
local testsDir = arg[0]:match("^(.*)[/\\]") or "."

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
-- One item listed right, one listed wrong, one that isn't listed, and one that needs a player.
local BREAKS = { ["Base.Spear"] = "OnBreak.Lance", ["Base.Club"] = "OnBreak.Club", ["Base.Fork"] = "OnBreak.Fork",
    ["Base.Glass"] = "OnBreak.Glass" }
local noHandlers = 0
OnBreak = {
    HeadHandler = function(_item, _player, _newItemString, ...) noHandlers = noHandlers + 1 end,
    HandleHandler = function(_item, _player, _newItemString, ...) noHandlers = noHandlers + 1 end,
    GroundHandler = function(_item, _player, _newItemString, ...) noHandlers = noHandlers + 1 end,
}
local headHandler = OnBreak.HeadHandler
function OnBreak.Lance(item, player)
    OnBreak.GroundHandler(item, player, "Base.Splinters")
    OnBreak.HeadHandler(item, player, ZombRand(3) == 2 and "Base.Blade" or "Base.Shard", true)
    OnBreak.HandleHandler(item, player, "Base.Stick_Broken", false)
end
function OnBreak.Club(item, player) OnBreak.HandleHandler(item, player, "Base.Plank", false) end
function OnBreak.Fork(item, player)
    OnBreak.HeadHandler(item, player, "Base.Tines", true)
    OnBreak.HandleHandler(item, player, "Base.Stick", false)
end
function OnBreak.Glass(_item, player) return player:getInventory() end
ZombRand = function(...) return 0 end
local rand = ZombRand
---@return any
instanceItem = function(item) return { getOnBreak = function() return BREAKS[item] end } end
getScriptManager = function()
    local types = { "Base.Spear", "Base.Club", "Base.Fork", "Base.Glass", "Base.Stick" }
    return { getAllItems = function()
        return { size = function() return #types end, get = function(_, i)
            return { getFullName = function() return types[i + 1] end, getObsolete = function() return false end }
        end }
    end }
end

local onLoad, server, result, dumped
Events = { OnLoadMapZones = { Add = function(fn) onLoad = fn end } }
isServer = function() return server end
package.path = testsDir .. "/IPersServerDump/42/media/lua/server/?.lua;" .. package.path
package.preload["ItemPersonalization/ItemDump"] = function() return true end
ItemPersonalization = { dumpItems = function(name)
    dumped = name
    if result == "error" then error("no scripts") end
    return result
end, ITEM_PARTS = {
    ["Base.Spear"] = { { role = "head", type = "Base.Blade" }, { role = "handle", type = "Base.Stick" } },
    ["Base.Club"] = { { role = "head", type = "Base.Rock" }, { role = "handle", type = "Base.Stick" } },
} }

dofile(testsDir .. "/IPersServerDump/42/media/lua/server/IPersServerDump.lua")

local breakLines = {}
-- What it logs for a dump that returns this, or nil if it logs nothing.
local function loadWorld(onServer, returns)
    server, result, dumped = onServer, returns, nil
    local logged
    breakLines = {}
    local realPrint = print
    print = function(text)
        logged = text
        if text:find("[IPersBreakCheck]", 1, true) then breakLines[#breakLines + 1] = text:sub(19) end
    end
    onLoad()
    print = realPrint
    return logged
end

eq("server dump: written", loadWorld(true, true), "[IPersServerDump] written")
eq("server dump: the name the script looks for", dumped, "server")
eq("break check: what differs", (table.concat(breakLines, "\n"):gsub("(checked, )[^\n]*", "%1...")), table.concat({
    "Base.Club handle: listed Base.Stick, gives Base.Plank",
    "Base.Club head: listed Base.Rock, gives nothing",
    "Base.Fork not listed: gives Base.Tines and Base.Stick",
    "Base.Glass not listed: can't be checked, ...",
    "2 listed items break, 4 differences",
}, "\n"))
eq("break check: nothing broke", noHandlers, 0)
eq("break check: all put back", OnBreak.HeadHandler == headHandler and ZombRand == rand, true)
eq("server dump: refused", loadWorld(true, false), "[IPersServerDump] failed: false")
local message = loadWorld(true, "error")
eq("server dump: an error is logged", message and message:match("^%[IPersServerDump%] failed: .*no scripts$") ~= nil, true)
eq("server dump: nothing in the game itself", loadWorld(false, true), nil)
eq("server dump: no dump in the game itself", dumped, nil)

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
