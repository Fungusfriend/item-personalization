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
        Tooltip_RPIM_EtchedWith = "Etched with %1",
        Tooltip_RPIM_Etching = "Etching: %1",
        Tooltip_RPIM_ScratchedOut = "A scratched-out etching.",
        Tooltip_RPIM_EmbroideredWith = "Embroidered with %1",
        Tooltip_RPIM_Embroidery = "Embroidery: %1",
        Tooltip_RPIM_PaintedWith = "Painted with %1",
        Tooltip_RPIM_Painted = "Painted: %1",
        Tooltip_RPIM_PaintedOver = "A painted-over marking.",
        Tooltip_RPIM_ScratchedOutPainting = "A scratched-out painting.",
    })[key] or key
    if a ~= nil then t = t:gsub("%%1", (tostring(a):gsub("%%", "%%%%"))) end
    return t
end
SandboxVars = { RPItemManipulation = {} }
ItemTag = { SHARP_KNIFE = "SharpKnife", AWL = "Awl", SCREWDRIVER = "Screwdriver", DULL_KNIFE = "DullKnife",
            CARPENTRY_CHISEL = "CarpentryChisel", -- the other chisels "removed" to test the nil-safe lookup
            SEWING_NEEDLE = "SewingNeedle", THREAD = "Thread", SCISSORS = "Scissors", RAZOR = "Razor",
            PAINTBRUSH = "Paintbrush", PAINT = "Paint", CLEAN_STAINS = "CleanStains", CLAY_TOOL = "ClayTool",
            LEATHER_CRUDE_TANNED_SMALL = "LeatherCrudeTannedSmall" } -- other LEATHER_ tags "removed"
Perks = { Carving = "Carving", Maintenance = "Maintenance", Tailoring = "Tailoring", Pottery = "Pottery",
          Cooking = "Cooking" }
