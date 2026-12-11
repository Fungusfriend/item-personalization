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
        Tooltip_RPIM_EmbroideredWith = "Embroidered with %1",
        Tooltip_RPIM_Embroidery = "Embroidery: %1",
    })[key] or key
    if a ~= nil then t = t:gsub("%%1", (tostring(a):gsub("%%", "%%%%"))) end
    return t
end
SandboxVars = { RPItemManipulation = {} }
ItemTag = { SHARP_KNIFE = "SharpKnife", AWL = "Awl", SCREWDRIVER = "Screwdriver", DULL_KNIFE = "DullKnife",
            CARPENTRY_CHISEL = "CarpentryChisel", -- the other chisels "removed" to test the nil-safe lookup
            SEWING_NEEDLE = "SewingNeedle", THREAD = "Thread", SCISSORS = "Scissors", RAZOR = "Razor" }
Perks = { Carving = "Carving", Maintenance = "Maintenance", Tailoring = "Tailoring" }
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
                 equip = opts.equip, md = nil, synced = 0, name = opts.name or "Thing",
                 fabric = opts.fabric, fullType = opts.fullType or "Base.Thing", uses = opts.uses or 0,
                 usedSynced = 0 }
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
    function it:getFabricType() return self.fabric end
    function it:getFullType() return self.fullType end
    function it:getCurrentUses() return self.uses end
    function it:UseAndSync() self.uses = self.uses - 1; self.usedSynced = self.usedSynced + 1 end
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
    function inv:getFirstTagEvalRecurse(tag, fn)
        for _, it in ipairs(self.list) do if it:hasTag(tag) and fn(it) then return it end end
        return nil
    end
    function inv:contains(it) for _, x in ipairs(self.list) do if x == it then return true end end return false end
    function inv:containsID(id) for _, x in ipairs(self.list) do if x.id == id then return true end end return false end
    function inv:getItemById(id) for _, x in ipairs(self.list) do if x.id == id then return x end end end
    return inv
end

local function mkChar(inv, carving, maint, tailoring)
    local c = { inv = inv, levels = { Carving = carving or 0, Maintenance = maint or 0, Tailoring = tailoring or 0 },
                worn = {} }
    function c:getInventory() return self.inv end
    function c:isEquippedClothing(it) return self.worn[it] == true end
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
require "TimedActions/RPItemManipulationEmbroiderAction"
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
SandboxVars.RPItemManipulation.PersonalizationSlots = 5
eq("sandbox raises limit", RPIM.hasRoom(bat), true)
SandboxVars.RPItemManipulation.PersonalizationSlots = nil
SandboxVars.RPItemManipulation.PersonalizationLength = 4
local rock = mkItem()
RPIM.addCarving(rock, "text", "abcdefgh")
eq("server truncates to sandbox length", RPIM.getCarvings(rock)[1].text, "abcd")
SandboxVars.RPItemManipulation.PersonalizationLength = nil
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

-- Embroidery: which items -------------------------------------------------------
local shirt = mkItem({ class = "Clothing", category = "Clothing", fabric = "Cotton" })
local hardHat = mkItem({ class = "Clothing", category = "ProtectiveGear" })
local rag = mkItem({ category = "Household", fabric = "Cotton", fullType = "Base.RippedSheets" })
local backpack = mkItem({ class = "InventoryContainer", category = "Bag", equip = "Back" })
local satchel = mkItem({ class = "InventoryContainer", category = "Bag" })
local plush = mkItem({ category = "Raccoon", fullType = "Base.Spiffo" })
local towel = mkItem({ category = "Household", fullType = "Base.BathTowel" })
local keyring = mkItem({ category = "Fox", fullType = "Base.KeyRing_BlueFox" })
local toolbox = mkItem({ class = "InventoryContainer", category = "Container" })
eq("shirt embroiderable", RPIM.isEmbroiderable(shirt), true)
eq("hard hat embroiderable (all clothing)", RPIM.isEmbroiderable(hardHat), true)
eq("rag embroiderable (FabricType)", RPIM.isEmbroiderable(rag), true)
eq("backpack embroiderable", RPIM.isEmbroiderable(backpack), true)
eq("non-wearable bag embroiderable (Bag category)", RPIM.isEmbroiderable(satchel), true)
eq("plush embroiderable", RPIM.isEmbroiderable(plush), true)
eq("towel embroiderable", RPIM.isEmbroiderable(towel), true)
eq("keyring not embroiderable", RPIM.isEmbroiderable(keyring), false)
eq("sleeping bag embroiderable (pattern)",
    RPIM.isEmbroiderable(mkItem({ category = "Camping", fullType = "Base.SleepingBag_Spiffo_Packed" })), true)
eq("curtain embroiderable (pattern)",
    RPIM.isEmbroiderable(mkItem({ category = "Furniture", fullType = "Base.Mov_LongWhiteCurtain" })), true)
