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
local onLoad, server, result, dumped
Events = { OnLoadMapZones = { Add = function(fn) onLoad = fn end } }
isServer = function() return server end
package.preload["ItemPersonalization/ItemDump"] = function() return true end
ItemPersonalization = { dumpItems = function(name)
    dumped = name
    if result == "error" then error("no scripts") end
    return result
end }

dofile(testsDir .. "/IPersServerDump/42/media/lua/server/IPersServerDump.lua")

-- What it logs for a dump that returns this, or nil if it logs nothing.
local function loadWorld(onServer, returns)
    server, result, dumped = onServer, returns, nil
    local logged
    local realPrint = print
    print = function(text) logged = text end
    onLoad()
    print = realPrint
    return logged
end

eq("server dump: written", loadWorld(true, true), "[IPersServerDump] written")
eq("server dump: the name the script looks for", dumped, "server")
eq("server dump: refused", loadWorld(true, false), "[IPersServerDump] failed: false")
local message = loadWorld(true, "error")
eq("server dump: an error is logged", message and message:match("^%[IPersServerDump%] failed: .*no scripts$") ~= nil, true)
eq("server dump: nothing in the game itself", loadWorld(false, true), nil)
eq("server dump: no dump in the game itself", dumped, nil)

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