Metabolics = { LightDomestic = 1 }
Fluid = { Water = "Water", TaintedWater = "TaintedWater", Petrol = "Petrol" }
BloodBodyPartType = { Hand_L = "Hand_L", Hand_R = "Hand_R" }
local rolls = {}
ZombRandFloat = function() return table.remove(rolls, 1) or 99.9 end
local xpGiven = {}
addXp = function(chr, perk, n) xpGiven[#xpGiven + 1] = { perk, n } end
local statsSent = {}
sendItemStats = function(item) statsSent[#statsSent + 1] = item end

ArrayList = { new = function()
    local l = { items = {} }
    function l:add(x) self.items[#self.items + 1] = x end
    function l:size() return #self.items end
    function l:get(i) return self.items[i + 1] end
    return l
end }

local function mkFluid(fluid, amount)
    local fc = { fluid = fluid, amount = amount }
    function fc:getAmount() return self.amount end
    function fc:adjustAmount(a) self.amount = a end
    function fc:contains(f) return self.fluid == f end
    return fc
end

local nextId = 1
local function mkItem(opts)
    opts = opts or {}
    local it = { id = nextId, class = opts.class or "InventoryItem", category = opts.category or "Junk",
                 tags = opts.tags or {}, cond = opts.cond or 10, condMax = opts.condMax or 10,
                 equip = opts.equip, md = nil, synced = 0, name = opts.name or "Thing",
                 fabric = opts.fabric, fullType = opts.fullType or "Base.Thing", uses = opts.uses or 0,
                 usedSynced = 0, loc = opts.loc or "", fluid = opts.fluid, color = opts.color,
                 dry = opts.dry, container = opts.container }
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
    function it:getBodyLocation() return self.loc end
    function it:getFluidContainer() return self.fluid end
    function it:isCustomColor() return self.color ~= nil end
    function it:getColorRed() return self.color[1] end
    function it:getColorGreen() return self.color[2] end
    function it:getColorBlue() return self.color[3] end
    function it:getContainer() return self.container end
    function it:getWorldItem() return self.world end
    function it:getItemWhenDry() return self.dry end
    function it:getModule() return "Base" end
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
                worn = {}, dirt = {} }
    function c:getInventory() return self.inv end
    function c:isEquippedClothing(it) return self.worn[it] == true end
    function c:getPerkLevel(p) return self.levels[p] or 0 end
    function c:isTimedActionInstant() return false end
    function c:setMetabolicTarget() end
    function c:addDirt(part) self.dirt[#self.dirt + 1] = part end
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
function ISBaseTimedAction:perform() end
package.preload["TimedActions/ISBaseTimedAction"] = function() end

require "RPItemManipulation/Core"
require "TimedActions/RPItemManipulationEtchAction"
require "TimedActions/RPItemManipulationEmbroiderAction"
require "TimedActions/RPItemManipulationPaintAction"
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
local function key(item, i) return RPIM.markKey(RPIM.getMarks(item)[i]) end

-- cleanText -------------------------------------------------------------------
eq("clean trims", RPIM.cleanText("  hi there  ", 60), "hi there")
eq("clean collapses newlines and tabs", RPIM.cleanText("a\n\nb\tc\r\nd", 60), "a b c d")
eq("clean empty -> nil", RPIM.cleanText("   \n ", 60), nil)
eq("clean non-string -> nil", RPIM.cleanText(nil, 60), nil)
eq("clean truncates", RPIM.cleanText("abcdefghij", 5), "abcde")
eq("clean truncate then trim", RPIM.cleanText("abcd efgh", 5), "abcd")

-- formatMark --------------------------------------------------------------------
eq("image adds period", RPIM.formatMark({ method = "etch", kind = "image", text = "a stylized image of an orchid" }),
    "Etched with a stylized image of an orchid.")
eq("image keeps own period", RPIM.formatMark({ method = "etch", kind = "image", text = "Spiffo eating a brain." }),
    "Etched with Spiffo eating a brain.")
eq("image keeps !", RPIM.formatMark({ method = "etch", kind = "image", text = "a skull!" }), "Etched with a skull!")
eq("text no period", RPIM.formatMark({ method = "etch", kind = "text", text = "Bitch Stick" }), "Etching: Bitch Stick")
eq("text with % survives", RPIM.formatMark({ method = "etch", kind = "text", text = "100% mine" }), "Etching: 100% mine")
eq("scratched etching", RPIM.formatMark({ method = "etch", kind = "scratched" }), "A scratched-out etching.")
eq("no method = etching", RPIM.formatMark({ kind = "text", text = "x" }), "Etching: x")
eq("painted image", RPIM.formatMark({ method = "paint", kind = "image", text = "a red star" }), "Painted with a red star.")
eq("painted text", RPIM.formatMark({ method = "paint", kind = "text", text = "KEEP OUT" }), "Painted: KEEP OUT")
eq("painted over", RPIM.formatMark({ method = "paint", kind = "paintedover" }), "A painted-over marking.")
eq("scratched painting", RPIM.formatMark({ method = "paint", kind = "scratched" }), "A scratched-out painting.")

-- Etching tools ---------------------------------------------------------------------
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
eq("findTool never picks etched item", RPIM.findTool(mkInventory({ knife }), knife), nil)
eq("findTool none", RPIM.findTool(mkInventory({})), nil)

-- Which items take which marking --------------------------------------------------
local function clothing(loc, fabric, category)
    return mkItem({ class = "Clothing", category = category or "Clothing", loc = loc, fabric = fabric })
end
local shirt = clothing("base:tshirt", "Cotton")
local hardHat = clothing("base:hat", nil, "ProtectiveGear")
local boots = clothing("base:shoes", nil)
local belt = clothing("base:belt", nil, "Accessory")
local ring = clothing("base:left_ringfinger", nil, "Accessory")
local watch = clothing("base:leftwrist", nil, "Accessory")
local glasses = clothing("base:eyes", nil, "Accessory")
local briefs = clothing("base:underwearbottom", nil)
local trousers = clothing("base:pants", nil)
local wound = clothing("base:wound", nil, "Wound")
local rag = mkItem({ category = "Household", fabric = "Cotton", fullType = "Base.RippedSheets" })
local backpack = mkItem({ class = "InventoryContainer", category = "Bag", equip = "Back" })
local satchel = mkItem({ class = "InventoryContainer", category = "Bag" })
local plush = mkItem({ category = "Raccoon", fullType = "Base.Spiffo" })
local towel = mkItem({ category = "Household", fullType = "Base.BathTowel" })
local keyring = mkItem({ category = "Fox", fullType = "Base.KeyRing_BlueFox" })
local toolbox = mkItem({ class = "InventoryContainer", category = "Container" })
local bat0 = mkItem({ class = "HandWeapon", category = "Weapon" })

local cases = {
    -- name, item, etch, embroider
    { "junk", mkItem(), true, false },
    { "bat", bat0, true, false },
    { "food", mkItem({ class = "Food", category = "Food" }), false, false },
    { "book: paint only", mkItem({ class = "Literature", category = "Literature" }), false, false, true },
    { "bandage category", mkItem({ category = "Bandage" }), false, false },
    { "toolbox", toolbox, true, false },
    { "keyring", keyring, true, false },
    { "fabric shirt", shirt, false, true },
    { "hard hat (no fabric)", hardHat, true, true },
    { "boots (no fabric)", boots, true, true },
    { "belt (no fabric)", belt, true, true },
    { "ring: hard only", ring, true, false },
    { "watch: hard only", watch, true, false },
    { "glasses: hard only", glasses, true, false },
    { "no-fabric underwear: soft only", briefs, false, true },
    { "no-fabric trousers: soft only", trousers, false, true },
    { "wound: neither", wound, false, false },
    { "rag (FabricType)", rag, false, true },
    { "backpack", backpack, false, true },
    { "non-wearable bag (Bag category)", satchel, false, true },
    { "plush", plush, false, true },
    { "towel", towel, false, true },
    { "dish cloth", mkItem({ category = "Household", fullType = "Base.DishCloth" }), false, true },
    { "sandbag", mkItem({ category = "Material", fullType = "Base.Sandbag" }), false, true },
    { "empty sack", mkItem({ class = "InventoryContainer", category = "Container", fullType = "Base.EmptySandbag" }),
      false, true },
    { "sleeping bag (pattern)", mkItem({ category = "Camping", fullType = "Base.SleepingBag_Spiffo_Packed" }), false, true },
    { "curtain (pattern)", mkItem({ category = "Furniture", fullType = "Base.Mov_LongWhiteCurtain" }), false, true },
    { "dispenser not a curtain", mkItem({ category = "Furniture", fullType = "Base.Mov_TowelDispenser" }), true, false },
    { "empty FabricType ignored", mkItem({ fabric = "" }), true, false },
    { "bunny ears (Ears category, hat, no fabric): soft only",
      mkItem({ class = "Clothing", category = "Ears", loc = "base:hat", fullType = "Base.Hat_BunnyEarsBlack" }),
      false, true },
    { "bunny tail (Tail category): soft only",
      mkItem({ class = "Clothing", category = "Tail", loc = "base:tail", fullType = "Base.BunnyTail" }), false, true },
    { "bug keyring (Bug category)", mkItem({ class = "InventoryContainer", category = "Bug",
      fullType = "Base.KeyRing_Bug" }), true, false },
    { "bug plush (Bug category)", mkItem({ category = "Bug", fullType = "Base.Plushabug" }), false, true },
    { "insect specimens (Bug category)", mkItem({ category = "Bug", fullType = "Base.Specimen_Beetles" }), true, false },
    { "Eye of Cthulhu plush (Eye category)", mkItem({ category = "Eye", fullType = "Base.EyeOfCthulhu" }), false, true },
    { "makeup (Appearance, debug-spawned)", mkItem({ category = "Appearance" }), false, false },
}
for _, c in ipairs(cases) do
    eq("etchable: " .. c[1], RPIM.isEtchable(c[2]), c[3])
    eq("embroiderable: " .. c[1], RPIM.isEmbroiderable(c[2]), c[4])
    eq("paintable: " .. c[1], RPIM.isPaintable(c[2]), c[5] or c[3] or c[4])
end

-- Etching data ----------------------------------------------------------------------
local bat = mkItem({ class = "HandWeapon", category = "Weapon" })
eq("no mod data read doesn't create it", (function() RPIM.getMarks(bat); return bat:hasModData() end)(), false)
eq("add image", RPIM.addEtching(bat, "image", "  an orchid "), true)
eq("stored trimmed", RPIM.getMarks(bat)[1].text, "an orchid")
eq("stored with method", RPIM.getMarks(bat)[1].method, "etch")
eq("add text", RPIM.addEtching(bat, "text", "Bitch Stick"), true)
eq("bad kind refused", RPIM.addEtching(bat, "scratched", "x"), false)
eq("empty refused", RPIM.addEtching(bat, "text", "  "), false)
eq("add third", RPIM.addEtching(bat, "text", "3"), true)
eq("full", RPIM.addEtching(bat, "text", "4"), false)
eq("count 3", #RPIM.getMarks(bat), 3)
eq("scratch targets 3", #RPIM.targets(bat, "scratch"), 3)
eq("scratch 2", RPIM.scratchOut(bat, 2, key(bat, 2)), true)
eq("scratch 2 again refused", RPIM.scratchOut(bat, 2, ""), false)
eq("scratch out of range refused", RPIM.scratchOut(bat, 7, ""), false)
eq("scratched keeps slot", RPIM.hasRoom(bat), false)
eq("scratch targets now 2", #RPIM.targets(bat, "scratch"), 2)
local lines = RPIM.tooltipLines(bat)
eq("tooltip line 1", lines[1].text, "Etched with an orchid.")
eq("tooltip line 1 style", lines[1].style, "etched")
eq("tooltip line 2 scratched", lines[2].style, "scratched")
eq("tooltip line 3", lines[3].text, "Etching: 3")
SandboxVars.RPItemManipulation.PersonalizationSlots = 5
eq("sandbox raises limit", RPIM.hasRoom(bat), true)
SandboxVars.RPItemManipulation.PersonalizationSlots = nil
SandboxVars.RPItemManipulation.PersonalizationLength = 4
local rock = mkItem()
RPIM.addEtching(rock, "text", "abcdefgh")
eq("server truncates to sandbox length", RPIM.getMarks(rock)[1].text, "abcd")
SandboxVars.RPItemManipulation.PersonalizationLength = nil
SandboxVars.RPItemManipulation.EnableEtching = false
eq("etching disabled", RPIM.addEtching(mkItem(), "text", "x"), false)
eq("scratch disabled", RPIM.canRemove(bat, "scratch", 1, ""), nil)
SandboxVars.RPItemManipulation.EnableEtching = nil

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

-- Etch action -----------------------------------------------------------------------
local target = mkItem({ class = "HandWeapon", category = "Weapon", cond = 10 })
local tool = mkItem({ tags = { SharpKnife = true }, cond = 10 })
local chr = mkChar(mkInventory({ target, tool }), 0, 0)
local A = RPItemManipulationEtchAction
local act = A:new(chr, target, tool, "text", "Mine", 0)
eq("action maxTime", act.maxTime, 140)
eq("action valid", act:isValid(), true)
rolls = { 5, 50 } -- item loses condition (5 < 20), tool doesn't (50)
eq("action complete", act:complete(), true)
eq("etching added", RPIM.getMarks(target)[1].text, "Mine")
eq("xp to Carving", xpGiven[1] and xpGiven[1][1] == "Carving" and xpGiven[1][2] == 5, true)
eq("item worn", target.cond, 9)
eq("tool kept", tool.cond, 10)
eq("item synced", target.synced, 1)
eq("tool not synced", tool.synced, 0)

local scratch = A:new(chr, target, tool, "scratch", key(target, 1), 1)
eq("scratch maxTime ignores key length", scratch.maxTime, 100)
rolls = { 99, 1 }
eq("scratch valid", scratch:isValid(), true)
eq("scratch complete", scratch:complete(), true)
eq("scratched", RPIM.getMarks(target)[1].kind, "scratched")
eq("no xp for scratch", #xpGiven, 1)
eq("tool worn + synced", tool.cond == 9 and tool.synced == 1, true)
eq("scratch again invalid", A:new(chr, target, tool, "scratch", "", 1):isValid(), false)
eq("nil text defaults to empty", A:new(chr, target, tool, "scratch", nil, 1).text, "")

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

-- Hard and soft on one item -------------------------------------------------------
local helmet = clothing("base:hat", nil, "ProtectiveGear")
eq("etch helmet", RPIM.addEtching(helmet, "text", "Unit 7"), true)
eq("embroider helmet strap", RPIM.addEmbroidery(helmet, "text", "Bob"), true)
eq("both share the limit", RPIM.addPainting(helmet, "text", "x", { r = 1, g = 1, b = 1 }), true)
eq("then full", RPIM.addEtching(helmet, "text", "4"), false)
eq("etching and painting are scratchable", #RPIM.targets(helmet, "scratch"), 2)
eq("only the embroidery unpicks", #RPIM.targets(helmet, "unpick"), 1)
local smith = mkChar(mkInventory({ helmet, knife2 }))
smith.worn[helmet] = true
eq("worn helmet can't be etched", A:new(smith, helmet, knife2, "scratch", key(helmet, 1), 1):isValid(), false)
smith.worn[helmet] = nil
eq("taken off: scratch valid", A:new(smith, helmet, knife2, "scratch", key(helmet, 1), 1):isValid(), true)
eq("etching refused on soft-only shirt", RPIM.addEtching(shirt, "text", "x"), false)
eq("embroidery refused on ring", RPIM.addEmbroidery(ring, "text", "x"), false)
eq("etching on ring", RPIM.addEtching(ring, "text", "Forever"), true)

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
local jacket = clothing("base:jacket", "Denim")
eq("embroider image", RPIM.addEmbroidery(jacket, "image", "a red rose"), true)
eq("etching refused on jacket", RPIM.addEtching(jacket, "text", "x"), false)
eq("embroidery refused on bat", RPIM.addEmbroidery(mkItem({ class = "HandWeapon", category = "Weapon" }), "text", "x"), false)
eq("embroider text", RPIM.addEmbroidery(jacket, "text", "Property of Bob"), true)
local jl = RPIM.tooltipLines(jacket)
eq("embroidered image line", jl[1].text, "Embroidered with a red rose.")
eq("embroidery text line", jl[2].text, "Embroidery: Property of Bob")
eq("line style embroidered", jl[2].style, "embroidered")
eq("embroidery not scratchable", #RPIM.targets(jacket, "scratch"), 0)
eq("etching not unpickable", #RPIM.targets(bat, "unpick"), 0)
eq("third embroidery", RPIM.addEmbroidery(jacket, "text", "3rd"), true)
eq("embroidery shares limit", RPIM.addEmbroidery(jacket, "text", "4th"), false)
local bobKey = key(jacket, 2)
eq("unpick frees slot", RPIM.unpick(jacket, 1, key(jacket, 1)) and RPIM.hasRoom(jacket), true)
eq("entries shift up", RPIM.getMarks(jacket)[1].text, "Property of Bob")
-- A second unpick queued from the old menu (index 2 = "Property of Bob" back then) finds it by key.
eq("stale index matched by key", RPIM.findMarkIndex(jacket, "unpick", 2, bobKey), 1)
eq("key gone -> nil", RPIM.findMarkIndex(jacket, "unpick", 1, "embroider|image|a red rose"), nil)
eq("unpick by stale index", RPIM.unpick(jacket, 2, bobKey), true)
eq("one left", #RPIM.getMarks(jacket), 1)
eq("unpick refuses etching", RPIM.unpick(bat, 1, ""), false)
SandboxVars.RPItemManipulation.EnableEmbroidery = false
eq("embroidery disabled", RPIM.addEmbroidery(shirt, "text", "x"), false)
eq("unpick disabled", RPIM.unpick(jacket, 1, ""), false)
SandboxVars.RPItemManipulation.EnableEmbroidery = nil

-- Embroidery: time ------------------------------------------------------------------
eq("embroidery duration", RPIM.embroideryDuration("text", 10, 0), 200)
eq("embroidery duration tailoring", RPIM.embroideryDuration("text", 10, 5), 160)
eq("unpick duration", RPIM.embroideryDuration("unpick", 0, 0), 80)

-- Embroidery: action ----------------------------------------------------------------
local E = RPItemManipulationEmbroiderAction
local tee = clothing("base:tshirt", "Cotton")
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
eq("embroidery stored", RPIM.getMarks(tee)[1].method, "embroider")
eq("thread used + synced", thread.uses == 0 and thread.usedSynced == 1, true)
eq("tailoring xp", xpGiven[#xpGiven][1] == "Tailoring" and xpGiven[#xpGiven][2] == 3 and #xpGiven == xpBefore + 1, true)
eq("item synced", tee.synced, 1)
eq("no condition loss", tee.cond, 10)
eq("empty thread invalid", E:new(tailor, tee, needle, "text", "x", 0, thread):isValid(), false)
eq("empty thread complete refused", E:new(tailor, tee, needle, "text", "x", 0, thread):complete(), false)
eq("no thread invalid", E:new(tailor, tee, needle, "text", "x", 0, nil):isValid(), false)
local up = E:new(tailor, tee, needle, "unpick", key(tee, 1), 1, nil)
eq("unpick without thread valid", up:isValid(), true)
eq("unpick maxTime", up.maxTime, 80)
eq("unpick complete", up:complete(), true)
eq("unpicked", #RPIM.getMarks(tee), 0)
eq("no xp for unpick", #xpGiven, xpBefore + 1)
eq("unpick again invalid", E:new(tailor, tee, needle, "unpick", "", 1, nil):isValid(), false)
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

local cap = clothing("base:hat", "Cotton")
local spool2 = mkItem({ tags = { Thread = true }, uses = 5 })
local cutter = mkChar(mkInventory({ cap, scissors, spool2, needle }))
eq("embroider with scissors invalid", E:new(cutter, cap, scissors, "text", "x", 0, spool2):isValid(), false)
eq("embroider with scissors refused", E:new(cutter, cap, scissors, "text", "x", 0, spool2):complete(), false)
RPIM.addEmbroidery(cap, "text", "Cap")
eq("unpick with scissors valid", E:new(cutter, cap, scissors, "unpick", key(cap, 1), 1, nil):isValid(), true)
eq("unpick with scissors complete", E:new(cutter, cap, scissors, "unpick", key(cap, 1), 1, nil):complete(), true)
eq("unpicked by scissors", #RPIM.getMarks(cap), 0)
RPIM.addEmbroidery(cap, "text", "Cap")
eq("unpick with dull knife invalid",
    E:new(mkChar(mkInventory({ cap, butterKnife })), cap, butterKnife, "unpick", key(cap, 1), 1, nil):isValid(), false)

-- Paint supplies ----------------------------------------------------------------------
local red = mkItem({ fullType = "Base.PaintRed", tags = { Paint = true }, uses = 2, condMax = 0, cond = 0 })
local emptyRed = mkItem({ fullType = "Base.PaintRed", tags = { Paint = true }, uses = 0, condMax = 0, cond = 0 })
local white = mkItem({ fullType = "Base.PaintWhite", tags = { Paint = true }, uses = 5, condMax = 0, cond = 0 })
local spray = mkItem({ fullType = "Base.SprayPaint", uses = 3, condMax = 0, cond = 0 })
local greenSpray = mkItem({ fullType = "Base.SprayPaint", uses = 3, condMax = 0, cond = 0, color = { 0.1, 0.9, 0.2 } })
local marker = mkItem({ fullType = "Base.MarkerBlue", condMax = 0, cond = 0 })
local modPaint = mkItem({ fullType = "Mod.GlitterPaint", tags = { Paint = true }, uses = 1, condMax = 0, cond = 0 })
local brush = mkItem({ tags = { Paintbrush = true } })
eq("can style", RPIM.paintStyle(red), "can")
eq("spray style", RPIM.paintStyle(spray), "spray")
eq("marker style", RPIM.paintStyle(marker), "marker")
eq("mod paint by tag", RPIM.paintStyle(modPaint), "can")
eq("not paint", RPIM.paintStyle(knife), nil)
local rc = RPIM.paintColor(red)
eq("red color", rc.r == 0.63 and rc.g == 0.1 and rc.b == 0.1, true)
eq("spray without color is black", RPIM.paintColor(spray).r, 0.2)
eq("spray takes its own color", RPIM.paintColor(greenSpray).g, 0.9)
eq("can ignores item color", RPIM.paintColor(mkItem({ fullType = "Base.PaintRed", color = { 0, 1, 0 } })).r, 0.63)
eq("empty can unusable", RPIM.isUsablePaint(emptyRed), false)
eq("marker always usable", RPIM.isUsablePaint(marker), true)
eq("marker doesn't use up", RPIM.paintUsesUp(marker), false)
eq("marker can't cover", RPIM.canCoverWith(marker), false)
eq("spray can cover", RPIM.canCoverWith(spray), true)
local paints = RPIM.findPaints(mkInventory({ red, emptyRed, mkItem({ fullType = "Base.PaintRed", uses = 1 }), spray,
    greenSpray, marker, knife }))
eq("findPaints: one per type and color, usable only", #paints, 4)
eq("method brush", RPIM.paintMethod(red, brush), "brush")
eq("method fingers", RPIM.paintMethod(red, nil), "fingers")
eq("method broken brush = fingers", RPIM.paintMethod(red, mkItem({ tags = { Paintbrush = true }, cond = 0 })), "fingers")
eq("method spray self", RPIM.paintMethod(spray, brush), "self")
eq("method marker self", RPIM.paintMethod(marker, nil), "self")
eq("paint duration brush", RPIM.paintDuration("text", 10, "brush", "can"), 140)
eq("paint duration fingers", RPIM.paintDuration("text", 10, "fingers", "can"), 280)
eq("paint duration spray", RPIM.paintDuration("text", 10, "self", "spray"), 105)
eq("paint over duration", RPIM.paintDuration("paintover", 0, "brush", "can"), 80)
eq("scrub duration", RPIM.paintDuration("scrub", 0, nil, nil), 150)

local sponge = mkItem({ tags = { CleanStains = true } })
local bottle = mkItem({ fluid = mkFluid("Water", 0.5) })
local dirtyBottle = mkItem({ fluid = mkFluid("TaintedWater", 0.5) })
local lowBottle = mkItem({ fluid = mkFluid("Water", 0.05) })
local petrol = mkItem({ fluid = mkFluid("Petrol", 1) })
eq("water supply", RPIM.isWaterSupply(bottle), true)
eq("tainted water works", RPIM.isWaterSupply(dirtyBottle), true)
eq("too little water", RPIM.isWaterSupply(lowBottle), false)
eq("petrol isn't water", RPIM.isWaterSupply(petrol), false)
eq("no container", RPIM.isWaterSupply(knife), false)
eq("findWater", RPIM.findWater(mkInventory({ petrol, lowBottle, bottle })), bottle)
eq("findScrubber", RPIM.findScrubber(mkInventory({ knife, sponge })), sponge)

-- Painting data -----------------------------------------------------------------------
local crate = mkItem({ category = "Container", class = "InventoryContainer" })
eq("paint on hard good", RPIM.addPainting(crate, "text", "KEEP OUT", RPIM.paintColor(red)), true)
eq("paint needs a color", RPIM.addPainting(crate, "text", "x", nil), false)
eq("paint on soft good", RPIM.addPainting(mkItem({ category = "Raccoon", fullType = "Base.Spiffo" }), "image", "a heart",
    RPIM.paintColor(red)), true)
eq("paint refused on food", RPIM.addPainting(mkItem({ class = "Food", category = "Food" }), "text", "x",
    RPIM.paintColor(red)), false)
local cl = RPIM.tooltipLines(crate)[1]
eq("painted line", cl.text, "Painted: KEEP OUT")
eq("painted style", cl.style, "painted")
eq("painted line in paint color", cl.color and cl.color.r, 0.63)
eq("etched line has no color", RPIM.tooltipLines(bat)[1].color, nil)
eq("red line no backdrop", cl.backdrop, false)
local blackPaint = mkItem({ fullType = "Base.PaintBlack", uses = 1 })
for name, p in pairs({ ["black can"] = blackPaint, ["black marker"] = mkItem({ fullType = "Base.MarkerBlack" }),
                       ["plain spray"] = spray }) do
    eq("backdrop: " .. name, RPIM.needsBackdrop(RPIM.paintColor(p)), true)
end
for _, t in ipairs({ "Base.PaintRed", "Base.PaintBrown", "Base.PaintBlue", "Base.PaintWhite", "Base.MarkerRed",
                     "Base.MarkerBlue", "Base.PaintGrey" }) do
    eq("no backdrop: " .. t, RPIM.needsBackdrop(RPIM.paintColor(mkItem({ fullType = t }))), false)
end
eq("no backdrop without color", RPIM.needsBackdrop(nil), false)
local dark = mkItem({ category = "Junk" })
RPIM.addPainting(dark, "text", "x", RPIM.paintColor(blackPaint))
eq("black painted line has backdrop", RPIM.tooltipLines(dark)[1].backdrop, true)
RPIM.paintOver(dark, 1, key(dark, 1), RPIM.paintColor(blackPaint))
eq("black painted-over line has backdrop", RPIM.tooltipLines(dark)[1].backdrop, true)
RPIM.scratchOut(dark, 1, key(dark, 1))
eq("scratched line no backdrop", RPIM.tooltipLines(dark)[1].backdrop, false)
eq("etched line no backdrop", RPIM.tooltipLines(bat)[1].backdrop, false)
eq("painting can be painted over", #RPIM.targets(crate, "paintover"), 1)
eq("painting can be scrubbed", #RPIM.targets(crate, "scrub"), 1)
eq("painting on etchable item can be scratched", #RPIM.targets(crate, "scratch"), 1)
local teddy = mkItem({ category = "Raccoon", fullType = "Base.Spiffo" })
RPIM.addPainting(teddy, "text", "x", RPIM.paintColor(red))
eq("painting on soft-only item can't be scratched", #RPIM.targets(teddy, "scratch"), 0)
eq("etching isn't painted over", #RPIM.targets(bat, "paintover"), 0)
eq("embroidery isn't scrubbed", #RPIM.targets(jacket, "scrub"), 0)
eq("paint over", RPIM.paintOver(crate, 1, key(crate, 1), RPIM.paintColor(white)), true)
local over = RPIM.getMarks(crate)[1]
eq("painted over kind", over.kind, "paintedover")
eq("painted over takes the cover color", over.color.r, 0.92)
eq("painted over keeps slot", #RPIM.getMarks(crate), 1)
eq("painted over line", RPIM.tooltipLines(crate)[1].text, "A painted-over marking.")
eq("painted over can't be painted over again", #RPIM.targets(crate, "paintover"), 0)
eq("painted over can be scrubbed", #RPIM.targets(crate, "scrub"), 1)
eq("painted over can be scratched", RPIM.scratchOut(crate, 1, key(crate, 1)), true)
eq("scratched painting line", RPIM.tooltipLines(crate)[1].text, "A scratched-out painting.")
eq("scratched painting grey (no color)", RPIM.tooltipLines(crate)[1].color, nil)
eq("scratched painting can't be scrubbed", #RPIM.targets(crate, "scrub"), 0)
SandboxVars.RPItemManipulation.EnablePainting = false
eq("painting disabled", RPIM.addPainting(mkItem(), "text", "x", RPIM.paintColor(red)), false)
eq("scrub disabled", RPIM.canRemove(teddy, "scrub", 1, ""), nil)
SandboxVars.RPItemManipulation.EnablePainting = nil

-- Paint action --------------------------------------------------------------------------
local P = RPItemManipulationPaintAction
local sign = mkItem({ category = "Junk" })
local painter = mkChar(mkInventory({ sign, red, brush, marker, spray, sponge, bottle }))
local pa = P:new(painter, sign, "text", "KEEP OUT", 0, red, brush)
eq("brush paint maxTime", pa.maxTime, 132)
eq("brush paint valid", pa:isValid(), true)
pa:perform()
eq("brush: hands clean", #painter.dirt, 0)
eq("brush paint complete", pa:complete(), true)
eq("paint used + synced", red.uses == 1 and red.usedSynced == 1, true)
eq("painting color stored", RPIM.getMarks(sign)[1].color.r, 0.63)
eq("item synced", sign.synced, 1)
eq("no condition loss on paint", sign.cond, 10)
local fa = P:new(painter, sign, "image", "a skull", 0, red, nil)
eq("finger paint slower", fa.maxTime, 2 * (100 + 4 * 7))
eq("finger paint valid", fa:isValid(), true)
fa:perform()
eq("fingers: both hands dirty", #painter.dirt == 2 and painter.dirt[1] == "Hand_L" and painter.dirt[2] == "Hand_R", true)
eq("finger paint complete", fa:complete(), true)
eq("can now empty", red.uses, 0)
eq("empty can invalid", P:new(painter, sign, "text", "x", 0, red, brush):isValid(), false)
local ma = P:new(painter, sign, "text", "Bob", 0, marker, nil)
eq("marker valid", ma:isValid(), true)
ma:perform()
eq("marker: hands clean", #painter.dirt, 2)
eq("marker complete", ma:complete(), true)
eq("marker not used up", marker.usedSynced, 0)
eq("sign full", RPIM.hasRoom(sign), false)
eq("not a brush rejected", P:new(painter, sign, "paintover", key(sign, 1), 1, spray, knife):isValid(), false)
local po = P:new(painter, sign, "paintover", key(sign, 1), 1, spray, nil)
eq("spray paint over valid", po:isValid(), true)
eq("spray paint over complete", po:complete(), true)
eq("spray used", spray.uses, 2)
eq("marker can't paint over", P:new(painter, sign, "paintover", key(sign, 2), 2, marker, nil):isValid(), false)
local sc = P:new(painter, sign, "scrub", key(sign, 2), 2, bottle, sponge)
eq("scrub valid", sc:isValid(), true)
sc:perform()
eq("scrub: hands clean", #painter.dirt, 2)
eq("scrub complete", sc:complete(), true)
eq("scrub frees slot", #RPIM.getMarks(sign), 2)
eq("water used", math.abs(bottle.fluid.amount - 0.4) < 1e-9, true)
eq("water stats sent", statsSent[#statsSent], bottle)
eq("scrub without scrubber invalid", P:new(painter, sign, "scrub", key(sign, 1), 1, bottle, brush):isValid(), false)
eq("scrub with petrol invalid", P:new(mkChar(mkInventory({ sign, sponge, petrol })), sign, "scrub", key(sign, 1), 1,
    petrol, sponge):isValid(), false)
painter.worn[sign] = true
eq("worn item can't be painted", P:new(painter, sign, "text", "x", 0, marker, nil):isValid(), false)
painter.worn[sign] = nil

-- Names: write lock and original name ---------------------------------------------------------------
local admin = false
isAdmin = function() return admin end
local function mkLit(lockedBy)
    local it = mkItem({ class = "Literature", category = "Literature" })
    it.lockedBy = lockedBy
    function it:getLockedBy() return self.lockedBy end
    return it
end
local ann = mkChar(mkInventory({}))
function ann:getUsername() return "ann" end
eq("unlocked diary not locked", RPIM.isLockedFor(mkLit(nil), ann), false)
eq("empty lock not locked", RPIM.isLockedFor(mkLit(""), ann), false)
eq("own lock not locked", RPIM.isLockedFor(mkLit("ann"), ann), false)
eq("other's lock locked", RPIM.isLockedFor(mkLit("bob"), ann), true)
eq("written ID card locked", RPIM.isLockedFor(mkLit("482913"), ann), true)
eq("no character: locked", RPIM.isLockedFor(mkLit("ann"), nil), true)
eq("not literature never locked", RPIM.isLockedFor(mkItem(), ann), false)
admin = true
eq("admin not locked", RPIM.isLockedFor(mkLit("bob"), ann), false)
admin = false

local function withScript(displayName, fullType)
    local it = mkItem({ fullType = fullType })
    function it:getScriptItem()
        return { getDisplayName = function() return displayName end, getFullName = function() return fullType end }
    end
    return it
end
eq("original name", RPIM.originalName(withScript("Baseball Bat", "Base.BaseballBat")), "Baseball Bat")
eq("no display name: full type isn't a name",
    RPIM.originalName(withScript("Base.NW_AnnotatedMap", "Base.NW_AnnotatedMap")), nil)
eq("empty display name", RPIM.originalName(withScript("", "Base.X")), nil)
local noScript = mkItem()
function noScript:getScriptItem() return nil end
eq("no script item", RPIM.originalName(noScript), nil)

-- Scoring: which items -----------------------------------------------------------------------------
local rawClay = mkItem({ category = "Material", fullType = "Base.Clay" })
local unfiredPot = mkItem({ category = "Material", fullType = "Base.ClayPotUnfired" })
local firedPot = mkItem({ category = "Material", fullType = "Base.ClayPot" })
local bread = mkItem({ class = "Food", category = "Food", fullType = "Base.BreadDough" })
local pieDough = mkItem({ category = "Food", fullType = "Base.PieDough" }) -- a Normal item in vanilla
local doughnut = mkItem({ class = "Food", category = "Food", fullType = "Base.DoughnutPlain" })
local notebook = mkItem({ class = "Literature", category = "Literature", fullType = "Base.Notebook" })
local map = mkItem({ class = "MapItem", category = "Cartography", fullType = "Base.Map" })
local jacket = mkItem({ class = "Clothing", category = "Clothing", fabric = "Leather", loc = "base:jacket",
                        fullType = "Base.Jacket_LeatherBlack" })
local hide = mkItem({ category = "Material", fullType = "Base.Leather_Crude_Small_Tan",
                      tags = { LeatherCrudeTannedSmall = true } })
local untagged = mkItem({ category = "Material", fullType = "Base.Leather_Crude_Large" }) -- its tag "removed"
local scoreCases = {
    -- name, item, material, etch, paint
    { "raw clay", rawClay, "clay", false, true },
    { "unfired pot", unfiredPot, "clay", false, true },
    { "fired pot: etch", firedPot, nil, true, true },
    { "bread dough", bread, "dough", false, false },
    { "pie dough (Normal, Food category)", pieDough, "dough", false, false },
    { "doughnut isn't dough", doughnut, nil, false, false },
    { "notebook", notebook, "paper", false, true },
    { "map", map, "paper", false, true },
    { "leather jacket", jacket, "leather", false, true },
    { "tanned hide (tag)", hide, "leather", false, true },
    { "missing tag constant: hard good", untagged, nil, true, true },
    { "bat: wood stays etching", mkItem({ class = "HandWeapon", category = "Weapon" }), nil, true, true },
    { "cotton shirt", shirt, nil, false, true },
}
for _, c in ipairs(scoreCases) do
    eq("material: " .. c[1], RPIM.scoringMaterial(c[2]), c[3])
    eq("etchable: " .. c[1], RPIM.isEtchable(c[2]), c[4])
    eq("paintable: " .. c[1], RPIM.isPaintable(c[2]), c[5])
end
eq("leather jacket keeps embroidery", RPIM.isEmbroiderable(jacket), true)
eq("cut method etch", RPIM.cutMethod(firedPot), "etch")
eq("cut method score", RPIM.cutMethod(unfiredPot), "score")
eq("cut method none", RPIM.cutMethod(shirt), nil)
eq("perk clay", RPIM.scoringPerk(unfiredPot), "Pottery")
eq("perk dough", RPIM.scoringPerk(bread), "Cooking")
eq("perk paper", RPIM.scoringPerk(notebook), "Carving")
eq("perk leather", RPIM.scoringPerk(jacket), "Tailoring")
RPIM.SCORING_TYPES["MyMod.WaxTablet"] = "clay"
eq("other mod's type", RPIM.scoringMaterial(mkItem({ fullType = "MyMod.WaxTablet" })), "clay")
RPIM.SCORING_TYPES["MyMod.WaxTablet"] = nil

-- Scoring: tools, data, action ------------------------------------------------------------------------
local clayTool = mkItem({ tags = { ClayTool = true }, name = "Clay Tool" })
eq("clay tool can't etch", RPIM.toolGrade(clayTool), nil)
eq("clay tool scores", RPIM.toolGrade(clayTool, "score"), "sharp")
eq("knife scores", RPIM.toolGrade(mkItem({ tags = { SharpKnife = true } }), "score"), "sharp")
eq("find scoring tool", RPIM.findTool(mkInventory({ clayTool }), unfiredPot, "score"), clayTool)
eq("no etching tool", RPIM.findTool(mkInventory({ clayTool }), firedPot), nil)

eq("score image", RPIM.addScoring(notebook, "image", "a spiral"), true)
eq("score stored with method", RPIM.getMarks(notebook)[1].method, "score")
eq("score line", RPIM.formatMark(RPIM.getMarks(notebook)[1]), "Tooltip_RPIM_ScoredWith")
eq("score style", RPIM.tooltipLines(notebook)[1].style, "scored")
eq("score text line", RPIM.formatMark({ method = "score", kind = "text", text = "x" }), "Tooltip_RPIM_Scoring")
eq("scratched scoring line", RPIM.formatMark({ method = "score", kind = "scratched" }),
    "Tooltip_RPIM_ScratchedOutScoring")
eq("can't etch paper", RPIM.addEtching(notebook, "text", "x"), false)
eq("can't score a bat", RPIM.addScoring(mkItem({ class = "HandWeapon", category = "Weapon" }), "text", "x"), false)
eq("scratch targets the scoring", #RPIM.targets(notebook, "scratch"), 1)
SandboxVars.RPItemManipulation.EnableScoring = false
eq("scoring disabled", RPIM.addScoring(mkItem({ fullType = "Base.Clay" }), "text", "x"), false)
eq("scratching scorings disabled", RPIM.canRemove(notebook, "scratch", 1, ""), nil)
SandboxVars.RPItemManipulation.EnableEtching = false
SandboxVars.RPItemManipulation.EnableScoring = nil
eq("etching off doesn't stop scratching scorings", RPIM.canRemove(notebook, "scratch", 1, ""), 1)
SandboxVars.RPItemManipulation.EnableEtching = nil

xpGiven = {}
local potter = mkChar(mkInventory({ unfiredPot, clayTool }), 0, 0, 0)
potter.levels.Pottery = 5
local sa = A:new(potter, unfiredPot, clayTool, "text", "Mine", 0, "score")
eq("score action valid", sa:isValid(), true)
eq("score duration uses Pottery", sa.maxTime, RPIM.duration("text", 4, 5, false))
eq("etch action with clay tool invalid", A:new(potter, unfiredPot, clayTool, "text", "x", 0, "etch"):isValid(),
    false)
local potCond, toolCond = unfiredPot.cond, clayTool.cond
rolls = { 0, 0 }
SandboxVars.RPItemManipulation.ConditionLossChance = 100
eq("score complete", sa:complete(), true)
SandboxVars.RPItemManipulation.ConditionLossChance = nil
eq("scored item never wears", unfiredPot.cond, potCond)
eq("scoring tool never wears", clayTool.cond, toolCond)
eq("score xp to Pottery", xpGiven[#xpGiven] and xpGiven[#xpGiven][1], "Pottery")
eq("score xp amount", xpGiven[#xpGiven] and xpGiven[#xpGiven][2], 5)
eq("scored pot synced", unfiredPot.synced > 0, true)
local sx = A:new(potter, unfiredPot, clayTool, "scratch", key(unfiredPot, 1), 1, "score")
eq("scratch scoring valid", sx:isValid(), true)
eq("scratch scoring complete", sx:complete(), true)
eq("scratched scoring", RPIM.getMarks(unfiredPot)[1].kind, "scratched")
eq("scratched keeps score method", RPIM.getMarks(unfiredPot)[1].method, "score")
eq("old etch action defaults to etch", A:new(potter, firedPot, clayTool, "text", "x", 0).method, "etch")

-- Firing carries markings --------------------------------------------------------------------------
local function list(...)
    local l = ArrayList.new()
    for _, x in ipairs({ ... }) do l:add(x) end
    return l
end
local unfiredBowl = mkItem({ fullType = "Base.ClayBowlUnfired" })
RPIM.addScoring(unfiredBowl, "text", "Grandma")
RPIM.addPainting(unfiredBowl, "image", "a fish", { r = 0.5, g = 0.5, b = 0.8 })
local logs = mkItem({ fullType = "Base.Log" })
local bowl = mkItem({ fullType = "Base.ClayBowl" })
eq("two outputs: no carry", RPIM.carryFiringMarks(list(unfiredBowl, logs), bowl, 2), false)
eq("fired bowl gets markings", RPIM.carryFiringMarks(list(unfiredBowl, logs), bowl, 1), true)
eq("carried count", #RPIM.getMarks(bowl), 2)
eq("carried scoring", RPIM.formatMark(RPIM.getMarks(bowl)[1]), "Tooltip_RPIM_Scoring")
eq("carried paint color", RPIM.getMarks(bowl)[2].color.b, 0.8)
eq("carried color is a copy", RPIM.getMarks(bowl)[2].color ~= RPIM.getMarks(unfiredBowl)[2].color, true)
eq("already marked output untouched", RPIM.carryFiringMarks(list(unfiredBowl), bowl, 1), false)
eq("back to clay: no carry", RPIM.carryFiringMarks(list(unfiredBowl), mkItem({ fullType = "Base.Clay" }), 1), false)
eq("to another unfired: no carry",
    RPIM.carryFiringMarks(list(unfiredBowl), mkItem({ fullType = "Base.ClayJarUnfired" }), 1), false)
local otherUnfired = mkItem({ fullType = "Base.ClayMugUnfired" })
RPIM.addScoring(otherUnfired, "text", "Mug")
eq("two marked unfired inputs: no carry",
    RPIM.carryFiringMarks(list(unfiredBowl, otherUnfired), mkItem({ fullType = "Base.ClayBowl" }), 1), false)
local etchedKnife = mkItem({ fullType = "Base.KitchenKnife" })
RPIM.addEtching(etchedKnife, "text", "Mine")
eq("marked fired input ignored",
    RPIM.carryFiringMarks(list(etchedKnife), mkItem({ fullType = "Base.ClayBowl" }), 1), false)


-- Items the game replaces ---------------------------------------------------------------------------
eq("data key rides vanilla's condition copy", RPIM.DATA_KEY:sub(1, 10), "condition:")
-- What InventoryItem.copyConditionModData does when an item is used up and replaced.
local function vanillaReplace(old, new)
    for k, v in pairs(old:getModData()) do
        if type(k) == "string" and k:sub(1, 10) == "condition:" then new:getModData()[k] = v end
    end
end
local paintCan = mkItem({ fullType = "Base.PaintRed", category = "Paint" })
RPIM.addEtching(paintCan, "text", "Shed")
local emptyCan = mkItem({ fullType = "Base.PaintbucketEmpty", category = "Paint" })
vanillaReplace(paintCan, emptyCan)
eq("empty can keeps etching", (RPIM.getMarks(emptyCan)[1] or {}).text, "Shed")
RPIM.addEtching(emptyCan, "text", "Empty")
eq("writing the new item leaves the old one", #RPIM.getMarks(paintCan), 1)
eq("new item has both", #RPIM.getMarks(emptyCan), 2)

eq("dry type", RPIM.dryType(mkItem({ dry = "Base.BathTowel" })), "Base.BathTowel")
eq("dry type gets module", RPIM.dryType(mkItem({ dry = "DishCloth" })), "Base.DishCloth")
eq("no dry type", RPIM.dryType(mkItem()), nil)

local bag = {}
local wetTowel = mkItem({ fullType = "Base.BathTowelWet", dry = "Base.BathTowel", container = bag })
RPIM.addEmbroidery(wetTowel, "text", "Bob")
local oldTowel = mkItem({ fullType = "Base.BathTowel", container = bag })
local cs = RPIM.newCarryState()
local synced = RPIM.carryScan(cs, { wetTowel, oldTowel })
eq("first scan syncs marked item", #synced == 1 and synced[1] == wetTowel, true)
eq("second scan syncs nothing", #RPIM.carryScan(cs, { wetTowel, oldTowel }), 0)
-- The towel dries: Java removes it and adds a new dry towel to the same container.
wetTowel.container = nil
local dryTowel = mkItem({ fullType = "Base.BathTowel", container = bag })
synced = RPIM.carryScan(cs, { oldTowel, dryTowel })
eq("dried towel gets markings", (RPIM.getMarks(dryTowel)[1] or {}).text, "Bob")
eq("towel already there untouched", #RPIM.getMarks(oldTowel), 0)
eq("dried towel synced", #synced == 1 and synced[1] == dryTowel, true)
eq("dried towel not synced twice", #RPIM.carryScan(cs, { oldTowel, dryTowel }), 0)

-- A wet towel that was moved, not dried, leaves no markings behind.
local cloth = mkItem({ fullType = "Base.DishClothWet", dry = "Base.DishCloth", container = bag })
RPIM.addEmbroidery(cloth, "text", "Kitchen")
RPIM.carryScan(cs, { cloth })
cloth.container = {}
local strayCloth = mkItem({ fullType = "Base.DishCloth", container = bag })
RPIM.carryScan(cs, { strayCloth })
eq("moved wet cloth: no copy", #RPIM.getMarks(strayCloth), 0)
cloth.container, cloth.world = nil, {}
RPIM.carryScan(cs, { cloth })
local floorCloth = mkItem({ fullType = "Base.DishCloth", container = bag })
RPIM.carryScan(cs, { floorCloth })
eq("dropped wet cloth: no copy", #RPIM.getMarks(floorCloth), 0)

-- Two marked towels dry in the same scan: each new towel gets one set.
local w1 = mkItem({ fullType = "Base.BathTowelWet", dry = "Base.BathTowel", container = bag })
local w2 = mkItem({ fullType = "Base.BathTowelWet", dry = "Base.BathTowel", container = bag })
RPIM.addEmbroidery(w1, "text", "One")
RPIM.addEmbroidery(w2, "text", "Two")
local cs2 = RPIM.newCarryState()
RPIM.carryScan(cs2, { w1, w2 })
w1.container, w2.container = nil, nil
local d1 = mkItem({ fullType = "Base.BathTowel", container = bag })
local d2 = mkItem({ fullType = "Base.BathTowel", container = bag })
RPIM.carryScan(cs2, { d1, d2 })
eq("two dried towels each marked", #RPIM.getMarks(d1) == 1 and #RPIM.getMarks(d2) == 1, true)
eq("two dried towels different marks", RPIM.getMarks(d1)[1].text ~= RPIM.getMarks(d2)[1].text, true)
print(fails == 0 and "\nall passed" or ("\n" .. fails .. " failed"))
os.exit(fails == 0 and 0 or 1)