eq("curtain dispenser-like name not matched",
    RPIM.isEmbroiderable(mkItem({ category = "Furniture", fullType = "Base.Mov_TowelDispenser" })), false)
eq("toolbox not embroiderable", RPIM.isEmbroiderable(toolbox), false)
eq("bat not embroiderable", RPIM.isEmbroiderable(mkItem({ class = "HandWeapon", category = "Weapon" })), false)
eq("empty FabricType ignored", RPIM.isEmbroiderable(mkItem({ fabric = "" })), false)
-- No item takes both.
for name, it in pairs({ shirt = shirt, hardHat = hardHat, rag = rag, backpack = backpack, satchel = satchel,
                        plush = plush, towel = towel }) do
    eq("not carvable: " .. name, RPIM.isCarvable(it), false)
end
eq("keyring still carvable", RPIM.isCarvable(keyring), true)
eq("toolbox still carvable", RPIM.isCarvable(toolbox), true)

-- Embroidery: needle and thread ---------------------------------------------------
local needle = mkItem({ tags = { SewingNeedle = true }, condMax = 0, cond = 0 })
local emptySpool = mkItem({ tags = { Thread = true }, uses = 0 })
local spool = mkItem({ tags = { Thread = true }, uses = 2 })
eq("findNeedle", RPIM.findNeedle(mkInventory({ knife, needle })), needle)
eq("needle without condition isn't broken", needle:isBroken(), false)
eq("findThread skips empty", RPIM.findThread(mkInventory({ emptySpool, spool })), spool)
eq("findThread none", RPIM.findThread(mkInventory({ emptySpool })), nil)
eq("usable thread", RPIM.isUsableThread(spool), true)
eq("empty thread unusable", RPIM.isUsableThread(emptySpool), false)

