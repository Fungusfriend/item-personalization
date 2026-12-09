-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Offline tests for RPItemManipulation: LuaJIT with stubs for the game API. Run tests/run-tests.ps1.
-- They check the rules, data and action logic only; in-game behaviour still needs TESTING.md.
local root = arg[1]
package.path = root .. "/shared/?.lua;" .. root .. "/client/?.lua;" .. package.path

-- Stubs ---------------------------------------------------------------------
local client = false
isClient = function() return client end
isDebugEnabled = function() return false end
getText = function(key, a)
    local t = ({
        Tooltip_RPIM_EngravedWith = "Engraved with %1",
        Tooltip_RPIM_Engraving = "Engraving: %1",
        Tooltip_RPIM_ScratchedOut = "A scratched-out engraving.",
    })[key] or key
    if a ~= nil then t = t:gsub("%%1", (tostring(a):gsub("%%", "%%%%"))) end
    return t
end
SandboxVars = { RPItemManipulation = {} }
ItemTag = { SHARP_KNIFE = "SharpKnife", AWL = "Awl", SCREWDRIVER = "Screwdriver", DULL_KNIFE = "DullKnife",
            CARPENTRY_CHISEL = "CarpentryChisel" } -- the other chisels "removed" to test the nil-safe lookup
Perks = { Carving = "Carving", Maintenance = "Maintenance" }
Metabolics = { LightDomestic = 1 }
local rolls = {}
ZombRandFloat = function() return table.remove(rolls, 1) or 99.9 end
local xpGiven = {}
addXp = function(chr, perk, n) xpGiven[#xpGiven + 1] = { perk, n } end

ArrayList = { new = function()
    local l = { items = {} }
    function l:add(x) self.items[#self.items + 1] = x end
    function l:size() return #self.items end
    function l:get(i) return self.items[i + 1] end
    return l
end }

local nextId = 1
local function mkItem(opts)
    opts = opts or {}
    local it = { id = nextId, class = opts.class or "InventoryItem", category = opts.category or "Junk",
                 tags = opts.tags or {}, cond = opts.cond or 10, condMax = opts.condMax or 10,
                 equip = opts.equip, md = nil, synced = 0, name = opts.name or "Thing" }
    nextId = nextId + 1
    function it:getID() return self.id end
    function it:hasTag(t) return self.tags[t] == true end
    function it:isBroken() return self.condMax > 0 and self.cond <= 0 end
    function it:getCondition() return self.cond end
    function it:getConditionMax() return self.condMax end
    function it:setCondition(c) self.cond = c end
    function it:getDisplayCategory() return self.category end
    function it:canBeEquipped() return self.equip end
    function it:hasModData() return self.md ~= nil end
    function it:getModData() self.md = self.md or {}; return self.md end
    function it:syncItemFields() self.synced = self.synced + 1 end
    function it:setJobDelta() end
    function it:setJobType() end
    function it:getDisplayName() return self.name end
    return it
end
instanceof = function(o, cls)
    if cls == "InventoryItem" then return true end
    return o.class == cls
end

local function mkInventory(list)
    local inv = { list = list }
    function inv:getAllEvalRecurse(fn, result)
        for _, it in ipairs(self.list) do if fn(it) then result:add(it) end end
        return result
    end
    function inv:contains(it) for _, x in ipairs(self.list) do if x == it then return true end end return false end
    function inv:containsID(id) for _, x in ipairs(self.list) do if x.id == id then return true end end return false end
    function inv:getItemById(id) for _, x in ipairs(self.list) do if x.id == id then return x end end end
    return inv
end

local function mkChar(inv, carving, maint)
    local c = { inv = inv, levels = { Carving = carving or 0, Maintenance = maint or 0 } }
    function c:getInventory() return self.inv end
    function c:getPerkLevel(p) return self.levels[p] or 0 end
    function c:isTimedActionInstant() return false end
    function c:setMetabolicTarget() end
    return c
end

ISBaseTimedAction = {}
ISBaseTimedAction.__index = ISBaseTimedAction
function ISBaseTimedAction:derive(name)
    local cls = setmetatable({ Type = name }, { __index = self })
    cls.__index = cls
    return cls
end
function ISBaseTimedAction.new(cls, character)
    return setmetatable({ character = character }, cls)
end
package.preload["TimedActions/ISBaseTimedAction"] = function() end

require "RPItemManipulation/Core"
require "TimedActions/RPItemManipulationCarveAction"
local RPIM = RPItemManipulation

-- Harness ---------------------------------------------------------------------
local fails = 0
local function eq(name, got, want)
    if got ~= want then
        fails = fails + 1
        print(("FAIL %s: got %s, want %s"):format(name, tostring(got), tostring(want)))
    else
        print("ok   " .. name)
    end
end

-- cleanText -------------------------------------------------------------------
eq("clean trims", RPIM.cleanText("  hi there  ", 60), "hi there")
eq("clean collapses newlines and tabs", RPIM.cleanText("a\n\nb\tc\r\nd", 60), "a b c d")
eq("clean empty -> nil", RPIM.cleanText("   \n ", 60), nil)
eq("clean non-string -> nil", RPIM.cleanText(nil, 60), nil)
eq("clean truncates", RPIM.cleanText("abcdefghij", 5), "abcde")
eq("clean truncate then trim", RPIM.cleanText("abcd efgh", 5), "abcd")

-- formatCarving -----------------------------------------------------------------
eq("image adds period", RPIM.formatCarving({ kind = "image", text = "a stylized image of an orchid" }),
    "Engraved with a stylized image of an orchid.")
eq("image keeps own period", RPIM.formatCarving({ kind = "image", text = "an image of Spiffo eating a brain." }),
    "Engraved with an image of Spiffo eating a brain.")
eq("image keeps !", RPIM.formatCarving({ kind = "image", text = "a skull!" }), "Engraved with a skull!")
eq("text no period", RPIM.formatCarving({ kind = "text", text = "Bitch Stick" }), "Engraving: Bitch Stick")
eq("text with % survives", RPIM.formatCarving({ kind = "text", text = "100% mine" }), "Engraving: 100% mine")
eq("scratched", RPIM.formatCarving({ kind = "scratched" }), "A scratched-out engraving.")

-- Tools -------------------------------------------------------------------------
local knife = mkItem({ tags = { SharpKnife = true }, cond = 5 })
local knife2 = mkItem({ tags = { SharpKnife = true }, cond = 9 })
local butter = mkItem({ tags = { DullKnife = true }, cond = 10 })
local brokenAwl = mkItem({ tags = { Awl = true }, cond = 0 })
local masons = mkItem({ tags = { MasonsChisel = true } })
eq("sharp grade", RPIM.toolGrade(knife), "sharp")
eq("dull grade", RPIM.toolGrade(butter), "dull")
eq("broken -> nil", RPIM.toolGrade(brokenAwl), nil)
eq("missing ItemTag constant skipped", RPIM.toolGrade(masons), nil)
eq("findTool prefers sharp, then condition",
    RPIM.findTool(mkInventory({ butter, knife, knife2, brokenAwl })), knife2)
eq("findTool falls back to dull", RPIM.findTool(mkInventory({ butter, brokenAwl })), butter)
eq("findTool never picks carved item", RPIM.findTool(mkInventory({ knife }), knife), nil)
eq("findTool none", RPIM.findTool(mkInventory({})), nil)

-- Carvable ------------------------------------------------------------------------
eq("junk carvable", RPIM.isCarvable(mkItem()), true)
eq("weapon carvable", RPIM.isCarvable(mkItem({ class = "HandWeapon", category = "Weapon" })), true)
eq("food not", RPIM.isCarvable(mkItem({ class = "Food", category = "Food" })), false)
eq("clothing not", RPIM.isCarvable(mkItem({ class = "Clothing", category = "Clothing" })), false)
eq("book not", RPIM.isCarvable(mkItem({ class = "Literature", category = "Literature" })), false)
eq("bandage category not", RPIM.isCarvable(mkItem({ category = "Bandage" })), false)
eq("toolbox carvable", RPIM.isCarvable(mkItem({ class = "InventoryContainer", category = "Container" })), true)
eq("backpack not", RPIM.isCarvable(mkItem({ class = "InventoryContainer", category = "Container", equip = "Back" })), false)

-- Data ----------------------------------------------------------------------------
local bat = mkItem({ class = "HandWeapon", category = "Weapon" })
eq("no mod data read doesn't create it", (function() RPIM.getCarvings(bat); return bat:hasModData() end)(), false)
eq("add image", RPIM.addCarving(bat, "image", "  an orchid "), true)
eq("stored trimmed", RPIM.getCarvings(bat)[1].text, "an orchid")
eq("add text", RPIM.addCarving(bat, "text", "Bitch Stick"), true)
eq("bad kind refused", RPIM.addCarving(bat, "scratched", "x"), false)
eq("empty refused", RPIM.addCarving(bat, "text", "  "), false)
eq("add third", RPIM.addCarving(bat, "text", "3"), true)
eq("full", RPIM.addCarving(bat, "text", "4"), false)
eq("count 3", #RPIM.getCarvings(bat), 3)
eq("scratchable 3", #RPIM.scratchable(bat), 3)
eq("scratch 2", RPIM.scratchOut(bat, 2), true)
eq("scratch 2 again refused", RPIM.scratchOut(bat, 2), false)
eq("scratch out of range refused", RPIM.scratchOut(bat, 7), false)
eq("scratched keeps slot", RPIM.hasRoom(bat), false)
eq("scratchable now 2", #RPIM.scratchable(bat), 2)
local lines = RPIM.tooltipLines(bat)
eq("tooltip line 1", lines[1].text, "Engraved with an orchid.")
eq("tooltip line 2 scratched", lines[2].scratched, true)
eq("tooltip line 3", lines[3].text, "Engraving: 3")
SandboxVars.RPItemManipulation.MaxCarvings = 5
eq("sandbox raises limit", RPIM.hasRoom(bat), true)
SandboxVars.RPItemManipulation.MaxCarvings = nil
SandboxVars.RPItemManipulation.MaxEngravingLength = 4
local rock = mkItem()
RPIM.addCarving(rock, "text", "abcdefgh")
eq("server truncates to sandbox length", RPIM.getCarvings(rock)[1].text, "abcd")
SandboxVars.RPItemManipulation.MaxEngravingLength = nil
SandboxVars.RPItemManipulation.EnableCarving = false
eq("carving disabled", RPIM.addCarving(mkItem(), "text", "x"), false)
eq("scratch disabled", RPIM.canScratch(bat, 1), false)
SandboxVars.RPItemManipulation.EnableCarving = nil

-- Cost ----------------------------------------------------------------------------
eq("chance base", RPIM.conditionLossChance(0, 0, false), 20)
eq("chance skill", RPIM.conditionLossChance(4, 2, false), 14)
eq("chance max skill", RPIM.conditionLossChance(10, 10, false), 0)
eq("chance dull", RPIM.conditionLossChance(0, 0, true), 40)
SandboxVars.RPItemManipulation.ConditionLossChance = 80
eq("chance dull clamps 100", RPIM.conditionLossChance(0, 0, true), 100)
SandboxVars.RPItemManipulation.ConditionLossChance = nil
eq("duration text", RPIM.duration("text", 10, 0, false), 170)
eq("duration skill", RPIM.duration("text", 10, 10, false), 102)
eq("duration dull", RPIM.duration("image", 10, 0, true), 255)
eq("duration scratch", RPIM.duration("scratch", 0, 0, false), 100)
local worn = mkItem({ cond = 1 })
eq("wear", RPIM.wear(worn), true)
eq("wear stops at 0", RPIM.wear(worn), false)
eq("no-condition item not worn", RPIM.wear(mkItem({ condMax = 0, cond = 0 })), false)

-- Action --------------------------------------------------------------------------
local target = mkItem({ class = "HandWeapon", category = "Weapon", cond = 10 })
local tool = mkItem({ tags = { SharpKnife = true }, cond = 10 })
local chr = mkChar(mkInventory({ target, tool }), 0, 0)
local A = RPItemManipulationCarveAction
local act = A:new(chr, target, tool, "text", "Mine", 0)
eq("action maxTime", act.maxTime, 140)
eq("action valid", act:isValid(), true)
rolls = { 5, 50 } -- item loses condition (5 < 20), tool doesn't (50)
eq("action complete", act:complete(), true)
eq("carving added", RPIM.getCarvings(target)[1].text, "Mine")
eq("xp given", xpGiven[1] and xpGiven[1][2], 5)
eq("item worn", target.cond, 9)
eq("tool kept", tool.cond, 10)
eq("item synced", target.synced, 1)
eq("tool not synced", tool.synced, 0)

local scratch = A:new(chr, target, tool, "scratch", nil, 1)
eq("scratch text defaults to empty (no nil params)", scratch.text, "")
rolls = { 99, 1 }
eq("scratch valid", scratch:isValid(), true)
eq("scratch complete", scratch:complete(), true)
eq("scratched", RPIM.getCarvings(target)[1].kind, "scratched")
eq("no xp for scratch", #xpGiven, 1)
eq("tool worn + synced", tool.cond == 9 and tool.synced == 1, true)
eq("scratch again invalid", A:new(chr, target, tool, "scratch", "", 1):isValid(), false)

local outsider = mkItem()
eq("item not in inventory invalid", A:new(chr, outsider, tool, "text", "x", 0):isValid(), false)
client = true
eq("client checks by id", A:new(chr, target, tool, "text", "x", 0):isValid(), true)
client = false
local dullTool = mkItem({ tags = { DullKnife = true } })
local chr2 = mkChar(mkInventory({ target, dullTool }), 0, 0)
eq("dull action slower", A:new(chr2, target, dullTool, "text", "Mine", 0).maxTime, 210)
tool.cond = 0
eq("broken tool invalid", A:new(chr, target, tool, "text", "x", 0):isValid(), false)
eq("broken tool complete refused", A:new(chr, target, tool, "text", "x", 0):complete(), false)

print(fails == 0 and "\nall passed" or ("\n" .. fails .. " failed"))
os.exit(fails == 0 and 0 or 1)
