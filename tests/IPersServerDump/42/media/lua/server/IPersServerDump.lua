-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Writes the item dump (items-server.csv) while a dedicated server starts, then says so in the log. tests/Dump-Items.ps1
-- waits for that line and stops the server. OnGameBoot comes after every mod's scripts and Lua are loaded, and before
-- the world is. This file is in the server folder, which loads after shared, so the calls other mods make in OnGameBoot
-- to set their items' materials come first.

require "ItemPersonalization/ItemDump"

Events.OnGameBoot.Add(function()
    if not isServer() then return end
    local ok, written = pcall(ItemPersonalization.dumpItems, "server")
    print("[IPersServerDump] " .. ((ok and written) and "written" or ("failed: " .. tostring(written))))
end)
