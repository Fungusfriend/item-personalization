-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Writes the item dump (items-server.csv) while a dedicated server starts, then says so in the log. tests/Dump-Items.ps1
-- waits for that line and stops the server. OnLoadMapZones comes while the world loads, after the game has filled in what
-- each recipe makes (ScriptManager.PostWorldDictionaryInit), which the rules need, and before the server opens its ports
-- (IsoWorld.init and GameServer.main, build 27379912). By then other mods have set their items' materials, in OnGameBoot.

require "ItemPersonalization/ItemDump"
require "IPersBreakCheck"

Events.OnLoadMapZones.Add(function()
    if not isServer() then return end
    local checked, err = pcall(IPersBreakCheck)
    if not checked then print("[IPersBreakCheck] failed: " .. tostring(err)) end
    local ok, written = pcall(ItemPersonalization.dumpItems, "server")
    print("[IPersServerDump] " .. ((ok and written) and "written" or ("failed: " .. tostring(written))))
end)
