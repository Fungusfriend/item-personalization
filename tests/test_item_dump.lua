-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Checks the debug command that writes which markings each item type takes, with stubs for the item scripts, the items,
-- and the mod's storage. That the game's own items can all be read needs TESTING.md. Run tests/run-tests.ps1.
local root = arg[1]
package.path = root .. "/shared/?.lua;" .. root .. "/client/?.lua;" .. package.path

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
local debugMode = true
isDebugEnabled = function() return debugMode end
SandboxVars = {}
ItemTag = { START_FIRE = "StartFire" }
instanceof = function(object, class) return object.class == class end

-- By type: what the item's getters return, where it isn't the default.
local TYPES = {
    ["Base.Belt2"] = { category = "Accessory", metal = true, fabric = "Leather" },
    ["Base.Buckle"] = { category = "Material", metal = true },
    ["Base.LeatherStrips"] = { category = "Material", fabric = "Leather" },
    ["Base.Crowbar"] = { category = "Tool", metal = true },
    ["Base.PropaneTank"] = { category = "Material", metal = true },
    ["Base.Lighter"] = { category = "Junk", metal = true, tag = "StartFire" },
    ["Base.Notebook"] = { class = "Literature", category = "Literature" },
    ["Base.Sheet"] = { category = "House, hold" },
    ["Base.Nails"] = { category = "Material", metal = true },
    ["Base.Old"] = { obsolete = true },
    ["MyMod.Broken"] = { broken = true },
    ["MyMod.Missing"] = { missing = true },
}
getScriptManager = function()
    local scripts = {}
    for fullType, def in pairs(TYPES) do
        scripts[#scripts + 1] = {
            getFullName = function() return fullType end,
            getObsolete = function() return def.obsolete == true end,
            getReplaceOnExtinguish = function() return nil end,
        }
    end
    return {
        getAllItems = function()
            return { size = function() return #scripts end, get = function(_, i) return scripts[i + 1] end }
        end,
        getItem = function(_, _name) return nil end,
    }
end
---@return any
instanceItem = function(item)
    local def = TYPES[item]
    if def.missing then return nil end
    if def.broken then error("broken item") end
    local none = function() return nil end
    return {
        class = def.class or "InventoryItem",
        getFullType = function() return item end,
        isVanilla = function() return true end,
        getDisplayCategory = function() return def.category end,
        hasMetal = function() return def.metal == true end,
        hasTag = function(_, tag) return def.tag == tag end,
        canBeEquipped = function() return false end,
        getMaxAmmo = function() return 0 end,
        getScriptItem = none, getActualWeight = function() return 0.5 end,
        getFabricType = function() return def.fabric end, hasModData = function() return false end,
        getWorldObjectSprite = none, getWorldSprite = none, getDoubleClickRecipe = none,
        getReplaceOnExtinguish = none, getReplaceOnUse = none, getReplaceOnDeplete = none,
        isCanBandage = function() return false end,
    }
end
local files, closed = {}, 0
local storage = {}
---@return any
function storage:writer(name)
    if name == "items-locked.csv" then return nil end
    files[name] = ""
    return {
        write = function(_, str) files[name] = files[name] .. str end,
        close = function() closed = closed + 1 end,
    }
end
getModStorage = function(_modId) return storage end

local logged = {}
local realPrint = print
local function quietly(fn, ...)
    print = function(text) logged[#logged + 1] = text end
    local result = fn(...)
    print = realPrint
    return result
end

require "ItemPersonalization/ItemDump"
local IPers = ItemPersonalization

local worldLoaded = true
IPers.recipesReady = function() return worldLoaded end

-- The file ------------------------------------------------------------------
eq("dump: written", quietly(IPers.dumpItems, "before"), true)
eq("dump: file closed", closed, 1)
eq("dump: sorted, one line per type, without obsolete ones", files["items-before.csv"], table.concat({
    "type,category,metal,unmarkable,rename,etch,etchmaterial,score,weld,embroider,paint,scrub,materials,parts,container",
    "Base.Belt2,Accessory,yes,,yes,yes,metal,leather,yes,yes,yes,yes,metal cloth leather,:Base.Buckle :Base.LeatherStrips,",
    "Base.Buckle,Material,yes,,yes,yes,metal,,yes,,yes,yes,metal,,",
    "Base.Crowbar,Tool,yes,,yes,yes,metal,,yes,,yes,yes,metal,,",
    "Base.LeatherStrips,Material,,,yes,,,leather,,yes,yes,yes,cloth leather,,",
    "Base.Lighter,Junk,yes,,yes,yes,metal,,,,yes,yes,metal,,",
    "Base.Nails,Material,yes,yes,yes,,,,,,,,metal,,",
    "Base.Notebook,Literature,,,yes,,,cardboard,,,yes,,cardboard,,",
    "Base.PropaneTank,Material,yes,,yes,yes,metal,,when empty,,yes,yes,metal,,",
    "Base.Sheet,House  hold,,,yes,,,,,yes,yes,yes,cloth,,",
    "MyMod.Broken,error",
    "MyMod.Missing,no item",
}, "\n") .. "\n")
eq("dump: says how many", logged[#logged],
    "[ItemPersonalization] item dump: 11 item types, 2 unreadable, written to items-before.csv")
quietly(IPers.dumpItems, "after")
eq("dump: the same again", files["items-after.csv"], files["items-before.csv"])
eq("dump: without a name", quietly(IPers.dumpItems) and files["items-dump.csv"] ~= nil, true)

-- When it can't -------------------------------------------------------------
for _, name in ipairs({ "../x", "a b", "a.exe", "" }) do
    eq("dump: refuses the name '" .. name .. "'", quietly(IPers.dumpItems, name), false)
end
eq("dump: file can't be written", quietly(IPers.dumpItems, "locked"), false)
worldLoaded = false
eq("dump: before a world is loaded", quietly(IPers.dumpItems, "early"), false)
eq("dump: says why", logged[#logged], "[ItemPersonalization] item dump: load a game first")
worldLoaded = true
local savedStorage = getModStorage
rawset(_G, "getModStorage", nil)
eq("dump: game without mod storage", quietly(IPers.dumpItems, "old"), false)
rawset(_G, "getModStorage", savedStorage)
debugMode = false
eq("dump: only in debug mode", tostring(quietly(IPers.dumpItems, "player")) .. tostring(files["items-player.csv"]),
    "falsenil")

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