-- Embroidery: data ------------------------------------------------------------------
local jacket = mkItem({ class = "Clothing", category = "Clothing", fabric = "Denim" })
eq("embroider image", RPIM.addEmbroidery(jacket, "image", "a red rose"), true)
eq("carving refused on clothing", RPIM.addCarving(jacket, "text", "x"), false)
eq("embroidery refused on bat", RPIM.addEmbroidery(mkItem({ class = "HandWeapon", category = "Weapon" }), "text", "x"), false)
eq("embroider text", RPIM.addEmbroidery(jacket, "text", "Property of Bob"), true)
local jl = RPIM.tooltipLines(jacket)
eq("embroidered image line", jl[1].text, "Embroidered with a red rose.")
eq("embroidery text line", jl[2].text, "Embroidery: Property of Bob")
eq("line flagged embroidered", jl[2].embroidered, true)
eq("carving line not flagged", RPIM.tooltipLines(bat)[1].embroidered, false)
eq("embroidery not scratchable", #RPIM.scratchable(jacket), 0)
eq("carving not unpickable", #RPIM.unpickable(bat), 0)
eq("canScratch refuses embroidery", RPIM.canScratch(jacket, 1), false)
eq("third embroidery", RPIM.addEmbroidery(jacket, "text", "3rd"), true)
eq("embroidery shares limit", RPIM.addEmbroidery(jacket, "text", "4th"), false)
eq("unpick frees slot", RPIM.unpick(jacket, 1, "a red rose") and RPIM.hasRoom(jacket), true)
eq("entries shift up", RPIM.getCarvings(jacket)[1].text, "Property of Bob")
-- A second unpick queued from the old menu (index 2 = "Property of Bob" back then) finds it by text.
eq("stale index matched by text", RPIM.findUnpickIndex(jacket, 2, "Property of Bob"), 1)
eq("text gone -> nil", RPIM.findUnpickIndex(jacket, 1, "a red rose"), nil)
eq("unpick by stale index", RPIM.unpick(jacket, 2, "Property of Bob"), true)
eq("one left", #RPIM.getCarvings(jacket), 1)
eq("unpick refuses carving", RPIM.unpick(bat, 1, ""), false)
SandboxVars.RPItemManipulation.EnableEmbroidery = false
eq("embroidery disabled", RPIM.addEmbroidery(shirt, "text", "x"), false)
eq("unpick disabled", RPIM.unpick(jacket, 1, "3rd"), false)
SandboxVars.RPItemManipulation.EnableEmbroidery = nil
local legacy = mkItem()
legacy:getModData()[RPIM.DATA_KEY] = { { kind = "text", text = "old" } }
eq("entry without method is a carving", RPIM.methodOf(RPIM.getCarvings(legacy)[1]), "carve")
eq("new carvings keep old format (no method)", RPIM.getCarvings(bat)[1].method, nil)

-- Embroidery: time ------------------------------------------------------------------
eq("embroidery duration", RPIM.embroideryDuration("text", 10, 0), 200)
eq("embroidery duration tailoring", RPIM.embroideryDuration("text", 10, 5), 160)
eq("unpick duration", RPIM.embroideryDuration("unpick", 0, 0), 80)

-- Embroidery: action ----------------------------------------------------------------
local E = RPItemManipulationEmbroiderAction
local tee = mkItem({ class = "Clothing", category = "Clothing", fabric = "Cotton" })
local thread = mkItem({ tags = { Thread = true }, uses = 1 })
local tailor = mkChar(mkInventory({ tee, needle, thread }), 0, 0, 0)
local xpBefore = #xpGiven
local ea = E:new(tailor, tee, needle, "text", "Bob", 0, thread)
eq("embroider maxTime", ea.maxTime, 165)
eq("embroider valid", ea:isValid(), true)
tailor.worn[tee] = true
eq("worn item invalid", ea:isValid(), false)
tailor.worn[tee] = nil
eq("embroider complete", ea:complete(), true)
eq("embroidery stored", RPIM.getCarvings(tee)[1].method, "embroider")
eq("thread used + synced", thread.uses == 0 and thread.usedSynced == 1, true)
eq("tailoring xp", xpGiven[#xpGiven][1] == "Tailoring" and xpGiven[#xpGiven][2] == 3 and #xpGiven == xpBefore + 1, true)
eq("item synced", tee.synced, 1)
eq("no condition loss", tee.cond, 10)
eq("empty thread invalid", E:new(tailor, tee, needle, "text", "x", 0, thread):isValid(), false)
eq("empty thread complete refused", E:new(tailor, tee, needle, "text", "x", 0, thread):complete(), false)
eq("no thread invalid", E:new(tailor, tee, needle, "text", "x", 0, nil):isValid(), false)
local up = E:new(tailor, tee, needle, "unpick", "Bob", 1, nil)
eq("unpick without thread valid", up:isValid(), true)
eq("unpick maxTime", up.maxTime, 80)
eq("unpick complete", up:complete(), true)
eq("unpicked", #RPIM.getCarvings(tee), 0)
eq("no xp for unpick", #xpGiven, xpBefore + 1)
eq("unpick again invalid", E:new(tailor, tee, needle, "unpick", "Bob", 1, nil):isValid(), false)
eq("needle not in inventory invalid",
    E:new(mkChar(mkInventory({ tee, thread })), tee, needle, "text", "x", 0, thread):isValid(), false)

-- Unpick tools ------------------------------------------------------------------------
local scissors = mkItem({ tags = { Scissors = true } })
local razor = mkItem({ tags = { Razor = true } })
local awl = mkItem({ tags = { Awl = true } })
local sharp = mkItem({ tags = { SharpKnife = true } })
local butterKnife = mkItem({ tags = { DullKnife = true } })
local brokenScissors = mkItem({ tags = { Scissors = true }, cond = 0 })
for name, t in pairs({ needle = needle, scissors = scissors, razor = razor, awl = awl, knife = sharp }) do
    eq("unpick tool: " .. name, RPIM.isUnpickTool(t), true)
end
eq("dull knife can't unpick", RPIM.isUnpickTool(butterKnife), false)
eq("broken scissors can't unpick", RPIM.isUnpickTool(brokenScissors), false)
eq("only a needle embroiders", RPIM.isNeedle(scissors), false)
eq("findUnpickTool prefers needle", RPIM.findUnpickTool(mkInventory({ sharp, scissors, needle }), tee), needle)
eq("findUnpickTool tag order", RPIM.findUnpickTool(mkInventory({ awl, sharp, razor, scissors }), tee), scissors)
eq("findUnpickTool skips broken and dull", RPIM.findUnpickTool(mkInventory({ brokenScissors, butterKnife, awl }), tee), awl)
eq("findUnpickTool none", RPIM.findUnpickTool(mkInventory({ butterKnife }), tee), nil)
eq("findUnpickTool never the item itself", RPIM.findUnpickTool(mkInventory({ scissors }), scissors), nil)

local cap = mkItem({ class = "Clothing", category = "Clothing" })
local spool2 = mkItem({ tags = { Thread = true }, uses = 5 })
local cutter = mkChar(mkInventory({ cap, scissors, spool2, needle }))
eq("embroider with scissors invalid", E:new(cutter, cap, scissors, "text", "x", 0, spool2):isValid(), false)
eq("embroider with scissors refused", E:new(cutter, cap, scissors, "text", "x", 0, spool2):complete(), false)
RPIM.addEmbroidery(cap, "text", "Cap")
eq("unpick with scissors valid", E:new(cutter, cap, scissors, "unpick", "Cap", 1, nil):isValid(), true)
eq("unpick with scissors complete", E:new(cutter, cap, scissors, "unpick", "Cap", 1, nil):complete(), true)
eq("unpicked by scissors", #RPIM.getCarvings(cap), 0)
RPIM.addEmbroidery(cap, "text", "Cap")
eq("unpick with dull knife invalid",
    E:new(mkChar(mkInventory({ cap, butterKnife })), cap, butterKnife, "unpick", "Cap", 1, nil):isValid(), false)

print(fails == 0 and "\nall passed" or ("\n" .. fails .. " failed"))
os.exit(fails == 0 and 0 or 1)
