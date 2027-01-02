-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Offline tests for ItemPersonalization: LuaJIT with stubs for the game API. Run tests/run-tests.ps1.
-- They check the rules, data, and action logic only; in-game behaviour still needs TESTING.md.
local root = arg[1]
package.path = root .. "/shared/?.lua;" .. root .. "/client/?.lua;" .. package.path

-- Stubs ---------------------------------------------------------------------
local client = false
isClient = function() return client end
isDebugEnabled = function() return false end
getText = function(key, a, ...)
    local t = ({
        Tooltip_IPers_EtchedWith = "Etched with %1",
        Tooltip_IPers_ScratchedOut = "A scratched-out etching.",
        Tooltip_IPers_EmbroideredWith = "Embroidered with %1",
        Tooltip_IPers_PaintedWith = "Painted with %1",
        Tooltip_IPers_PaintedOver = "A painted-over marking.",
        Tooltip_IPers_ScratchedOutPainting = "A scratched-out painting.",
    })[key] or key
    if a ~= nil then t = t:gsub("%%1", (tostring(a):gsub("%%", "%%%%"))) end
    return t
end
SandboxVars = { ItemPersonalization = {} }
ItemTag = { SHOW_CONDITION = "ShowCondition", CHARCOAL = "Charcoal", LIMESTONE = "Limestone",
            PILLOW = "Pillow", BURLAP_BAG = "BurlapBag", LARGE_SACK = "LargeSack", WHOLE_TIRE = "WholeTire",
            MISC_ELECTRONIC = "MiscElectronic", USES_BATTERY = "UsesBattery", FLASHLIGHT = "Flashlight",
            START_FIRE = "StartFire", LIGHTER_FLUID = "LighterFluid", IS_FIRE_TINDER = "IsFireTinder",
            IS_FIRE_FUEL = "IsFireFuel", OPTICS = "Optics", MAGNIFIER = "Magnifier", CAMERA = "Camera",
            SHARP_KNIFE = "SharpKnife", AWL = "Awl", SCREWDRIVER = "Screwdriver", DULL_KNIFE = "DullKnife", FILE = "File",
  METALWORKING_PUNCH = "MetalworkingPunch", ANIMAL_BONE = "AnimalBone", ANIMAL_SKULL = "AnimalSkull",
            CARPENTRY_CHISEL = "CarpentryChisel", -- the other chisels "removed" to test the nil-safe lookup
            SEWING_NEEDLE = "SewingNeedle", THREAD = "Thread", HEAVY_THREAD = "HeavyThread",
            SCISSORS = "Scissors", RAZOR = "Razor",
            PAINTBRUSH = "Paintbrush", PAINT = "Paint", CLEAN_STAINS = "CleanStains", CLAY_TOOL = "ClayTool",
            GLASS = "Glass", STONE = "Stone", -- not WHETSTONE, as if it were removed
            AEROSOL = "Aerosol", BLOW_TORCH = "BlowTorch", WELDING_MASK = "WeldingMask",
            LEATHER_CRUDE_TANNED_SMALL = "LeatherCrudeTannedSmall" } -- other LEATHER_ tags "removed"
Perks = { Carving = "Carving", Maintenance = "Maintenance", Tailoring = "Tailoring", Pottery = "Pottery",
          Cooking = "Cooking", MetalWelding = "MetalWelding", Woodwork = "Woodwork", Blacksmith = "Blacksmith",
          Masonry = "Masonry", Glassmaking = "Glassmaking", FlintKnapping = "FlintKnapping", Electricity = "Electricity",
          Farming = "Farming", Butchering = "Butchering" }
string.getName = function(perk) return perk end -- the perks here are only names
Metabolics = { LightDomestic = 1, LightWork = 2 }
Fluid = { Water = "Water", Petrol = "Petrol", Bleach = "Bleach" }
-- As in the game for less than 1 L: whole milliliters.
do -- some of the game's named colors: name, set (0 UI, 1 standard), r, g, b
    local names, infos = {}, {}
    for i, c in ipairs({ { "UI_Background", 0, 0, 0, 0 }, { "Black", 0, 0, 0, 0 }, { "UI_Pink", 0, 0.8, 0.1, 0.1 },
        { "Red", 1, 1, 0, 0 }, { "FireBrick", 1, 0.698, 0.133, 0.133 }, { "MediumBlue", 1, 0, 0, 0.804 },
        { "Chartreuse", 1, 0.498, 1, 0 }, { "LawnGreen", 1, 0.486, 0.988, 0 }, { "Tan", 1, 0.824, 0.706, 0.549 },
        { "LightYellow", 1, 1, 1, 0.878 } }) do
        names[i] = c[1]
        infos[c[1]] = {
            getName = function() return c[1] end,
            getColorSetIndex = function() return c[2] end,
            getR = function() return c[3] end,
            getG = function() return c[4] end,
            getB = function() return c[5] end,
        }
    end
    Colors = {
        GetColorNames = function()
            return { size = function() return #names end, get = function(_, i) return names[i + 1] end }
        end,
        GetColorInfo = function(name) return infos[name] end,
    }
end
FluidUtil = { getAmountFormatted = function(amount) return math.floor(amount * 1000 + 0.5) .. " mL" end }
BloodBodyPartType = { Hand_L = "Hand_L", Hand_R = "Hand_R" }
local halos = {}
HaloTextHelper = { addBadText = function(_, text) halos[#halos + 1] = text end }
local rolls = {}
ZombRandFloat = function(min, max) return table.remove(rolls, 1) or 99.9 end
-- The next results of ZombRand, which has to be called with a whole number. Without any left, nothing is worn.
local wearRolls = {}
ZombRand = function(max)
    assert(max >= 1 and max == math.floor(max), "ZombRand: " .. tostring(max))
    return table.remove(wearRolls, 1) or max - 1
end
local xpGiven = {}
addXp = function(chr, perk, n) xpGiven[#xpGiven + 1] = { perk, n } end
local statsSent = {}
sendItemStats = function(item) statsSent[#statsSent + 1] = item end

ArrayList = { new = function()
    local l = { items = {} }
    function l:add(x) self.items[#self.items + 1] = x end
    function l:size() return #self.items end
    function l:get(i) return self.items[i + 1] end
    function l:contains(x) for _, y in ipairs(self.items) do if y == x then return true end end return false end
    return l
end }

-- The types that parts are asked about (PartList.lua): mkItem's options.
PART_TYPES = {} -- global: this file is near the limit of 200 locals

-- The item scripts, for the light sources: which types lit ones turn into. One without a module, as mods may write it.
getScriptManager = function()
    local list = ArrayList.new()
    local function script(unlit)
        list:add({ getReplaceOnExtinguish = function() return unlit end, getModuleName = function() return "Base" end })
    end
    script("Candle")
    script(nil)
    for _, kind in ipairs({ "", "_Copper", "_Forged", "_Gold", "_Silver" }) do script("Base.Lantern_Hurricane" .. kind) end
    -- What recipes say about their products has its own tests (test_recipe_materials.lua).
    return { getAllItems = function() return list end, getAllCraftRecipes = function() return ArrayList.new() end,
             ---@return any
             getItem = function(_, name)
                 if name == "Base.ClayBowlUnfired" then return {} end
                 return PART_TYPES[name] and { getDisplayName = function() return PART_TYPES[name].name end } or nil
             end }
end

local mkCraftData

-- parts: how much of each fluid, by name. Taking some out takes the same share of each, as in the game.
local ALCOHOL = { Whiskey = 0.4, Perfume = 0.8, RubbingAlcohol = 1, Wine = 0.12 }
local function mkFluid(parts)
    local fc = { parts = parts }
    function fc:getAmount()
        local total = 0
        for _, amount in pairs(self.parts) do total = total + amount end
        return total
    end
    function fc:adjustAmount(newAmount)
        local share = newAmount / self:getAmount()
        for fluid, amount in pairs(self.parts) do self.parts[fluid] = amount * share end
    end
    function fc:contains(fluid) return self.parts[fluid] ~= nil end
    function fc:getProperties()
        local total = 0
        for fluid, amount in pairs(self.parts) do total = total + amount * (ALCOHOL[fluid] or 0) end
        return { getAlcohol = function() return total end }
    end
    return fc
end

local nextId = 1
-- In the game, tags belong to the item's type. So items with other tags get another type, unless opts names one.
local samples = { food = {} } -- one table, since a Lua chunk has room for 200 locals
function samples.typeForTags(tags)
    local names = {}
    for name in pairs(tags or {}) do names[#names + 1] = name end
    table.sort(names)
    return "Base.Thing" .. table.concat(names)
end
-- What vanilla's scripts say about food: FoodType, CustomEatSound, and a tag. Food that isn't here has none of them.
for values, names in pairs({
    ["Meat"] = "Ham Hotdog", ["Sausage"] = "Hotdog_single", ["Beef"] = "BeefJerky MeatPatty MincedMeat", ["Poultry"] = "ChickenNuggets",
    ["Game"] = "Smallbirdmeat", ["Bacon"] = "Bacon BaconRashers", ["Fish"] = "FishFried", ["Fish - FishMeat"] = "FishFillet",
    ["- - FishMeat"] = "Bluegill", ["- EatingDeadAnimal"] = "DeadBird DeadMouse DeadMouseSkinned DeadMousePups",
    ["Fruits EatingFruit"] = "Apple WatermelonSliced WatermelonSmashed Cherry DriedApricots", ["- EatingFruit"] = "BerryBlack",
    ["Vegetables"] = "Carrots Potato Tofu TofuFried Spinach CornSeed CannedCornOpen", ["Mushroom"] = "MushroomGeneric3",
    ["HotPepper"] = "PepperJalapenoDried", ["Greens"] = "Lettuce Kale", ["NoExplicit"] = "Pumpkin PumpkinSmashed ChickenFried",
    ["Herb"] = "Basil",
}) do
    local foodType, sound, tag = values:match("^(%S+) ?(%S*) ?(%S*)$")
    for name in names:gmatch("%S+") do
        samples.food["Base." .. name] = { foodType = foodType ~= "-" and foodType or nil, sound = sound ~= "-" and sound or nil, tag = tag }
    end
end

local function mkItem(opts)
    opts = opts or {}
    local foodData = samples.food[opts.fullType] or {}
    local it = { id = nextId, class = opts.class or "InventoryItem", category = opts.category or "Junk",
                 tags = opts.tags or {}, cond = opts.cond or 10, condMax = opts.condMax or 10,
                 equip = opts.equip, md = nil, synced = 0, name = opts.name or "Thing",
                 fabric = opts.fabric, fullType = opts.fullType or samples.typeForTags(opts.tags), uses = opts.uses or 0,
                 usedSynced = 0, loc = opts.loc or "", fluid = opts.fluid, color = opts.color,
                 dry = opts.dry, clean = opts.clean, container = opts.container, sprite = opts.sprite,
                 wos = opts.wos, dcr = opts.dcr, resilience = opts.resilience or 10, weaponLevel = opts.weaponLevel,
                 sharpness = opts.sharpness, head = opts.head or false,
                 unlit = opts.unlit, customName = opts.customName or false,
                 onBreak = opts.onBreak, canBandage = opts.canBandage or false,
                 rou = opts.rou, rod = opts.rod, weight = opts.weight or 1, metal = opts.metal or false }
    nextId = nextId + 1
    function it:getID() return self.id end
    function it:hasTag(t) return self.tags[t] == true or (t ~= nil and t == foodData.tag) end
    ---@return any
    function it:getFoodType() return opts.foodType or foodData.foodType end
    ---@return any
    function it:getCustomEatSound() return opts.eatSound or foodData.sound end
    function it:hasMetal() return self.metal end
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
    function it:isCooked() return opts.cooked == true end
    function it:isBurnt() return opts.burnt == true end
    function it:getStringItemType() return opts.class == "Food" and "Food" or "Other" end
    ---@return any
    function it:getWeaponHitArmourSound() return opts.hitSound end
    ---@return any
    function it:getBreakSound() return opts.breakSound end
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
    function it:isInPlayerInventory() return not (self.container and self.container.nearby) end
    function it:getWorldItem() return self.world end
    function it:getItemWhenDry() return self.dry end
    function it:getItemAfterCleaning() return self.clean end
    function it:getWorldSprite() return self.sprite end
    function it:getWorldObjectSprite() return self.wos end
    function it:getDoubleClickRecipe() return self.dcr end
    function it:getReplaceOnExtinguish() return self.unlit end
    function it:getReplaceOnUse() return self.rou end
    function it:getReplaceOnDeplete() return self.rod end
    function it:getOnBreak() return self.onBreak end
    function it:isVanilla() return true end -- other mods' items have their own tests (test_detected_parts.lua)
    function it:setWorldItem(object) self.world = object end
    function it:isCanBandage() return self.canBandage end
    function it:getActualWeight() return self.weight end
    function it:getNumberOfPages() return opts.pages or -1 end
    function it:getPageToWrite() return opts.pagesToWrite or 0 end
    function it:getMaxAmmo() return self.maxAmmo or 0 end
    -- typeWeight: the script's weight, where the item's own differs from it.
    function it:getScriptItem()
        local weight = self.typeWeight or self.weight
        return { getActualWeight = function() return weight end, getExistsAsVanilla = function()
            return not opts.modded and self.fullType:match("^Base%.") ~= nil
        end, getLoadedScriptBodies = function()
            local bodies = ArrayList.new()
            bodies:add("pz-vanilla")
            bodies:add(opts.script or ("ConditionMax = " .. self.condMax))
            return bodies
        end }
    end
    function it:getConditionLowerChance() return self.resilience end
    function it:hasSharpness() return self.sharpness ~= nil end
    function it:getSharpness() return self.sharpness or 0 end
    function it:hasHeadCondition() return self.head end
    function it:getMaintenanceMod(_isEquipped, character)
        return character:getPerkLevel("Maintenance") + math.floor((self.weaponLevel or 0) / 2)
    end
    -- Only the condition roll. checks keeps what the mod asked for.
    function it:damageCheck(skill, multiplier, maintenance)
        self.checks = table.concat({ skill, multiplier, tostring(maintenance) }, " ")
        if ZombRand(math.floor(self.resilience * multiplier + skill)) ~= 0 then return false end
        self:setCondition(self.cond - 1)
        return true
    end
    function it:isCustomName() return self.customName end
    function it:setCustomName(customName) self.customName = customName end
    function it:setName(name) self.name = name end
    function it:getModule() return "Base" end
    return it
end
for name, opts in pairs({
    LargeKnife = { metal = true, name = "Large Knife" }, LargeKnifeBlade = { metal = true, name = "Large Knife Blade" },
    SmallHandle = { weight = 0.5, name = "Small Handle" }, LongStick = { weight = 2, name = "Long Stick" },
    Sapling = { weight = 2, name = "Sapling" }, LongHandle = { weight = 2, name = "Large Handle" },
    FireAxeHead = { weight = 2, metal = true, name = "Firefighter Axe Head" }, Plunger = { weight = 0.5, name = "Plunger" },
    HandFork = { metal = true, name = "Hand Fork" }, Buckle = { weight = 0.1, name = "Buckle" }, Bowl2 = { name = "Bowl" },
    LeatherStrips = { weight = 0.2, fabric = "Leather", class = "Clothing", loc = "base:x", name = "Leather Strips" },
    SwordBlade = { weight = 2, metal = true, name = "Sword Blade" },
    Pot = { weight = 1, metal = true, category = "Cooking", name = "Pot" }, Bowl = { weight = 0.5, name = "Bowl" },
    SwordBlade_Broken = { weight = 1.5, metal = true, name = "Broken Sword Blade" },
    Shoulderpad_Football_L = { weight = 2, class = "Clothing", hitSound = "ArmourMeleeHitSportsPadding", name = "Left" },
    Shoulderpad_Football_R = { weight = 2, class = "Clothing", hitSound = "ArmourMeleeHitSportsPadding", name = "Right" },
    Shoulderpad_Football_Spiked_L = { weight = 2, class = "Clothing", hitSound = "ArmourMeleeHitSportsPadding", metal = true, name = "Spiked Left" },
    Shoulderpad_Football_Spiked_R = { weight = 2, class = "Clothing", hitSound = "ArmourMeleeHitSportsPadding", metal = true, name = "Spiked Right" },
}) do
    opts.fullType = "Base." .. name
    PART_TYPES[opts.fullType] = opts
end
---@return any
instanceItem = function(item) return PART_TYPES[item] and mkItem(PART_TYPES[item]) or nil end
getSprite = function(_spriteName) return { getSpriteGrid = function() return nil end } end
instanceof = function(o, cls)
    if cls == "InventoryItem" then return true end
    if cls == "Moveable" and o.class == "Radio" then return true end -- Radio extends Moveable
    return o.class == cls
end

local function mkList(items)
    local list = ArrayList.new()
    list.items = items
    return list
end

local function mkInventory(list)
    local inv = { list = list }
    function inv:getAllEvalRecurse(fn, result)
        for _, it in ipairs(self.list) do if fn(it) then result:add(it) end end
        return result
    end
    function inv:getItems() return mkList(self.list) end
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
    function c:tooDarkToRead() return self.dark == true end
    function c:addDirt(part) self.dirt[#self.dirt + 1] = part end
    return c
end

ISBaseTimedAction = {}
ISBaseTimedAction.__index = ISBaseTimedAction
---@return table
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

require "ItemPersonalization/Core"
require "TimedActions/ItemPersonalizationEtchAction"
require "TimedActions/ItemPersonalizationEmbroiderAction"
require "TimedActions/ItemPersonalizationPaintAction"
require "TimedActions/ItemPersonalizationWeldAction"
local IPers = ItemPersonalization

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
local function key(item, i) return IPers.markKey(IPers.getMarks(item)[i]) end

-- cleanText -------------------------------------------------------------------
eq("clean trims", IPers.cleanText("  hi there  ", 60), "hi there")
eq("clean collapses newlines and tabs", IPers.cleanText("a\n\nb\tc\r\nd", 60), "a b c d")
eq("clean empty -> nil", IPers.cleanText("   \n ", 60), nil)
eq("clean non-string -> nil", IPers.cleanText(nil, 60), nil)
eq("clean truncates", IPers.cleanText("abcdefghij", 5), "abcde")
eq("clean truncate then trim", IPers.cleanText("abcd efgh", 5), "abcd")

-- formatMark --------------------------------------------------------------------
eq("image adds period", IPers.formatMark({ method = "etch", kind = "image", text = "a stylized image of an orchid" }),
    "Etched with a stylized image of an orchid.")
eq("image keeps own period", IPers.formatMark({ method = "etch", kind = "image", text = "Spiffo eating a brain." }),
    "Etched with Spiffo eating a brain.")
eq("image keeps !", IPers.formatMark({ method = "etch", kind = "image", text = "a skull!" }), "Etched with a skull!")
eq("quoted words", IPers.formatMark({ method = "etch", kind = "image", text = 'bold text: "Righteous Fury"' }),
    'Etched with bold text: "Righteous Fury".')
eq("quoted words end the sentence", IPers.formatMark({ method = "etch", kind = "image", text = '"KEEP OUT!"' }),
    'Etched with "KEEP OUT!"')
eq("clean keeps quotes", IPers.cleanText('"Righteous  Fury"', 60), '"Righteous Fury"')
eq("text with % survives", IPers.formatMark({ method = "etch", kind = "image", text = "100% mine" }),
    "Etched with 100% mine.")
eq("scratched etching", IPers.formatMark({ method = "etch", kind = "scratched" }), "A scratched-out etching.")
eq("no method = etching", IPers.formatMark({ kind = "image", text = "x" }), "Etched with x.")
eq("painted image", IPers.formatMark({ method = "paint", kind = "image", text = "a red star" }),
    "Painted with a red star.")
eq("painted over", IPers.formatMark({ method = "paint", kind = "paintedover" }), "A painted-over marking.")
eq("scratched painting", IPers.formatMark({ method = "paint", kind = "scratched" }), "A scratched-out painting.")

-- Etching tools ---------------------------------------------------------------------
local knife = mkItem({ tags = { SharpKnife = true }, cond = 5 })
local knife2 = mkItem({ tags = { SharpKnife = true }, cond = 9 })
local butter = mkItem({ class = "HandWeapon", tags = { DullKnife = true }, cond = 10 })
local brokenAwl = mkItem({ tags = { Awl = true }, cond = 0 })
local masons = mkItem({ tags = { MasonsChisel = true } })
eq("sharp grade", IPers.toolGrade(knife), "sharp")
eq("dull grade", IPers.toolGrade(butter), "dull")
do
    local screwdriver = mkItem({ class = "HandWeapon", tags = { Screwdriver = true }, cond = 10 })
    eq("screwdriver is dull", IPers.toolGrade(screwdriver), "dull")
    eq("screwdriver scores dull", IPers.toolGrade(screwdriver, "score", mkItem({ fullType = "Base.Clay" })), "dull")
    eq("findTool prefers a worn knife over a screwdriver", IPers.findTool(mkList({ screwdriver, knife })), knife)
end
eq("broken -> nil", IPers.toolGrade(brokenAwl), nil)
eq("missing ItemTag constant skipped", IPers.toolGrade(masons), nil)
eq("findTool prefers sharp, then condition",
    IPers.findTool(mkList({ butter, knife, knife2, brokenAwl })), knife2)
eq("findTool falls back to dull", IPers.findTool(mkList({ butter, brokenAwl })), butter)
eq("findTool never picks etched item", IPers.findTool(mkList({ knife }), knife), nil)
eq("findTool none", IPers.findTool(mkList({})), nil)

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
    { "sandbag", mkItem({ category = "Material", fullType = "Base.Sandbag", rod = "Base.EmptySandbag" }), false, true },
    { "empty sack", mkItem({ class = "InventoryContainer", category = "Container", fullType = "Base.EmptySandbag",
                             tags = { BurlapBag = true } }),
      false, true },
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
    eq("etchable: " .. c[1], IPers.isEtchable(c[2]), c[3])
    eq("embroiderable: " .. c[1], IPers.isEmbroiderable(c[2]), c[4])
    eq("paintable: " .. c[1], IPers.isPaintable(c[2]), c[5] or c[3] or c[4])
end

-- Etching data ----------------------------------------------------------------------
local bat = mkItem({ class = "HandWeapon", category = "Weapon" })
eq("no mod data read doesn't create it", (function() IPers.getMarks(bat); return bat:hasModData() end)(), false)
eq("add image", IPers.addEtching(bat, "image", "  an orchid "), true)
eq("stored trimmed", IPers.getMarks(bat)[1].text, "an orchid")
eq("stored with method", IPers.getMarks(bat)[1].method, "etch")
eq("add text", IPers.addEtching(bat, "image", "Bitch Stick"), true)
eq("bad kind refused", IPers.addEtching(bat, "scratched", "x"), false)
eq("empty refused", IPers.addEtching(bat, "image", "  "), false)
eq("add third", IPers.addEtching(bat, "image", "3"), true)
eq("full", IPers.addEtching(bat, "image", "4"), false)
eq("count 3", #IPers.getMarks(bat), 3)
eq("scratch targets 3", #IPers.targets(bat, "scratch"), 3)
eq("scratch 2", IPers.scratchOut(bat, 2, key(bat, 2)), true)
eq("scratch 2 again refused", IPers.scratchOut(bat, 2, ""), false)
eq("scratch out of range refused", IPers.scratchOut(bat, 7, ""), false)
eq("scratched keeps slot", IPers.hasRoom(bat), false)
eq("scratch targets now 2", #IPers.targets(bat, "scratch"), 2)
local lines = IPers.tooltipLines(bat)
eq("tooltip line 1", lines[1].text, "Etched with an orchid.")
eq("tooltip line 1 style", lines[1].style, "etched")
eq("tooltip line 2 scratched", lines[2].style, "scratched")
eq("tooltip line 3", lines[3].text, "Etched with 3.")
SandboxVars.ItemPersonalization.MinimumSlots = 3
eq("sandbox raises limit", IPers.hasRoom(bat), true)
SandboxVars.ItemPersonalization.MinimumSlots = nil

-- Slots by size
local function slotsAt(weight, slots)
    SandboxVars.ItemPersonalization.MinimumSlots = slots
    local n = IPers.maxMarks(mkItem({ weight = weight }))
    SandboxVars.ItemPersonalization.MinimumSlots = nil
    return n
end
for _, c in ipairs({ { 0.05, 1 }, { 0.2, 1 }, { 0.3, 2 }, { 0.29999998, 2 }, { 0.7, 2 }, { 1, 3 }, { 3, 3 }, { 4, 4 },
                     { 40, 4 } }) do
    eq("slots at weight " .. c[1], slotsAt(c[1]), c[2])
end
eq("slots: smallest, minimum 2", slotsAt(0.1, 2), 2)
eq("slots: biggest, minimum 2", slotsAt(9, 2), 5)
eq("slots: biggest, minimum 10", slotsAt(9, 10), 13)
SandboxVars.ItemPersonalization.ScaleSlots = false
eq("slots: scaling off, big", slotsAt(9), 1)
eq("slots: scaling off, minimum 3, small", slotsAt(0.1, 3), 3)
eq("slots: scaling off, minimum 3, big", slotsAt(9, 3), 3)
SandboxVars.ItemPersonalization.ScaleSlots = nil
do
    local fullPot = mkItem({ weight = 6 })
    fullPot.typeWeight = 1
    eq("slots: contents don't count", IPers.maxMarks(fullPot), 3)
    local mug = mkItem({ weight = 0.2 })
    IPers.addEtching(mug, "image", "1")
    eq("slots: mug full after one", IPers.hasRoom(mug), false)
    IPers.addEtching(mug, "image", "2")
    eq("slots: second refused", #IPers.getMarks(mug), 1)
end

SandboxVars.ItemPersonalization.PersonalizationLength = 4
local rock = mkItem()
IPers.addEtching(rock, "image", "abcdefgh")
eq("server truncates to sandbox length", IPers.getMarks(rock)[1].text, "abcd")
SandboxVars.ItemPersonalization.PersonalizationLength = nil
SandboxVars.ItemPersonalization.EnableEtching = false
eq("etching disabled", IPers.addEtching(mkItem(), "image", "x"), false)
eq("scratch disabled", IPers.canRemove(bat, "scratch", 1, ""), nil)
SandboxVars.ItemPersonalization.EnableEtching = nil

-- Cost ----------------------------------------------------------------------------
do
    local maker = mkChar(mkInventory({}), 0, 0)
    local function chances(o, skillLevel)
        local it = mkItem(o)
        return string.format("%.2f %.2f", IPers.itemWearChance(it, maker, skillLevel), IPers.toolWearChance(it, maker, skillLevel))
    end
    eq("wear: 1 in 3 times the resilience", chances({ resilience = 2 }, 0), "16.67 16.67")
    eq("wear: skill adds to the odds", chances({ resilience = 2 }, 4), "10.00 10.00")
    maker.levels.Maintenance = 5
    eq("wear: so does Maintenance", chances({ resilience = 2 }, 5), "6.25 6.25")
    eq("wear: and half the weapon skill", chances({ resilience = 2, weaponLevel = 8 }, 5), "5.00 5.00")
    maker.levels.Maintenance = 0
    eq("wear: a blade with sharpness left", chances({ resilience = 2, sharpness = 0.1 }, 0), "16.67 16.67")
    eq("wear: a blade with none left", chances({ resilience = 2, sharpness = 0 }, 0), "16.67 30.56")
    eq("wear: not if the head takes it", chances({ resilience = 2, sharpness = 0, head = true }, 0), "16.67 16.67")

    -- Condition that the game only fills in doesn't count.
    local function has(o) return IPers.hasCondition(mkItem(o)) end
    eq("condition: none in the script", has({ script = "Weight = 1" }), false)
    eq("condition: a maximum", has({ script = "ConditionMax = 10" }), true)
    eq("condition: only a resilience", has({ script = "ConditionLowerChanceOneIn = 10" }), true)
    eq("condition: shown by the game", has({ script = "Weight = 1", tags = { ShowCondition = true } }), true)
    eq("condition: set outside the script", has({ script = "Weight = 1", condMax = 5 }), true)
    eq("condition: a maximum of 0", has({ script = "ConditionMax = 0", condMax = 0 }), false)
    local scriptless = mkItem()
    function scriptless:getScriptItem() return nil end
    eq("condition: no script", IPers.hasCondition(scriptless), false)
    eq("wear: the game's resilience if the script sets none", chances({}, 0), "3.33 3.33")
    local toolbox = mkItem({ script = "Weight = 1" })
    wearRolls = { 0 }
    eq("wear: not without condition", tostring(IPers.wearItem(toolbox, maker, 0)) .. toolbox.cond, "false10")
    wearRolls = {}
    local chisel = mkItem({ script = "Weight = 1", tags = { CarpentryChisel = true } })
    wearRolls = { 0 }
    eq("wear: but a tool does, as in crafting", tostring(IPers.wearTool(chisel, maker, 0)) .. chisel.cond, "true9")
end
eq("duration text", IPers.duration("image", 10, 0, false), 170)
eq("duration skill", IPers.duration("image", 10, 10, false), 102)
eq("duration dull", IPers.duration("image", 10, 0, true), 255)
eq("duration scratch", IPers.duration("scratch", 0, 0, false), 100)
local worn = mkItem({ cond = 1 })
eq("wear", IPers.wear(worn), true)
eq("wear stops at 0", IPers.wear(worn), false)
eq("no-condition item not worn", IPers.wear(mkItem({ condMax = 0, cond = 0 })), false)

-- Etch action -----------------------------------------------------------------------
local target = mkItem({ class = "HandWeapon", category = "Weapon", cond = 10 })
local tool = mkItem({ tags = { SharpKnife = true }, cond = 10 })
local chr = mkChar(mkInventory({ target, tool }), 0, 0)
local A = ItemPersonalizationEtchAction
local act = A:new(chr, target, tool, "image", "Mine", 0)
eq("action maxTime", act.maxTime, 140)
eq("action valid", act:isValid(), true)
wearRolls = { 0, 1 } -- the item loses condition, the tool doesn't
eq("action complete", act:complete(), true)
eq("etching added", IPers.getMarks(target)[1].text, "Mine")
eq("xp to Carving", xpGiven[1] and xpGiven[1][1] == "Carving" and xpGiven[1][2] == 5, true)
eq("item worn", target.cond, 9)
eq("tool kept", tool.cond, 10)
eq("item synced", target.synced, 1)
eq("tool not synced", tool.synced, 0)

local scratch = A:new(chr, target, tool, "scratch", key(target, 1), 1)
eq("scratch maxTime ignores key length", scratch.maxTime, 100)
wearRolls = { 1, 0 }
eq("scratch valid", scratch:isValid(), true)
eq("scratch complete", scratch:complete(), true)
eq("scratched", IPers.getMarks(target)[1].kind, "scratched")
eq("no xp for scratch", #xpGiven, 1)
eq("tool worn + synced", tool.cond == 9 and tool.synced == 1, true)
eq("item kept", target.cond, 9)
eq("tool checked as in crafting", tool.checks, "0 3 false")
do
    local flimsy = mkItem({ tags = { SharpKnife = true }, condMax = 0, cond = 0 })
    eq("tool without condition not checked", tostring(IPers.wearTool(flimsy, chr, 0)) .. tostring(flimsy.checks), "falsenil")
end
eq("scratch again invalid", A:new(chr, target, tool, "scratch", "", 1):isValid(), false)
eq("nil text defaults to empty", A:new(chr, target, tool, "scratch", nil, 1).text, "")

chr.dark = true
eq("etch in the dark invalid", A:new(chr, target, tool, "image", "x", 0):isValid(), false)
eq("dark says why, once", #halos .. tostring(halos[1]), "1ContextMenu_TooDarkToSee")
chr.dark = false
eq("etch with light again valid", A:new(chr, target, tool, "image", "x", 0):isValid(), true)
eq("no message with light", #halos, 1)

local outsider = mkItem()
eq("item not in inventory invalid", A:new(chr, outsider, tool, "image", "x", 0):isValid(), false)
client = true
eq("client checks by id", A:new(chr, target, tool, "image", "x", 0):isValid(), true)
client = false
local dullTool = mkItem({ class = "HandWeapon", tags = { DullKnife = true } })
local chr2 = mkChar(mkInventory({ target, dullTool }), 0, 0)
eq("dull action slower", A:new(chr2, target, dullTool, "image", "Mine", 0).maxTime, 210)
tool.cond = 0
eq("broken tool invalid", A:new(chr, target, tool, "image", "x", 0):isValid(), false)
eq("broken tool complete refused", A:new(chr, target, tool, "image", "x", 0):complete(), false)

-- Hard and soft on one item -------------------------------------------------------
local helmet = clothing("base:hat", nil, "ProtectiveGear")
eq("etch helmet", IPers.addEtching(helmet, "image", "Unit 7"), true)
eq("embroider helmet strap", IPers.addEmbroidery(helmet, "image", "Bob"), true)
eq("both share the limit", IPers.addPainting(helmet, "image", "x", { r = 1, g = 1, b = 1 }), true)
eq("then full", IPers.addEtching(helmet, "image", "4"), false)
eq("etching and painting are scratchable", #IPers.targets(helmet, "scratch"), 2)
eq("only the embroidery unpicks", #IPers.targets(helmet, "unpick"), 1)
local smith = mkChar(mkInventory({ helmet, knife2 }))
smith.worn[helmet] = true
eq("worn helmet can't be etched", A:new(smith, helmet, knife2, "scratch", key(helmet, 1), 1):isValid(), false)
smith.worn[helmet] = nil
eq("taken off: scratch valid", A:new(smith, helmet, knife2, "scratch", key(helmet, 1), 1):isValid(), true)
eq("etching refused on soft-only shirt", IPers.addEtching(shirt, "image", "x"), false)
eq("embroidery refused on ring", IPers.addEmbroidery(ring, "image", "x"), false)
eq("etching on ring", IPers.addEtching(ring, "image", "Forever"), true)

-- Embroidery: needle and thread ---------------------------------------------------
local needle = mkItem({ tags = { SewingNeedle = true }, condMax = 0, cond = 0 })
local emptySpool = mkItem({ tags = { Thread = true }, uses = 0 })
local spool = mkItem({ tags = { Thread = true }, uses = 2 })
eq("findNeedle", IPers.findNeedle(mkList({ knife, needle })), needle)
eq("needle without condition isn't broken", needle:isBroken(), false)
do
    local red, blue = { 0.8, 0.1, 0.1 }, { 0.1, 0.1, 0.8 }
    local function mk(fullType, o)
        o = o or {}
        o.fullType, o.uses = "Base." .. fullType, o.uses or 1
        o.tags = { Thread = true, HeavyThread = o.heavy }
        return mkItem(o)
    end
    local function names(list)
        local out = {}
        for i, t in ipairs(IPers.findThreads(mkList(list))) do
            out[i] = t:getFullType():sub(6) .. (t.color and t.color[1] or "")
        end
        return table.concat(out, " ")
    end
    local aramid, floss = mk("Thread_Aramid", { heavy = true }), mk("DentalFloss")
    local redSpool, blueSpool = mk("Thread", { color = red }), mk("Thread", { color = blue })
    eq("findThreads: skips empty", #IPers.findThreads(mkList({ emptySpool, spool })), 1)
    eq("findThreads: none", #IPers.findThreads(mkList({ emptySpool })), 0)
    eq("findThreads: plain first, heavy last", names({ aramid, floss, redSpool, blueSpool }),
        "Thread0.8 Thread0.1 DentalFloss Thread_Aramid")
    eq("findThreads: one per type and color", names({ redSpool, mk("Thread", { color = red }), aramid,
        mk("Thread_Aramid", { heavy = true }) }), "Thread0.8 Thread_Aramid")
    eq("findThreads: an empty one doesn't hide a full one", names({ mk("Thread", { color = red, uses = 0 }), redSpool }),
        "Thread0.8")

    local function color(item)
        local c = IPers.threadColor(item)
        return c and table.concat({ c.r, c.g, c.b }, " ")
    end
    eq("threadColor: the spool's own", color(redSpool), "0.8 0.1 0.1")
    eq("threadColor: aramid like its icon", color(aramid), "0.81 0.77 0.5")
    eq("threadColor: its own color wins", color(mk("DentalFloss", { color = blue })), "0.1 0.1 0.8")
    eq("threadColor: none for other mods' uncolored thread", color(mk("ModThread")), nil)
    for _, fullType in ipairs({ "Thread_Aramid", "Thread_Sinew", "DentalFloss", "FishingLine", "PremiumFishingLine" }) do
        eq("threadColor: set and readable: " .. fullType, IPers.needsBackdrop(IPers.threadColor(mk(fullType)))
            or color(mk(fullType)) == nil, false)
    end

    local function colorName(c) return IPers.threadColorName(mk("Thread", { color = c })) end
    eq("threadColorName: in words, UI colors left out", colorName({ 0.7, 0.13, 0.13 }), "Fire Brick")
    eq("threadColorName: one word", colorName({ 1, 0, 0 }), "Red")
    eq("threadColorName: black", colorName({ 0, 0, 0 }), "Black")
    eq("threadColorName: thread spun from flax", colorName({ 0.76, 0.7, 0.5 }), "Ecru")
    eq("threadColorName: rounded by saving", colorName({ 123 / 255, 251 / 255, 0 }) .. colorName({ 126 / 255, 1, 0 }),
        "Lawn GreenChartreuse")
    eq("threadColorName: none without its own color", IPers.threadColorName(aramid), nil)
    eq("findThreads: a new and a saved spool of one color", #IPers.findThreads(mkList({
        mk("Thread", { color = { 1, 1, 0.878 } }), mk("Thread", { color = { 1, 1, 223 / 255 } }) })), 1)

    -- Embroidering stores the thread's color, also when it takes the last use.
    local top = mkItem({ class = "Clothing", loc = "base:shirt", fabric = "Cotton" })
    local pin = mkItem({ tags = { SewingNeedle = true } })
    local function sew(thread)
        ItemPersonalizationEmbroiderAction:new(mkChar(mkInventory({ top, pin, thread }), 0, 0, 0), top, pin, "image",
            "Hi", 0, thread):complete()
        local lines = IPers.tooltipLines(top)
        return lines[#lines]
    end
    eq("embroidery in the thread's color", sew(redSpool).color.r, 0.8)
    eq("embroidery without a color", sew(mk("ModThread")).color, nil)
    eq("dark thread gets the band", sew(mk("Thread", { color = { 0, 0.24, 0.19 } })).backdrop, true)
end
eq("usable thread", IPers.isUsableThread(spool), true)
eq("empty thread unusable", IPers.isUsableThread(emptySpool), false)

-- Embroidery: data ------------------------------------------------------------------
local jacket = clothing("base:jacket", "Denim")
eq("embroider image", IPers.addEmbroidery(jacket, "image", "a red rose"), true)
eq("etching refused on jacket", IPers.addEtching(jacket, "image", "x"), false)
eq("embroidery refused on bat",
    IPers.addEmbroidery(mkItem({ class = "HandWeapon", category = "Weapon" }), "image", "x"), false)
eq("embroider text", IPers.addEmbroidery(jacket, "image", "Property of Bob"), true)
local jl = IPers.tooltipLines(jacket)
eq("embroidered image line", jl[1].text, "Embroidered with a red rose.")
eq("embroidery text line", jl[2].text, "Embroidered with Property of Bob.")
eq("line style embroidered", jl[2].style, "embroidered")
eq("embroidery not scratchable", #IPers.targets(jacket, "scratch"), 0)
eq("etching not unpickable", #IPers.targets(bat, "unpick"), 0)
eq("third embroidery", IPers.addEmbroidery(jacket, "image", "3rd"), true)
eq("embroidery shares limit", IPers.addEmbroidery(jacket, "image", "4th"), false)
local bobKey = key(jacket, 2)
eq("unpick frees slot", IPers.unpick(jacket, 1, key(jacket, 1)) and IPers.hasRoom(jacket), true)
eq("entries shift up", IPers.getMarks(jacket)[1].text, "Property of Bob")
-- A second unpick queued from the old menu (index 2 = "Property of Bob" back then) finds it by key.
eq("stale index matched by key", IPers.findMarkIndex(jacket, "unpick", 2, bobKey), 1)
eq("key gone -> nil", IPers.findMarkIndex(jacket, "unpick", 1, IPers.markKey({ method = "embroider", kind = "image", text = "a red rose",
    material = "cloth" })), nil)
eq("unpick by stale index", IPers.unpick(jacket, 2, bobKey), true)
eq("one left", #IPers.getMarks(jacket), 1)
eq("unpick refuses etching", IPers.unpick(bat, 1, ""), false)
SandboxVars.ItemPersonalization.EnableEmbroidery = false
eq("embroidery disabled", IPers.addEmbroidery(shirt, "image", "x"), false)
eq("unpick disabled", IPers.unpick(jacket, 1, ""), false)
SandboxVars.ItemPersonalization.EnableEmbroidery = nil

-- Embroidery: time ------------------------------------------------------------------
eq("embroidery duration", IPers.embroideryDuration("image", 10, 0), 200)
eq("embroidery duration tailoring", IPers.embroideryDuration("image", 10, 5), 160)
eq("unpick duration", IPers.embroideryDuration("unpick", 0, 0), 80)

-- Embroidery: action ----------------------------------------------------------------
local E = ItemPersonalizationEmbroiderAction
local tee = clothing("base:tshirt", "Cotton")
local thread = mkItem({ tags = { Thread = true }, uses = 1 })
local tailor = mkChar(mkInventory({ tee, needle, thread }), 0, 0, 0)
local xpBefore = #xpGiven
local ea = E:new(tailor, tee, needle, "image", "Bob", 0, thread)
eq("embroider maxTime", ea.maxTime, 165)
eq("embroider valid", ea:isValid(), true)
tailor.dark = true
eq("embroider in the dark invalid", ea:isValid(), false)
tailor.dark = false
tailor.worn[tee] = true
eq("worn item invalid", ea:isValid(), false)
tailor.worn[tee] = nil
eq("embroider complete", ea:complete(), true)
eq("embroidery stored", IPers.getMarks(tee)[1].method, "embroider")
eq("thread used + synced", thread.uses == 0 and thread.usedSynced == 1, true)
eq("tailoring xp", xpGiven[#xpGiven][1] == "Tailoring" and xpGiven[#xpGiven][2] == 5 and #xpGiven == xpBefore + 1, true)
eq("item synced", tee.synced, 1)
eq("no condition loss", tee.cond, 10)
eq("empty thread invalid", E:new(tailor, tee, needle, "image", "x", 0, thread):isValid(), false)
eq("empty thread complete refused", E:new(tailor, tee, needle, "image", "x", 0, thread):complete(), false)
eq("no thread invalid", E:new(tailor, tee, needle, "image", "x", 0, nil):isValid(), false)
local up = E:new(tailor, tee, needle, "unpick", key(tee, 1), 1, nil)
eq("unpick without thread valid", up:isValid(), true)
eq("unpick maxTime", up.maxTime, 80)
eq("unpick complete", up:complete(), true)
eq("unpicked", #IPers.getMarks(tee), 0)
eq("no xp for unpick", #xpGiven, xpBefore + 1)
eq("unpick again invalid", E:new(tailor, tee, needle, "unpick", "", 1, nil):isValid(), false)
eq("needle not in inventory invalid",
    E:new(mkChar(mkInventory({ tee, thread })), tee, needle, "image", "x", 0, thread):isValid(), false)

-- Unpick tools ------------------------------------------------------------------------
local scissors = mkItem({ tags = { Scissors = true } })
local razor = mkItem({ tags = { Razor = true } })
local awl = mkItem({ tags = { Awl = true } })
local sharp = mkItem({ tags = { SharpKnife = true } })
local butterKnife = mkItem({ class = "HandWeapon", tags = { DullKnife = true } })
local brokenScissors = mkItem({ tags = { Scissors = true }, cond = 0 })
for name, t in pairs({ needle = needle, scissors = scissors, razor = razor, awl = awl, knife = sharp }) do
    eq("unpick tool: " .. name, IPers.isUnpickTool(t), true)
end
eq("dull knife can't unpick", IPers.isUnpickTool(butterKnife), false)
eq("broken scissors can't unpick", IPers.isUnpickTool(brokenScissors), false)
eq("only a needle embroiders", IPers.isNeedle(scissors), false)
eq("findUnpickTool prefers needle", IPers.findUnpickTool(mkList({ sharp, scissors, needle }), tee), needle)
eq("findUnpickTool tag order", IPers.findUnpickTool(mkList({ awl, sharp, razor, scissors }), tee), scissors)
eq("findUnpickTool skips broken and dull",
    IPers.findUnpickTool(mkList({ brokenScissors, butterKnife, awl }), tee), awl)
eq("findUnpickTool none", IPers.findUnpickTool(mkList({ butterKnife }), tee), nil)
eq("findUnpickTool never the item itself", IPers.findUnpickTool(mkList({ scissors }), scissors), nil)

local cap = clothing("base:hat", "Cotton")
local spool2 = mkItem({ tags = { Thread = true }, uses = 5 })
local cutter = mkChar(mkInventory({ cap, scissors, spool2, needle }))
eq("embroider with scissors invalid", E:new(cutter, cap, scissors, "image", "x", 0, spool2):isValid(), false)
eq("embroider with scissors refused", E:new(cutter, cap, scissors, "image", "x", 0, spool2):complete(), false)
IPers.addEmbroidery(cap, "image", "Cap")
eq("unpick with scissors valid", E:new(cutter, cap, scissors, "unpick", key(cap, 1), 1, nil):isValid(), true)
eq("unpick with scissors complete", E:new(cutter, cap, scissors, "unpick", key(cap, 1), 1, nil):complete(), true)
eq("unpicked by scissors", #IPers.getMarks(cap), 0)
IPers.addEmbroidery(cap, "image", "Cap")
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
eq("can style", IPers.paintStyle(red), "can")
eq("spray style", IPers.paintStyle(spray), "spray")
eq("marker style", IPers.paintStyle(marker), "marker")
eq("mod paint by tag", IPers.paintStyle(modPaint), "can")
eq("not paint", IPers.paintStyle(knife), nil)
local rc = IPers.paintColor(red)
eq("red color", rc.r == 0.63 and rc.g == 0.1 and rc.b == 0.1, true)
eq("spray without color is black", IPers.paintColor(spray).r, 0.2)
eq("spray takes its own color", IPers.paintColor(greenSpray).g, 0.9)
eq("can ignores item color", IPers.paintColor(mkItem({ fullType = "Base.PaintRed", color = { 0, 1, 0 } })).r, 0.63)
eq("empty can unusable", IPers.isUsablePaint(emptyRed), false)
eq("marker always usable", IPers.isUsablePaint(marker), true)
eq("marker doesn't use up", IPers.paintUsesUp(marker), false)
eq("marker can't cover", IPers.canCoverWith(marker), false)
eq("spray can cover", IPers.canCoverWith(spray), true)
local paints = IPers.findPaints(mkList({ red, emptyRed, mkItem({ fullType = "Base.PaintRed", uses = 1 }), spray,
    greenSpray, marker, knife }))
eq("findPaints: one per type and color, usable only", #paints, 4)
eq("method brush", IPers.paintMethod(red, brush), "brush")
eq("method fingers", IPers.paintMethod(red, nil), "fingers")
eq("method broken brush = fingers",
    IPers.paintMethod(red, mkItem({ tags = { Paintbrush = true }, cond = 0 })), "fingers")
eq("method spray self", IPers.paintMethod(spray, brush), "self")
eq("method marker self", IPers.paintMethod(marker, nil), "self")
eq("paint duration brush", IPers.paintDuration("image", 10, "brush", "can"), 140)
eq("paint duration fingers", IPers.paintDuration("image", 10, "fingers", "can"), 280)
eq("paint duration spray", IPers.paintDuration("image", 10, "self", "spray"), 105)
eq("paint over duration", IPers.paintDuration("paintover", 0, "brush", "can"), 80)
eq("scrub duration", IPers.paintDuration("scrub", 0, nil, nil), 150)

local sponge = mkItem({ tags = { CleanStains = true } })
local bleach = mkItem({ fluid = mkFluid({ Bleach = 1 }) })
local lowPetrol = mkItem({ fluid = mkFluid({ Petrol = 0.2 }) })
local water = mkItem({ fluid = mkFluid({ Water = 1 }) })
local petrol = mkItem({ fluid = mkFluid({ Petrol = 1 }) })
eq("gasoline scrubs", IPers.isGasoline(petrol), true)
eq("a quarter liter is enough", IPers.isGasoline(mkItem({ fluid = mkFluid({ Petrol = 0.25 }) })), true)
eq("gasoline mixed with another fuel scrubs, as in vanilla",
    IPers.isGasoline(mkItem({ fluid = mkFluid({ OtherFuel = 0.9, Petrol = 0.1 }) })), true)
eq("too little gasoline", IPers.isGasoline(lowPetrol), false)
eq("water doesn't scrub", IPers.isGasoline(water), false)
eq("bleach doesn't scrub", IPers.isGasoline(bleach), false)
eq("no container", IPers.isGasoline(knife), false)
eq("findGasoline", IPers.findGasoline(mkList({ bleach, water, lowPetrol, petrol })), petrol)
eq("findGasoline: none", IPers.findGasoline(mkList({ bleach, water, lowPetrol })), nil)
eq("findScrubber", IPers.findScrubber(mkList({ knife, sponge })), sponge)

-- Painting data -----------------------------------------------------------------------
local crate = mkItem({ category = "Container", class = "InventoryContainer" })
eq("paint on hard good", IPers.addPainting(crate, "image", "KEEP OUT", IPers.paintColor(red)), true)
eq("paint needs a color", IPers.addPainting(crate, "image", "x", nil), false)
eq("paint on soft good",
    IPers.addPainting(mkItem({ category = "Raccoon", fullType = "Base.Spiffo" }), "image", "a heart",
    IPers.paintColor(red)), true)
eq("paint refused on food", IPers.addPainting(mkItem({ class = "Food", category = "Food" }), "image", "x",
    IPers.paintColor(red)), false)
local cl = IPers.tooltipLines(crate)[1]
eq("painted line", cl.text, "Painted with KEEP OUT.")
eq("painted style", cl.style, "painted")
eq("painted line in paint color", cl.color and cl.color.r, 0.63)
eq("etched line has no color", IPers.tooltipLines(bat)[1].color, nil)
eq("red line no backdrop", cl.backdrop, false)
local blackPaint = mkItem({ fullType = "Base.PaintBlack", uses = 1 })
for name, p in pairs({ ["black can"] = blackPaint, ["black marker"] = mkItem({ fullType = "Base.MarkerBlack" }),
                       ["plain spray"] = spray }) do
    eq("backdrop: " .. name, IPers.needsBackdrop(IPers.paintColor(p)), true)
end
for _, t in ipairs({ "Base.PaintRed", "Base.PaintBlue", "Base.PaintWhite", "Base.MarkerRed",
                     "Base.MarkerBlue", "Base.PaintGrey" }) do
    eq("no backdrop: " .. t, IPers.needsBackdrop(IPers.paintColor(mkItem({ fullType = t }))), false)
end
eq("no backdrop without color", IPers.needsBackdrop(nil), false)
-- By how bright a color looks, not by its strongest channel. Most are from vanilla's list, which spools and spray cans
-- get theirs from.
for name, c in pairs({ Navy = { 0, 0, 0.502 }, Blue = { 0, 0, 1 }, Maroon = { 0.502, 0, 0 }, Indigo = { 0.294, 0, 0.51 },
    Cola = { 0.235, 0.184, 0.137 }, PaintBrown = { 0.45, 0.23, 0.11 } }) do
    eq("backdrop: " .. name, IPers.needsBackdrop({ r = c[1], g = c[2], b = c[3] }), true)
end
for name, c in pairs({ DarkGreen = { 0, 0.392, 0 }, Brown = { 0.647, 0.165, 0.165 },
    SaddleBrown = { 0.545, 0.271, 0.0745 }, White = { 1, 1, 1 } }) do
    eq("no backdrop: " .. name, IPers.needsBackdrop({ r = c[1], g = c[2], b = c[3] }), false)
end
local dark = mkItem({ category = "Junk" })
IPers.addPainting(dark, "image", "x", IPers.paintColor(blackPaint))
eq("black painted line has backdrop", IPers.tooltipLines(dark)[1].backdrop, true)
IPers.paintOver(dark, 1, key(dark, 1), IPers.paintColor(blackPaint))
eq("black painted-over line has backdrop", IPers.tooltipLines(dark)[1].backdrop, true)
IPers.scratchOut(dark, 1, key(dark, 1))
eq("scratched line no backdrop", IPers.tooltipLines(dark)[1].backdrop, false)
eq("etched line no backdrop", IPers.tooltipLines(bat)[1].backdrop, false)
eq("painting can be painted over", #IPers.targets(crate, "paintover"), 1)
eq("painting can be scrubbed", #IPers.targets(crate, "scrub"), 1)
eq("painting on etchable item can be scratched", #IPers.targets(crate, "scratch"), 1)
local teddy = mkItem({ category = "Raccoon", fullType = "Base.Spiffo" })
IPers.addPainting(teddy, "image", "x", IPers.paintColor(red))
eq("painting on soft-only item can't be scratched", #IPers.targets(teddy, "scratch"), 0)
eq("etching isn't painted over", #IPers.targets(bat, "paintover"), 0)
eq("embroidery isn't scrubbed", #IPers.targets(jacket, "scrub"), 0)
eq("paint over", IPers.paintOver(crate, 1, key(crate, 1), IPers.paintColor(white)), true)
local over = IPers.getMarks(crate)[1]
eq("painted over kind", over.kind, "paintedover")
eq("painted over takes the cover color", over.color.r, 0.92)
eq("painted over keeps slot", #IPers.getMarks(crate), 1)
eq("painted over line", IPers.tooltipLines(crate)[1].text, "A painted-over marking.")
eq("painted over can't be painted over again", #IPers.targets(crate, "paintover"), 0)
eq("painted over can be scrubbed", #IPers.targets(crate, "scrub"), 1)
eq("painted over can be scratched", IPers.scratchOut(crate, 1, key(crate, 1)), true)
eq("scratched painting line", IPers.tooltipLines(crate)[1].text, "A scratched-out painting.")
eq("scratched painting grey (no color)", IPers.tooltipLines(crate)[1].color, nil)
eq("scratched painting can't be scrubbed", #IPers.targets(crate, "scrub"), 0)
SandboxVars.ItemPersonalization.EnablePainting = false
eq("painting disabled", IPers.addPainting(mkItem(), "image", "x", IPers.paintColor(red)), false)
eq("scrub disabled", IPers.canRemove(teddy, "scrub", 1, ""), nil)
SandboxVars.ItemPersonalization.EnablePainting = nil

-- Paint action --------------------------------------------------------------------------
local P = ItemPersonalizationPaintAction
local sign = mkItem({ category = "Junk" })
local painter = mkChar(mkInventory({ sign, red, brush, marker, spray, sponge, petrol }))
local pa = P:new(painter, sign, "image", "KEEP OUT", 0, red, brush)
local xpBeforePaint = #xpGiven
eq("brush paint maxTime", pa.maxTime, 132)
eq("brush paint valid", pa:isValid(), true)
pa:perform()
eq("brush: hands clean", #painter.dirt, 0)
eq("brush paint complete", pa:complete(), true)
eq("paint used + synced", red.uses == 1 and red.usedSynced == 1, true)
eq("painting color stored", IPers.getMarks(sign)[1].color.r, 0.63)
eq("painting xp", #xpGiven == xpBeforePaint + 1 and xpGiven[#xpGiven][1] .. xpGiven[#xpGiven][2], "Woodwork3")
eq("item synced", sign.synced, 1)
eq("no condition loss on paint", sign.cond, 10)
local fa = P:new(painter, sign, "image", "a skull", 0, red, nil)
eq("finger paint slower", fa.maxTime, 2 * (100 + 4 * 7))
eq("finger paint valid", fa:isValid(), true)
fa:perform()
eq("fingers: both hands dirty", #painter.dirt == 2 and painter.dirt[1] == "Hand_L" and painter.dirt[2] == "Hand_R", true)
SandboxVars.ItemPersonalization.CarpentryXp = 0
eq("finger paint complete", fa:complete(), true)
SandboxVars.ItemPersonalization.CarpentryXp = nil
eq("painting xp turned off", #xpGiven, xpBeforePaint + 1)
eq("can now empty", red.uses, 0)
eq("empty can invalid", P:new(painter, sign, "image", "x", 0, red, brush):isValid(), false)
local ma = P:new(painter, sign, "image", "Bob", 0, marker, nil)
eq("marker valid", ma:isValid(), true)
ma:perform()
eq("marker: hands clean", #painter.dirt, 2)
eq("marker complete", ma:complete(), true)
eq("marker not used up", marker.usedSynced, 0)
eq("marker xp", #xpGiven, xpBeforePaint + 2)
eq("sign full", IPers.hasRoom(sign), false)
eq("not a brush rejected", P:new(painter, sign, "paintover", key(sign, 1), 1, spray, knife):isValid(), false)
local po = P:new(painter, sign, "paintover", key(sign, 1), 1, spray, nil)
eq("spray paint over valid", po:isValid(), true)
eq("spray paint over complete", po:complete(), true)
eq("spray used", spray.uses, 2)
eq("marker can't paint over", P:new(painter, sign, "paintover", key(sign, 2), 2, marker, nil):isValid(), false)
local sc = P:new(painter, sign, "scrub", key(sign, 2), 2, petrol, sponge)
eq("scrub valid", sc:isValid(), true)
painter.dark = true
eq("scrub in the dark invalid", sc:isValid(), false)
painter.dark = false
sc:perform()
eq("scrub: hands clean", #painter.dirt, 2)
eq("scrub complete", sc:complete(), true)
eq("scrub frees slot", #IPers.getMarks(sign), 2)
eq("no xp for painting over or scrubbing", #xpGiven, xpBeforePaint + 2)
eq("gasoline used", math.abs(petrol.fluid:getAmount() - 0.75001) < 1e-9, true)
eq("gasoline stats sent", statsSent[#statsSent], petrol)
eq("scrub without scrubber invalid", P:new(painter, sign, "scrub", key(sign, 1), 1, petrol, brush):isValid(), false)
eq("scrub with water invalid", P:new(mkChar(mkInventory({ sign, sponge, water })), sign, "scrub", key(sign, 1), 1,
    water, sponge):isValid(), false)
eq("scrub with bleach invalid", P:new(mkChar(mkInventory({ sign, sponge, bleach })), sign, "scrub", key(sign, 1), 1,
    bleach, sponge):isValid(), false)
painter.worn[sign] = true
eq("worn item can't be painted", P:new(painter, sign, "image", "x", 0, marker, nil):isValid(), false)
painter.worn[sign] = nil

-- Welding ---------------------------------------------------------------------------------------------
;(function()
    local W = ItemPersonalizationWeldAction
    for _, c in ipairs({
        { "metal item", { metal = true }, true }, { "no metal", {}, false },
        { "metal helmet", { class = "Clothing", category = "ProtectiveGear", loc = "base:hat", metal = true }, true },
        { "shirt with metal", { class = "Clothing", loc = "base:tshirt", fabric = "Cotton", metal = true }, false },
        { "canned food", { class = "Food", category = "Food", metal = true }, false },
        { "plastic with metal", { fullType = "Base.LighterDisposable", metal = true }, false },
        { "nails", { fullType = "Base.Nails", metal = true }, false },
        { "electronics", { category = "Electronics", metal = true }, false },
        { "specimen jar", { fullType = "Base.Specimen_Beetles", metal = true }, false },
        { "propane tank", { fullType = "Base.PropaneTank", metal = true }, true },
        { "lighter", { fullType = "Base.Lighter", metal = true, tags = { StartFire = true } }, false },
        { "another mod's lighter", { fullType = "MyMod.Zippo", metal = true, tags = { StartFire = true } }, false },
        { "lighter fluid", { fullType = "Base.LighterFluid", metal = true, tags = { LighterFluid = true } }, false },
        { "tinder", { fullType = "Base.MagnesiumShavings", metal = true, tags = { IsFireTinder = true } }, false },
        { "starter fluid without a tag", { fullType = "Base.BBQStarterFluid", metal = true }, false },
        { "fire fuel", { fullType = "Base.LeafRake", metal = true, tags = { IsFireFuel = true } }, true },
        { "car battery", { fullType = "Base.CarBattery2", metal = true }, false },
        { "car battery charger", { fullType = "Base.CarBatteryCharger", metal = true }, false },
        { "calculator", { fullType = "Base.Calculator", metal = true, category = "Household", tags = { MiscElectronic = true } }, false },
        { "scope", { fullType = "Base.x2Scope", metal = true, tags = { Optics = true } }, false },
        { "wristwatch", { class = "AlarmClockClothing", metal = true, loc = "base:leftwrist" }, false },
        { "ring", { class = "Clothing", metal = true, loc = "base:left_ringfinger" }, true },
        { "wooden knitting needles", { fullType = "Base.KnittingNeedles_Wood", metal = true }, false },
        { "knitting needles", { fullType = "Base.KnittingNeedles", metal = true }, true },
    }) do eq("weldable: " .. c[1], IPers.isWeldable(mkItem(c[2])), c[3]) end
    eq("weldable: nil", IPers.isWeldable(nil), false)
    IPers.NOT_WELDABLE_TYPES["MyMod.Radar"] = true
    local radar = mkItem({ fullType = "MyMod.Radar", metal = true })
    IPers.adminAddMark(radar, "weld", "image", "x")
    eq("weldable: other mod's type", tostring(IPers.isWeldable(radar)) .. tostring(IPers.addWeld(radar, "image", "x")),
        "falsefalse")
    eq("weldable: no removing from a listed type", IPers.unweld(radar, 1, key(radar, 1)), false)
    IPers.NOT_WELDABLE_TYPES["MyMod.Radar"] = nil

    for _, name in ipairs({ "PropaneTank", "BlowTorch", "Oxygen_Tank", "Extinguisher", "Lantern_Propane",
        "Lantern_Hurricane", "Lantern_Hurricane_CopperLit" }) do
        local tank = mkItem({ fullType = "Base." .. name, metal = true, uses = 1 })
        eq("weld risk: filled " .. name, tostring(IPers.weldRisk(tank)) .. tostring(IPers.addWeld(tank, "image", "x")),
            "Filledfalse")
        tank.uses = 0
        eq("weld risk: empty " .. name, tostring(IPers.weldRisk(tank)) .. tostring(IPers.addWeld(tank, "image", "x")),
            "niltrue")
        tank.uses = 1
        eq("weld risk: no removing from filled " .. name, IPers.unweld(tank, 1, key(tank, 1)), false)
    end
    for _, uses in ipairs({ 5, 0 }) do
        local spray = mkItem({ fullType = "Base.InsectRepellent", tags = { Aerosol = true }, metal = true, uses = uses })
        eq("weldable: aerosol, uses " .. uses, tostring(IPers.isWeldable(spray)) .. tostring(IPers.addWeld(spray, "image", "x")),
            "falsefalse")
        IPers.adminAddMark(spray, "weld", "image", "x")
        eq("weldable: no removing from an aerosol, uses " .. uses, IPers.unweld(spray, 1, key(spray, 1)), false)
    end
    for _, c in ipairs({
        { "hairspray", { fullType = "Base.Hairspray2", category = "Appearance", metal = true, tags = { Aerosol = true } } },
        { "insect repellent", { fullType = "Base.InsectRepellent", category = "Camping", metal = true,
          tags = { Aerosol = true } } },
        { "spray paint", { fullType = "Base.SprayPaint", category = "Paint" } },
    }) do
        c[2].weight, c[2].uses = 1, 3
        local can = mkItem(c[2])
        eq("spray cans: etch " .. c[1], IPers.addEtching(can, "image", "x"), true)
        eq("spray cans: paint " .. c[1], IPers.addPainting(can, "image", "x", { r = 1, g = 0, b = 0 }), true)
        eq("spray cans: scratch out " .. c[1], IPers.scratchOut(can, 1, key(can, 1)), true)
        eq("spray cans: no welding " .. c[1], IPers.addWeld(can, "image", "x"), false)
    end
    eq("weld risk: uses don't matter on others", IPers.weldRisk(mkItem({ metal = true, uses = 5 })), nil)
    for _, c in ipairs({ { "gasoline", { Petrol = 0.01 }, "Gasoline" }, { "mixture", { Water = 5, Petrol = 1 }, "Gasoline" },
        { "water", { Water = 5 }, nil }, { "whiskey", { Whiskey = 0.3 }, "Alcohol" },
        { "perfume", { Perfume = 0.1 }, "Alcohol" }, { "rubbing alcohol", { RubbingAlcohol = 1 }, "Alcohol" },
        { "wine", { Wine = 1 }, nil }, { "watered-down whiskey", { Whiskey = 1, Water = 1 }, nil },
        { "whiskey and gasoline", { Whiskey = 1, Petrol = 1 }, "Gasoline" }, { "nothing", {}, nil } }) do
        local can = mkItem({ fullType = "Base.JerryCan", metal = true, fluid = mkFluid(c[2]) })
        eq("weld risk: can with " .. c[1], IPers.weldRisk(can), c[3])
        eq("weld risk: welding a can with " .. c[1], IPers.addWeld(can, "image", "x"), c[3] == nil)
    end

    local plate = mkItem({ metal = true, weight = 1 })
    local torch = mkItem({ tags = { BlowTorch = true }, uses = 3 })
    local rods = mkItem({ fullType = "Base.WeldingRods", uses = 2 })
    local mask = mkItem({ class = "Clothing", tags = { WeldingMask = true } })
    local mask2 = mkItem({ class = "Clothing", tags = { WeldingMask = true } })
    local inv = mkInventory({ plate, torch, rods, mask, mask2 })
    local welder = mkChar(inv)
    eq("weld: finds the torch", IPers.findTorch(inv:getItems()), torch)
    eq("weld: never the welded torch", IPers.findTorch(inv:getItems(), torch), nil)
    eq("weld: finds the rods", IPers.findRods(inv:getItems()), rods)
    eq("weld: never the welded rods", IPers.findRods(inv:getItems(), rods), nil)
    eq("weld: a carried mask will do", IPers.findWeldingMask(welder), mask)
    mask.cond = 0
    eq("weld: not a broken one", IPers.findWeldingMask(welder), mask2)
    mask.cond = 10
    welder.worn[mask2] = true
    eq("weld: the worn mask first", IPers.findWeldingMask(welder), mask2)
    eq("weld: never the welded mask", IPers.findWeldingMask(welder, mask2), mask)

    eq("weld: time", IPers.weldDuration("image", 10, 0) .. " " .. IPers.weldDuration("unweld", 0, 5), "250 120")
    eq("weld: damage chance by level", IPers.weldDamageChance(0) .. " " .. IPers.weldDamageChance(5) .. " "
        .. IPers.weldDamageChance(10), "90 45 0")
    eq("weld: Maintenance lowers the damage chance", IPers.weldDamageChance(0, 5) .. " " .. IPers.weldDamageChance(3, 2)
        .. " " .. IPers.weldDamageChance(5, 5) .. " " .. IPers.weldDamageChance(10, 10), "45 45 0 0")

    local given = #xpGiven
    local add = W:new(welder, plate, torch, rods, "image", "Unit 7", 0)
    eq("weld: valid", add:isValid(), true)
    welder.dark = true
    eq("weld: not in the dark", add:isValid(), false)
    welder.dark = false
    rolls = { 0 }
    eq("weld: complete", add:complete(), true)
    eq("weld: adding does no damage", plate.cond .. #rolls, "101")
    rolls = {}
    eq("weld: 1 torch and 1 rod used", torch.uses .. rods.uses .. torch.usedSynced .. rods.usedSynced, "2111")
    eq("weld: XP", #xpGiven == given + 1 and xpGiven[#xpGiven][1] .. xpGiven[#xpGiven][2], "MetalWelding5")
    eq("weld: synced", plate.synced, 1)
    eq("weld: keeps the maker's level", IPers.getMarks(plate)[1].skill, 0)
    eq("weld: tooltip style", IPers.tooltipLines(plate)[1].style, "welded")
    eq("weld: tooltip text", IPers.tooltipLines(plate)[1].text, "Tooltip_IPers_WeldedWith_Crude")
    for _, action in ipairs({ "scratch", "unpick", "paintover", "scrub" }) do
        eq("weld: not removed by " .. action, IPers.canRemove(plate, action, 1, key(plate, 1)), nil)
    end

    local W2 = W:new(welder, plate, torch, nil, "unweld", key(plate, 1), 1)
    eq("unweld: valid without rods", W2:isValid(), true)
    rolls = { 89 }
    eq("unweld: complete", W2:complete(), true)
    eq("unweld: gone, slot free", #IPers.getMarks(plate), 0)
    eq("unweld: damages the item", plate.cond, 9)
    eq("unweld: 1 torch, no rods, no XP", torch.uses .. rods.uses .. (#xpGiven - given), "111")
    eq("unweld: nothing left to remove", W2:complete(), false)
    eq("unweld: torch not used for nothing", torch.uses, 1)

    IPers.addWeld(plate, "image", "a star")
    welder.levels.MetalWelding = 9
    rolls = { 9.5 }
    W:new(welder, plate, torch, nil, "unweld", key(plate, 1), 1):complete()
    eq("unweld: skill protects the item", plate.cond, 9)
    IPers.addWeld(plate, "image", "a star")
    welder.levels.MetalWelding, welder.levels.Maintenance = 0, 9
    torch.uses = 1
    rolls = { 9.5 }
    W:new(welder, plate, torch, nil, "unweld", key(plate, 1), 1):complete()
    eq("unweld: Maintenance protects the item, too", #IPers.getMarks(plate) .. " " .. plate.cond, "0 9")
    welder.levels.MetalWelding, welder.levels.Maintenance = 9, 0
    eq("weld: empty torch", W:new(welder, plate, torch, rods, "image", "x", 0):isValid(), false)
    torch.uses = 1
    eq("weld: rods needed", W:new(welder, plate, torch, nil, "image", "x", 0):isValid(), false)
    rods.uses = 0
    eq("weld: used-up rods", W:new(welder, plate, torch, rods, "image", "x", 0):isValid(), false)
    rods.uses = 1
    inv.list = { plate, torch, rods }
    local noMask = W:new(welder, plate, torch, rods, "image", "x", 0)
    eq("weld: mask needed", tostring(noMask:isValid()) .. tostring(noMask:complete()), "falsefalse")
    SandboxVars.ItemPersonalization.EnableWelding = false
    eq("weld: turned off", IPers.addWeld(plate, "image", "x"), false)
    SandboxVars.ItemPersonalization.EnableWelding = nil
end)()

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
eq("unlocked diary not locked", IPers.isLockedFor(mkLit(nil), ann), false)
eq("empty lock not locked", IPers.isLockedFor(mkLit(""), ann), false)
eq("own lock not locked", IPers.isLockedFor(mkLit("ann"), ann), false)
eq("other's lock locked", IPers.isLockedFor(mkLit("bob"), ann), true)
eq("written ID card locked", IPers.isLockedFor(mkLit("482913"), ann), true)
eq("no character: locked", IPers.isLockedFor(mkLit("ann"), nil), true)
eq("not literature never locked", IPers.isLockedFor(mkItem(), ann), false)
admin = true
eq("admin not locked", IPers.isLockedFor(mkLit("bob"), ann), false)
admin = false

local function withScript(displayName, fullType)
    local it = mkItem({ fullType = fullType })
    function it:getScriptItem()
        return { getDisplayName = function() return displayName end, getFullName = function() return fullType end }
    end
    return it
end
eq("original name", IPers.originalName(withScript("Baseball Bat", "Base.BaseballBat")), "Baseball Bat")
eq("no display name: full type isn't a name",
    IPers.originalName(withScript("Base.NW_AnnotatedMap", "Base.NW_AnnotatedMap")), nil)
eq("empty display name", IPers.originalName(withScript("", "Base.X")), nil)
local noScript = mkItem()
function noScript:getScriptItem() return nil end
eq("no script item", IPers.originalName(noScript), nil)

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
for _, c in ipairs({
    -- name, item, material, etch, paint
    { "raw clay", rawClay, "clay", false, true },
    { "unfired pot", unfiredPot, "clay", false, true },
    { "fired pot: etch", firedPot, nil, true, true },
    { "bread dough", bread, "dough", false, false },
    { "pie dough (Normal, Food category)", pieDough, "dough", false, false },
    { "doughnut isn't dough", doughnut, nil, false, false },
    { "notebook", notebook, "cardboard", false, true },
    { "map: paper, not scored", map, nil, false, true },
    { "leather jacket", jacket, "leather", false, true },
    { "tanned hide (tag)", hide, "leather", false, true },
    { "missing tag constant: hard good", untagged, nil, true, true },
    { "bat: wood stays etching", mkItem({ class = "HandWeapon", category = "Weapon" }), nil, true, true },
    { "cotton shirt", shirt, nil, false, true },
}) do
    eq("material: " .. c[1], IPers.scoringMaterial(c[2]), c[3])
    eq("etchable: " .. c[1], IPers.isEtchable(c[2]), c[4])
    eq("paintable: " .. c[1], IPers.isPaintable(c[2]), c[5])
end
eq("leather jacket keeps embroidery", IPers.isEmbroiderable(jacket), true)
-- "etch", "score", "etch score", or nil.
local function cutMethod(item)
    local etch, score = IPers.isEtchable(item), IPers.isScorable(item)
    if etch and score then return "etch score" end
    return etch and "etch" or score and "score" or nil
end
eq("cut method etch", cutMethod(firedPot), "etch")
eq("cut method score", cutMethod(unfiredPot), "score")
eq("cut method none", cutMethod(shirt), nil)

-- Materials: what the marking types go by.
local function materialList(item)
    local names = {}
    for name in pairs(IPers.materialsOf(item)) do names[#names + 1] = name end
    table.sort(names)
    return table.concat(names, " ")
end
for _, c in ipairs({
    { "cotton shirt", shirt, "cloth" },
    { "leather jacket", jacket, "cloth leather" },
    { "hide", hide, "leather" },
    { "fired pot", firedPot, "hard" },
    { "notebook", notebook, "cardboard" },
    { "map", map, "paper" },
    { "bread dough", bread, "dough" },
    { "doughnut", doughnut, "" },
    { "crowbar", mkItem({ fullType = "Base.Crowbar", metal = true }), "metal" },
    { "metal helmet", mkItem({ class = "Clothing", category = "ProtectiveGear", loc = "base:hat", metal = true }),
        "cloth metal" },
    { "metal ring", mkItem({ class = "Clothing", category = "Accessory", loc = "base:left_ringfinger", metal = true }),
        "metal" },
    { "tusk", mkItem({ category = "AnimalPart", fullType = "Base.PigTusk" }), "bone" },
    { "flashlight", mkItem({ fullType = "Base.HandTorch", metal = true }), "metal plastic" },
    { "tire with metal", mkItem({ fullType = "Base.NormalTire1", metal = true, tags = { WholeTire = true } }), "rubber" },
    { "leather belt", mkItem({ class = "Clothing", category = "Accessory", fabric = "Leather", loc = "base:belt",
        fullType = "Base.Belt2", metal = true }), "cloth leather metal" },
    { "canned food", mkItem({ class = "Food", category = "Food", metal = true }), "" },
}) do eq("materials: " .. c[1], materialList(c[2]), c[3]) end
eq("a metal part that isn't stated doesn't count", cutMethod(mkItem({ fullType = "Base.LighterDisposable", metal = true })),
    "score")
eq("takes: no item", IPers.takesMarking(nil, "etch"), false)
eq("takes: unknown marking type", IPers.takesMarking(firedPot, "stamp"), false)
do
    local known = {}
    for name in ("metal bone wood stone glass ceramic hard cloth paper film cord " .. table.concat(IPers.SCORABLE, " ")):gmatch("%S+") do known[name] = true end
    for method, rule in pairs(IPers.MARKING_RULES) do
        for _, list in ipairs({ rule.needs, rule.ruledOutBy or {} }) do
            for _, name in ipairs(list) do eq("rule " .. method .. ": material " .. name, known[name], true) end
        end
    end
    for _, name in ipairs(IPers.SCORABLE) do
        eq("scoring skill: " .. name, IPers.SCORING_PERKS[name] ~= nil, true)
        eq("scoring tools: " .. name, IPers.SCORING_TOOL_TAGS[name] ~= nil, true)
    end
end
eq("perk clay", IPers.scoringPerk(unfiredPot), "Pottery")
eq("perk dough", IPers.scoringPerk(bread), "Cooking")
eq("perk cardboard", IPers.scoringPerk(notebook), "Carving")
eq("perk leather", IPers.scoringPerk(jacket), "Tailoring")
eq("perk wax", IPers.scoringPerk(mkItem({ fullType = "Base.Candle" })), "Carving")

-- What an item is etched as, and the skill that trains.
;(function()
    local crafted, electrical = {}, {}
    local oldCrafted, oldElectrical = IPers.craftedMaterial, IPers.isElectricalProduct
    IPers.craftedMaterial = function(fullType) return crafted[fullType] end
    IPers.isElectricalProduct = function(fullType) return electrical[fullType] == true end
    crafted["Base.BaseballBat_Nails"], crafted["Base.GlassPanel"] = "wood", "glass"
    crafted["Base.BoneClub_Spiked"], crafted["Base.ClayBowl"] = "metal", "wood"
    crafted["Base.Awl_Bone"] = "wood"
    for _, c in ipairs({
        { "metal", "Base.Crowbar", "metal", "Blacksmith", { metal = true } },
        { "crafting XP beats metal", "Base.BaseballBat_Nails", "wood", "Carving", { metal = true } },
        { "crafting XP", "Base.GlassPanel", "glass", "Glassmaking" },
        { "bone beats crafting XP", "Base.BoneClub_Spiked", "bone", "Carving", { metal = true } },
        { "glass tag", "Base.GlassTumbler", "glass", "Glassmaking", { tags = { Glass = true } } },
        { "stone tag", "Base.Limestone", "stone", "Masonry", { tags = { Stone = true } } },
        { "fired pottery beats crafting XP", "Base.ClayBowl", "ceramic", "Pottery" },
        { "listed: wood, though it has metal", "Base.SpearKnife", "wood", "Carving", { metal = true } },
        { "listed: stone, though it has metal", "Base.StoneMaul", "stone", "Masonry", { metal = true } },
        { "listed: crucible with iron", "Base.CeramicCrucible_Iron", "ceramic", "Pottery", { metal = true } },
        { "car door", "Base.FrontCarDoor2", "metal", "Blacksmith" },
        { "double car door", "Base.RearCarDoorDouble1", "metal", "Blacksmith" },
        { "trunk lid", "Base.TrunkDoor3", "metal", "Blacksmith" },
        { "trunk", "Base.TrailerTrunk1", "metal", "Blacksmith" },
        { "van seats", "Base.VanSeatsTrunk2", "metal", "Blacksmith" },
        { "paint can", "Base.PaintBlack", "metal", "Blacksmith" },
        { "light paint can", "Base.PaintLightBlue", "metal", "Blacksmith" },
        { "paintbrush", "Base.Paintbrush", "wood", "Carving" },
        { "bomb", "Base.PipeBombSensorV2", "metal", "Blacksmith" },
        { "unknown", "Base.Necklace_Pearl", "hard", "Carving" },
        { "several: the first listed, though metal is first in ETCHABLE", "Base.SpearHandFork", "wood", "Carving" },
        { "several: the first that can be etched", "Base.Glasses_Cosmetic_70s_Gold", "metal", "Blacksmith" },
        { "stone spear: the head", "Base.SpearStone", "stone", "Masonry" },
        { "glass spear: the head", "Base.SpearGlass", "glass", "Glassmaking" },
        { "listed bone beats crafting XP", "Base.Awl_Bone", "bone", "Carving" },
        { "gunpowder jar", "Base.GunPowder", "glass", "Glassmaking" },
    }) do
        local opts = c[5] or {}
        opts.fullType = c[2]
        eq("etched as: " .. c[1], IPers.etchingMaterial(mkItem(opts)), c[3])
        eq("etching skill: " .. c[1], IPers.etchingPerk(mkItem(opts)), c[4])
    end
    for _, name in ipairs(IPers.ETCHABLE) do eq("etching skill: " .. name, Perks[IPers.ETCHING_PERKS[name]] ~= nil, true) end
    local lists = { { IPers.ETCHING_TYPES, 1 }, { IPers.ETCHING_PATTERNS, 2 }, { IPers.ETCHING_TAGS, 2 } }
    local unknown = {}
    for _, list in ipairs(lists) do
        for key, value in pairs(list[1]) do
            local material = list[2] == 2 and value[2] or value
            if not IPers.ETCHING_PERKS[material] then unknown[#unknown + 1] = tostring(key) end
        end
    end
    eq("etching lists: known materials only", table.concat(unknown, " "), "")

    -- The skill is a matter of its own: what the item takes doesn't change.
    local door = mkItem({ fullType = "Base.EngineDoor1", category = "VehicleMaintenance" })
    eq("car door: no weld-marks", IPers.isWeldable(door), false)
    eq("car door: material for the markings", materialList(door), "hard")
    local gadget = mkItem({ fullType = "MyMod.Gadget", metal = true })
    eq("electrical recipe: before", IPers.isWeldable(gadget), true)
    electrical["MyMod.Gadget"] = true
    eq("electrical recipe: no weld-marks", IPers.isWeldable(gadget), false)
    eq("electrical recipe: still etched", IPers.isEtchable(gadget), true)

    -- The action goes by that skill: the XP, the time, and the level kept with the marking.
    local knife = mkItem({ tags = { SharpKnife = true } })
    local pan = mkItem({ fullType = "Base.Pan", category = "Cooking", metal = true })
    local smith = mkChar(mkInventory({ knife, pan }), 10)
    smith.levels.Blacksmith = 5
    local action = ItemPersonalizationEtchAction:new(smith, pan, knife, "image", "0123456789")
    eq("etching metal: time by Blacksmithing", action.maxTime, 136)
    local before = #xpGiven
    eq("etching metal: done", action:complete(), true)
    eq("etching metal: one skill gets XP", #xpGiven, before + 1)
    eq("etching metal: Blacksmithing XP", xpGiven[#xpGiven][1] .. xpGiven[#xpGiven][2], "Blacksmith5")
    eq("etching metal: level kept", IPers.getMarks(pan)[1].skill, 5)
    eq("etching metal: wear by Blacksmithing", knife.checks, "5 3 false")
    eq("scratching metal out: by Blacksmithing too",
        ItemPersonalizationEtchAction:new(smith, pan, knife, "scratch", "", 1).maxTime, 80)
    xpGiven[#xpGiven] = nil
    IPers.craftedMaterial, IPers.isElectricalProduct = oldCrafted, oldElectrical
end)()

-- For other mods. What these calls set can't be taken back, so each test has its own item type or tag.
;(function()
    local printed = {}
    local oldPrint, oldGet, oldLocation = print, ItemTag.get, ResourceLocation
    ResourceLocation = { of = function(id) return id:lower() end } -- the game's are lower case too
    local registered = {}
    for _, name in ipairs({ "plastic", "metal", "cloth", "cardboard", "nowelding", "nomarks", "clay" }) do
        registered["mymod:" .. name] = "Tag_" .. name
    end
    ---@return any
    ItemTag.get = function(id) return registered[id] end
    -- Calls the function with print caught. Returns its result, and what it printed.
    local function call(name, ...)
        printed = {}
        print = function(text) printed[#printed + 1] = tostring(text) end
        ---@type any
        local fn = IPers[name]
        local ok, result = pcall(fn, ...)
        print = oldPrint
        if not ok then return "error " .. tostring(result), "" end
        return result, table.concat(printed, "\n")
    end
    -- What the item takes, by the first letters: etch, score, weld, embroider (m), paint.
    local function takes(item)
        return (IPers.isEtchable(item) and "e" or "") .. (IPers.isScorable(item) and "s" or "")
            .. (IPers.isWeldable(item) and "w" or "") .. (IPers.isEmbroiderable(item) and "m" or "")
            .. (IPers.isPaintable(item) and "p" or "")
    end
    local function good(label, name, ...)
        local result, text = call(name, ...)
        eq(label .. ": accepted", tostring(result) .. text, "true")
    end
    local function bad(label, want, name, ...)
        local result, text = call(name, ...)
        eq(label .. ": refused", result, false)
        eq(label .. ": says why (" .. text .. ")", text:find(want, 1, true) ~= nil, true)
    end

    -- By type.
    local function modItem(name, opts)
        opts = opts or {}
        opts.fullType = "MyMod." .. name
        return mkItem(opts)
    end
    eq("setMaterials: before", takes(modItem("Jug")), "ep")
    good("setMaterials: one", "setMaterials", "MyMod.Jug", "plastic")
    eq("setMaterials: plastic", takes(modItem("Jug")), "sp")
    good("setMaterials: several", "setMaterials", "MyMod.Helmet", "metal", "cloth")
    eq("setMaterials: metal and cloth", takes(modItem("Helmet")), "ewmp")
    good("setMaterials: replaces the mod's guess", "setMaterials", "MyMod.Statue", "hard")
    eq("setMaterials: not metal", takes(modItem("Statue", { metal = true })), "ep")
    good("setMaterials: again", "setMaterials", "MyMod.Statue", "cloth")
    eq("setMaterials: replaces an earlier call", takes(modItem("Statue", { metal = true })), "mp")
    good("setMaterials: food", "setMaterials", "MyMod.Gingerbread", "dough")
    eq("setMaterials: dough isn't painted", takes(modItem("Gingerbread", { class = "Food", category = "Food" })), "s")
    good("setMaterials: electronics", "setMaterials", "MyMod.Scanner", "metal")
    eq("setMaterials: electronics still aren't welded", takes(modItem("Scanner", { category = "Electronics" })), "ep")
    good("setMaterials: film", "setMaterials", "MyMod.BinLiner", "film")
    eq("setMaterials: film is only painted", takes(modItem("BinLiner", { metal = true })), "p")
    eq("setMaterials: film can be scrubbed", IPers.isDelicate(modItem("BinLiner")), false)
    good("setMaterials: film and metal", "setMaterials", "MyMod.BagWithClasp", "film", "metal")
    eq("setMaterials: a metal part is etched and weld-marked", takes(modItem("BagWithClasp")), "ewp")
    good("setMaterials: a bundle", "setMaterials", "MyMod.PipeBundle", "metal")
    eq("setMaterials: bundles still take nothing", takes(modItem("PipeBundle")), "")
    good("setMaterials: paper", "setMaterials", "MyMod.Poster", "paper")
    eq("setMaterials: paper can't be scrubbed", IPers.isDelicate(modItem("Poster")), true)
    eq("setMaterials: paper is only painted", takes(modItem("Poster")), "p")
    good("setMaterials: cardboard", "setMaterials", "MyMod.Crate", "cardboard")
    eq("setMaterials: cardboard is scored", takes(modItem("Crate", { metal = true })), "sp")
    eq("setMaterials: cardboard can't be scrubbed", IPers.isDelicate(modItem("Crate")), true)
    good("setMaterials: cord", "setMaterials", "MyMod.Paracord", "cord")
    eq("setMaterials: cord is only painted", takes(modItem("Paracord")), "p")
    eq("setMaterials: cord can be scrubbed", IPers.isDelicate(modItem("Paracord")), false)
    good("setMaterials: clay", "setMaterials", "MyMod.WaxTablet", "clay")
    eq("setMaterials: trains the material's skill", IPers.scoringPerk(modItem("WaxTablet")), "Pottery")
    IPers.materialsOf(modItem("Jug")).metal = true
    eq("materialsOf: a copy", materialList(modItem("Jug")), "plastic")

    good("setMaterials: plastic and metal", "setMaterials", "MyMod.ReinforcedJug", "plastic", "metal")
    eq("setMaterials: etched, scored, and weld-marked", takes(modItem("ReinforcedJug")), "eswp")
    good("setMaterials: leather and hard", "setMaterials", "MyMod.Sheath", "leather", "hard")
    eq("setMaterials: no metal, no weld-marks", takes(modItem("Sheath", { metal = true })), "esp")

    for name, perk in pairs({ wood = "Carving", stone = "Masonry", glass = "Glassmaking", ceramic = "Pottery" }) do
        local item = modItem("Of" .. name, { metal = true })
        good("setMaterials: " .. name, "setMaterials", "MyMod.Of" .. name, name)
        eq("setMaterials: " .. name .. " is etched and painted", takes(item), "ep")
        eq("setMaterials: " .. name .. " trains its skill", IPers.etchingPerk(item), perk)
    end
    good("setMaterials: wood and metal", "setMaterials", "MyMod.Axe", "wood", "metal")
    eq("setMaterials: a mix trains metal's skill", IPers.etchingPerk(modItem("Axe")), "Blacksmith")
    eq("setMaterials: hard trains Carving", IPers.etchingPerk(modItem("Sheath", { metal = true })), "Carving")

    bad("setMaterials: unknown material", "unknown name mud", "setMaterials", "MyMod.Bad", "mud")
    bad("setMaterials: one of them unknown", "unknown name mud", "setMaterials", "MyMod.Bad", "cloth", "mud")
    bad("setMaterials: nil", "unknown name nil", "setMaterials", "MyMod.Bad", nil)
    bad("setMaterials: nil after another", "unknown name nil", "setMaterials", "MyMod.Bad", "cloth", nil)
    bad("setMaterials: a table", "unknown name table", "setMaterials", "MyMod.Bad", { "cloth" })
    bad("setMaterials: none", "no names given", "setMaterials", "MyMod.Bad")
    -- Several scorable: the first in SCORABLE decides the skill, whatever the order they're named in.
    good("setMaterials: two scorable", "setMaterials", "MyMod.Satchel", "plastic", "leather")
    eq("setMaterials: two scorable, scored once", takes(modItem("Satchel")), "sp")
    eq("setMaterials: two scorable, the first in SCORABLE", IPers.scoringMaterial(modItem("Satchel")), "leather")
    eq("setMaterials: two scorable, its skill", IPers.scoringPerk(modItem("Satchel")), "Tailoring")
    eq("setMaterials: two scorable, scrubbed", IPers.isDelicate(modItem("Satchel")), false)
    good("setMaterials: cardboard and plastic", "setMaterials", "MyMod.Binder", "plastic", "cardboard")
    eq("setMaterials: cardboard with plastic can't be scrubbed", IPers.isDelicate(modItem("Binder")), true)
    good("setMaterials: dough and plastic", "setMaterials", "MyMod.DoughTub", "plastic", "dough")
    eq("setMaterials: dough with plastic isn't painted", takes(modItem("DoughTub")), "s")
    bad("setMaterials: no module", "not a full item type", "setMaterials", "Bad", "cloth")
    bad("setMaterials: no type", "not a full item type", "setMaterials", nil, "cloth")
    eq("setMaterials: refused calls change nothing", takes(modItem("Bad")), "ep")

    good("block: one", "block", "MyMod.Radar", "weld")
    eq("block: weld", takes(modItem("Radar", { metal = true })), "ep")
    good("block: more", "block", "MyMod.Radar", "paint")
    eq("block: adds up", takes(modItem("Radar", { metal = true })), "e")
    good("block: all", "block", "MyMod.Sticker", "all")
    eq("block: all of them", takes(modItem("Sticker", { metal = true })), "")
    good("block: with setMaterials", "block", "MyMod.Helmet", "embroider")
    eq("block: beats setMaterials", takes(modItem("Helmet")), "ewp")
    good("block: score", "block", "MyMod.ReinforcedJug", "score")
    eq("block: score leaves the others", takes(modItem("ReinforcedJug")), "ewp")
    bad("block: none", "no names given", "block", "MyMod.Bad")
    bad("block: nil", "unknown name nil", "block", "MyMod.Bad", nil)
    bad("block: unknown", "unknown name etching. Use: all, etch, score, weld, embroider, paint", "block", "MyMod.Bad",
        "etching")
    bad("block: no module", "not a full item type", "block", "Bad", "weld")
    eq("block: refused calls change nothing", takes(modItem("Bad", { metal = true })), "ewp")

    -- By tag.
    local function tagged(name, ...)
        local tags = {}
        for _, tag in ipairs({ ... }) do tags["Tag_" .. tag] = true end
        return modItem(name, { tags = tags, metal = true })
    end
    for _, name in ipairs({ "plastic", "metal", "cloth", "cardboard", "clay" }) do
        good("setMaterialsByTag: " .. name, "setMaterialsByTag", "MyMod:" .. name, name)
    end
    eq("by tag: plastic", takes(tagged("T1", "plastic")), "sp")
    eq("by tag: several tags add up", takes(tagged("T2", "metal", "cloth")), "ewmp")
    eq("by tag: scorable and metal", takes(tagged("T10", "metal", "plastic")), "eswp")
    eq("by tag: two scorable, the first in SCORABLE", IPers.scoringMaterial(tagged("T3", "plastic", "cardboard")), "cardboard")
    eq("by tag: clay", takes(tagged("T4", "clay")), "sp")
    eq("by tag: the type's materials win", takes(tagged("Jug", "metal", "cloth")), "sp")
    eq("by tag: items without the tag", takes(tagged("T5")), "ewp")
    good("setMaterialsByTag: again", "setMaterialsByTag", "mymod:cloth", "leather", "cloth")
    eq("by tag: replaces an earlier call", takes(tagged("T6", "cloth")), "smp")
    good("blockByTag: weld", "blockByTag", "mymod:nowelding", "weld")
    good("blockByTag: more", "blockByTag", "mymod:nowelding", "paint")
    eq("by tag: blocked", takes(tagged("T7", "nowelding")), "e")
    good("blockByTag: all", "blockByTag", "mymod:nomarks", "all")
    eq("by tag: all blocked", takes(tagged("T8", "nomarks", "metal")), "")

    for _, name in ipairs({ "setMaterialsByTag", "blockByTag" }) do
        local value = name == "blockByTag" and "weld" or "cloth"
        bad(name .. ": not registered", "no such tag", name, "mymod:missing", value)
        bad(name .. ": vanilla's tag", "vanilla's tags can't be used", name, "base:hasmetal", value)
        bad(name .. ": vanilla's tag in capitals", "vanilla's tags can't be used", name, "Base:HasMetal", value)
        bad(name .. ": no namespace", "not a tag id", name, "plastic", value)
        bad(name .. ": empty", "not a tag id", name, "", value)
        bad(name .. ": nothing after the colon", "not a tag id", name, "mymod:", value)
        bad(name .. ": nil", "not a tag id", name, nil, value)
        bad(name .. ": unknown value", "unknown name mud", name, "mymod:plastic", "mud")
    end
    -- In the game, an item whose script names a tag that isn't registered has nil among its tags.
    local broken = modItem("T9", { metal = true })
    broken.hasTag = function(_, tag) return tag == nil end
    eq("by tag: an item with an unregistered tag", takes(broken), "ewp")
    print, ItemTag.get, ResourceLocation = oldPrint, oldGet, oldLocation
end)()

-- Scoring: tools, data, action ------------------------------------------------------------------------
local clayTool = mkItem({ tags = { ClayTool = true }, name = "Clay Tool" })
eq("clay tool can't etch", IPers.toolGrade(clayTool), nil)
eq("clay tool scores unfired clay", IPers.toolGrade(clayTool, "score", unfiredPot), "sharp")
eq("clay tool scores raw clay", IPers.toolGrade(clayTool, "score", rawClay), "sharp")
eq("clay tool scores dough", IPers.toolGrade(clayTool, "score", bread), "sharp")
eq("clay tool scores pie dough", IPers.toolGrade(clayTool, "score", pieDough), "sharp")
eq("clay tool: no target, no scoring", IPers.toolGrade(clayTool, "score"), nil)
for _, c in ipairs({ { "a notebook", notebook }, { "leather clothing", jacket }, { "hide", hide } }) do
    eq("clay tool scores " .. c[1], IPers.toolGrade(clayTool, "score", c[2]), "sharp")
end
for _, c in ipairs({ { "map", map }, { "fired pot", firedPot } }) do
    eq("clay tool doesn't score " .. c[1], IPers.toolGrade(clayTool, "score", c[2]), nil)
end
for _, material in ipairs(IPers.SCORABLE) do
    eq("clay tool scores in " .. material, IPers.toolGrade(clayTool, "score", hide, false, material), "sharp")
    eq("clay tool scratches out in " .. material, IPers.toolGrade(clayTool, "score", hide, true, material), "sharp")
end
eq("clay tool scores other mod's clay type",
    IPers.toolGrade(clayTool, "score", mkItem({ fullType = "MyMod.WaxTablet" })), "sharp")
do
    table.insert(IPers.SCORING_TOOL_TAGS.leather, "RAZOR")
    local razor = mkItem({ tags = { Razor = true } })
    eq("other mod's leather scoring tool", IPers.toolGrade(razor, "score", hide), "sharp")
    eq("other mod's leather scoring tool: not for dough", IPers.toolGrade(razor, "score", bread), nil)
    table.remove(IPers.SCORING_TOOL_TAGS.leather)
end
eq("knife scores", IPers.toolGrade(mkItem({ tags = { SharpKnife = true } }), "score"), "sharp")
eq("knife scores dough", IPers.toolGrade(mkItem({ tags = { SharpKnife = true } }), "score", bread), "sharp")
do
    local plastic = mkItem({ fullType = "Base.PlasticKnife", tags = { DullKnife = true } })
    eq("plastic knife can't etch", IPers.toolGrade(plastic, "etch", firedPot), nil)
    eq("plastic knife can't etch by default", IPers.toolGrade(plastic), nil)
    eq("plastic knife can't scratch out an etching", IPers.toolGrade(plastic, "etch", firedPot, true), nil)
    eq("plastic knife scores", IPers.toolGrade(plastic, "score", bread), "dull")
    eq("plastic knife scratches out a scoring", IPers.toolGrade(plastic, "score", bread, true), "dull")
    local function etches(o) return IPers.toolGrade(mkItem(o), "etch", firedPot) end
    eq("bone dull knife (a weapon) etches", etches({ class = "HandWeapon", tags = { DullKnife = true } }), "dull")
    eq("metal dull knife that's no weapon etches", etches({ metal = true, tags = { DullKnife = true } }), "dull")
    eq("weak screwdriver can't etch", etches({ tags = { Screwdriver = true } }), nil)
    eq("sharp tools aren't checked", etches({ tags = { Awl = true } }), "sharp")
    -- Everything a find... function picks has to pass the menu's filter, whatever its tag.
    local function picks(item)
        local list = mkList({ item })
        local book = mkItem({ fullType = "Base.Book_Prop" })
        local found = IPers.findTool(list, nil, "etch") or IPers.findTool(list, nil, "etch", true)
            or IPers.findTool(list, bread, "score") or IPers.findTool(list, firedPot, "etch")
            or IPers.findTool(list, book, "score", true) or IPers.findNeedle(list) or IPers.findThreads(list)[1]
            or IPers.findUnpickTool(list) or IPers.findPaints(list)[1] or IPers.findBrush(list)
            or IPers.findScrubber(list) or IPers.findGasoline(list) or IPers.findTorch(list) or IPers.findRods(list)
            or IPers.findWeldingMask({ isEquippedClothing = function() return false end }, nil, list)
        return found ~= nil
    end
    local picked, missed = 0, {}
    local function check(name, item)
        if picks(item) then
            picked = picked + 1
            if not IPers.maybeSupply(item) then missed[#missed + 1] = name end
        end
    end
    for name, tag in pairs(ItemTag) do
        check(name, mkItem({ fullType = "Filter." .. name, class = "HandWeapon", tags = { [tag] = true }, uses = 5 }))
    end
    for fullType in pairs(IPers.PAINTS) do check(fullType, mkItem({ fullType = fullType, uses = 5 })) end
    check("rods", mkItem({ fullType = "Base.WeldingRods", uses = 5 }))
    eq("filter: passes all that's ever picked", table.concat(missed, " "), "")
    eq("filter: that's all the tags", picked >= 38, true)
    eq("filter: not a nail", IPers.maybeSupply(mkItem({ fullType = "Base.Nails" })), false)
    local barrel = "Base.Moveable"
    eq("filter: not dry furniture", IPers.maybeSupply(mkItem({ fullType = barrel })), false)
    eq("filter: the same type with a fluid container", IPers.maybeSupply(mkItem({ fullType = barrel, fluid = {} })), true)
    eq("plastic knife never picked to etch", IPers.findTool(mkList({ plastic }), firedPot, "etch"), nil)
    eq("plastic knife picked to score", IPers.findTool(mkList({ plastic }), bread, "score"), plastic)
end
eq("butter knife scores dull", IPers.toolGrade(mkItem({ class = "HandWeapon", tags = { DullKnife = true } }), "score", bread), "dull")
eq("find scoring tool", IPers.findTool(mkList({ clayTool }), unfiredPot, "score"), clayTool)
eq("no etching tool", IPers.findTool(mkList({ clayTool }), firedPot), nil)
eq("find scoring tool for dough", IPers.findTool(mkList({ clayTool }), bread, "score"), clayTool)
eq("find scoring tool for a notebook", IPers.findTool(mkList({ clayTool }), notebook, "score"), clayTool)
eq("find scoring tool for leather", IPers.findTool(mkList({ clayTool }), hide, "score"), clayTool)
do
    local hideKnife = mkItem({ class = "HandWeapon", tags = { DullKnife = true } })
    eq("clay tool (sharp) over dull knife for leather",
        IPers.findTool(mkList({ hideKnife, clayTool }), hide, "score"), clayTool)
    eq("clay tool (sharp) over dull knife for dough",
        IPers.findTool(mkList({ hideKnife, clayTool }), bread, "score"), clayTool)
end

eq("score image", IPers.addScoring(notebook, "image", "a spiral"), true)
eq("score stored with method", IPers.getMarks(notebook)[1].method, "score")
eq("score line", IPers.formatMark(IPers.getMarks(notebook)[1]), "Tooltip_IPers_ScoredWith")
eq("score style", IPers.tooltipLines(notebook)[1].style, "scored")
eq("scratched scoring line", IPers.formatMark({ method = "score", kind = "scratched" }),
    "Tooltip_IPers_ScratchedOutScoring")
eq("can't etch a notebook", IPers.addEtching(notebook, "image", "x"), false)
eq("can't score a bat", IPers.addScoring(mkItem({ class = "HandWeapon", category = "Weapon" }), "image", "x"), false)
eq("scratch targets the scoring", #IPers.targets(notebook, "scratch"), 1)
SandboxVars.ItemPersonalization.EnableScoring = false
eq("scoring disabled", IPers.addScoring(mkItem({ fullType = "Base.Clay" }), "image", "x"), false)
eq("scratching scorings disabled", IPers.canRemove(notebook, "scratch", 1, ""), nil)
SandboxVars.ItemPersonalization.EnableEtching = false
SandboxVars.ItemPersonalization.EnableScoring = nil
eq("etching off doesn't stop scratching scorings", IPers.canRemove(notebook, "scratch", 1, ""), 1)
SandboxVars.ItemPersonalization.EnableEtching = nil

xpGiven = {}
local potter = mkChar(mkInventory({ unfiredPot, clayTool }), 0, 0, 0)
potter.levels.Pottery = 5
local sa = A:new(potter, unfiredPot, clayTool, "image", "Mine", 0, "score")
eq("score action valid", sa:isValid(), true)
eq("score duration uses Pottery", sa.maxTime, IPers.duration("image", 4, 5, false))
eq("etch action with clay tool invalid", A:new(potter, unfiredPot, clayTool, "image", "x", 0, "etch"):isValid(),
    false)
local potCond, toolCond = unfiredPot.cond, clayTool.cond
wearRolls = { 0, 0 }
eq("score complete", sa:complete(), true)
eq("scoring never rolls", #wearRolls, 2)
wearRolls = {}
eq("scored item never wears", unfiredPot.cond, potCond)
eq("scoring tool never wears", clayTool.cond, toolCond)
eq("score xp to Pottery", xpGiven[#xpGiven] and xpGiven[#xpGiven][1], "Pottery")
eq("score xp amount", xpGiven[#xpGiven] and xpGiven[#xpGiven][2], 5)
eq("scored pot synced", unfiredPot.synced > 0, true)
local sx = A:new(potter, unfiredPot, clayTool, "scratch", key(unfiredPot, 1), 1, "score")
eq("scratch scoring valid", sx:isValid(), true)
eq("scratch scoring complete", sx:complete(), true)
eq("scratched scoring", IPers.getMarks(unfiredPot)[1].kind, "scratched")
eq("scratched keeps score method", IPers.getMarks(unfiredPot)[1].method, "score")
eq("old etch action defaults to etch", A:new(potter, firedPot, clayTool, "image", "x", 0).method, "etch")

do -- XP per marking: one sandbox option per skill
    local sv, used = SandboxVars.ItemPersonalization, {}
    local chr = mkChar(mkInventory({}))
    local function given(perk)
        local before = #xpGiven
        IPers.giveXp(chr, perk)
        local last = #xpGiven > before and xpGiven[#xpGiven] or nil
        return last and last[1] .. last[2] or "none"
    end
    for name, option in pairs(IPers.XP_OPTIONS) do
        used[option] = true
        eq("xp: default for " .. name, given(Perks[name]), name .. (name == "Woodwork" and 3 or 5))
        sv[option] = 42
        eq("xp: " .. option .. " sets " .. name, given(Perks[name]), name .. 42)
        for other in pairs(IPers.XP_OPTIONS) do
            if other ~= name then
                eq("xp: " .. option .. " leaves " .. other, given(Perks[other]), other .. (other == "Woodwork" and 3 or 5))
            end
        end
        sv[option] = 0
        eq("xp: " .. option .. " at 0 gives none", given(Perks[name]), "none")
        sv[option] = nil
    end
    for name in pairs(IPers.DEFAULTS) do
        if name:match("Xp$") then eq("xp: " .. name .. " belongs to a skill", used[name], true) end
    end
    for _, perks in ipairs({ IPers.ETCHING_PERKS, IPers.SCORING_PERKS }) do
        for material, name in pairs(perks) do
            eq("xp: option for " .. material, IPers.XP_OPTIONS[name] ~= nil, true)
        end
    end
    eq("xp: no skill, none", given(nil), "none")
end

do -- a marking keeps its maker's level, and its line says how well it was made
    local function line(skill, method)
        return IPers.formatMark({ method = method or "score", kind = "image", text = "x", skill = skill })
    end
    local words = {}
    for level = 0, 10 do words[#words + 1] = line(level):gsub("Tooltip_IPers_ScoredWith_?", "") end
    eq("skill: word per level", table.concat(words, ","), "Crude,Crude,Crude,,,,,Expert,Expert,Expert,Masterful")
    eq("skill: none stored, as before 0.17.0", line(nil), "Tooltip_IPers_ScoredWith")
    eq("skill: a custom marking stays as written", line(10, "custom"), "x")

    local levels = { Carving = 1, Pottery = 7, Tailoring = 4, Woodwork = 10, MetalWelding = 8 }
    local function made(new)
        local xp = #xpGiven
        local item, action = new()
        action.character.levels = levels
        eq("skill: action complete", action:complete(), true)
        eq("skill: the level of the skill that gets the XP", IPers.getMarks(item)[1].skill, levels[xpGiven[xp + 1][1]])
        eq("skill: its XP once", #xpGiven == xp + 1 and xpGiven[#xpGiven][2], xpGiven[#xpGiven][1] == "Woodwork" and 3 or 5)
        return item
    end
    local knife = mkItem({ tags = { SharpKnife = true } })
    local function new(item, ...) return item, mkChar(mkInventory({ item, ... })) end
    made(function()
        local item, maker = new(mkItem({ category = "Tool" }), knife)
        return item, A:new(maker, item, knife, "image", "x", 0)
    end)
    made(function()
        local item, maker = new(mkItem({ fullType = "Base.PotUnfired", category = "Junk" }), knife)
        return item, A:new(maker, item, knife, "image", "x", 0, "score")
    end)
    made(function()
        local spool = mkItem({ tags = { Thread = true }, uses = 1 })
        local pin = mkItem({ tags = { SewingNeedle = true } })
        local item, maker = new(clothing("base:tshirt", "Cotton"), spool, pin)
        return item, ItemPersonalizationEmbroiderAction:new(maker, item, pin, "image", "x", 0, spool)
    end)
    local painted = made(function()
        local item, maker = new(mkItem({ category = "Tool" }), marker)
        return item, ItemPersonalizationPaintAction:new(maker, item, "image", "x", 0, marker, nil)
    end)
    eq("skill: masterful line", IPers.tooltipLines(painted)[1].masterful, true)

    local copy = mkItem({ category = "Tool" })
    IPers.copyMarks(painted, copy)
    eq("skill: carried over", IPers.getMarks(copy)[1].skill, 10)
    IPers.paintOver(painted, 1, "", { r = 1, g = 0, b = 0 })
    eq("skill: painted over, not masterful", IPers.tooltipLines(painted)[1].masterful, false)
    IPers.scratchOut(copy, 1, "")
    eq("skill: scratched out, not masterful", IPers.tooltipLines(copy)[1].masterful, false)
    local byAdmin = mkItem({ category = "Tool" })
    IPers.adminAddMark(byAdmin, "etch", "image", "x")
    eq("skill: none on an admin's marking", IPers.getMarks(byAdmin)[1].skill, nil)
    for i, suffix in ipairs({ "Crude", "Expert", "Masterful" }) do
        eq("skill: an admin's word " .. i, IPers.ADMIN_SKILLS[i][1], suffix)
        IPers.adminAddMark(byAdmin, "score", "image", "x", nil, IPers.ADMIN_SKILLS[i][2])
        local l = IPers.tooltipLines(byAdmin)[i + 1]
        eq("skill: line of an admin's " .. suffix, l.text .. tostring(l.masterful),
            "Tooltip_IPers_ScoredWith_" .. suffix .. tostring(suffix == "Masterful"))
    end
    local color = { r = 1, g = 1, b = 1 }
    IPers.adminAddMark(byAdmin, "custom", "image", "Gold-plated", color, IPers.MASTERFUL_SKILL)
    IPers.adminAddMark(byAdmin, "custom", "image", "Dull", color)
    local lines = IPers.tooltipLines(byAdmin)
    eq("skill: custom with the sheen, without a word", lines[5].text .. tostring(lines[5].masterful), "Gold-platedtrue")
    eq("skill: custom without the sheen", lines[6].text .. tostring(lines[6].masterful), "Dullfalse")
end

do -- sounds: scoring's own one, played again when it ends
    local knife = mkItem({ tags = { SharpKnife = true } })
    local function started(item, kind, method, soundId)
        local maker = mkChar(mkInventory({ item, knife }))
        local played, playing = {}, true
        function maker:playSound(name) played[#played + 1] = name return soundId or #played end
        function maker:getEmitter() return { isPlaying = function(_, id) return playing end } end
        function maker:stopOrTriggerSound(id) played[#played + 1] = "stop" .. id end
        function item:setJobType(text) end
        function item:setJobDelta(delta) end
        local action = A:new(maker, item, knife, kind, "x", 1, method)
        function action:setActionAnim(anim) end
        function action:setOverrideHandModels(primary, secondary) end
        function action:getJobDelta() return 0 end
        action:start()
        action:update()
        return action, played, function(value) playing = value end
    end
    local oldMetabolics = Metabolics
    Metabolics = { LightDomestic = 1 }

    local pot = mkItem({ fullType = "Base.PotUnfired", category = "Junk" })
    local action, played, setPlaying = started(pot, "image", "score")
    eq("sound: scoring", table.concat(played, " "), "ShaveRazor")
    setPlaying(false)
    action:update()
    setPlaying(true)
    action:update()
    eq("sound: scoring's plays again once it ends", table.concat(played, " "), "ShaveRazor ShaveRazor")
    action:stopSound()
    eq("sound: stops the one that plays now", played[#played], "stop2")
    setPlaying(false)
    action:update()
    eq("sound: not again after it's stopped", #played, 3)

    local _, scratching = started(pot, "scratch", "score")
    eq("sound: scratching a scoring out", scratching[1], "ShaveRazor")

    local failed, tries, setFailed = started(pot, "image", "score", 0)
    setFailed(false)
    failed:update()
    eq("sound: no retry if it can't be played", #tries, 1)

    local etching, etchSounds, setEtching = started(mkItem({ category = "Tool" }), "image", "etch")
    setEtching(false)
    etching:update()
    eq("sound: etching keeps its own, once", table.concat(etchSounds, " "), "CraftWeaponSpearWood")
    Metabolics = oldMetabolics
end

do -- the clay tool scores every scorable material
    local baker = mkChar(mkInventory({ bread, clayTool }), 0, 0, 0)
    eq("score dough with clay tool valid", A:new(baker, bread, clayTool, "image", "x", 0, "score"):isValid(), true)
    local tanner = mkChar(mkInventory({ hide, clayTool }), 0, 0, 0)
    local hideMarks = #IPers.getMarks(hide)
    local ta = A:new(tanner, hide, clayTool, "image", "x", 0, "score")
    eq("score leather with clay tool valid", ta:isValid(), true)
    eq("score leather with clay tool: complete", ta:complete(), true)
    eq("leather scored by clay tool", #IPers.getMarks(hide), hideMarks + 1)
    IPers.adminRemoveMark(hide, hideMarks + 1, key(hide, hideMarks + 1))
    local clerkKnife = mkItem({ tags = { SharpKnife = true } })
    local clerk = mkChar(mkInventory({ notebook, clayTool, clerkKnife }), 0, 0, 0)
    eq("scratch paper scoring with clay tool valid",
        A:new(clerk, notebook, clayTool, "scratch", key(notebook, 1), 1, "score"):isValid(), true)
    eq("scratch paper scoring with knife valid",
        A:new(clerk, notebook, clerkKnife, "scratch", key(notebook, 1), 1, "score"):isValid(), true)
end

do -- plastic, rubber, and bone
    local function it(fullType, opts)
        opts = opts or {}
        opts.fullType = "Base." .. fullType
        return mkItem(opts)
    end
    local function wearable(fullType, loc)
        return it(fullType, { class = "Clothing", category = "ProtectiveGear", loc = loc,
                              hitSound = fullType:match("^Hat_HardHat") and "ArmourMeleeHitSportsPadding" })
    end
    for _, c in ipairs({
        { it("Bleach", { category = "Household" }), "plastic" }, { it("PetrolCan"), "plastic" },
        { it("HalloweenCandyBucket", { class = "InventoryContainer" }), "plastic" }, { it("Tacklebox"), "plastic" },
        { it("WalkieTalkieMakeShift"), "plastic" }, { wearable("Hat_HardHat_Miner", "base:hat"), "plastic" },
        { wearable("Hat_HardHat", "base:hat"), "plastic" }, { wearable("Shoes_Wellies", "base:shoes"), "rubber" },
        { it("Rubberducky"), "rubber" }, { it("NormalTire2", { tags = { WholeTire = true } }), "rubber" },
    }) do
        local name = c[1]:getFullType()
        eq(name .. ": material", IPers.scoringMaterial(c[1]), c[2])
        eq(name .. ": not etchable", IPers.isEtchable(c[1]), false)
        eq(name .. ": paintable", IPers.isPaintable(c[1]), true)
        eq(name .. ": trains Carving", IPers.scoringPerk(c[1]), "Carving")
        eq(name .. ": paint can be scrubbed off", IPers.isDelicate(c[1]), false)
    end
    eq("hard hat keeps embroidery", IPers.isEmbroiderable(wearable("Hat_HardHat", "base:hat")), true)
    for _, name in ipairs({ "Bucket", "PaintbucketEmpty", "JerryCan", "TireIron", "TirePump", "Hat_MetalHelmet" }) do
        eq(name .. " is etched", cutMethod(it(name)), "etch")
    end
    eq("clay tool scores plastic", IPers.toolGrade(mkItem({ tags = { ClayTool = true } }), "score", it("Bleach")), "sharp")

    for _, c in ipairs({ { "LargeAnimalBone", { AnimalBone = true } }, { "Cow_Skull", { AnimalSkull = true } },
                         { "PigTusk" }, { "JawboneBovide" }, { "LargeBoneClub" } }) do
        local bone = it(c[1], { category = "AnimalPart", tags = c[2] })
        eq(c[1] .. " is etched", cutMethod(bone), "etch")
        eq(c[1] .. " is paintable", IPers.isPaintable(bone), true)
    end
    for _, name in ipairs({ "Cow_Head_Angus", "Animal_Brain", "ChickenFeather", "HerbivoreTeeth", "SmallAnimalBone" }) do
        eq(name .. " can't be cut", cutMethod(it(name, { category = "AnimalPart" })), nil)
    end
    eq("skull on a wall is placeable", cutMethod(it("Cow_Skull_Wall", { category = "Furniture",
        wos = "constructedobjects_signs_01_56", tags = { AnimalSkull = true } })), nil)

    eq("metalworking punch is sharp", IPers.toolGrade(mkItem({ tags = { MetalworkingPunch = true } })), "sharp")
    eq("ice pick is an awl", IPers.toolGrade(it("IcePick", { tags = { Awl = true } })), "sharp")
    eq("flint flake scores", IPers.toolGrade(it("SharpedStone", { tags = { SharpKnife = true } }), "score", it("Bleach")),
        "sharp")
end

do -- radios and TVs keep their name and markings through placing and picking up
    package.preload["Moveables/ISMoveableSpriteProps"] = function() end
    local oldGetText, oldGetSprite = getText, getSprite
    local naming = "%2 (%1)"
    getText = function(key, ...)
        local a, b = ...
        if key == "Tooltip_activated" then return "On" end
        if key ~= "IGUI_ClothingNaming" then return oldGetText(key, ...) end
        return (naming:gsub("%%(%d)", { ["1"] = a, ["2"] = b }))
    end
    local grid
    getSprite = function(_spriteName) return { getSpriteGrid = function() return grid end } end
    local made
    local placedObject
    ISMoveableSpriteProps = {
        placeMoveableInternal = function(_, _character, _square, _item, _spriteName)
            placedObject = mkItem() -- the world object gets the item's mod data
            for k, v in pairs(_item:getModData()) do placedObject:getModData()[k] = v end
            return placedObject
        end,
        instanceItem = function(_, _spriteNameOverride) return made end,
        pickUpMoveableInternal = function(self, _character, _square, _object, _sprInstance, _spriteName, _createItem,
                                          _rotating)
            return self:instanceItem(_spriteName)
        end,
    }
    require "ItemPersonalization/Radios"
    local props = ISMoveableSpriteProps
    -- As Moveable.getName and getDisplayName do, both add "(On)" while it's on.
    local function radio(name, on)
        local it = mkItem({ fullType = "Base." .. name, class = "Radio", category = "Communications",
                            sprite = "s_" .. name, wos = "s_" .. name, name = "Default" })
        it.on = on
        function it:getDisplayName()
            return self.on and getText("IGUI_ClothingNaming", getText("Tooltip_activated"), self.name) or self.name
        end
        it.getName = it.getDisplayName
        return it
    end
    local function pickUp(object, item)
        made = item
        return props:pickUpMoveableInternal(nil, nil, object, nil, "s", true)
    end

    for _, name in ipairs({ "WalkieTalkie4", "RadioRed", "HamRadio1", "TvBlack", "TvAntique" }) do
        local it = radio(name, true)
        IPers.giveMarks(it, { { method = "score", kind = "image", text = "Unit 7" } })
        IPers.setCustomName(it, "Amy's Set")
        local object = props:placeMoveableInternal(nil, nil, it, "s")
        local back = pickUp(object, radio(name, true))
        eq(name .. ": marking back", IPers.getMarks(back)[1].text, "Unit 7")
        eq(name .. ": a copy", IPers.getMarks(back)[1] ~= IPers.getMarks(it)[1], true)
        eq(name .. ": name back, without (On)", back.name, "Amy's Set")
        eq(name .. ": custom name", back.customName, true)
        eq(name .. ": no name left in mod data", back:getModData()[IPers.NAME_KEY], nil)
        eq(name .. ": twice", pickUp(props:placeMoveableInternal(nil, nil, back, "s"), radio(name)).name, "Amy's Set")
    end

    local plain = pickUp(props:placeMoveableInternal(nil, nil, radio("RadioRed"), "s"), radio("RadioRed"))
    eq("unmarked radio: nothing", #IPers.getMarks(plain), 0)
    eq("unnamed radio: default name", plain.name .. tostring(plain.customName), "Defaultfalse")
    local renamed = radio("RadioRed")
    renamed:getModData()[IPers.NAME_KEY] = { base = "Old", shown = "Old" }
    eq("name restored since: old one doesn't come back",
        pickUp(props:placeMoveableInternal(nil, nil, renamed, "s"), radio("RadioRed")).customName, false)

    local named = radio("RadioRed")
    IPers.setCustomName(named, "Mine")
    local object = props:placeMoveableInternal(nil, nil, named, "s")
    made = radio("RadioRed")
    props:instanceItem("s")
    eq("not picking up: nothing", made.customName, false)
    eq("furniture: nothing", pickUp(object, mkItem({ fullType = "Moveables.chair_0", class = "Moveable",
                                                    sprite = "chair_0" })).customName, false)
    eq("nothing made: no error", pickUp(object, nil), nil)
    local chair = mkItem({ class = "Moveable", sprite = "chair_0", name = "X", customName = true })
    props:placeMoveableInternal(nil, nil, chair, "s")
    eq("furniture: no name held", chair:getModData()[IPers.NAME_KEY], nil)
    eq("placing nothing special: no error", pcall(function()
        props:placeMoveableInternal(nil, nil, mkItem(), "s")
    end), true)

    -- What radios take.
    for name, method in pairs({ RadioRed = "score", RadioBlack = "score", RadioMakeShift = "score", TvBlack = "score",
                                TvWideScreen = "score", WalkieTalkie1 = "score", HamRadio1 = "etch", HamRadio2 = "etch",
                                HamRadioMakeShift = "etch", TvAntique = "etch" }) do
        eq("cut method: " .. name, cutMethod(radio(name)), method)
        eq("paintable: " .. name, IPers.isPaintable(radio(name)), true)
        eq("renamable: " .. name, IPers.isRenamable(radio(name)), true)
    end
    grid = {}
    eq("TV of several tiles: no rename", IPers.isRenamable(radio("TvBlack")), false)
    eq("TV of several tiles: no marking", IPers.isUnmarkable(radio("TvBlack")), true)
    grid = nil

    -- The Rename box leaves out what the game adds.
    local cd = radio("CDplayer", true)
    cd.sprite, cd.wos = nil, nil
    eq("rename box: on", IPers.nameToEdit(cd), "Default")
    IPers.setCustomName(cd, "Tunes (On)")
    eq("typed (On) isn't kept", cd.name, "Tunes")
    eq("rename box: named and on", IPers.nameToEdit(cd), "Tunes")
    cd.on = false
    eq("rename box: named and off", IPers.nameToEdit(cd), "Tunes")
    cd.on, naming = true, "(%1) %2"
    eq("rename box: (On) in front", IPers.nameToEdit(cd), "Tunes")
    naming = "%2(%1)"
    eq("rename box: (On) without a space", IPers.nameToEdit(cd), "Tunes")
    naming = "%2 (%1)"
    local torch = mkItem({ fullType = "Base.HandTorch", name = "Flashlight" })
    function torch:getName() return self.name .. " (On)" end
    eq("rename box: flashlight on", IPers.nameToEdit(torch), "Flashlight")
    IPers.setCustomName(torch, "Beam (On)")
    eq("only radios lose a typed (On)", torch.name, "Beam (On)")
    getText, getSprite = oldGetText, oldGetSprite
end

do -- clothing without a FabricType that isn't hard
    -- What it takes, by the first letters: etch, score, weld, embroider (m), paint.
    local function takes(fullType, loc, opts)
        opts = opts or {}
        opts.class, opts.category, opts.loc, opts.fullType = "Clothing", "Accessory", loc, "Base." .. fullType
        local item = mkItem(opts)
        return (IPers.isEtchable(item) and "e" or "") .. (IPers.isScorable(item) and "s" or "")
            .. (IPers.isWeldable(item) and "w" or "") .. (IPers.isEmbroiderable(item) and "m" or "")
            .. (IPers.isPaintable(item) and "p" or "")
    end
    -- sound: what the armor's hit sound ends in.
    local function all(want, loc, names, sound)
        for name in names:gmatch("%S+") do
            eq("clothing: " .. name .. " takes " .. want,
                takes(name, loc, { hitSound = sound and "ArmourMeleeHit" .. sound }), want)
        end
    end
    -- Soft: no etching.
    all("mp", "base:hat", "Hat_BaseballCap Hat_BaseballCap_Reverse Hat_BonnieHat_CamoGreen Hat_Beret Hat_BeretArmy "
        .. "Hat_Beany Hat_Cowboy Hat_Cowboy_Black Hat_Cowboy_White Hat_Fedora_Delmonte Hat_Stovepipe_UncleSam "
        .. "Hat_VisorRed Hat_Visor_WhiteTINT Hat_PeakedCapYacht Hat_Police Hat_Spiffo Hat_SantaHatGreen Animal_BowtieRed")
    all("mp", "base:fullhat", "Hat_ShemaghFull Hat_ShemaghFace_Burlap Hat_HeadSack_Tarp")
    all("mp", "base:mask", "Hat_BalaclavaFull Hat_SurgicalMask")
    all("mp", "base:hands", "Gloves_FingerlessGloves Gloves_BoxingRed")
    all("mp", "base:shoes", "Shoes_Slippers Shoes_Twine")
    all("mp", "base:torsoextravest", "Vest_HighViz Vest_Hunting_Orange")
    all("mp", "base:torsoextra", "Apron_Tarp")
    all("mp", "base:lefteye", "Glasses_Eyepatch_Left")
    all("mp", "base:righteye", "Glasses_Eyepatch_Right")
    -- Leather and hide: scored.
    all("smp", "base:hat", "Hat_HideHat Hat_Cowboy_CowHide Hat_Cowboy_Angus Hat_LeatherStripTied")
    all("smp", "base:hands", "Gloves_FingerlessLeatherGloves Gloves_FingerlessLeatherGloves_Brown")
    all("smp", "base:shoes", "Shoes_HideBoots")
    all("smp", "base:gorget", "Gorget_LeatherWrap")
    all("smp", "base:gorget", "Gorget_Leather", "Leather")
    -- Paper, and foil: not cut.
    all("mp", "base:hat", "Hat_NewspaperHat Hat_PartyHat_Stars Hat_TinFoilHat")
    local foil = mkItem({ fullType = "Base.Aluminum", category = "Material", metal = true })
    eq("foil is paper, and not cut", materialList(foil) .. " " .. tostring(cutMethod(foil)), "paper nil")
    eq("foil isn't weld-marked", IPers.isWeldable(foil), false)
    -- Hard parts: etched as before.
    all("emp", "base:hat", "Hat_DeerHeadress")
    all("emp", "base:hands", "Gloves_BoneGloves", "Bone")
    all("emp", "base:shinplateright", "GreaveBone_Right", "Bone")
    all("emp", "base:shinplateright", "GreaveWood_Right", "Wood")
    all("ewmp", "base:shinplateright", "ShinKneeGuard_R_Metal", "Metal")
    all("ep", "base:eyes", "Glasses_Aviators Glasses_MonocleLeft")
    all("esp", "base:eyes", "Glasses_Normal Glasses_OldWeldingGoggles Glasses_Cosmetic_70s_Gold")
    all("smp", "base:hat", "Hat_Cowboy_Plastic Hat_BaseballHelmet_KY")
    -- Plastic and rubber: scored.
    all("smp", "base:hands", "Gloves_IceHockeyGloves Gloves_IceHockeyGloves_Blue", "SportsPadding")
    all("smp", "base:hat", "Hat_Army Hat_ArmyDesertNew Hat_SWAT Hat_Fireman Hat_SPHhelmet Hat_EarMuff_Protectors Hat_JockeyHelmet03 Hat_RidingHelmet Hat_JokeArrow")
    all("smp", "base:maskfull", "WeldingMask Hat_HalloweenMaskWitch Hat_NBCmask_nofilter Hat_ImprovisedGasMask")
    all("smp", "base:kneeleft", "Kneepad_Left Kneepad_Left_TINT ElbowPad_Right_Military ShinKneeGuard_L_Baseball "
        .. "ThighProtective_L", "SportsPadding")
    all("smp", "base:calf_left", "Shinpad_HockeyGoalie_L_Blue")
    all("smp", "base:sportshoulderpad", "Shoulderpad_Football_L Shoulderpads_FootballOnTop Shoulderpads_IceHockeyOnTop",
        "SportsPadding")
    all("smp", "base:torsoextravestbullet", "Vest_CatcherVest_Red")
    all("sp", "base:eyes", "Glasses Glasses_Shooting Glasses_Cosmetic_Normal Glasses_SkiGoggles Glasses_Groucho Glasses_3dGlasses")
    -- Leather shoes, holsters, and armor.
    all("smp", "base:shoes", "Shoes_ArmyBoots Shoes_Fancy Shoes_TrainerTINT Shoes_CowboyBoots_Brown Shoes_CowboyBoots")
    all("smp", "base:beltextra", "HolsterSimple HolsterSimple_Black HolsterAnkle")
    all("esmp", "base:beltextra", "HolsterDouble Holster_Hide") -- the buckle is etched
    all("smp", "base:codpiece", "Codpiece_Leather Vambrace_Leather_Left", "Leather")
    all("smp", "base:codpiece", "Kneepad_Left_Leather ElbowPad_Right_Leather", "SportsPadding")
    for name, sound in pairs({ Kneepad_Left_Leather = "SportsPadding", Vambrace_Leather_Left = "Leather" }) do
        eq(name .. " is leather, not plastic", IPers.scoringMaterial(mkItem({ class = "Clothing", loc = "base:kneeleft",
            fullType = "Base." .. name, hitSound = "ArmourMeleeHit" .. sound })), "leather")
    end
    -- Armor from magazines: cardboard.
    all("smp", "base:cuirass", "Cuirass_Magazine GreaveMagazine_Left ThighMagazine_R VambraceMagazine_Left", "Magazine")
    -- Fabric, also bulletproof vests and the armor made from them, and friendship bracelets, where jewelry is worn.
    all("mp", "base:torsoextravestbullet", "GreaveBodyArmour_Left ThighBodyArmour_R_SWAT "
        .. "Vambrace_BodyArmour_Left_Army", "Kevlar")
    eq("clothing: a vest that only breaks like Kevlar", takes("Vest_BulletPolice", "base:torsoextravestbullet",
        { breakSound = "ArmourBreakKevlar" }), "mp")
    all("mp", "base:torsoextravestbullet", "HazmatSuit SpiffoSuit HolsterSimple_Green Holster_DuctTape Hat_Antlers")
    all("mp", "base:leftwrist", "Bracelet_LeftFriendshipTINT")
    all("ep", "base:leftwrist", "Bracelet_LeftChunkyTINT")
end

do -- armor: the sound of a hit says the material
    local function armor(sound, opts)
        opts = opts or {}
        opts.class, opts.fullType = opts.class or "Clothing", opts.fullType or "MyMod.Armor"
        opts.hitSound, opts.loc = sound and "ArmourMeleeHit" .. sound, opts.loc or "base:cuirass"
        return mkItem(opts)
    end
    for _, c in ipairs({
        -- sound, materials, etched as, scored as, cut, and the same for one that counts as containing metal
        { "Metal", "cloth metal", "metal", nil, "etch", "cloth metal", "metal", nil, "etch" },
        { "Chainmail", "cloth metal", "metal", nil, "etch", "cloth metal", "metal", nil, "etch" },
        { "Bone", "bone cloth", "bone", nil, "etch", "bone cloth", "bone", nil, "etch" },
        { "Wood", "cloth wood", "wood", nil, "etch", "cloth wood", "wood", nil, "etch" },
        { "Leather", "cloth leather", "hard", "leather", "score", "cloth leather metal", "metal", "leather", "etch score" },
        { "SportsPadding", "cloth plastic", "hard", "plastic", "score", "cloth metal plastic", "metal", "plastic", "etch score" },
        { "Rubber", "cloth rubber", "hard", "rubber", "score", "cloth rubber", "metal", "rubber", "score" },
        { "Magazine", "cardboard cloth", "hard", "cardboard", "score", "cardboard cloth", "metal", "cardboard", "score" },
        { "Kevlar", "cloth", "hard", nil, nil, "cloth", "metal", nil, nil },
        { "Unknown", "cloth hard", "hard", nil, "etch", "cloth metal", "metal", nil, "etch" },
    }) do
        for i, metal in ipairs({ false, true }) do
            local item, at = armor(c[1], { metal = metal }), i == 1 and 1 or 5
            local name = "armor sound: " .. c[1] .. (metal and " with metal" or "")
            eq(name .. " made of", materialList(item), c[at + 1])
            eq(name .. " etched as", IPers.etchingMaterial(item), c[at + 2])
            eq(name .. " scored as", IPers.scoringMaterial(item), c[at + 3])
            eq(name .. " cut", cutMethod(item), c[at + 4])
        end
    end
    eq("armor sound: metal is weld-marked without the metal tag", IPers.isWeldable(armor("Metal")), true)
    eq("armor sound: tire armor isn't weld-marked", IPers.isWeldable(armor("Rubber", { metal = true })), false)
    -- What goes first.
    eq("armor sound: FabricType first", materialList(armor("Wood", { fabric = "Leather" })), "cloth leather")
    eq("armor sound: soft types first",
        materialList(armor("SportsPadding", { fullType = "Base.IceHockeyNeckGuard", loc = "base:gorget" })), "cloth")
    eq("armor sound: a soft location doesn't rule out metal",
        materialList(armor("Metal", { loc = "base:torsoextravest" })), "cloth metal")
    eq("armor sound: a soft location rules out padding",
        materialList(armor("SportsPadding", { loc = "base:underwearbottom" })), "cloth")
    eq("armor sound: only clothing", materialList(armor("Wood", { class = "InventoryItem" })), "hard")
    IPers.setMaterials("MyMod.StatedArmor", "glass")
    eq("armor sound: another mod's word first", materialList(armor("Metal", { fullType = "MyMod.StatedArmor" })), "glass")
    -- Breaking only counts for Kevlar.
    eq("break sound: Kevlar", materialList(armor(nil, { breakSound = "ArmourBreakKevlar" })), "cloth")
    eq("break sound: others don't count", materialList(armor(nil, { breakSound = "ArmourBreakWood" })), "cloth hard")
    eq("break sound: the hit sound first", materialList(armor("Metal", { breakSound = "ArmourBreakKevlar" })), "cloth metal")
    -- Lists of materials as in ITEM_MATERIALS.
    local known, unknown = {}, {}
    for _, name in ipairs(IPers.MATERIALS) do known[name] = true end
    for _, list in ipairs({ IPers.ARMOR_SOUNDS, IPers.ARMOR_SOUNDS_WITH_METAL }) do
        for sound, materials in pairs(list) do
            for _, name in ipairs(materials) do if not known[name] then unknown[#unknown + 1] = sound end end
        end
    end
    eq("armor sound: known materials only", table.concat(unknown, " "), "")
end

do -- vanilla items that had nothing hard to etch
    local function it(name, opts)
        opts = opts or {}
        opts.fullType, opts.category = "Base." .. name, opts.category or "Container"
        return mkItem(opts)
    end
    for material, names in pairs({
        plastic = "MayonnaiseEmpty RemouladeEmpty FountainCup FountainCupWater Glue GardeningSprayEmpty RifleCase4 "
            .. "ShotgunCase1 GloveBox2 LightbarRedBlue Fertilizer Suitcase RadioReceiver Guitarcase GolfBall Birdie",
        rubber = "Basketball TennisBall RecoilPad",
        leather = "Wallet Wallet_Hide Handbag Bag_HideSack Football",
        wax = "Candle Soap2",
        cardboard = "Parcel_Small Present_ExtraLarge ProduceBox_Medium Shoebox CardDeck RatPoison PhotoAlbum",
    }) do
        for name in names:gmatch("%S+") do
            eq(name .. ": scored as", IPers.scoringMaterial(it(name)), material)
            eq(name .. ": only scored", cutMethod(it(name)), "score")
            eq(name .. ": painted", IPers.isPaintable(it(name)), true)
            eq(name .. ": scrubbed unless it's cardboard or wax", IPers.isDelicate(it(name)),
                material == "cardboard" or material == "wax")
        end
    end
    for name in ("Tarp BurlapPiece FabricRoll_DenimBlue Tote SeedBag_Farming FirstAidKit_Military FirstAidKit_Camping_New "
        .. "NormalCarSeat3"):gmatch("%S+") do
        eq(name .. ": fabric", materialList(it(name)), "cloth")
    end
    for _, name in ipairs({ "FirstAidKit", "FirstAidKit_New" }) do
        eq(name .. ": a metal box", materialList(it(name, { metal = true })), "metal")
    end
    -- Cutting would ruin these: only painted, and scrubbed unless it's paper.
    for material, names in pairs({
        film = "Plasticbag Plasticbag_Clothing GroceryBag3 GroceryBagGourmet Garbagebag Bag_TrashBag",
        cord = "Rope",
        paper = "PaperBag Paperbag_Jays Lunchbag Wallpaper_PinkFloral Money PlasterPowder ToiletPaper Aluminum",
    }) do
        for name in names:gmatch("%S+") do
            eq(name .. ": made of", materialList(it(name)), material)
            eq(name .. ": not cut", cutMethod(it(name)), nil)
            eq(name .. ": not embroidered", IPers.isEmbroiderable(it(name)), false)
            eq(name .. ": painted", IPers.isPaintable(it(name)), true)
            eq(name .. ": scrubbed unless it's paper", IPers.isDelicate(it(name)), material == "paper")
        end
    end
    -- Literature: thick, by the type's weight or the pages, or a single sheet.
    for _, c in ipairs({
        { "Paperback", "cardboard", 0.5 }, { "TVMagazine", "cardboard", 0.3 }, { "float 0.3", "cardboard", 0.29999998 },
        { "Notepad", "cardboard", 0.2, 0, 5 }, { "pages to read", "cardboard", 0.1, 40 },
        { "Card_Birthday", "paper", 0.2, 0, 1 }, { "SheetPaper2", "paper", 0.1, 0, 1 }, { "Photo", "paper", 0.1 },
        { "SewingPattern", "paper", 0.3 }, { "IDcard_Blank", "plastic", 0.1, 0, 1 }, { "PressID", "plastic", 0.1 },
    }) do
        local sheet = it(c[1], { class = "Literature", category = "Literature", weight = c[3], pages = c[4],
                                 pagesToWrite = c[5] })
        eq("literature: " .. c[1], materialList(sheet), c[2])
        eq("literature: " .. c[1] .. " cut", cutMethod(sheet), c[2] ~= "paper" and "score" or nil)
        eq("literature: " .. c[1] .. " scrubbed", not IPers.isDelicate(sheet), c[2] == "plastic")
    end
    eq("a heavy map is still a sheet", materialList(it("Map", { class = "MapItem", weight = 2 })), "paper")
    for name in ("DuctTape Scotchtape FiberglassTape Zipties RubberBand Straw2 Twigs Button Splinters CapGunCap "
        .. "CocktailUmbrella Clitter FlaxTow HempScutched WoolRaw FurTuft_Grey TobaccoLoose CottonBalls Tissue Sponge "
        .. "ComfreyCataplasm Charcoal Coke FishingNet ChristmasWreath Frog"):gmatch("%S+") do
        eq(name .. ": no markings", IPers.isUnmarkable(it(name, { category = "Material" })), true)
        eq(name .. ": renamed", IPers.isRenamable(it(name, { category = "Material" })), true)
    end
    -- Still etched, and some are near one of the patterns.
    for _, name in ipairs({ "HamRadio1", "KatePic", "CigarBox", "Clipboard", "Necklace_Pearl" }) do
        eq(name .. ": etched", cutMethod(it(name, { category = "Junk" })), "etch")
    end
end

do -- vanilla items with listed materials
    local function options(item)
        local out = {}
        for _, method in ipairs(IPers.MARKING_TYPES) do
            if IPers.takesMarking(item, method) then out[#out + 1] = method end
        end
        return table.concat(out, " ")
    end
    for _, c in ipairs({
        -- type, materials, marking types, etched as, scored as
        { "BaseballBat", "wood", "etch paint", "wood" },
        { "Plunger", "rubber wood", "etch score paint", "wood", "rubber" },
        { "TennisRacket", "plastic wood", "etch score paint", "wood", "plastic" },
        { "FishingRod", "plastic wood", "etch score paint", "wood", "plastic" },
        { "Bellows", "leather wood", "etch score paint", "wood", "leather" },
        { "Glasses_OldWeldingGoggles", "glass leather metal", "etch score paint", "glass", "leather" },
        { "Glasses_70s_Gold", "glass metal", "etch paint", "glass" },
        { "PenFancy", "metal plastic", "etch score paint", "metal", "plastic" },
        { "Clipboard", "metal wood", "etch paint", "wood" },
        { "SpearHandFork", "metal wood", "etch weld paint", "wood" },
        { "BarricadeCube_Folded", "metal", "etch weld paint", "metal" },
        { "SpearStoneLong", "stone wood", "etch paint", "stone" },
        { "Hatchet_Bone", "bone wood", "etch paint", "bone" },
        { "Cudgel_Bone", "bone wood", "etch paint", "wood" },
        { "TvAntique", "glass wood", "etch paint", "wood" },
        { "KatePic", "glass wood", "etch paint", "wood" },
        { "Hominid_Skull", "stone", "etch paint", "stone" },
        { "BrainTan", "ceramic", "etch paint", "ceramic" },
        { "ClosedUmbrellaRed", "cloth metal", "etch embroider paint", "metal" },
        { "UmbrellaRed", "cloth metal", "etch embroider paint", "metal" },
        { "Candle", "wax", "score paint", "hard", "wax" },
    }) do
        local item = mkItem({ fullType = "Base." .. c[1] })
        eq("listed: " .. c[1] .. " made of", materialList(item), c[2])
        eq("listed: " .. c[1] .. " takes", options(item), c[3])
        eq("listed: " .. c[1] .. " etched as", IPers.etchingMaterial(item), c[4])
        eq("listed: " .. c[1] .. " scored as", IPers.scoringMaterial(item), c[5])
    end
    -- What vanilla says about metal doesn't add to a listed item.
    eq("listed: metal flag ignored", options(mkItem({ fullType = "Base.BaseballBat", metal = true })), "etch paint")
    -- Each item is in one list only, or the two functions could disagree.
    local known, problems = {}, {}
    for _, name in ipairs(IPers.MATERIALS) do known[name] = true end
    for fullType, materials in pairs(IPers.ITEM_MATERIALS) do
        local hard = false
        for _, name in ipairs(materials) do
            if not known[name] then problems[#problems + 1] = fullType .. " " .. name end
            hard = hard or IPers.ETCHING_PERKS[name] ~= nil
        end
        if not hard then problems[#problems + 1] = fullType .. " has nothing hard" end
        if IPers.MATERIAL_TYPES[fullType] then problems[#problems + 1] = fullType .. " in MATERIAL_TYPES" end
        if IPers.ETCHING_TYPES[fullType] then problems[#problems + 1] = fullType .. " in ETCHING_TYPES" end
    end
    table.sort(problems)
    eq("listed: no problems", table.concat(problems, ", "), "")
    -- Another mod's word replaces the list.
    local bat = mkItem({ fullType = "Base.SpearGlass" })
    local stated = IPers.ITEM_MATERIALS["Base.SpearGlass"]
    IPers.setMaterials("Base.SpearGlass", "wood", "metal")
    eq("listed: setMaterials replaces it", materialList(bat) .. ", " .. IPers.etchingMaterial(bat), "metal wood, metal")
    IPers.setMaterials("Base.SpearGlass", stated[1], stated[2])
end

do -- items with a scorable material and a stated metal part: etched and scored
    local function marked(...)
        local belt = mkItem({ class = "Clothing", category = "ProtectiveGear", loc = "base:forearm_left",
                              fullType = "Base.Vambrace_LeatherSpike_Left", hitSound = "ArmourMeleeHitLeather", metal = true })
        local marks = {}
        for i, method in ipairs({ ... }) do marks[i] = { method = method, kind = "image", text = method } end
        IPers.giveMarks(belt, marks)
        return belt
    end
    local sandbox = SandboxVars.ItemPersonalization
    local belt = marked("etch", "score", "paint")
    eq("both: vambrace", cutMethod(belt), "etch score")
    eq("both: vambrace weld-marked too", IPers.isWeldable(belt), true)
    eq("both: flashlight isn't weld-marked",
        IPers.isWeldable(mkItem({ fullType = "Base.HandTorch", metal = true, tags = { Flashlight = true } })), false)
    local cooler = mkItem({ class = "InventoryContainer", category = "Container", fullType = "Base.Cooler_Beer", metal = true })
    eq("both: cooler", cutMethod(cooler), "etch score")
    for name, want in pairs({ Shoulderpad_Football_Spiked_L = "plastic", Shoulderpads_FootballOnTop_Spiked = "plastic",
                              ShinKneeGuardSpike_L_Baseball = "plastic", Vambrace_LeatherSpike_Right = "leather" }) do
        local spiked = mkItem({ class = "Clothing", category = "ProtectiveGear", loc = "base:shoulderpadleft",
                                fullType = "Base." .. name, metal = true,
                                hitSound = "ArmourMeleeHit" .. (want == "leather" and "Leather" or "SportsPadding") })
        eq("both: " .. name, cutMethod(spiked), "etch score")
        eq("both: " .. name .. " scored as", IPers.scoringMaterial(spiked), want)
        eq("both: " .. name .. " weld-marked", IPers.isWeldable(spiked), true)
    end
    eq("both: clay with metal is only scored",
        cutMethod(mkItem({ fullType = "Base.ClayCrudeBenchVisePartsMoldUnfired", metal = true })), "score")
    local function methods(item)
        local out = {}
        for i, mark in ipairs(IPers.getMarks(item)) do out[i] = tostring(IPers.scratchMethod(item, mark)) end
        return table.concat(out, " ")
    end
    eq("both: each marking its own way, paint the gentler one", methods(belt), "etch score score")
    eq("only scored: an old etching too", methods((function()
        local glove = mkItem({ class = "Clothing", loc = "base:hands", fullType = "Base.Gloves_FingerlessLeatherGloves" })
        IPers.giveMarks(glove, { { method = "etch", kind = "image", text = "x" } })
        return glove
    end)()), "score")
    local function removable(item)
        local out = ""
        for i = 1, #IPers.getMarks(item) do out = out .. (IPers.canRemove(item, "scratch", i, "") and "y" or "n") end
        return out
    end
    eq("both: all scratched out", removable(belt), "yyy")
    sandbox.EnableScoring = false
    eq("both: scoring off", removable(belt), "yny")
    eq("both: scoring off, paint goes by etching", methods(belt), "etch score etch")
    sandbox.EnableEtching = false
    eq("both: both off", removable(belt), "nnn")
    sandbox.EnableScoring = nil
    eq("both: etching off", removable(belt), "nyy")
    sandbox.EnableEtching = nil

    -- The action takes only the marking's own method, so that an etching can't be scratched out without wear, or with
    -- a tool that's too weak for it.
    local knife = mkItem({ tags = { SharpKnife = true }, cond = 10 })
    local chr = mkChar(mkInventory({ belt, knife }), 0, 0, 0)
    local function scratch(index, method) return A:new(chr, belt, knife, "scratch", key(belt, index), index, method) end
    eq("both: etching scratched out as an etching", scratch(1, "etch"):isValid(), true)
    eq("both: not as a scoring", scratch(1, "score"):isValid(), false)
    eq("both: not as a scoring, complete", scratch(1, "score"):complete(), false)
    eq("both: nothing scratched out", IPers.getMarks(belt)[1].kind, "image")
    eq("both: scoring scratched out as a scoring", scratch(2, "score"):isValid(), true)
    eq("both: not as an etching", scratch(2, "etch"):isValid(), false)
    eq("both: scratches the scoring out", scratch(2, "score"):complete(), true)
    eq("both: etch", A:new(chr, belt, knife, "image", "x", 0, "etch"):grade(), "sharp")
    local clean = marked()
    eq("both: adds both", tostring(IPers.addEtching(clean, "image", "a")) .. tostring(IPers.addScoring(clean, "image", "b")),
        "truetrue")
end

do -- files scratch out, and do nothing else
    local file = mkItem({ tags = { File = true }, cond = 8 })
    local clay = mkItem({ fullType = "Base.Clay" })
    eq("file can't etch", IPers.toolGrade(file), nil)
    eq("file can't score", IPers.toolGrade(file, "score", clay), nil)
    eq("file scratches etchings out", IPers.toolGrade(file, "etch", firedPot, true), "sharp")
    eq("file scratches scorings out", IPers.toolGrade(file, "score", clay, true), "sharp")
    eq("broken file", IPers.toolGrade(mkItem({ tags = { File = true }, cond = 0 }), "etch", firedPot, true), nil)
    eq("knife still scratches out", IPers.toolGrade(mkItem({ tags = { SharpKnife = true } }), "etch", firedPot, true), "sharp")
    local inv = mkInventory({ file })
    eq("find file to scratch out", IPers.findTool(inv:getItems(), firedPot, "etch", true), file)
    eq("don't find file to etch", IPers.findTool(inv:getItems(), firedPot, "etch"), nil)
    eq("file never scratches itself", IPers.findTool(inv:getItems(), file, "etch", true), nil)

    local box = mkItem({ fullType = "Base.Toolbox", category = "Tool", cond = 10 })
    IPers.giveMarks(box, { { method = "etch", kind = "image", text = "Old" } })
    IPers.giveMarks(clay, { { method = "score", kind = "image", text = "Old" } })
    local filer = mkChar(mkInventory({ file, box, clay }), 0, 0, 0)
    eq("etching with a file is invalid", A:new(filer, box, file, "image", "x", 0):isValid(), false)
    eq("etching with a file: complete refuses", A:new(filer, box, file, "image", "x", 0):complete(), false)
    for _, c in ipairs({ { box, "etch" }, { clay, "score" } }) do
        local action = A:new(filer, c[1], file, "scratch", key(c[1], 1), 1, c[2])
        eq("file: not slower, " .. c[2], action.maxTime, 100)
        eq("file: scratch valid, " .. c[2], action:isValid(), true)
        eq("file: scratch complete, " .. c[2], action:complete(), true)
        eq("file: scratched out, " .. c[2], IPers.getMarks(c[1])[1].kind, "scratched")
    end
end

-- Java lists ------------------------------------------------------------------------------------------
local function list(...)
    local l = ArrayList.new()
    for _, x in ipairs({ ... }) do l:add(x) end
    return l
end

-- Items the game replaces ---------------------------------------------------------------------------
eq("data key rides vanilla's condition copy", IPers.DATA_KEY:sub(1, 10), "condition:")
-- What InventoryItem.copyConditionModData does when an item is used up and replaced.
local function vanillaReplace(old, new)
    for k, v in pairs(old:getModData()) do
        if type(k) == "string" and k:sub(1, 10) == "condition:" then new:getModData()[k] = v end
    end
end
local paintCan = mkItem({ fullType = "Base.PaintRed", category = "Paint" })
IPers.addEtching(paintCan, "image", "Shed")
local emptyCan = mkItem({ fullType = "Base.PaintbucketEmpty", category = "Paint" })
vanillaReplace(paintCan, emptyCan)
eq("empty can keeps etching", (IPers.getMarks(emptyCan)[1] or {}).text, "Shed")
IPers.addEtching(emptyCan, "image", "Empty")
eq("writing the new item leaves the old one", #IPers.getMarks(paintCan), 1)
eq("new item has both", #IPers.getMarks(emptyCan), 2)

eq("dry type", IPers.dryType(mkItem({ dry = "Base.BathTowel" })), "Base.BathTowel")
eq("dry type gets module", IPers.dryType(mkItem({ dry = "DishCloth" })), "Base.DishCloth")
eq("no dry type", IPers.dryType(mkItem()), nil)

local bag = {}
local wetTowel = mkItem({ fullType = "Base.BathTowelWet", dry = "Base.BathTowel", container = bag })
IPers.addEmbroidery(wetTowel, "image", "Bob")
local oldTowel = mkItem({ fullType = "Base.BathTowel", container = bag })
local cs = IPers.newCarryState()
local synced = IPers.carryScan(cs, { wetTowel, oldTowel })
eq("first scan syncs marked item", #synced == 1 and synced[1] == wetTowel, true)
eq("second scan syncs nothing", #IPers.carryScan(cs, { wetTowel, oldTowel }), 0)
-- The towel dries: Java removes it and adds a new dry towel to the same container.
wetTowel.container = nil
local dryTowel = mkItem({ fullType = "Base.BathTowel", container = bag })
synced = IPers.carryScan(cs, { oldTowel, dryTowel })
eq("dried towel gets markings", (IPers.getMarks(dryTowel)[1] or {}).text, "Bob")
eq("towel already there untouched", #IPers.getMarks(oldTowel), 0)
eq("dried towel synced", #synced == 1 and synced[1] == dryTowel, true)
eq("dried towel not synced twice", #IPers.carryScan(cs, { oldTowel, dryTowel }), 0)

-- A wet towel that was moved, not dried, leaves no markings behind.
local cloth = mkItem({ fullType = "Base.DishClothWet", dry = "Base.DishCloth", container = bag })
IPers.addEmbroidery(cloth, "image", "Kitchen")
IPers.carryScan(cs, { cloth })
cloth.container = {}
local strayCloth = mkItem({ fullType = "Base.DishCloth", container = bag })
IPers.carryScan(cs, { strayCloth })
eq("moved wet cloth: no copy", #IPers.getMarks(strayCloth), 0)
cloth.container, cloth.world = nil, {}
IPers.carryScan(cs, { cloth })
local floorCloth = mkItem({ fullType = "Base.DishCloth", container = bag })
IPers.carryScan(cs, { floorCloth })
eq("dropped wet cloth: no copy", #IPers.getMarks(floorCloth), 0)

-- Two marked towels dry in the same scan: each new towel gets one set.
local w1 = mkItem({ fullType = "Base.BathTowelWet", dry = "Base.BathTowel", container = bag })
local w2 = mkItem({ fullType = "Base.BathTowelWet", dry = "Base.BathTowel", container = bag })
IPers.addEmbroidery(w1, "image", "One")
IPers.addEmbroidery(w2, "image", "Two")
local cs2 = IPers.newCarryState()
IPers.carryScan(cs2, { w1, w2 })
w1.container, w2.container = nil, nil
local d1 = mkItem({ fullType = "Base.BathTowel", container = bag })
local d2 = mkItem({ fullType = "Base.BathTowel", container = bag })
IPers.carryScan(cs2, { d1, d2 })
eq("two dried towels each marked", #IPers.getMarks(d1) == 1 and #IPers.getMarks(d2) == 1, true)
eq("two dried towels different marks", IPers.getMarks(d1)[1].text ~= IPers.getMarks(d2)[1].text, true)

-- Drying away from players: carryScan hands over marked wet items that were put down.
local cs3 = IPers.newCarryState()
local handTowel = mkItem({ fullType = "Base.BathTowelWet", dry = "Base.BathTowel", container = bag })
IPers.addPainting(handTowel, "image", "Red", { r = 1, g = 0, b = 0 })
local _, left = IPers.carryScan(cs3, { handTowel })
eq("nothing left while carried", #left, 0)
local crate = {}
handTowel.container = crate
_, left = IPers.carryScan(cs3, {})
eq("put-down wet towel handed over", #left == 1 and left[1].item == handTowel, true)
eq("handed over with dry type", left[1].dryType, "Base.BathTowel")
local _, gone = IPers.carryScan(cs3, {})
eq("handed over once", #gone, 0)

local function towelAt(container, id, wet)
    local t = mkItem({ fullType = wet and "Base.BathTowelWet" or "Base.BathTowel", container = container,
                       dry = wet and "Base.BathTowel" or nil })
    if id then t.id = id end
    return t
end
local function newEntries(item, now)
    local e = IPers.newAwayEntry(item, IPers.dryType(item), IPers.getMarks(item), now or 0)
    return { [IPers.awayKey(item:getID())] = e }, IPers.awayKey(item:getID())
end

-- Drying in a container: the dry towel already there keeps no markings, the new one gets them.
local entries, key = newEntries(handTowel)
local crateOld = towelAt(crate)
local restored = IPers.awayUpdate(entries, { [key] = { present = true, items = { handTowel, crateOld },
                                                      x = 10, y = 20, z = 0 } }, 1)
eq("present: nothing restored", #restored, 0)
eq("present: square recorded", entries[key].x == 10 and entries[key].y == 20 and entries[key].z == 0, true)
eq("present: dry towel there known", entries[key].known[IPers.awayKey(crateOld:getID())], true)
eq("present: seen updated", entries[key].seen, 1)
local crateNew = towelAt(crate)
restored = IPers.awayUpdate(entries, { [key] = { present = false, items = { crateOld, crateNew } } }, 2)
eq("container: new dry towel marked", (IPers.getMarks(crateNew)[1] or {}).text, "Red")
eq("container: paint color kept", (IPers.getMarks(crateNew)[1] or {}).color.r, 1)
eq("container: known towel untouched", #IPers.getMarks(crateOld), 0)
eq("container: restored returned", #restored == 1 and restored[1] == crateNew, true)
eq("container: entry dropped", entries[key], nil)

-- Drying on the floor: the dry towel keeps the wet one's ID.
local floorWet = towelAt(nil, nil, true)
IPers.addEmbroidery(floorWet, "image", "Floor")
entries, key = newEntries(floorWet)
local floorDry = towelAt(nil, floorWet:getID())
local floorOther = towelAt(nil)
IPers.awayUpdate(entries, { [key] = { present = false, items = { floorOther, floorDry } } }, 1)
eq("floor: same-ID towel marked", (IPers.getMarks(floorDry)[1] or {}).text, "Floor")
eq("floor: other new towel untouched", #IPers.getMarks(floorOther), 0)

-- After a reload (or an unloaded area) the entry waits, keeping what was known before.
local saveWet = towelAt(crate, nil, true)
IPers.addEmbroidery(saveWet, "image", "Saved")
entries, key = newEntries(saveWet)
local saveOld = towelAt(crate)
IPers.awayUpdate(entries, { [key] = { present = true, items = { saveWet, saveOld }, x = 1, y = 2, z = 0 } }, 0)
IPers.awayUpdate(entries, {}, 100)
eq("unloaded: entry kept", entries[key] ~= nil, true)
eq("unloaded: square kept", entries[key].x, 1)
local saveNew = towelAt(crate)
IPers.awayUpdate(entries, { [key] = { present = false, items = { saveNew, saveOld } } }, 101)
eq("reloaded: new towel marked", (IPers.getMarks(saveNew)[1] or {}).text, "Saved")
eq("reloaded: known towel untouched", #IPers.getMarks(saveOld), 0)

-- Marks read back from saved mod data: copied, never shared with the entry.
local savedMarks = towelAt(crate, nil, true)
IPers.addEmbroidery(savedMarks, "image", "Copy")
entries, key = newEntries(savedMarks)
local entryMarks = entries[key].marks
local copyDry = towelAt(crate)
IPers.awayUpdate(entries, { [key] = { present = false, items = { copyDry } } }, 1)
eq("restored list is a copy", IPers.getMarks(copyDry)[1] ~= entryMarks[1], true)

-- Expiry: an entry never seen again is dropped after AWAY_MAX_HOURS.
local oldWet = towelAt(crate, nil, true)
IPers.addEmbroidery(oldWet, "image", "Old")
entries, key = newEntries(oldWet, 0)
IPers.awayUpdate(entries, {}, IPers.AWAY_MAX_HOURS)
eq("not expired at the limit", entries[key] ~= nil, true)
IPers.awayUpdate(entries, {}, IPers.AWAY_MAX_HOURS + 1)
eq("expired after the limit", entries[key], nil)

-- Picked up again: the carry scan takes over, nothing restored.
local pickWet = towelAt(crate, nil, true)
IPers.addEmbroidery(pickWet, "image", "Pick")
entries, key = newEntries(pickWet)
local pickDry = towelAt(crate)
restored = IPers.awayUpdate(entries, { [key] = { carried = true } }, 1)
eq("carried: entry dropped", entries[key], nil)
eq("carried: nothing restored", #restored + #IPers.getMarks(pickDry), 0)

-- Destroyed: gone with nothing new there.
local burnWet = towelAt(crate, nil, true)
IPers.addEmbroidery(burnWet, "image", "Burnt")
entries, key = newEntries(burnWet)
local burnOld = towelAt(crate)
IPers.awayUpdate(entries, { [key] = { present = true, items = { burnWet, burnOld } } }, 0)
restored = IPers.awayUpdate(entries, { [key] = { present = false, items = { burnOld } } }, 1)
eq("destroyed: entry dropped", entries[key], nil)
eq("destroyed: nothing restored", #restored + #IPers.getMarks(burnOld), 0)

-- A towel with its own markings, or of another type, isn't taken.
local skipWet = towelAt(crate, nil, true)
IPers.addEmbroidery(skipWet, "image", "Skip")
entries, key = newEntries(skipWet)
local markedDry = towelAt(crate)
IPers.addEmbroidery(markedDry, "image", "Mine")
local cloth2 = mkItem({ fullType = "Base.DishCloth", container = crate })
IPers.awayUpdate(entries, { [key] = { present = false, items = { markedDry, cloth2 } } }, 1)
eq("marked dry towel keeps its own", #IPers.getMarks(markedDry) == 1 and IPers.getMarks(markedDry)[1].text, "Mine")
eq("other dry type untouched", #IPers.getMarks(cloth2), 0)

-- Two marked towels dry in one spot in the same minute: each new towel gets one set.
local twoA = towelAt(crate, nil, true)
local twoB = towelAt(crate, nil, true)
IPers.addEmbroidery(twoA, "image", "A")
IPers.addEmbroidery(twoB, "image", "B")
entries = {}
for _, t in ipairs({ twoA, twoB }) do
    entries[IPers.awayKey(t:getID())] = IPers.newAwayEntry(t, "Base.BathTowel", IPers.getMarks(t), 0)
end
local newA, newB = towelAt(crate), towelAt(crate)
local obs2 = {}
for k in pairs(entries) do obs2[k] = { present = false, items = { newA, newB } } end
restored = IPers.awayUpdate(entries, obs2, 1)
eq("two in one spot: both restored", #restored, 2)
eq("two in one spot: one set each", #IPers.getMarks(newA) == 1 and #IPers.getMarks(newB) == 1, true)
eq("two in one spot: different sets", IPers.getMarks(newA)[1].text ~= IPers.getMarks(newB)[1].text, true)

-- One dried on the floor (same ID) next to one dried in a crate on that square: the floor towel
-- goes to its own entry, never to the other.
local fWet, cWet = towelAt(nil, nil, true), towelAt(crate, nil, true)
IPers.addEmbroidery(fWet, "image", "FloorOne")
IPers.addEmbroidery(cWet, "image", "CrateOne")
entries = {}
-- Make the crate towel's key sort first, so it would see the floor towel first.
fWet.id, cWet.id = 9002, 9001
for _, t in ipairs({ fWet, cWet }) do
    entries[IPers.awayKey(t:getID())] = IPers.newAwayEntry(t, "Base.BathTowel", IPers.getMarks(t), 0)
end
local fDry, cDry = towelAt(nil, 9002), towelAt(crate)
local obs3 = {}
for k in pairs(entries) do obs3[k] = { present = false, items = { fDry, cDry } } end
IPers.awayUpdate(entries, obs3, 1)
eq("floor towel to its own entry", (IPers.getMarks(fDry)[1] or {}).text, "FloorOne")
eq("crate towel to the other", (IPers.getMarks(cDry)[1] or {}).text, "CrateOne")
-- Strips, rags, and bundles -----------------------------------------------------------------------
-- In functions, not do blocks: the main chunk is near Lua's 200-local limit.
;(function()
    local function strip(t, opts)
        opts = opts or {}
        return mkItem({ fullType = "Base." .. t, category = opts.category or "Material", fabric = opts.fabric,
                        canBandage = not t:match("Bundle$") and not t:match("Stack") })
    end
    local cases = {
        -- name, item, material, etch, embroider, paint
        { "leather strips", strip("LeatherStrips", { fabric = "Leather" }), "leather", false, true, true },
        { "dirty leather strips", strip("LeatherStripsDirty"), "leather", false, true, true },
        { "denim strips", strip("DenimStrips", { fabric = "Denim" }), nil, false, true, true },
        { "dirty denim strips", strip("DenimStripsDirty"), nil, false, true, true },
        { "rags", strip("RippedSheets", { fabric = "Cotton", category = "Household" }), nil, false, true, true },
        { "dirty rags", strip("RippedSheetsDirty", { category = "Household" }), nil, false, true, true },
        { "sterilized rags", strip("AlcoholRippedSheets", { category = "FirstAid" }), nil, false, true, true },
        { "bandage", strip("Bandage", { category = "FirstAid" }), nil, false, true, true },
        { "dirty bandage", strip("BandageDirty", { category = "FirstAid" }), nil, false, true, true },
        { "sterilized bandage", strip("AlcoholBandage", { category = "FirstAid" }), nil, false, true, true },
        { "adhesive bandage: nothing", strip("Bandaid", { category = "FirstAid" }), nil, false, false, false },
    }
    for _, b in ipairs({ "LeatherStripsBundle", "LeatherStripsDirtyBundle", "DenimStripsBundle",
                         "DenimStripsDirtyBundle", "RippedSheetsBundle", "RippedSheetsDirtyBundle",
                         "RippedSheetsSterilizedBundle", "TwigsBundle", "SheetRopeBundle", "FirewoodBundle",
                         "MoneyBundle", "RopeStack", "WireStack", "BarbedWireStack", "LogStacks2", "LogStacks4" }) do
        cases[#cases + 1] = { "bundle " .. b, strip(b), nil, false, false, false }
    end
    cases[#cases + 1] = { "leather fabric bundle", strip("LeatherStripsBundle", { fabric = "Leather" }),
                          nil, false, false, false }
    cases[#cases + 1] = { "tagged hide bundle",
                          mkItem({ fullType = "MyMod.HideBundle", tags = { LeatherCrudeTannedSmall = true } }),
                          nil, false, false, false }
    cases[#cases + 1] = { "stackable isn't a stack", strip("Stackable"), nil, true, false, true }
    -- Placeable items (Moveable with a world sprite) and traps: nothing. Radios and TVs keep theirs (Radios.lua).
    local function placeable(fullType, class, category, sprite, tags)
        return mkItem({ fullType = fullType, class = class, category = category, sprite = sprite, tags = tags })
    end
    local none = {
        { "picked-up chair", placeable("Moveables.furniture_seating_indoor_01_0", "Moveable", "Furniture",
                                       "furniture_seating_indoor_01_0") },
        { "scripted curtain", placeable("Base.Mov_LongWhiteCurtain", "Moveable", "Furniture", "fixtures_windows_curtains_01_16") },
        { "potted plant", placeable("Base.Mov_Fern", "Moveable", "Gardening", "furniture_plants_01_0") },
        { "placed tent", placeable("Base.TentBlue", "Moveable", "Camping", "camping_04_0") },
        { "unpacked sleeping bag", placeable("Base.SleepingBag_Spiffo", "Moveable", "Camping", "camping_02_0") },
        { "hide rug", placeable("Base.DeerLeather_Fur_Tan", "Moveable", "Material", "floors_rugs_01_0",
                                { LeatherCrudeTannedSmall = true }) },
    }
    for _, t in ipairs({ "TrapBox", "TrapCage", "TrapCrate", "TrapMouse", "TrapSnare", "TrapStick" }) do
        none[#none + 1] = { "trap " .. t, mkItem({ fullType = "Base." .. t, category = "Trapping" }) }
    end
    -- Generators: a script world sprite, not Moveable.
    none[#none + 1] = { "generator", mkItem({ fullType = "Base.Generator", category = "Electronics",
                                              wos = "appliances_misc_01_0" }) }
    -- Craft-used: packed tents and sleeping bags (unpacking is a craft), double-click recipes.
    none[#none + 1] = { "packed tent", mkItem({ fullType = "Base.TentBlue_Packed", category = "Camping" }) }
    none[#none + 1] = { "packed sleeping bag", mkItem({ fullType = "Base.SleepingBag_Spiffo_Packed",
                                                        category = "Camping", wos = "camping_02_64" }) }
    none[#none + 1] = { "packed improvised tent", mkItem({ fullType = "Base.ImprovisedTentKit_Packed",
                                                           category = "Camping" }) }
    none[#none + 1] = { "box of candles", mkItem({ fullType = "Base.CandleBox", category = "LightSource",
                                                   dcr = "UnpackBox6" }) }
    none[#none + 1] = { "box of nails", mkItem({ fullType = "Base.NailsBox", category = "Material",
                                                 dcr = "OpenBox100" }) }
    for _, n in ipairs(none) do cases[#cases + 1] = { n[1], n[2], nil, false, false, false } end
    cases[#cases + 1] = { "seed packet", mkItem({ fullType = "Base.CarrotBagSeed2", class = "Literature",
                                                  category = "Gardening", dcr = "OpenPacketOfSeeds", weight = 0.1 }),
                          nil, false, false, true }
    cases[#cases + 1] = { "empty seed packet", mkItem({ fullType = "Base.CarrotBagSeed2_Empty", class = "Literature",
                                                        category = "RecipeResource", weight = 0.02 }), nil, false, false, true }
    cases[#cases + 1] = { "hurricane lantern", mkItem({ fullType = "Base.Lantern_Hurricane", category = "LightSource",
                                                        dcr = "LightHurricaneLantern" }), nil, true, false, true }
    cases[#cases + 1] = { "lit candle", mkItem({ fullType = "Base.CandleLit", category = "LightSource",
                                                 dcr = "ExtinguishCandle", unlit = "Base.Candle" }), "wax", false, false, true }
    cases[#cases + 1] = { "unlit candle", mkItem({ fullType = "Base.Candle", category = "LightSource",
                                                   dcr = "LightCandle" }), "wax", false, false, true }
    cases[#cases + 1] = { "CD player: no world sprite",
                          placeable("Base.CDplayer", "Radio", "Electronics", nil), "plastic", false, false, true }
    cases[#cases + 1] = { "walkie-talkie", placeable("Base.WalkieTalkie1", "Radio", "Communications",
                                                     "appliances_com_01_16"), "plastic", false, false, true }
    cases[#cases + 1] = { "moveable with an empty sprite", placeable("Base.Odd", "Moveable", "Furniture", ""),
                          nil, true, false, true }
    cases[#cases + 1] = { "empty double-click recipe", mkItem({ fullType = "Base.Odd", dcr = "" }),
                          nil, true, false, true }
    cases[#cases + 1] = { "empty world object sprite", mkItem({ fullType = "Base.Odd", wos = "" }),
                          nil, true, false, true }
    cases[#cases + 1] = { "packed in the middle isn't packed", mkItem({ fullType = "Base.Packed_Lunchbox" }),
                          nil, true, false, true }
    for _, c in ipairs(cases) do
        eq("material: " .. c[1], IPers.scoringMaterial(c[2]), c[3])
        eq("etchable: " .. c[1], IPers.isEtchable(c[2]), c[4])
        eq("embroiderable: " .. c[1], IPers.isEmbroiderable(c[2]), c[5])
        eq("paintable: " .. c[1], IPers.isPaintable(c[2]), c[6])
    end
    local bundle = strip("LeatherStripsBundle")
    eq("bundle: no cut method", cutMethod(bundle), nil)
    eq("bundle is unmarkable", IPers.isUnmarkable(bundle), true)
    eq("adhesive bandage is unmarkable", IPers.isUnmarkable(strip("Bandaid")), true)
    eq("rag isn't unmarkable", IPers.isUnmarkable(strip("RippedSheets")), false)
    eq("TV is placeable", IPers.isPlaceable(placeable("Base.TvBlack", "Radio", "Communications", "tv_0")), true)
    eq("plain item isn't placeable", IPers.isPlaceable(strip("RippedSheets")), false)
    eq("trap is placeable", IPers.isPlaceable(mkItem({ fullType = "Base.TrapBox" })), true)
    eq("generator is placeable", IPers.isPlaceable(mkItem({ fullType = "Base.Generator", wos = "g_0" })), true)
    eq("lantern isn't craft-used", IPers.isCraftUsed(mkItem({ fullType = "Base.Lantern_Hurricane", dcr = "L" })), false)
    eq("box is craft-used", IPers.isCraftUsed(mkItem({ fullType = "Base.NailsBox", dcr = "OpenBox100" })), true)
    eq("packed tent is craft-used", IPers.isCraftUsed(mkItem({ fullType = "Base.TentBlue_Packed" })), true)
    eq("rag isn't craft-used", IPers.isCraftUsed(strip("RippedSheets")), false)
    -- Rename: everything but placeables, though radios and TVs too.
    eq("rename: chair", IPers.isRenamable(placeable("Moveables.chair_0", "Moveable", "Furniture", "chair_0")), false)
    eq("rename: TV", IPers.isRenamable(placeable("Base.TvBlack", "Radio", "Communications", "tv_0")), true)
    eq("rename: trap", IPers.isRenamable(mkItem({ fullType = "Base.TrapSnare" })), false)
    eq("rename: generator", IPers.isRenamable(mkItem({ fullType = "Base.Generator", wos = "g_0" })), false)
    eq("rename: CD player", IPers.isRenamable(placeable("Base.CDplayer", "Radio", "Electronics", nil)), true)
    eq("rename: packed tent", IPers.isRenamable(mkItem({ fullType = "Base.TentBlue_Packed" })), false)
    eq("rename: packed sleeping bag without a world sprite", IPers.isRenamable(
        mkItem({ fullType = "Base.SleepingBag_Hide_Packed" })), false)
    eq("rename: lantern", IPers.isRenamable(
        mkItem({ fullType = "Base.Lantern_Hurricane", dcr = "LightHurricaneLantern" })), true)
    eq("rename: box of nails", IPers.isRenamable(mkItem({ fullType = "Base.NailsBox", dcr = "OpenBox100" })), true)
    eq("rename: packed sleeping bag with a world sprite", IPers.isRenamable(
        mkItem({ fullType = "Base.SleepingBag_Spiffo_Packed", wos = "camping_02_64" })), false)
    eq("rename: bundle", IPers.isRenamable(strip("LeatherStripsBundle")), true)
    eq("rename: rag", IPers.isRenamable(strip("RippedSheets")), true)
    IPers.setMaterials("Base.Bandaid", "cardboard")
    eq("adhesive bandage never scored, even as cardboard", IPers.scoringMaterial(strip("Bandaid")), nil)
    IPers.UNMARKABLE_TYPES["MyMod.Sticker"] = true
    eq("other mod's unmarkable type", IPers.isEtchable(mkItem({ fullType = "MyMod.Sticker" })), false)
    IPers.UNMARKABLE_TYPES["MyMod.Sticker"] = nil
    IPers.setMaterials("Base.LeatherStripsBundle", "leather")
    eq("bundle never scored, even as leather", IPers.scoringMaterial(bundle), nil)
    eq("dirty leather strips: clay tool scores",
        IPers.toolGrade(mkItem({ tags = { ClayTool = true } }), "score", strip("LeatherStripsDirty")), "sharp")
    eq("dirty leather strips train Tailoring", IPers.scoringPerk(strip("LeatherStripsDirty")), "Tailoring")
end)()

-- Washing --------------------------------------------------------------------------------------
;(function()
    eq("clean type", IPers.cleanType(mkItem({ clean = "Base.LeatherStrips" })), "Base.LeatherStrips")
    eq("clean type gets module", IPers.cleanType(mkItem({ clean = "RippedSheets" })), "Base.RippedSheets")
    eq("no clean type", IPers.cleanType(mkItem()), nil)
    eq("replace type: drying", IPers.replaceType(mkItem({ dry = "Base.BathTowel" })), "Base.BathTowel")
    eq("replace type: washing", IPers.replaceType(mkItem({ clean = "Base.DenimStrips" })), "Base.DenimStrips")
    eq("replace type: none", IPers.replaceType(mkItem()), nil)

    local function dirty(t, clean, container)
        return mkItem({ fullType = "Base." .. t, clean = "Base." .. clean, container = container, canBandage = true })
    end
    local src = dirty("LeatherStripsDirty", "LeatherStrips")
    IPers.addScoring(src, "image", "Belt")
    local out = mkItem({ fullType = "Base.LeatherStrips" })
    eq("wash: wrong type no carry", IPers.carryWashMarks(src, mkItem({ fullType = "Base.DenimStrips" })), false)
    eq("wash: unmarked source no carry",
        IPers.carryWashMarks(dirty("LeatherStripsDirty", "LeatherStrips"), out), false)
    eq("wash: carry", IPers.carryWashMarks(src, out), true)
    eq("wash: marking copied", (IPers.getMarks(out)[1] or {}).text, "Belt")
    eq("wash: method kept", (IPers.getMarks(out)[1] or {}).method, "score")
    eq("wash: marked output untouched", IPers.carryWashMarks(src, out), false)
    eq("wash: no nil", IPers.carryWashMarks(nil, out), false)

    -- Machine washing: the carry scan treats a dirty strip like a wet towel.
    local bin = {}
    local rag = dirty("RippedSheetsDirty", "RippedSheets", bin)
    IPers.addEmbroidery(rag, "image", "Ma")
    local cs = IPers.newCarryState()
    IPers.carryScan(cs, { rag })
    rag.container = nil
    local cleanRag = mkItem({ fullType = "Base.RippedSheets", container = bin })
    local synced = IPers.carryScan(cs, { cleanRag })
    eq("washed rag gets markings", (IPers.getMarks(cleanRag)[1] or {}).text, "Ma")
    eq("washed rag synced", #synced == 1 and synced[1] == cleanRag, true)
    local denim = dirty("DenimStripsDirty", "DenimStrips", bin)
    IPers.addEmbroidery(denim, "image", "Jo")
    IPers.carryScan(cs, { denim })
    denim.container = {}
    local _, left = IPers.carryScan(cs, {})
    eq("dirty strips into a washer handed over with clean type",
        #left == 1 and left[1].item == denim and left[1].dryType == "Base.DenimStrips", true)

    -- Hand washing: Wash.lua wraps ISWashClothing:complete and sendAddItemToContainer.
    local sent = {}
    sendAddItemToContainer = function(container, item) sent[#sent + 1] = { container, item, #IPers.getMarks(item) } end
    local throwNext = false
    ISWashClothing = {}
    function ISWashClothing:complete()
        local inv = self.character:getInventory()
        local new = mkItem({ fullType = IPers.cleanType(self.item), container = inv })
        if throwNext then error("vanilla failed") end
        self.item.container = nil -- inventory:Remove(item)
        sendAddItemToContainer(inv, new)
        return true
    end
    package.preload["TimedActions/ISWashClothing"] = function() end
    require "ItemPersonalization/Wash"

    local inv = mkInventory({})
    local washer = mkChar(inv)
    local function wash(item)
        item.container = inv
        return ISWashClothing.complete({ character = washer, item = item })
    end
    local marked = dirty("DenimStripsDirty", "DenimStrips")
    IPers.addEmbroidery(marked, "image", "a star")
    eq("hand wash: vanilla result returned", wash(marked), true)
    eq("hand wash: sent with markings", sent[#sent][3], 1)
    eq("hand wash: marking text", (IPers.getMarks(sent[#sent][2])[1] or {}).text, "a star")
    wash(dirty("DenimStripsDirty", "DenimStrips"))
    eq("hand wash: unmarked stays unmarked", sent[#sent][3], 0)
    local other = mkItem({ fullType = "Base.DenimStrips" })
    sendAddItemToContainer(inv, other)
    eq("send outside washing untouched", sent[#sent][3], 0)
    -- Vanilla throws before taking the item out: the note can't mark a later item.
    local stuck = dirty("RippedSheetsDirty", "RippedSheets")
    IPers.addEmbroidery(stuck, "image", "Stuck")
    throwNext = true
    eq("hand wash: vanilla error passes through", pcall(wash, stuck), false)
    throwNext = false
    sendAddItemToContainer(inv, mkItem({ fullType = "Base.RippedSheets" }))
    eq("stale note: no markings", sent[#sent][3], 0)
end)()

-- A craft's CraftRecipeData. inputs: Lua array of { items, keep, destroy, itemCount, partial, fluid, fuel, head, handle,
-- sharp }. tags (optional): the recipe's.
function mkCraftData(inputs, tags)
    local scripts, slots = list(), {}
    for _, input in ipairs(inputs) do
        local script = {}
        function script:isKeep() return input.keep == true end
        function script:isDestroy() return input.destroy == true end
        function script:isItemCount() return input.itemCount == true end
        function script:hasConsumeFromItem() return input.fluid == true end
        function script:isUsesPartialItem(_) return input.partial == true end
        function script:isHeadPart() return input.head == true end
        function script:inheritCondition() return input.handle == true end
        function script:inheritSharpness() return input.sharp == true end
        function script:getPossibleInputItems()
            return list({ hasTag = function(_, tag) return input.fuel == true and tag == ItemTag.CHARCOAL end })
        end
        for _, it in ipairs(input.items) do it.getScriptItem = it.getScriptItem or function() return {} end end
        local slot = {}
        function slot:getAppliedItemsCount() return #input.items end
        function slot:getAppliedItem(i) return input.items[i + 1] end
        slots[script] = slot
        scripts:add(script)
    end
    local recipe = { getInputs = function() return scripts end, getTags = function() return list(unpack(tags or {})) end }
    return {
        getRecipe = function() return recipe end,
        getDataForInputScript = function(_, script) return slots[script] end,
    }
end

-- Light sources keep their name ----------------------------------------------------------------
;(function()
    local oldLit, oldUnlit = ItemTag.LIT_LANTERN, ItemTag.UNLIT_LANTERN
    ItemTag.LIT_LANTERN, ItemTag.UNLIT_LANTERN = "LitLantern", "UnlitLantern"
    local oldGetText, oldScripts = getText, getScriptManager
    local litText = "%1 (Lit)"
    getText = function(key, ...)
        if key ~= "IGUI_IPers_LitName" then return oldGetText(key, ...) end
        local name = ...
        return (litText:gsub("%%1", function() return name end))
    end
    local function candle(name) return mkItem({ fullType = "Base.Candle", name = name, customName = name ~= nil }) end
    local function litCandle(name)
        return mkItem({ fullType = "Base.CandleLit", unlit = "Base.Candle", name = name, customName = name ~= nil })
    end
    local function lantern(kind, name)
        return mkItem({ fullType = "Base.Lantern_Hurricane" .. kind, tags = { UnlitLantern = true }, name = name,
                        customName = name ~= nil })
    end
    local function litLantern(kind, name)
        return mkItem({ fullType = "Base.Lantern_Hurricane" .. kind .. "Lit", unlit = "Base.Lantern_Hurricane" .. kind,
                        tags = { LitLantern = true }, name = name, customName = name ~= nil })
    end
    local function nameOf(item) return item.customName and item.name or nil end

    eq("unlit type", IPers.unlitType(litCandle()), "Base.Candle")
    eq("unlit type gets module", IPers.unlitType(mkItem({ unlit = "Candle" })), "Base.Candle")
    eq("unlit item has none", IPers.unlitType(candle()), nil)

    for _, kind in ipairs({ "", "_Copper", "_Forged", "_Gold", "_Silver" }) do
        local out = litLantern(kind)
        eq("light lantern" .. kind, IPers.carryLight(lantern(kind, "Old Glow"), out) and nameOf(out),
            "Old Glow (Lit)")
        local lit = out
        out = lantern(kind)
        eq("light and put out lantern" .. kind, IPers.carryLight(lit, out) and nameOf(out), "Old Glow")
        out = lantern(kind)
        eq("put out lantern" .. kind, IPers.carryLight(litLantern(kind, "Old Glow"), out) and nameOf(out), "Old Glow")
        out = lantern(kind)
        eq("refill lantern" .. kind, IPers.carryLight(lantern(kind, "Old Glow"), out) and nameOf(out), "Old Glow")
    end
    local marked, dark = litLantern(""), lantern("")
    IPers.giveMarks(marked, { { method = "etch", kind = "image", text = "Glow" } })
    eq("put out: markings alone carry", IPers.carryLight(marked, dark), true)
    eq("put out: marking", IPers.getMarks(dark)[1].text, "Glow")
    eq("another lantern", IPers.carryLight(lantern("_Gold", "Old Glow"), litLantern("_Copper")), false)
    eq("no custom name", IPers.carryLight(candle(), litCandle()), false)
    eq("new item already named", IPers.carryLight(candle("A"), litCandle("B")), false)
    eq("not a light source", IPers.carryLight(
        mkItem({ fullType = "Base.Bowl", name = "Mine", customName = true }), mkItem({ fullType = "Base.Bowl" })), false)
    eq("no source", IPers.carryLight(nil, candle()), false)

    -- Restoring a name in multiplayer: the server's copy gets what SyncItemFieldsPacket carries. It has the name only
    -- while the item has a custom one, and mod data only if there is some.
    local function onServer(item)
        local copy = mkItem({ fullType = item:getFullType(), name = item.name, unlit = item.unlit })
        item.hasModData = function(self) return self.md ~= nil and next(self.md) ~= nil end
        item.syncItemFields = function(self)
            copy.customName = self.customName
            if self.customName then copy.name = self.name end
            if self:hasModData() then
                copy.md = {}
                for k, v in pairs(self.md) do copy.md[k] = v end
            end
        end
        return copy
    end
    for _, case in ipairs({ { mkItem({ fullType = "Base.BaseballBat", name = "Baseball Bat" }), "Old Faithful" },
            { litLantern(""), "Old Glow (Lit)" } }) do
        local item, shown = case[1], case[2]
        local default, copy = item.name, onServer(item)
        IPers.setCustomName(item, (shown:gsub(" %(Lit%)", "")))
        item:syncItemFields()
        eq("server: " .. shown, copy.name .. tostring(copy.customName), shown .. "true")
        IPers.clearCustomName(item, default)
        item:syncItemFields()
        eq("server: restored from " .. shown, copy.name .. tostring(copy.customName), default .. "false")
        eq("server: " .. shown .. " doesn't come back", IPers.restoreName(copy), false)
    end

    -- "(Lit)" in the name.
    local glow = litLantern("")
    IPers.setCustomName(glow, "Old Glow")
    eq("rename while lit", nameOf(glow), "Old Glow (Lit)")
    eq("rename box hides (Lit)", IPers.nameToEdit(glow), "Old Glow")
    IPers.setCustomName(glow, "New Glow (Lit)")
    eq("typed (Lit) isn't doubled", nameOf(glow), "New Glow (Lit)")
    eq("typed (Lit) hidden too", IPers.nameToEdit(glow), "New Glow")
    litText = "%1 (an)"
    local out = lantern("")
    IPers.carryLight(glow, out)
    eq("put out in another language", nameOf(out), "New Glow")
    litText = "%1 (Lit)"
    glow:setName("Someone else's name")
    eq("renamed by something else", IPers.customName(glow), "Someone else's name")
    IPers.clearCustomName(glow, "Hurricane Lantern (Lit)")
    eq("restore: no custom name", nameOf(glow), nil)
    eq("restore: name", glow.name, "Hurricane Lantern (Lit)")
    eq("restore: stored name gone", glow:getModData()[IPers.NAME_KEY], false)
    getScriptManager = function()
        return { getItem = function(_, fullType)
            return { getDisplayName = function() return fullType == "Base.Lantern_Hurricane" and "Hurricane Lantern" end }
        end }
    end
    eq("rename box: unnamed lit lantern", IPers.nameToEdit(glow), "Hurricane Lantern")
    getScriptManager = oldScripts
    local unlit = lantern("")
    IPers.setCustomName(unlit, "Old Glow")
    eq("unlit: name as typed", nameOf(unlit), "Old Glow")
    eq("unlit: no stored name", unlit:getModData()[IPers.NAME_KEY], nil)

    -- Crafting: Crafting.lua's hook.
    local lighter = mkItem({ fullType = "Base.Lighter", name = "Sparky", customName = true })
    local handedOut = {}
    Actions = { addOrDropItem = function(_, item) handedOut[#handedOut + 1] = { item, nameOf(item) } end }
    ISHandcraftAction = {}
    function ISHandcraftAction:performRecipe()
        Actions.addOrDropItem(nil, self.output)
    end
    package.preload["Entity/TimedActions/ISHandcraftAction"] = function() end
    package.preload["ActionManager"] = function() end
    package.loaded["ItemPersonalization/Crafting"] = nil
    require "ItemPersonalization/Crafting"
    local function craft(output, ...)
        local inputs = {}
        for _, it in ipairs({ ... }) do inputs[#inputs + 1] = { destroy = it ~= lighter, partial = it == lighter, items = { it } } end
        local data = mkCraftData(inputs)
        local logic = { getRecipeData = function() return data end,
                        getCreatedOutputItems = function(_, items) items:add(output) end }
        ISHandcraftAction.performRecipe({ logic = logic, output = output })
        return handedOut[#handedOut][2]
    end
    eq("craft: light a candle, named before it's sent", craft(litCandle(), candle("Wick"), lighter), "Wick (Lit)")
    eq("craft: put out a candle", craft(candle(), litCandle("Wick")), "Wick")
    local lit, wick = litCandle(), candle()
    IPers.giveMarks(wick, { { method = "etch", kind = "image", text = "Glow" } })
    craft(lit, wick, lighter)
    eq("craft: light a marked candle", #IPers.getMarks(lit), 1)
    local out = candle()
    craft(out, lit)
    eq("craft: put out a marked candle", #IPers.getMarks(out), 1)
    eq("craft: refill a lantern", craft(lantern("_Gold"), lantern("_Gold", "Goldie"),
        mkItem({ fullType = "Base.PetrolCan", name = "Gas", customName = true })), "Goldie")
    eq("craft: unnamed candle", craft(litCandle(), candle(), lighter), nil)
    eq("craft: something else", craft(mkItem({ fullType = "Base.Nails" }),
        mkItem({ fullType = "Base.NailsBox", name = "Box", customName = true, weight = 5 })), nil)

    -- Timed actions: LightSources.lua.
    local inv, sent = mkInventory({}), {}
    local character = mkChar(inv)
    sendAddItemToContainer = function(_, item) sent[#sent + 1] = nameOf(item) or "default" end
    sendReplaceItemInContainer = function(_, _, item) sent[#sent + 1] = nameOf(item) or "default" end
    ISDropWorldItemAction, ISTransferAction = {}, {}
    local dropFails = false
    function ISDropWorldItemAction:complete()
        if dropFails then error("vanilla failed") end
        if self.item.fullType == "Base.CandleLit" then
            local new = candle()
            sendAddItemToContainer(inv, new)
            self.item = new
        end
        return true
    end
    function ISTransferAction:transferItem(_, item, _, _, _)
        if item.fullType == "Base.CandleLit" then return candle() end
        return item
    end
    package.preload["TimedActions/ISDropWorldItemAction"] = function() end
    package.preload["TimedActions/ISTransferAction"] = function() end
    require "ItemPersonalization/LightSources"

    sendReplaceItemInContainer(inv, litLantern("", "Old Glow"), lantern(""))
    eq("put out: named before it's sent", sent[#sent], "Old Glow")
    sendReplaceItemInContainer(inv, litLantern(""), lantern(""))
    eq("put out: default name", sent[#sent], "default")
    local function waxed()
        local lit = litCandle()
        IPers.giveMarks(lit, { { method = "paint", kind = "image", text = "Wax" } })
        return lit
    end
    local function waxOf(it)
        local m = IPers.getMarks(it)[1]
        return m and m.text
    end
    local wax = candle()
    sendReplaceItemInContainer(inv, waxed(), wax)
    eq("put out: candle's marking", waxOf(wax), "Wax")
    wax = { character = character, item = waxed() }
    ISDropWorldItemAction.complete(wax)
    eq("drop: unnamed candle's marking", waxOf(wax.item), "Wax")
    eq("move: candle's marking", waxOf(ISTransferAction:transferItem(character, waxed(), {}, {}, nil)), "Wax")
    sendReplaceItemInContainer(inv, mkItem({ name = "Mine", customName = true }), mkItem({ fullType = "Base.Other" }))
    eq("other replaced item untouched", sent[#sent], "default")

    local drop = { character = character, item = litCandle("Wick") }
    eq("drop: vanilla result returned", ISDropWorldItemAction.complete(drop), true)
    eq("drop: named before it's sent", sent[#sent], "Wick")
    eq("drop: item on the floor", nameOf(drop.item), "Wick")
    ISDropWorldItemAction.complete({ character = character, item = litCandle() })
    eq("drop: default name", sent[#sent], "default")
    sendAddItemToContainer(inv, candle())
    eq("send after a drop untouched", sent[#sent], "default")
    dropFails = true
    eq("drop: vanilla error passes through",
        pcall(ISDropWorldItemAction.complete, { character = character, item = litCandle("Wick") }), false)
    dropFails = false
    sendAddItemToContainer({}, candle())
    eq("stale note: other container untouched", sent[#sent], "default")
    ISDropWorldItemAction.complete({ character = character, item = mkItem() })
    sendAddItemToContainer(inv, candle())
    eq("stale note: cleared by the next drop", sent[#sent], "default")

    eq("move: unlit item named", nameOf(ISTransferAction:transferItem(character, litCandle("Wick"), {}, {}, nil)), "Wick")
    local bowlItem = mkItem({ fullType = "Base.Bowl" })
    eq("move: other item returned as is", ISTransferAction:transferItem(character, bowlItem, {}, {}, nil), bowlItem)
    ItemTag.LIT_LANTERN, ItemTag.UNLIT_LANTERN = oldLit, oldUnlit
    getText = oldGetText
end)()

-- Thin items -------------------------------------------------------------------------------------
;(function()
    ItemTag.FISHING_LINE, ItemTag.TWINE, ItemTag.WIRE = "FishingLine", "Twine", "Wire"
    for _, tag in ipairs({ "Thread", "FishingLine", "Twine", "Wire" }) do
        local thin = mkItem({ fullType = "Mod.Reel", tags = { [tag] = true } })
        eq("thin by tag: " .. tag, IPers.isEtchable(thin) or IPers.isEmbroiderable(thin) or IPers.isPaintable(thin), false)
        eq("thin but renamable: " .. tag, IPers.isRenamable(thin), true)
    end
    for _, t in ipairs({ "String", "Yarn", "AnimalSinew", "ElectricWire", "BarbedWire", "SteelWool" }) do
        eq("thin by type: " .. t, IPers.isPaintable(mkItem({ fullType = "Base." .. t })), false)
    end
    eq("a stick isn't thin", IPers.isPaintable(mkItem({ fullType = "Base.WoodenStick2" })), true)
end)()

-- Tiny items -------------------------------------------------------------------------------------
;(function()
    ItemTag.IS_SEED, ItemTag.FISHING_HOOK = "IsSeed", "FishingHook"
    ItemTag.SEWING_NEEDLE = ItemTag.SEWING_NEEDLE or "SewingNeedle"
    for _, name in ipairs({ "IS_SEED", "SEWING_NEEDLE", "FISHING_HOOK" }) do
        local tag = ItemTag[name]
        local tiny = mkItem({ fullType = "Mod.Bit", tags = { [tag] = true } })
        eq("tiny by tag: " .. name, IPers.isEtchable(tiny) or IPers.isEmbroiderable(tiny) or IPers.isPaintable(tiny), false)
        eq("tiny but renamable: " .. name, IPers.isRenamable(tiny), true)
    end
    for _, t in ipairs({ "Nails", "Screws", "Paperclip", "GoldScrap", "SilverScrap", "GolfTee", "CigaretteSingle",
                         "CigaretteRolled", "Cigarillo", "SutureNeedle", "Amethyst", "Diamond", "Emerald",
                         "Ruby", "Sapphire", "Quicklime" }) do
        eq("tiny by type: " .. t, IPers.isPaintable(mkItem({ fullType = "Base." .. t })), false)
    end
    for _, t in ipairs({ "Crystal", "Key1", "GoldCoin", "Dice" }) do
        eq("light but markable: " .. t, cutMethod(mkItem({ fullType = "Base." .. t })) ~= nil, true)
    end
end)()

-- Names and markings through filling, crafting, and evolved recipes ---------------------------------
;(function()
    local oldGetText = getText
    local texts = { IGUI_IPers_DirtName = "%1 of Dirt", IGUI_IPers_SandName = "%1 of Sand",
                    IGUI_IPers_IronName = "%1 with Iron", IGUI_IPers_LitName = "%1 (Lit)",
                    IGUI_IPers_ConcreteName = "%1 of Concrete", IGUI_IPers_PlasterName = "%1 of Plaster",
                    IGUI_IPers_BrainTanName = "%1 of Brain Tan", IGUI_IPers_TobaccoName = "%1 with Tobacco" }
    getText = function(key, ...)
        if not texts[key] then return oldGetText(key, ...) end
        local name = ...
        return (texts[key]:gsub("%%1", function() return name end))
    end
    local function item(fullType, opts)
        opts = opts or {}
        opts.fullType = "Base." .. fullType
        opts.customName = opts.name ~= nil
        return mkItem(opts)
    end
    local function mark(it, ...)
        local marks = {}
        for i, text in ipairs({ ... }) do marks[i] = { method = "paint", kind = "image", text = text } end
        IPers.giveMarks(it, marks)
        return it
    end
    local function marksOf(it)
        local texts_ = {}
        for i, m in ipairs(IPers.getMarks(it)) do texts_[i] = m.text end
        return table.concat(texts_, ",")
    end
    local function nameOf(it) return it.customName and it.name or nil end
    -- Vanilla's use-up: a new item of the empty type with the "condition:" keys and a default name.
    local function useUp(it, emptyType)
        local new = mkItem({ fullType = emptyType, name = "Default" })
        for k, v in pairs(it:getModData()) do
            if tostring(k):sub(1, 10) == "condition:" then new:getModData()[k] = v end
        end
        return new
    end

    -- Sacks.
    local function sack(name) return item("EmptySandbag", { name = name, weight = 0.1 }) end
    local function dirt() return item("Dirtbag", { rod = "Base.EmptySandbag", weight = 5 }) end
    local full, source = dirt(), mark(sack("Black Hole"), "X")
    eq("fill: carried", IPers.carryFilled(source, full), true)
    eq("fill: name", nameOf(full), "Black Hole of Dirt")
    eq("fill: markings", marksOf(full), "X")
    eq("fill: rename box", IPers.nameToEdit(full), "Black Hole")
    IPers.setCustomName(full, "Pit of Dirt")
    eq("fill: typed suffix not doubled", nameOf(full), "Pit of Dirt")
    IPers.setCustomName(full, "Bob's Bag")
    local empty = useUp(full, "Base.EmptySandbag")
    eq("emptied: markings", marksOf(empty), "X")
    eq("emptied: restored", IPers.restoreName(empty), true)
    eq("emptied: name", nameOf(empty), "Bob's Bag")
    eq("emptied: once", IPers.restoreName(empty), false)
    local sand = item("Sandbag", { rod = "Base.EmptySandbag", weight = 5 })
    IPers.carryFilled(empty, sand)
    eq("refilled: name", nameOf(sand), "Bob's Bag of Sand")
    IPers.clearCustomName(sand, "Sack of Sand")
    eq("original name: nothing comes back", IPers.restoreName(useUp(sand, "Base.EmptySandbag")), false)
    local other = dirt()
    IPers.carryFilled(item("WheatSack", { name = "Grain" }), other)
    eq("fill: another kind of sack", nameOf(other), "Grain of Dirt")
    eq("fill: plain sack", IPers.carryFilled(sack(), dirt()), false)

    local sent, inv, throwNext = {}, mkInventory({}), false
    local character = mkChar(inv)
    sendAddItemToContainer = function(_, it) sent[#sent + 1] = { nameOf(it), marksOf(it) } end
    ISShovelGround, ISGetCompost = {}, {}
    function ISShovelGround:complete()
        if throwNext then error("vanilla failed") end
        self.emptyBag.container = nil
        sendAddItemToContainer(inv, item("Worm"))
        sendAddItemToContainer(inv, dirt())
        return true
    end
    function ISGetCompost:complete()
        self.item.container = nil
        sendAddItemToContainer(inv, item("CompostBag", { rod = "Base.EmptySandbag" }))
        return true
    end
    package.preload["BuildingObjects/TimedActions/ISShovelGround"] = function() end
    package.preload["TimedActions/ISGetCompost"] = function() end
    require "ItemPersonalization/Sacks"
    local bag = mark(sack("Hole"), "Y")
    bag.container = inv
    eq("shovel: vanilla result", ISShovelGround.complete({ character = character, emptyBag = bag }), true)
    eq("shovel: other items untouched", sent[1][1], nil)
    eq("shovel: named before it's sent", sent[2][1], "Hole of Dirt")
    eq("shovel: marked before it's sent", sent[2][2], "Y")
    bag = mark(sack(), "Z")
    ISGetCompost.complete({ character = character, item = bag })
    eq("compost: marked", sent[3][2], "Z")
    throwNext = true
    pcall(ISShovelGround.complete, { character = character, emptyBag = mark(sack("Stuck"), "Q") })
    ISGetCompost.complete({ character = character, item = sack() })
    eq("sack: stale note cleared", sent[4][1], nil)

    -- Magazines: Magazines.lua keeps their name and markings in the gun.
    local gun = item("Pistol")
    function gun:isContainsClip() return self.clip == true end
    function gun:setContainsClip(clip) self.clip = clip end
    ISInsertMagazine, ISEjectMagazine = {}, {}
    function ISInsertMagazine:loadAmmo() self.gun:setContainsClip(true) end
    local ejected
    function ISEjectMagazine:unloadAmmo()
        if not self.gun:isContainsClip() then return end
        ejected = item("9mmClip", { category = "Ammo", weight = 0.2 })
        self.gun:setContainsClip(false)
        sendAddItemToContainer(inv, ejected)
    end
    package.preload["TimedActions/ISInsertMagazine"] = function() end
    package.preload["TimedActions/ISEjectMagazine"] = function() end
    require "ItemPersonalization/Magazines"
    local function clip(name) return item("9mmClip", { category = "Ammo", weight = 0.2, name = name }) end
    local function cycle(magazine)
        ISInsertMagazine.loadAmmo({ character = character, gun = gun, magazine = magazine })
        ISEjectMagazine.unloadAmmo({ character = character, gun = gun })
        return ejected
    end
    sent = {}
    eq("magazine: name kept", nameOf(cycle(clip("Last Resort"))), "Last Resort")
    eq("magazine: named before it's sent", sent[1][1], "Last Resort")
    eq("magazine: gun keeps nothing", gun:getModData()[IPers.MAGAZINE_KEY], nil)
    eq("magazine: gun's own name untouched", nameOf(gun), nil)
    eq("magazine: plain one stays plain", nameOf(cycle(clip())), nil)
    eq("magazine: markings kept", marksOf(cycle(mark(clip(), "M"))), "M")
    ISInsertMagazine.loadAmmo({ character = character, gun = gun, magazine = clip("Old") })
    eq("magazine: next one replaces it", nameOf(cycle(clip())), nil)
    ISInsertMagazine.loadAmmo({ character = character, gun = gun, magazine = clip("Gone") })
    gun.clip = false
    ISEjectMagazine.unloadAmmo({ character = character, gun = gun })
    sendAddItemToContainer(inv, item("Worm"))
    eq("magazine: no eject, no name on other items", sent[#sent][1], nil)

    local magazine = clip()
    magazine.maxAmmo = 15
    eq("magazine: etchable", IPers.isEtchable(magazine), true)
    eq("magazine: paintable", IPers.isPaintable(magazine), true)
    eq("magazine: one slot", IPers.maxMarks(magazine), 1)
    local round = item("Bullets9mm", { category = "Ammo", weight = 0.02 })
    eq("round: not markable", IPers.isEtchable(round) or IPers.isPaintable(round), false)

    -- Evolved recipes: the dish keeps vanilla's name, the pot's own name waits.
    local function soup(name) return item("PotOfSoupRecipe", { class = "Food", rou = "Pot", name = name, weight = 3 }) end
    local pot, dish = mark(item("Pot", { name = "Ma's Pot" }), "Ma"), soup("Beef Soup")
    IPers.carryFilled(pot, dish)
    eq("soup: markings", marksOf(dish), "Ma")
    eq("soup: vanilla's name", nameOf(dish), "Beef Soup")
    IPers.setCustomName(dish, "Sunday Soup")
    eq("soup: nothing restored while full", IPers.restoreName(dish), false)
    local eaten = useUp(dish, "Base.Pot")
    IPers.restoreName(eaten)
    eq("eaten: the pot's name", nameOf(eaten), "Ma's Pot")
    eq("eaten: markings", marksOf(eaten), "Ma")
    eaten = useUp(soup("Beef Soup"), "Base.Pot")
    eq("eaten: a dish never names the pot", IPers.restoreName(eaten), false)
    local wasServer = isServer
    isServer = function() return true end
    ISAddItemInRecipe = {}
    function ISAddItemInRecipe:complete() self.baseItem = self.result or self.baseItem; return true end
    package.preload["TimedActions/ISAddItemInRecipe"] = function() end
    require "ItemPersonalization/EvolvedRecipes"
    local bread, sandwich = mark(item("Baguette", { class = "Food" }), "B"), item("BaguetteSandwich", { class = "Food" })
    eq("evolved: vanilla result", ISAddItemInRecipe.complete({ baseItem = bread, result = sandwich }), true)
    eq("evolved: no container", marksOf(sandwich), "B")
    eq("evolved: synced", sandwich.synced, 1)
    ISAddItemInRecipe.complete({ baseItem = sandwich })
    eq("evolved: later ingredients leave it alone", sandwich.synced, 1)
    isServer = wasServer
    -- A stew cooked in stages stays the same pot.
    local pasta = item("PastaPot", { class = "Food", rou = "Base.Pot" })
    IPers.carryFilled(dish, pasta)
    eaten = useUp(pasta, "Base.Pot")
    IPers.restoreName(eaten)
    eq("dish to dish: the pot's name still waits", nameOf(eaten), "Ma's Pot")

    -- Crafting, through the hook.
    local handedOut
    local vanillaAdd = function(_, it) handedOut[#handedOut + 1] = it end
    Actions = { addOrDropItem = vanillaAdd }
    ISHandcraftAction = {}
    function ISHandcraftAction:performRecipe()
        for _, out in ipairs(self.outputs) do Actions.addOrDropItem(nil, out) end
    end
    package.loaded["ItemPersonalization/Crafting"] = nil
    require "ItemPersonalization/Crafting"
    local function craft(inputs, ...)
        local outputs, data = { ... }, mkCraftData(inputs, inputs.tags)
        handedOut = {}
        local logic = { getRecipeData = function() return data end,
                        getCreatedOutputItems = function(_, l) for _, o in ipairs(outputs) do l:add(o) end end }
        ISHandcraftAction.performRecipe({ logic = logic, outputs = outputs })
        return ...
    end
    local function plank(weight, ...) return mark(item("Plank", { weight = weight }), ...) end

    local out = craft({ { items = { plank(3, "A") } },
        { items = { mark(item("Hammer", { name = "Thor" }), "H") }, keep = true },
        { items = { mark(item("Tape", { name = "Sticky" }), "T") }, partial = true },
        { items = { mark(item("Log"), "L") }, fuel = true },
        { items = { mark(item("Jug"), "J") }, fluid = true } }, item("Chair", { weight = 3 }))
    eq("craft: only the used-up item counts", marksOf(out), "A")
    eq("craft: kept items and fuel pass no name", nameOf(out), nil)
    out = craft({ { items = { item("LongStick", { name = "Staff" }) } } }, item("Spear"))
    eq("craft: one item into one keeps the name", nameOf(out), "Staff")
    out = craft({ { items = { item("Blade", { name = "Edge" }) } }, { items = { item("Handle") } } }, item("Knife"))
    eq("craft: merged items pass no name", nameOf(out), nil)

    out = craft({ { items = { plank(1, "l1", "l2"), plank(3, "h1", "h2") } } }, item("Crate", { weight = 3 }))
    eq("merge: heavier first", marksOf(out), "l1,h1,h2")
    rolls = { 0.9, 0.1, 0.5, 0.2 }
    out = craft({ { items = { plank(1, "a", "b"), plank(1, "c", "d") } } }, item("Crate", { weight = 3 }))
    eq("merge: ties by chance", marksOf(out), "b,c,d")
    rolls = {}
    out = craft({ { items = { plank(1, "a", "b", "c"), plank(0.9, "d") } } }, item("Rod", { weight = 0.8 }))
    eq("merge: small product takes 2", #IPers.getMarks(out), 2)
    out = craft({ { items = { plank(1, "a", "b", "c") } } }, item("Rod", { weight = 0.8 }))
    eq("merge: one marked item keeps all", marksOf(out), "a,b,c")
    local ten = {}
    for i = 1, 10 do ten[i] = item("Chopsticks", { weight = 0.1 }) end
    mark(ten[4], "n")
    eq("merge: many small into one larger", marksOf(craft({ { items = ten } }, item("Spikes", { weight = 1 }))), "n")

    eq("smaller: 59% loses", marksOf(craft({ { items = { plank(10, "A") } } }, item("Toy", { weight = 5.9 }))), "")
    eq("smaller: 60% keeps", marksOf(craft({ { items = { plank(10, "A") } } }, item("Toy", { weight = 6 }))), "A")
    eq("smaller: two thirds keep", marksOf(craft({ { items = { plank(1.5, "A") } } }, item("Toy", { weight = 1 }))), "A")
    SandboxVars.ItemPersonalization.CraftSizeThreshold = 100
    local function umbrella(name, weight, custom, ...)
        return mark(item(name, { weight = weight, name = custom }), ...)
    end
    out = craft({ { items = { umbrella("UmbrellaRed", 1.5, "Parasol", "A", "B") } } }, umbrella("ClosedUmbrellaRed", 1))
    eq("umbrella: closed at any size", marksOf(out) .. " " .. tostring(nameOf(out)), "A,B Parasol")
    out = craft({ { items = { out } } }, umbrella("UmbrellaRed", 1.5))
    eq("umbrella: opened again", marksOf(out) .. " " .. tostring(nameOf(out)), "A,B Parasol")
    eq("umbrella: another color isn't the same",
        IPers.relationOf(umbrella("UmbrellaRed", 1.5), umbrella("ClosedUmbrellaBlue", 1)), nil)
    SandboxVars.ItemPersonalization.CraftSizeThreshold = 75
    eq("smaller: bat to short bat keeps at 75", marksOf(craft({ { items = { plank(2, "A") } } }, item("Toy", { weight = 1.5 }))), "A")
    SandboxVars.ItemPersonalization.CraftSizeThreshold = 76
    eq("smaller: and loses at 76", marksOf(craft({ { items = { plank(2, "A") } } }, item("Toy", { weight = 1.5 }))), "")
    SandboxVars.ItemPersonalization.CraftSizeThreshold = 80
    eq("smaller: rounding doesn't matter", marksOf(craft({ { items = { plank(1, "A") } } }, item("Toy", { weight = 0.79999995 }))), "A")
    SandboxVars.ItemPersonalization.CraftSizeThreshold = 100
    eq("smaller: same weight keeps at 100", marksOf(craft({ { items = { plank(2, "A") } } }, item("Toy", { weight = 2 }))), "A")
    SandboxVars.ItemPersonalization.CraftSizeThreshold = nil
    out = craft({ { items = { item("Log", { name = "Woody", weight = 9 }) } } }, item("Bucket", { weight = 2 }))
    eq("smaller: name lost too", nameOf(out), nil)
    SandboxVars.ItemPersonalization.CraftSizeThreshold = 0
    eq("smaller: turned off", marksOf(craft({ { items = { plank(10, "A") } } }, item("Toy", { weight = 1 }))), "A")
    SandboxVars.ItemPersonalization.CraftSizeThreshold = nil
    local p1, p2 = craft({ { items = { plank(1, "A") } } }, item("Half", { weight = 0.9 }), item("Half", { weight = 0.9 }))
    eq("split: lost", marksOf(p1) .. marksOf(p2), "")
    p1, p2 = craft({ { items = { item("Fillet", { weight = 1, name = "Fishy" }) } } }, item("Fillet"), item("Fillet"))
    eq("split into its own type: lost", nameOf(p1) or nameOf(p2), nil)
    p1, p2 = craft({ { items = { mark(item("Skirt_Long"), "S") } } }, item("RippedSheets", { weight = 0.1 }), item("Skirt"))
    eq("scraps: the main product gets the markings", marksOf(p1) .. "|" .. marksOf(p2), "|S")
    p1, p2 = craft({ { items = { plank(1, "1"), plank(1, "2") } } }, item("PlankPainted"), item("PlankPainted"))
    eq("as many out as in: one to one", marksOf(p1) .. "|" .. marksOf(p2), "1|2")
    eq("unmarkable product", marksOf(craft({ { items = { plank(1, "A") } } }, item("PlankBundle", { weight = 9 }))), "")

    -- The same item again.
    local function crucible(kind, name)
        return item("CeramicCrucible" .. kind, { name = name, rod = kind ~= "" and "Base.CeramicCrucible" or nil, weight = 5 })
    end
    local scrap = mark(item("IronBar", { weight = 20, name = "Bar" }), "bar")
    out = craft({ { items = { mark(crucible("", "Hot Stuff"), "C") }, destroy = true }, { items = { scrap }, destroy = true } }, crucible("_Iron"))
    eq("crucible filled: its own markings only", marksOf(out), "C")
    eq("crucible filled: name", nameOf(out), "Hot Stuff with Iron")
    out = craft({ { items = { out }, destroy = true }, { items = { scrap }, destroy = true } }, crucible("_Iron"))
    eq("crucible topped up", nameOf(out) .. marksOf(out), "Hot Stuff with IronC")
    out = craft({ { items = { out }, destroy = true } }, crucible(""))
    eq("crucible emptied", nameOf(out) .. marksOf(out), "Hot StuffC")
    -- Other containers whose names say what's in them.
    for _, c in ipairs({ { "Bucket", "BucketConcreteFull", "Bucket", "Concrete" },
                         { "BucketEmpty", "BucketConcreteFull", "Bucket", "Concrete" },
                         { "BucketCarved", "BucketCarvedPlasterFull", "BucketCarved", "Plaster" } }) do
        local mixed = item(c[2], { rod = "Base." .. c[3], weight = 5 })
        craft({ { items = { mark(item(c[1], { name = "Old Pail" }), "B") }, destroy = true },
                { items = { mark(item("ConcretePowder", { weight = 5 }), "P") } } }, mixed)
        eq(c[1] .. " filled", tostring(nameOf(mixed)) .. "|" .. marksOf(mixed), "Old Pail of " .. c[4] .. "|B")
        local used = useUp(mixed, "Base." .. c[3])
        IPers.restoreName(used)
        eq(c[1] .. " emptied", tostring(nameOf(used)) .. "|" .. marksOf(used), "Old Pail|B")
    end
    for _, bowl in ipairs({ "Bowl", "ClayBowl" }) do
        local tan = craft({ { items = { item(bowl, { name = "Dish" }) }, destroy = true } }, item("BrainTan"))
        eq(bowl .. " of brain tan", nameOf(tan), "Dish of Brain Tan")
        eq(bowl .. " back from tanning", nameOf(craft({ { items = { tan } } }, item("Bowl"))), "Dish")
    end
    local pipe = craft({ { items = { item("SmokingPipe", { name = "Puffer" }) }, destroy = true } },
        item("SmokingPipe_Tobacco", { class = "Food", rou = "Base.SmokingPipe" }))
    eq("pipe filled", nameOf(pipe), "Puffer with Tobacco")
    pipe = useUp(pipe, "Base.SmokingPipe")
    IPers.restoreName(pipe)
    eq("pipe smoked", nameOf(pipe), "Puffer")
    -- Every type has a text that's in the translation file.
    local file = assert(io.open("Contents/mods/ItemPersonalization/42/media/lua/shared/Translate/EN/IG_UI.json"))
    local json = file:read("*a")
    file:close()
    for fullType, key in pairs(IPers.CONTENTS_NAMES) do
        eq("contents text: " .. fullType, json:find('"' .. key .. '": "%1 ', 1, true) ~= nil, true)
    end
    out = craft({ { items = { mark(item("Saw", { name = "Rusty" }), "S") } }, { items = { mark(item("Blade"), "B") } } }, item("Saw"))
    eq("new blade: same saw", nameOf(out) .. marksOf(out), "RustyS")
    local mugFull = craft({ { items = { mark(item("Mugl", { name = "Joe" }), "M") }, destroy = true } },
        item("HotDrink", { class = "Food", rou = "Base.Mugl" }))
    eq("coffee: markings, no name yet", marksOf(mugFull) .. tostring(nameOf(mugFull)), "Mnil")
    eaten = useUp(mugFull, "Base.Mugl")
    IPers.restoreName(eaten)
    eq("coffee drunk: mug's name", nameOf(eaten), "Joe")
    local bowls = { item("SoupBowl", { class = "Food", rou = "Base.Bowl" }), item("SoupBowl", { class = "Food", rou = "Base.Bowl" }),
                    item("Pot") }
    craft({ { items = { mark(item("Bowl"), "b1"), mark(item("Bowl"), "b2") }, destroy = true },
            { items = { dish }, itemCount = true } }, bowls[1], bowls[2], bowls[3])
    eq("bowls of soup", marksOf(bowls[1]) .. "|" .. marksOf(bowls[2]) .. "|" .. marksOf(bowls[3]), "b1|b2|Ma")
    eq("bowls of soup: the pot's name is back", nameOf(bowls[3]), "Ma's Pot")
    out = craft({ { items = { mark(item("Bowl", { name = "Dish" }), "bw") }, itemCount = true } }, item("CakeBatter", { weight = 0.3 }))
    p1, p2 = craft({ { items = { out } }, { items = { mark(item("BakingPan"), "pan") }, destroy = true } },
        item("CakePrep", { class = "Food", rou = "Base.BakingPan" }), item("Bowl"))
    eq("batter: the pan stays with the cake, the bowl comes back", marksOf(p1) .. "|" .. marksOf(p2) .. "|" .. tostring(nameOf(p2)),
        "pan|bw|Dish")

    -- Firing pottery.
    local function unfired(kind, ...) return mark(item(kind .. "Unfired"), ...) end
    p1, p2 = craft({ { items = { unfired("ClayBrick", "1"), unfired("ClayBrick", "2") } }, { items = { mark(item("Log"), "L") }, fuel = true } },
        item("ClayBrick", { weight = 0.1 }), item("ClayBrick", { weight = 0.1 }))
    eq("fired: one to one at any size", marksOf(p1) .. "|" .. marksOf(p2), "1|2")
    eq("back to clay: wiped", marksOf(craft({ { items = { unfired("ClayBowl", "A") } } }, item("Clay"))), "")
    local vase = mark(item("ClayBowl"), "own")
    craft({ { items = { unfired("ClayBowl", "A") } } }, vase)
    eq("marked product untouched", marksOf(vase), "own")
    local src = unfired("ClayBowl", "A")
    out = craft({ { items = { src } } }, item("ClayBowl"))
    eq("markings are copies", IPers.getMarks(out)[1] ~= IPers.getMarks(src)[1], true)

    -- Remade: nothing's left of the item's surface, and it's no longer what it was.
    p1, p2 = craft({ { items = { mark(item("Limestone", { tags = { Limestone = true } }), "1"),
        mark(item("Limestone", { tags = { Limestone = true } }), "2") } }, tags = { "KilnSmall" } }, item("Quicklime"), item("Quicklime"))
    eq("limestone to quicklime: no markings", marksOf(p1) .. "|" .. marksOf(p2), "|")
    eq("limestone as flux", marksOf(craft({ { items = { mark(item("Limestone", { tags = { Limestone = true } }), "1") } } },
        item("SteelBar"))), "")
    out = craft({ { items = { mark(item("SteelBar", { metal = true, name = "Barry" }), "A") } }, tags = { "AdvancedForge" } }, item("SwordBlade"))
    eq("forged: no markings or name", marksOf(out) .. tostring(nameOf(out)), "nil")
    out = craft({ { items = { mark(item("Gloves"), "G") } }, { items = { mark(item("SteelScrapPlate", { metal = true }), "P") } },
        tags = { "Forge" } }, item("Gloves_Metal"))
    eq("forged: what isn't metal keeps them", marksOf(out), "G")
    out = craft({ { items = { mark(item("SmallSheetMetal", { metal = true }), "A") } }, tags = { "InHandCraft", "Welding" } }, item("SheetMetal"))
    eq("worked cold: markings stay", marksOf(out), "A")
    eq("melted", marksOf(craft({ { items = { mark(item("Mold"), "A") } }, tags = { "Furnace" } }, item("Anvil"))), "")
    eq("spun or stuffed", marksOf(craft({ { items = { mark(item("WoolRaw"), "A") } } }, item("Pillow_Crafted"))), "")
    eq("clay shaped", marksOf(craft({ { items = { mark(item("Clay"), "A") } } }, item("ClayBowlUnfired"))), "")
    -- MyMod.WaxTablet was set to clay above.
    eq("other mod's clay shaped",
        marksOf(craft({ { items = { mark(mkItem({ fullType = "MyMod.WaxTablet" }), "A") } } }, item("Clay"))), "")
    eq("other mod's clay made into something else",
        marksOf(craft({ { items = { mark(mkItem({ fullType = "MyMod.WaxTablet" }), "A") } } }, item("Toy"))), "A")
    eq("scrapped", marksOf(craft({ { items = { mark(item("Pager"), "A") } } }, item("ElectronicsScrap"))), "")
    eq("made of scrap, but not scrap", marksOf(craft({ { items = { mark(item("Blade"), "A") } } }, item("Sword_Scrap"))), "A")

    -- Items made of parts: each marking stays with its part (Parts.lua).
    local function partsOf(it)
        local parts = {}
        for i, m in ipairs(IPers.getMarks(it)) do parts[i] = m.text .. "=" .. tostring(m.part) end
        return table.concat(parts, " ")
    end
    local function knife()
        return craft({ { items = { mark(item("LargeKnifeBlade", { weight = 1 }), "blade") }, handle = true, sharp = true },
            { items = { mark(item("SmallHandle", { weight = 0.5 }), "grip") } } }, item("LargeKnife", { weight = 1.2, onBreak = "OnBreak.LargeKnife" }))
    end
    local function spear(head, stick)
        return craft({ { items = { head }, head = true, sharp = true }, { items = { stick }, handle = true },
            { items = { mark(item("LeatherStrips", { weight = 0.1 }), "strip") } } },
            item("SpearLargeKnife", { weight = 0.5, onBreak = "OnBreak.SpearLargeKnife" }))
    end
    out = knife()
    eq("parts: a knife's", partsOf(out), "blade=head:Base.LargeKnifeBlade grip=handle:Base.SmallHandle")
    local function stick() return mark(item("LongStick", { weight = 2 }), "s1", "s2", "s3") end
    local pike = spear(out, stick())
    eq("parts: all shown, whatever fits", #IPers.tooltipLines(pike), 6)
    eq("parts: of a part", IPers.getMarks(pike)[2].part, "head:Base.LargeKnife/handle:Base.SmallHandle")
    eq("parts: no room for more on the stick", IPers.hasRoom(pike, "handle:Base.LongStick"), false)
    eq("parts: room on the blade", IPers.hasRoom(pike, "head:Base.LargeKnife/head:Base.LargeKnifeBlade"), true)
    p1, p2 = craft({ { items = { pike } } }, item("LargeKnife", { weight = 1.2, onBreak = "OnBreak.LargeKnife" }),
        item("LongStick", { weight = 2 }))
    eq("taken apart: the knife's own, with its parts", partsOf(p1), "blade=head:Base.LargeKnifeBlade grip=handle:Base.SmallHandle")
    eq("taken apart: the stick's own", partsOf(p2), "s1=nil s2=nil s3=nil")
    out = craft({ { items = { p1 } } }, item("LargeKnifeBlade", { weight = 1 }))
    eq("dismantled: the blade's own, the handle's are gone", partsOf(out), "blade=nil")
    -- Pieces of other types than the parts went by their role.
    p1, p2 = craft({ { items = { spear(mark(item("LargeKnife_Old"), "old"), stick()) } } }, item("LargeKnife"), item("LongStick_Broken"))
    eq("taken apart: by role", marksOf(p1) .. "|" .. marksOf(p2), "old|s1,s2,s3")
    -- Markings on the whole item: to the heaviest piece that takes them.
    local plain = item("SpearLargeKnife", { weight = 3, onBreak = "OnBreak.SpearLargeKnife" })
    IPers.adminAddMark(plain, "weld", "image", "W")
    IPers.adminAddMark(plain, "paint", "image", "P", { r = 1, g = 0, b = 0 })
    p1, p2 = craft({ { items = { plain } } }, item("LargeKnife", { weight = 2, metal = true }), item("LongStick", { weight = 2.5 }))
    eq("taken apart: markings on the whole item", marksOf(p1) .. "|" .. marksOf(p2), "W|P")
    -- Work on a part's marking keeps it on its part.
    pike = spear(mark(item("SpearHead"), "head"), item("LongStick"))
    IPers.paintOver(pike, 1, IPers.markKey(IPers.getMarks(pike)[1]), { r = 0, g = 0, b = 0 })
    eq("parts: painted over", IPers.getMarks(pike)[1].part, "head:Base.SpearHead")
    IPers.scratchOut(pike, 1, IPers.markKey(IPers.getMarks(pike)[1]))
    eq("parts: scratched out", IPers.getMarks(pike)[1].kind .. IPers.getMarks(pike)[1].part, "scratchedhead:Base.SpearHead")
    -- More work on one item keeps its parts; what can't come apart merges them.
    out = craft({ { items = { knife() } } }, item("LargeKnife_Black", { weight = 1.2, onBreak = "OnBreak.LargeKnife" }))
    eq("parts: kept through other crafts", partsOf(out), "blade=head:Base.LargeKnifeBlade grip=handle:Base.SmallHandle")
    out = craft({ { items = { knife() } }, { items = { item("Frame") } } }, item("Trophy", { weight = 3 }))
    eq("parts: merged for good", partsOf(out), "blade=nil grip=nil")
    -- Markings that were put on a part of the whole item go with it, also in the material they were made in.
    local function blank(name) return item(name, { weight = 3, onBreak = "OnBreak." .. name }) end
    local picked = blank("SpearLargeKnife")
    IPers.addEtching(picked, "image", "S", 5, "handle:Base.LongStick")
    IPers.addEtching(picked, "image", "G", 5, "head:Base.LargeKnife/handle:Base.SmallHandle")
    IPers.addWeld(picked, "image", "B", 5)
    p1, p2 = craft({ { items = { picked } } }, item("LargeKnife", { metal = true }), item("LongStick_Broken", { weight = 1.5 }))
    eq("picked part: back with the knife", partsOf(p1), "G=handle:Base.SmallHandle B=head:Base.LargeKnifeBlade")
    eq("picked part: back with the stick", partsOf(p2), "S=nil")
    eq("picked part: with its material", IPers.getMarks(p1)[1].material .. IPers.getMarks(p1)[2].material
        .. IPers.getMarks(p2)[1].material, "hardmetalhard")
    -- The part keeps the one name it has, or only some of its markings would come back.
    local sapling = craft({ { items = { item("LargeKnife") }, head = true }, { items = { mark(item("Sapling", { weight = 2 }), "old") },
        handle = true } }, blank("SpearLargeKnife"))
    eq("one name per part: listed as it is", IPers.partsOf(sapling)[3].id, "handle:Base.Sapling")
    eq("one name per part: no other", IPers.addEtching(sapling, "image", "new", 5, "handle:Base.LongStick"), false)
    eq("one name per part: added", IPers.addEtching(sapling, "image", "new", 5, "handle:Base.Sapling"), true)
    p1, p2 = craft({ { items = { sapling } } }, item("LargeKnife"), item("LongStick_Broken", { weight = 1.5 }))
    eq("one name per part: both come back", marksOf(p2), "old,new")
    -- The handle of a sword that comes back with a stump of its blade.
    local shares
    do
        local sword, shard = blank("Sword"), item("Sword_Shard")
        IPers.addEtching(sword, "image", "blade", 5, "head:Base.SwordBlade")
        IPers.addEtching(sword, "image", "grip", 5, "handle:Base.SmallHandle")
        local stump = item("Sword_Broken")
        shares = IPers.shareMarks(sword, IPers.getMarks(sword), { { item = shard, role = "head" }, { item = stump, role = "handle" } })
        eq("broken sword: the shard", shares[shard][1].text .. tostring(shares[shard][1].part), "bladenil")
        eq("broken sword: still on the handle", shares[stump][1].text .. tostring(shares[stump][1].part),
            "griphandle:Base.SmallHandle")
    end
    -- A belt that's cut up, one from before parts, and one that's sewn.
    local function belt() return item("Belt2", { weight = 0.2, metal = true }) end
    local function cutUp(it)
        local buckle, strips = craft({ { items = { it } } }, item("Buckle", { weight = 0.1 }),
            mkItem({ fullType = "Base.LeatherStrips", weight = 0.2, fabric = "Leather" }))
        return marksOf(buckle) .. "|" .. marksOf(strips)
    end
    local buckled = belt()
    IPers.addEtching(buckled, "image", "E")
    IPers.addScoring(buckled, "image", "S")
    eq("belt: on its parts", partsOf(buckled), "E=:Base.Buckle S=:Base.LeatherStrips")
    eq("belt: cut up", cutUp(buckled), "E|S")
    eq("belt: from before parts", cutUp((function()
        local old = belt()
        IPers.giveMarks(old, { { method = "etch", kind = "image", text = "E" }, { method = "score", kind = "image", text = "S" } })
        return old
    end)()), "E|S")
    local sewn = craft({ { items = { mark(item("LeatherStrips", { weight = 0.2 }), "L") }, destroy = true },
        { items = { mark(item("Buckle", { weight = 0.1 }), "B") } } }, belt())
    eq("belt: sewn", partsOf(sewn), "L=:Base.LeatherStrips B=:Base.Buckle")
    eq("belt: made into something else keeps its markings", marksOf(craft({ { items = { buckled } } }, item("Strap"))), "E,S")
    -- Shoulderpads that are divided, which uses up leather strips too, and given spikes.
    local function pads(name) return item(name or "Shoulderpads_Football", { weight = 4, class = "Clothing" }) end
    local function divide(it, spiked)
        local half = spiked and "Shoulderpad_Football_Spiked_" or "Shoulderpad_Football_"
        local l, r = craft({ { items = { it } }, { items = { mark(item("LeatherStrips", { weight = 0.2 }), "strip") }, destroy = true } },
            item(half .. "L", { weight = 2, class = "Clothing" }), item(half .. "R", { weight = 2, class = "Clothing" }))
        return marksOf(l) .. "|" .. marksOf(r)
    end
    local pair = pads()
    IPers.addScoring(pair, "image", "L", 5, "left:Base.Shoulderpad_Football_L")
    IPers.addScoring(pair, "image", "R", 5, "right:Base.Shoulderpad_Football_R")
    eq("shoulderpads: each side keeps its own", divide(pair), "L|R")
    eq("shoulderpads: one from before parts goes left", divide(mark(pads(), "old")), "old|")
    local spikes = craft({ { items = { pair } }, { items = { item("Nails", { weight = 0.01 }) } } }, pads("Shoulderpads_FootballOnTop_Spiked"))
    eq("spiked: the sides stay", partsOf(spikes), "L=left:Base.Shoulderpad_Football_L R=right:Base.Shoulderpad_Football_R")
    eq("spiked: a marked side takes what spikes allow", IPers.addEtching(spikes, "image", "new", 5, "right:Base.Shoulderpad_Football_R"), true)
    eq("spiked: named as it is now", IPers.markPartName(spikes, IPers.getMarks(spikes)[1]), "Spiked Left")
    eq("spiked: divided", divide(spikes, true), "L|R,new")
    -- Two parts of one type, and other mods' items.
    IPers.SEPARABLE_TYPES["Base.RaffleBowl"] = true
    local raffle = craft({ { items = { mark(item("Bowl2"), "bowl") } },
        { items = { mark(item("SheetPaper2"), "p1"), mark(item("SheetPaper2"), "p2") } } }, item("RaffleBowl"))
    eq("other mod: parts", partsOf(raffle), "bowl=:Base.Bowl2 p1=:Base.SheetPaper2 p2=:Base.SheetPaper2#2")
    IPers.adminAddMark(raffle, "etch", "image", "whole")
    local back = mark(item("Bowl2"), "old")
    eq("other mod: gives a part back", IPers.giveBackMarks(raffle, back), true)
    eq("other mod: the bowl's, without the paper's", partsOf(back), "bowl=nil whole=nil")
    eq("other mod: none left takes them off", tostring(IPers.giveBackMarks(item("RaffleBowl"), back)) .. marksOf(back), "false")
    eq("other mod: no source", IPers.giveBackMarks(nil, back), false)
    IPers.SEPARABLE_TYPES["Base.RaffleBowl"] = nil

    -- Breaking, with handlers that put the pieces where vanilla's do.
    local function square()
        local sq = { objects = {}, sent = 0 }
        function sq:getWorldObjects() return mkList(self.objects) end
        function sq:put(it)
            local object = { getItem = function() return it end, getSquare = function() return sq end,
                             getOffX = function() return 0.1 end, getOffY = function() return 0.2 end, getOffZ = function() return 0.3 end }
            it.world = object
            sq.objects[#sq.objects + 1] = object
            return it
        end
        function sq:transmitRemoveItemFromSquare(object)
            for i, o in ipairs(self.objects) do if o == object then table.remove(self.objects, i) end end
        end
        function sq:AddWorldInventoryItem(it, x, y, z)
            self.sent = self.sent + 1
            self.offsets = x .. " " .. y .. " " .. z
            return self:put(it)
        end
        return sq
    end
    local ground = square()
    local zombie = { class = "IsoZombie", stuck = {}, getSquare = function() return ground end }
    function zombie:getAttachedItems()
        return { size = function() return #zombie.stuck end, getItemByIndex = function(_, i) return zombie.stuck[i + 1] end,
                 getLocation = function() return "Stomach" end }
    end
    local bag = {}
    local fighter = { class = "IsoPlayer", getSquare = function() return ground end, getLastHitCharacter = function() return zombie end }
    local pocket = { getItems = function() return mkList(bag) end, getParent = function() return fighter end }
    function fighter:getInventory() return pocket end
    local stickIn, weights = false, { ["Base.LongStick_Broken"] = 1.5, ["Base.BaseballBat_Broken"] = 1.5 }
    local function piece(fullType) return mkItem({ fullType = fullType, weight = weights[fullType] or 0.5 }) end
    OnBreak = {}
    ---@diagnostic disable-next-line: duplicate-set-field
    function OnBreak.GroundHandler(_item, _player, newItemString, _bonusCount) ground:put(piece(newItemString)) end
    function OnBreak.HeadHandler(_item, _player, newItemString, ...)
        local new = piece(newItemString)
        if stickIn then zombie.stuck[#zombie.stuck + 1] = new else ground:put(new) end
    end
    function OnBreak.HandleHandler(broken, _player, newItemString, _breakItem)
        local new = piece(newItemString)
        if broken.container then
            bag[#bag + 1] = new
            new.container = pocket
        else
            ground:put(new)
        end
        for i, it in ipairs(bag) do if it == broken then table.remove(bag, i) end end
        broken.container, broken.world = nil, nil
    end
    function OnBreak.Spear(broken, player)
        OnBreak.GroundHandler(broken, player, "Base.Splinters")
        OnBreak.HeadHandler(broken, player, "Base.SpearHead", true)
        OnBreak.HandleHandler(broken, player, "Base.LongStick_Broken", false)
    end
    function OnBreak.BaseballBat(broken, player)
        OnBreak.GroundHandler(broken, player, "Base.Splinters")
        OnBreak.HandleHandler(broken, player, "Base.BaseballBat_Broken", false)
    end
    Events = { OnInitGlobalModData = { Add = function(fn) Events.init = fn end } }
    package.preload["Items/OnBreak"] = function() end
    require "ItemPersonalization/Breaking"
    local function onGround(fullType)
        local found = {}
        for _, o in ipairs(ground.objects) do
            if o:getItem():getFullType() == fullType then found[#found + 1] = marksOf(o:getItem()) end
        end
        return table.concat(found, "|")
    end
    local function carry(it)
        it.container = pocket
        bag[#bag + 1] = it
        return it
    end
    local function newSpear() return carry(spear(mark(item("SpearHead"), "head"), stick())) end
    local oldIsServer = isServer
    isServer = function() return false end
    ground:put(mkItem({ fullType = "Base.SpearHead" })) -- one that was there before
    OnBreak.Spear(newSpear(), fighter)
    eq("break: the head's own, not on another one", onGround("Base.SpearHead"), "|head")
    eq("break: the handle's own", marksOf(bag[1]), "s1,s2,s3")
    eq("break: splinters get none", onGround("Base.Splinters"), "")
    eq("break: nothing sent in single player", ground.sent .. bag[1].synced, "00")
    -- Stuck in the zombie, on a server.
    local attachedSent = {}
    isServer = function() return true end
    sendAttachedItem = function(character, location, it) attachedSent[#attachedSent + 1] = { character, location, it } end
    stickIn, bag = true, {}
    OnBreak.Spear(newSpear(), fighter)
    eq("break: the head stuck in a zombie", marksOf(zombie.stuck[1]), "head")
    eq("break: sent with its place", #attachedSent == 1 and attachedSent[1][1] == zombie and attachedSent[1][2], "Stomach")
    eq("break: the handle is synced", bag[1].synced, 1)
    stickIn, bag, ground.objects = false, {}, {}
    OnBreak.Spear(newSpear(), fighter)
    eq("break: the head on the ground is sent again, in its place", onGround("Base.SpearHead") .. ground.sent .. ground.offsets, "head10.1 0.2 0.3")
    isServer = function() return false end
    bag = {}
    OnBreak.BaseballBat(carry(mark(item("BaseballBat", { weight = 2, onBreak = "OnBreak.BaseballBat" }), "slugger")), fighter)
    eq("break: an item without parts", marksOf(bag[1]), "slugger")
    bag, ground.objects = {}, {}
    local dropped = ground:put(mark(item("BaseballBat", { weight = 2, onBreak = "OnBreak.BaseballBat" }), "slugger"))
    OnBreak.BaseballBat(dropped, nil)
    eq("break: on the ground, without a player", onGround("Base.BaseballBat_Broken"), "slugger")
    bag = {}
    OnBreak.Spear(carry(item("SpearShort")), fighter)
    eq("break: an unmarked item", marksOf(bag[1]), "")
    -- A mod's function, loaded later.
    function OnBreak.Modded(broken, player) OnBreak.HandleHandler(broken, player, "Base.LongStick_Broken", false) end
    -- Functions in a mod's own table, which only the item scripts name. One calls a vanilla one.
    MyMod_OnBreak = {
        Lance = function(broken, player)
            OnBreak.HeadHandler(broken, player, "Base.SpearHead", true)
            OnBreak.HandleHandler(broken, player, "Base.LongStick_Broken", false)
        end,
        Nested = function(broken, player)
            OnBreak.HeadHandler(broken, player, "Base.SpearHead", true)
            OnBreak.Modded(broken, player)
        end,
        Unused = function() end,
    }
    local unused, plainLance = MyMod_OnBreak.Unused, MyMod_OnBreak.Lance
    local bat, handler = OnBreak.BaseballBat, OnBreak.HeadHandler
    local oldScripts = getScriptManager
    getScriptManager = function()
        local scripts = {}
        for i, name in ipairs({ "MyMod_OnBreak.Lance", "MyMod_OnBreak.Lance", "MyMod_OnBreak.Nested", "MyMod_OnBreak.Missing",
            "Missing.Lance", "OnBreak.BaseballBat", "OnBreak.HeadHandler", "" }) do
            scripts[i] = { getOnBreak = function() return name ~= "" and name or nil end }
        end
        return { getAllItems = function() return mkList(scripts) end }
    end
    Events.init()
    local lance = MyMod_OnBreak.Lance
    Events.init()
    getScriptManager = oldScripts
    eq("break: wrapped only once", OnBreak.BaseballBat == bat and MyMod_OnBreak.Lance == lance, true)
    eq("break: the wrapper leads to the mod's own function", IPers.breakWrappers[lance] == plainLance, true)
    eq("break: handlers and unnamed functions aren't wrapped", OnBreak.HeadHandler == handler and MyMod_OnBreak.Unused == unused, true)
    for _, name in ipairs({ "Lance", "Nested" }) do
        bag, ground.objects = {}, {}
        MyMod_OnBreak[name](newSpear(), fighter)
        eq("break: a function in a mod's own table, " .. name, onGround("Base.SpearHead") .. "/" .. marksOf(bag[1]), "head/s1,s2,s3")
    end
    bag = {}
    OnBreak.Modded(newSpear(), fighter)
    eq("break: a later mod's function", marksOf(bag[1]), "s1,s2,s3")
    isServer = oldIsServer
    getText = oldGetText
end)()

-- Delicate items: paint stays on ------------------------------------------------------------------------
;(function()
    local function painted(opts)
        local it = mkItem(opts)
        IPers.giveMarks(it, { { method = "paint", kind = "image", text = "P" } })
        return it
    end
    for _, c in ipairs({
        { "book", { class = "Literature", category = "Literature" }, true },
        { "map", { class = "MapItem", category = "Cartography" }, true },
        { "unfired bowl", { fullType = "Base.ClayBowlUnfired" }, true }, { "clay", { fullType = "Base.Clay" }, true },
        { "fired bowl", { fullType = "Base.ClayBowl" }, false }, { "leather", { fabric = "Leather" }, false },
        { "shirt", { class = "Clothing", fabric = "Cotton" }, false }, { "bat", {}, false },
        { "money", { fullType = "Base.Money" }, true }, { "gift", { fullType = "Base.Present_Small" }, true },
        { "wallpaper", { fullType = "Base.Wallpaper_PinkFloral" }, true }, { "picture", { fullType = "Base.KatePic" }, true },
        { "candle", { fullType = "Base.Candle" }, true }, { "lantern", { fullType = "Base.Lantern_Hurricane" }, false },
    }) do
        local it = painted(c[2])
        eq("delicate: " .. c[1], IPers.isDelicate(it), c[3])
        eq("scrub off: " .. c[1], IPers.scrubOff(it, 1, IPers.markKey(IPers.getMarks(it)[1])), not c[3])
    end
    local page = painted({ class = "Literature", category = "Literature" })
    eq("delicate: can be painted over", IPers.paintOver(page, 1, IPers.markKey(IPers.getMarks(page)[1]), { r = 1, g = 1, b = 1 }), true)
end)()

-- Admins --------------------------------------------------------------------------------------------------
;(function()
    local function roleOf(...)
        local caps = {}
        for _, c in ipairs({ ... }) do caps[c] = true end
        return { getRole = function() return { hasCapability = function(_, capability) return caps[capability] == true end } end }
    end
    Capability = { EditItem = "EditItem" }
    local oldDebug = isDebugEnabled
    eq("admin: single player without debug", IPers.canEditMarks(roleOf("EditItem")), false)
    client = true
    eq("admin: role with EditItem", IPers.canEditMarks(roleOf("EditItem")), true)
    eq("admin: other role", IPers.canEditMarks(roleOf("AddItem")), false)
    client = false
    isDebugEnabled = function() return true end
    eq("admin: debug mode", IPers.canEditMarks(roleOf()), true)
    isDebugEnabled = oldDebug

    local box = mkItem({ fullType = "Base.NailsBox", dcr = "OpenBox100", weight = 0.1 })
    SandboxVars.ItemPersonalization.EnableEmbroidery = false
    eq("admin: embroiders an unmarkable item", IPers.adminAddMark(box, "embroider", "image", "One"), true)
    SandboxVars.ItemPersonalization.EnableEmbroidery = nil
    eq("admin: past the slots", IPers.adminAddMark(box, "paint", "image", "Two", { r = 1, g = 0, b = 0 }), true)
    eq("admin: painting needs a color", IPers.adminAddMark(box, "paint", "image", "Three"), false)
    eq("admin: empty text", IPers.adminAddMark(box, "etch", "image", "  "), false)
    eq("admin: text limit", IPers.adminAddMark(box, "etch", "image", ("x"):rep(99)) and #IPers.getMarks(box)[3].text, 80)
    eq("admin: custom marking needs a color", IPers.adminAddMark(box, "custom", "image", "Four"), false)
    eq("admin: custom marking", IPers.adminAddMark(box, "custom", "image", "Encrusted with 100% diamonds",
        { r = 0.6, g = 0.8, b = 1 }), true)
    local line = IPers.tooltipLines(box)[4]
    eq("admin: custom marking shown as written", line.text, "Encrusted with 100% diamonds")
    eq("admin: custom marking's color", line.style .. line.color.r .. line.color.g .. line.color.b, "custom0.60.81")
    eq("admin: light custom marking has no backdrop", line.backdrop, false)
    IPers.adminAddMark(box, "custom", "image", "Burnt", { r = 0, g = 0, b = 0 })
    eq("admin: dark one has", IPers.tooltipLines(box)[5].backdrop, true)
    local toolbox = mkItem({ fullType = "Base.Toolbox", category = "Tool" })
    IPers.adminAddMark(toolbox, "custom", "image", "Blessed", { r = 1, g = 1, b = 1 })
    local removable = 0
    for _, action in ipairs({ "scratch", "unpick", "paintover", "scrub", "unweld" }) do
        removable = removable + #IPers.targets(toolbox, action)
    end
    eq("admin: players can't remove a custom marking", removable, 0)
    local copy = mkItem({ fullType = "Base.Toolbox", category = "Tool" })
    IPers.copyMarks(toolbox, copy)
    eq("admin: a custom marking carries over", IPers.tooltipLines(copy)[1].text, "Blessed")
    local two = IPers.markKey(IPers.getMarks(box)[2])
    IPers.adminRemoveMark(box, 5, IPers.markKey(IPers.getMarks(box)[5]))
    IPers.adminRemoveMark(box, 4, IPers.markKey(IPers.getMarks(box)[4]))
    eq("admin: remove, list has moved", IPers.adminRemoveMark(box, 3, two), true)
    eq("admin: removed the right one", IPers.getMarks(box)[1].text .. #IPers.getMarks(box), "One2")
    eq("admin: remove, gone", IPers.adminRemoveMark(box, 1, two), false)
    eq("admin: remove all", IPers.adminRemoveAllMarks(box) and #IPers.getMarks(box), 0)
    eq("admin: nothing to remove", IPers.adminRemoveAllMarks(box), false)
end)()

-- Seed packets: opening one gives the seeds and the packet, empty --------------------------------------------
;(function()
    local oldGetText, oldScripts = getText, getScriptManager
    getText = function(key, ...)
        local name = ...
        if key == "IGUI_IPers_EmptyName" then return name .. " (Empty)" end
        return oldGetText(key, ...)
    end
    local function packet(fullType, name)
        return mkItem({ fullType = fullType, class = "Literature", name = name,
                        weight = fullType:match("_Empty$") and 0.02 or 0.1 })
    end
    local function seeds()
        local all = {}
        for i = 1, 5 do all[i] = mkItem({ fullType = "Base.CarrotSeed", weight = 0.01, tags = { IsSeed = true } }) end
        return all
    end
    local full = packet("Base.CarrotBagSeed2", "Seed Packet - Carrot")
    IPers.adminAddMark(full, "score", "image", "Plant in May")
    IPers.setCustomName(full, "Amy's Carrots")

    local empty = packet("Base.CarrotBagSeed2_Empty", "Empty Seed Packet - Carrot")
    local outputs = seeds()
    outputs[#outputs + 1] = empty
    local plans = IPers.planCraft({ full }, outputs)
    for _, output in ipairs(outputs) do IPers.applyCraft(plans[output], output) end
    eq("opened packet: keeps its name", empty:isCustomName() and empty:getDisplayName(), "Amy's Carrots (Empty)")
    eq("opened packet: rename box hides (Empty)", IPers.nameToEdit(empty), "Amy's Carrots")
    IPers.setCustomName(empty, "Amy's Carrots (Empty)")
    eq("opened packet: typed (Empty) isn't doubled", empty:getDisplayName(), "Amy's Carrots (Empty)")
    eq("opened packet: keeps its marking", #IPers.getMarks(empty), 1)
    eq("opened packet: seeds get no name", outputs[1]:isCustomName(), false)
    eq("opened packet: seeds get no marking", #IPers.getMarks(outputs[1]), 0)

    local refilled = packet("Base.CarrotBagSeed2", "Seed Packet - Carrot")
    local sources = seeds()
    IPers.setCustomName(sources[1], "Best Seed")
    sources[#sources + 1] = empty
    IPers.applyCraft(IPers.planCraft(sources, { refilled })[refilled], refilled)
    eq("refilled packet: keeps its name", refilled:isCustomName() and refilled:getDisplayName(), "Amy's Carrots")
    eq("refilled packet: keeps its marking", #IPers.getMarks(refilled), 1)
    eq("another kind's empty packet isn't the same", IPers.relationOf(full, packet("Base.CornBagSeed_Empty")), nil)

    IPers.clearCustomName(empty, "Empty Seed Packet - Carrot")
    eq("restored empty packet: vanilla's name", empty:getDisplayName(), "Empty Seed Packet - Carrot")
    eq("restored empty packet: stored name gone", empty:getModData()[IPers.NAME_KEY], false)
    getScriptManager = function()
        return { getItem = function(_, fullType)
            return { getDisplayName = function() return "script name of " .. fullType end }
        end }
    end
    eq("rename box: unnamed empty packet", IPers.nameToEdit(empty), "script name of Base.CarrotBagSeed2")
    local other = packet("Base.CarrotBagSeed2_Empty", "Empty Seed Packet - Carrot")
    IPers.applyCraft(IPers.planCraft({ packet("Base.CarrotBagSeed2") }, { other })[other], other)
    eq("unnamed packet opened: vanilla's name", other:isCustomName(), false)
    getText, getScriptManager = oldGetText, oldScripts

    local file = assert(io.open("Contents/mods/ItemPersonalization/42/media/lua/shared/Translate/EN/IG_UI.json"))
    local json = file:read("*a")
    file:close()
    eq("empty packet text is in the translation file", json:find('"IGUI_IPers_EmptyName": "%1 ', 1, true) ~= nil, true)
end)()

-- The menu, with stubs for the UI ---------------------------------------------------------------------------
;(function()
    local boxes, pickers, queued, syncOrder = {}, {}, {}, {}
    for _, path in ipairs({ "ISUI/ISInventoryPaneContextMenu", "ISUI/ISTextBox", "ISUI/ISColorPickerHSB",
        "ISUI/ISCraftingUI", "ISUI/ISComboBox", "ISUI/ISTickBox" }) do
        package.preload[path] = function() end
    end
    local function newMenu()
        local menu = { options = {} }
        function menu:addOption(label, target, onSelect, ...)
            local o = { label = label, target = target, onSelect = onSelect, args = { n = select("#", ...), ... } }
            self.options[#self.options + 1] = o
            return o
        end
        function menu:addSubMenu(option, sub) option.sub = sub end
        return menu
    end
    ISContextMenu = { getNew = function(_, _) return newMenu() end }
    local wornNow = {}
    -- As in the game: the items in the containers, not those in bags among them.
    local listings = 0
    CraftRecipeManager = { getAllItemsFromContainers = function(containers, items)
        listings = listings + 1
        items.items = {}
        for i = 0, containers:size() - 1 do
            for _, item in ipairs(containers:get(i).list) do items:add(item) end
        end
        return items
    end }
    local windows = ArrayList.new() -- the containers the inventory and loot windows show
    ISInventoryPaneContextMenu = { addToolTip = function() return {} end,
        getContainers = function(_character) return windows end,
        transferIfNeeded = function(_, item, _) queued[#queued + 1] = { fetches = item } end,
        wearItem = function(item, _) wornNow[#wornNow + 1] = item end }
    ISCraftingUI = { ReturnItemToContainer = function(playerObj, item, cont)
        queued[#queued + 1] = { item = item, srcContainer = playerObj:getInventory(), destContainer = cont }
    end }
    ISInventoryPane = { getActualItems = function(items) return items end }
    JoypadState = { players = {} }
    getPlayerData = function(_) return nil end
    getPlayerInventory = function(_) return nil end
    getMouseX = function() return 0 end
    getMouseY = function() return 0 end
    ColorInfo = { new = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end }
    -- The place and size of a control, and the gamepad's focus on it.
    local function widget(control, x, y, w, h)
        control.x, control.y, control.width, control.height = x, y, w, h
        function control:getX() return self.x end
        function control:getY() return self.y end
        function control:getHeight() return self.height end
        function control:getBottom() return self.y + self.height end
        function control:setX(v) self.x = v end
        function control:setY(v) self.y = v end
        function control:setHeight(v) self.height = v end
        function control:initialise() end
        function control:setJoypadFocused(focused, _) self.joypadFocused = focused end
        return control
    end
    ISComboBox = {}
    function ISComboBox:new(x, y, w, h)
        local combo = widget({ options = {}, selected = 0 }, x, y, w, h)
        function combo:addOptionWithData(text, data)
            self.options[#self.options + 1] = { text = text, data = data }
            if self.selected == 0 then self.selected = 1 end
        end
        function combo:getOptionData(i) return self.options[i].data end
        function combo:setWidthToOptions(_) end
        function combo:onJoypadDirDown(_) self.popupMoved = "down" end
        function combo:onJoypadDirUp(_) self.popupMoved = "up" end
        return combo
    end
    ISTickBox = {}
    function ISTickBox:new(x, y, w, h, _name)
        local box = widget({ options = {}, selected = {} }, x, y, w, h)
        function box:addOption(text) self.options[#self.options + 1] = text end
        function box:setWidthToFit() end
        function box:isSelected(i) return self.selected[i] == true end
        return box
    end
    -- The gamepad parts as in vanilla's ISTextBox.lua: row 1 is the text, 0 the buttons.
    ISTextBox = {}
    function ISTextBox:onGainJoypadFocus(_)
        self.rows, self.joypadIndexY = { self.entry }, 1
        self.entry:setJoypadFocused(true)
    end
    function ISTextBox:updateButtons() self.ISButtonA = not self.entry.joypadFocused and self.yes or nil end
    function ISTextBox:new(_, _, _, _, text, default, target, onclick, _, p1, p2, p3, p4)
        local modal = widget({ text = text, default = default, colorBtn = {}, added = {} }, 0, 0, 320, 160)
        modal.entry, modal.yes, modal.no = widget({}, 11, 90, 298, 24), widget({}, 90, 124, 60, 20), widget({}, 160, 124, 60, 20)
        modal.onGainJoypadFocus, modal.updateButtons = ISTextBox.onGainJoypadFocus, ISTextBox.updateButtons
        function modal:addChild(control) self.added[#self.added + 1] = control end
        function modal:insertNewLineOfButtons(control) self.rows[#self.rows + 1] = control end
        function modal:clearISButtonA() self.ISButtonA = nil end
        function modal:addToUIManager() end
        function modal:enableColorPicker() self.hasColor = true end
        function modal.colorBtn:setOnClick(func) self.click = func end
        function modal:ok(typed)
            self.entry.getText = function() return typed end
            onclick(target, { internal = "OK", parent = self }, p1, p2, p3, p4)
        end
        boxes[#boxes + 1] = modal
        return modal
    end
    ISColorPickerHSB = {}
    function ISColorPickerHSB:new(_, _, initial)
        local picker = { initial = initial }
        function picker:initialise() end
        function picker:setPickedFunc(func) self.pick = function(c) func(nil, c) end end
        function picker:addToUIManager() end
        function picker:bringToTop() end
        function picker:removeSelf() self.closed = true end
        pickers[#pickers + 1] = picker
        return picker
    end
    ISTimedActionQueue = { add = function(action) queued[#queued + 1] = action end,
        getTimedActionQueue = function(_character) return { queue = queued } end }
    ISInventoryTransferUtil = { newInventoryTransferAction = function(_, item, srcContainer, destContainer)
        local action = { item = item, srcContainer = srcContainer, destContainer = destContainer }
        function action:setOnComplete(func, ...) self.done, self.doneArgs = func, { ... } end
        return action
    end }
    local outside = {}
    luautils = { haveToBeTransfered = function(_, item) return outside[item] == true end }
    Events = { OnFillInventoryObjectContextMenu = { Add = function(_) end } }
    local oldDebug, oldGetText = isDebugEnabled, getText
    getText = function(key, ...) return key end

    local can = mkItem({ fullType = "Base.SprayPaint", uses = 3, condMax = 0, cond = 0, color = { 0.1, 0.9, 0.2 } })
    local items = { can }
    local chr = mkChar(mkInventory(items))
    chr.isDead = function() return false end
    chr.getPlayerNum = function() return 0 end
    chr.getUsername = function() return "me" end
    getSpecificPlayer = function(_) return chr end
    windows:add(chr:getInventory())
    require "ItemPersonalization/Menu"

    local function open(...)
        local context = newMenu()
        IPers.Menu.fill(0, context, { ... })
        return context.options[1] and context.options[1].sub
    end
    local function find(menu, label)
        for _, o in ipairs(menu and menu.options or {}) do
            if o.label == "ContextMenu_IPers_" .. label or o.label == label then return o end
        end
    end
    local function choose(option) option.onSelect(option.target, unpack(option.args, 1, option.args.n)) end
    local function nails(n)
        local list = {}
        for i = 1, n do
            list[i] = mkItem({ fullType = "Base.Nails", name = "Nails" })
            list[i].getName = function(self) return self.name end
            list[i].syncItemFields = function(self) syncOrder[#syncOrder + 1] = self end
            items[#items + 1] = list[i]
        end
        return list
    end

    -- Stacks.
    local stack = nails(3)
    eq("menu: no stack option for one item", find(open(stack[1]), "RenameStack"), nil)
    local other = nails(1)[1]
    other.name = "Rusty"
    choose(find(open(stack[1], stack[2], other, stack[3]), "RenameStack"))
    boxes[#boxes]:ok("Coffin nails")
    eq("menu: whole stack renamed", stack[1].name .. stack[2].name .. stack[3].name, ("Coffin nails"):rep(3))
    eq("menu: other name in the selection left alone", other.name, "Rusty")
    eq("menu: each one synced", #syncOrder, 3)
    for _, it in ipairs(stack) do
        it.getScriptItem = function()
            return { getDisplayName = function() return "Nails" end, getFullName = function() return "Base.Nails" end,
                     getActualWeight = function() return 0.01 end }
        end
    end
    choose(find(open(unpack(stack)), "RestoreStack"))
    eq("menu: names restored", stack[1].name .. tostring(stack[3].customName), "Nailsfalse")
    outside[stack[1]], outside[stack[2]] = true, true
    choose(find(open(unpack(stack)), "RenameStack"))
    eq("menu: only items elsewhere are moved", #queued, 2)
    eq("menu: only the last move calls back", tostring(queued[1].done == nil) .. tostring(queued[2].done ~= nil), "truetrue")
    local before = #boxes
    queued[2].done(unpack(queued[2].doneArgs))
    eq("menu: then the text box opens", #boxes, before + 1)
    outside = {}

    -- Spray paint: the can's own color, no choice. Its icon tells cans apart.
    local shotgun = mkItem({ weight = 5 })
    shotgun.getName = function(self) return self.name end
    local blue = mkItem({ fullType = "Base.SprayPaint", uses = 3, condMax = 0, cond = 0, color = { 0, 0, 1 } })
    items[#items + 1] = blue
    items[#items + 1] = shotgun
    queued = {}
    local names = {}
    for _, o in ipairs(open(shotgun).options) do names[#names + 1] = o.label:gsub("ContextMenu_IPers_", "") end
    eq("menu: one option per method", table.concat(names, " "), "Rename Etch Paint")
    local cans = find(open(shotgun), "Paint").sub.options
    eq("menu: one entry per spray color", #cans, 2)
    eq("menu: with the can's icon", tostring(cans[1].itemForTexture == can) .. tostring(cans[2].itemForTexture == blue), "truetrue")
    choose(cans[2])
    eq("menu: no color button for spray paint", boxes[#boxes].hasColor, nil)
    boxes[#boxes]:ok("Hi")
    eq("menu: paints with the picked can", queued[1].supply == blue, true)
    queued[1]:complete()
    eq("menu: in its color", IPers.getMarks(shotgun)[1].color.b, 1)
    choose(find(open(shotgun), "PaintOver").sub.options[1].sub.options[1])
    eq("menu: paint over needs no color", queued[2].kind .. #pickers, "paintover0")

    -- Paint tooltips don't name the paint: the option already does.
    do
        local extra = { mkItem({ fullType = "Base.MarkerBlue" }), mkItem({ fullType = "Base.PaintRed", uses = 3 }),
            mkItem({ tags = { Paintbrush = true }, name = "Brush" }) }
        for _, item in ipairs(extra) do items[#items + 1] = item end
        getText = function(key, ...) return table.concat({ key, ... }, "=") end
        local function paintHint(paint)
            local box = mkItem({ fullType = "Base.Toolbox", category = "Tool" })
            for _, o in ipairs(find(open(box), "Paint").sub.options) do
                if o.itemForTexture == paint then return o.toolTip and o.toolTip.description or "none" end
            end
        end
        eq("menu: spray paint's tooltip gives only the cost", paintHint(blue), "Tooltip_IPers_UsesPaint")
        eq("menu: no tooltip for a marker", paintHint(extra[1]), "none")
        eq("menu: paint names the brush", paintHint(extra[2]),
            "Tooltip_IPers_UsingTool=Brush <LINE> Tooltip_IPers_UsesPaint")
        table.remove(items)
        eq("menu: painting with fingers", paintHint(extra[2]),
            "Tooltip_IPers_FingerPaint <LINE> Tooltip_IPers_UsesPaint")
        table.remove(items)
        table.remove(items)
        getText = function(key, ...) return key end
    end

    -- Delicate items.
    local page = mkItem({ class = "Literature", category = "Literature" })
    page.getLockedBy = function() return nil end
    IPers.giveMarks(page, { { method = "paint", kind = "image", text = "Hi" } })
    local scrub = find(open(page), "ScrubOff").sub.options[1]
    eq("menu: no scrubbing paper", tostring(scrub.notAvailable) .. scrub.toolTip.description, "trueTooltip_IPers_Delicate")

    -- The Scrub Off tooltip: the scrubber, and how much gasoline it takes.
    local painted = mkItem({ fullType = "Base.Toolbox", category = "Tool" })
    IPers.giveMarks(painted, { { method = "paint", kind = "image", text = "Hi" } })
    local function scrubHint() return find(open(painted), "ScrubOff").sub.options[1].toolTip.description end
    getText = function(key, ...) return table.concat({ key, ... }, "=") end
    items[#items + 1] = mkItem({ tags = { CleanStains = true }, name = "Sponge" })
    eq("menu: scrubbing without gasoline", scrubHint(), "Tooltip_IPers_NeedGasoline")
    items[#items + 1] = mkItem({ fluid = mkFluid({ Petrol = 1 }) })
    eq("menu: scrubbing says how much gasoline", scrubHint(),
        "Tooltip_IPers_UsingTool=Sponge <LINE> Tooltip_IPers_UsesGasoline=250 mL")
    table.remove(items)
    table.remove(items)
    getText = function(key, ...) return key end

    -- Files: for scratching out only.
    local function hint(option) return tostring(option.notAvailable) .. tostring(option.toolTip.description) end
    local scratchable = mkItem({ fullType = "Base.Toolbox", category = "Tool" })
    IPers.giveMarks(scratchable, { { method = "etch", kind = "image", text = "Hi" } })
    eq("menu: no tool to scratch out with", hint(find(open(scratchable), "ScratchOut").sub.options[1]),
        "trueTooltip_IPers_NeedScratchTool")
    local pot = mkItem({ fullType = "Base.Clay" })
    IPers.giveMarks(pot, { { method = "score", kind = "image", text = "Hi" } })
    eq("menu: no tool to scratch clay out with", hint(find(open(pot), "ScratchOut").sub.options[1]),
        "trueTooltip_IPers_NeedScratchClayTool")
    eq("menu: no tool to score plastic with", hint(find(open(mkItem({ fullType = "Base.Bleach" })), "Score")),
        "trueTooltip_IPers_NeedClayTool")
    items[#items + 1] = mkItem({ tags = { File = true } })
    eq("menu: scratch out with a file", find(open(scratchable), "ScratchOut").sub.options[1].notAvailable, false)
    eq("menu: no etching with a file", hint(find(open(scratchable), "Etch")), "trueTooltip_IPers_NeedTool")
    queued = {}
    choose(find(open(scratchable), "ScratchOut").sub.options[1])
    eq("menu: scratches out with the file", queued[1].tool == items[#items], true)
    table.remove(items)

    -- Both etched and scored: an option each, and each marking is scratched out its own way.
    do
        local belt = mkItem({ class = "Clothing", category = "Accessory", fabric = "Leather", loc = "base:belt",
                              fullType = "Base.Belt2", metal = true })
        items[#items + 1] = belt
        IPers.giveMarks(belt, { { method = "etch", kind = "image", text = "E" },
                                { method = "score", kind = "image", text = "S" } })
        items[#items + 1] = mkItem({ fullType = "Base.PlasticKnife", tags = { DullKnife = true } })
        local menu = open(belt)
        eq("menu: both, a plastic knife can't etch", find(menu, "Etch").toolTip.description, "Tooltip_IPers_NoRoom")
        local out = find(menu, "ScratchOut").sub.options
        eq("menu: both, one Scratch Out list", #out, 2)
        eq("menu: both, a tool for each", tostring(out[1].notAvailable) .. tostring(out[2].notAvailable), "truefalse")
        queued = {}
        choose(out[2])
        eq("menu: both, scoring scratched out as one", queued[1].method, "score")
        items[#items] = mkItem({ tags = { SharpKnife = true } })
        choose(find(open(belt), "ScratchOut").sub.options[1])
        eq("menu: both, etching scratched out as one", queued[2].method, "etch")
        SandboxVars.ItemPersonalization.EnableScoring = false
        eq("menu: both, scoring off", tostring(find(open(belt), "Score") == nil) .. #find(open(belt), "ScratchOut").sub.options,
            "true1")
        SandboxVars.ItemPersonalization.EnableScoring = nil
        table.remove(items)
        table.remove(items)
    end

    -- The chance to lose condition, in the Etch and Scratch Out tooltips.
    getText = function(key, ...) return select("#", ...) > 0 and key .. "=" .. table.concat({ ... }, "/") or key end
    local function damage(option)
        return option.toolTip.description:match("IPers_EtchDamage(%a*=[%d%%/]+%a*)") or "none"
    end
    local function etchAndScratch(item)
        local menu = open(item)
        return damage(find(menu, "Etch")) .. " " .. damage(find(menu, "ScratchOut").sub.options[1])
    end
    local function etched(o)
        local item = mkItem(o)
        IPers.giveMarks(item, { { method = "etch", kind = "image", text = "Hi" } })
        return item
    end
    local solid = etched({ fullType = "Base.Toolbox", category = "Tool", resilience = 5 })
    local unbreakable = etched({ fullType = "Base.Toolbox", category = "Tool", script = "Weight = 1" })
    items[#items + 1] = mkItem({ tags = { SharpKnife = true }, resilience = 2 })
    eq("menu: damage chances", etchAndScratch(solid), "=7%/17%/Carving =7%/17%/Carving")
    eq("menu: only the tool has condition", etchAndScratch(unbreakable), "Tool=17%/Carving Tool=17%/Carving")
    solid.cond = 0
    eq("menu: a broken item can't lose condition", etchAndScratch(solid), "Tool=17%/Carving Tool=17%/Carving")
    solid.cond = 10
    chr.levels.Carving, chr.levels.Maintenance = 2, 3
    eq("menu: skill lowers the damage chances", etchAndScratch(solid), "=5%/9%/Carving =5%/9%/Carving")
    chr.levels.Carving, chr.levels.Maintenance = 0, 0
    solid.metal, chr.levels.Blacksmith = true, 5
    eq("menu: a metal item goes by Blacksmithing", etchAndScratch(solid), "=5%/9%/Blacksmith =5%/9%/Blacksmith")
    solid.metal, chr.levels.Blacksmith = false, nil
    eq("menu: a tiny chance isn't 0%", etchAndScratch(etched({ fullType = "Base.Toolbox", category = "Tool", resilience = 200 })),
        "=1%/17%/Carving =1%/17%/Carving")
    items[#items] = mkItem({ tags = { SharpKnife = true }, condMax = 0, cond = 0 })
    eq("menu: only the item has condition", etchAndScratch(solid), "Item=7%/Carving Item=7%/Carving")
    eq("menu: neither has condition", etchAndScratch(unbreakable), "none none")
    items[#items] = mkItem({ class = "HandWeapon", tags = { DullKnife = true }, resilience = 6 })
    eq("menu: a dull tool goes by its own resilience", etchAndScratch(solid), "=7%/6%/Carving =7%/6%/Carving")
    local scoredClay = open(pot)
    eq("menu: scoring has no damage chance", damage(find(scoredClay, "Score")) .. " "
        .. damage(find(scoredClay, "ScratchOut").sub.options[1]), "none none")
    table.remove(items)
    getText = function(key, ...) return key end

    -- Tools and materials nearby: moved to the inventory, used, and put back.
    ;(function()
        local crate, floor = mkInventory({}), mkInventory({})
        crate.nearby, floor.nearby = true, true
        windows:add(crate)
        windows:add(floor)
        local function put(container, o)
            local item = mkItem(o)
            item.container = container
            container.list[#container.list + 1] = item
            return item
        end
        local function steps()
            local out = {}
            for _, a in ipairs(queued) do
                out[#out + 1] = a.fetches and "fetch" or a.destContainer == crate and "to crate"
                    or a.destContainer == floor and "to floor" or a.srcContainer and "from home" or "mark"
            end
            return table.concat(out, ", ")
        end
        local bat = mkItem({ fullType = "Base.Toolbox", category = "Tool" })
        local knife = put(crate, { tags = { SharpKnife = true } })
        eq("nearby: can etch", find(open(bat), "Etch").notAvailable, false)
        queued = {}
        choose(find(open(bat), "Etch"))
        boxes[#boxes]:ok("Hi")
        eq("nearby: fetched, used, put back", steps(), "fetch, mark, to crate")
        eq("nearby: the crate's knife", tostring(queued[1].fetches == knife) .. tostring(queued[2].tool == knife), "truetrue")

        -- A second marking while the first has the knife in the inventory: it has to be fetched again.
        knife.container = chr:getInventory()
        table.remove(queued, 1)
        choose(find(open(bat), "Etch"))
        boxes[#boxes]:ok("Again")
        eq("nearby: fetched again after it's put back", steps(), "mark, to crate, from home, mark, to crate")
        eq("nearby: from the crate", tostring(queued[3].srcContainer == crate) .. tostring(queued[3].item == knife), "truetrue")
        knife.container = crate

        -- A carried tool beats one nearby, unless only the one nearby is sharp.
        local mine = mkItem({ tags = { SharpKnife = true }, cond = 1 })
        items[#items + 1] = mine
        queued = {}
        choose(find(open(bat), "Etch"))
        boxes[#boxes]:ok("Mine")
        eq("nearby: carried tool first, and it stays", steps() .. tostring(queued[1].tool == mine), "marktrue")
        items[#items] = mkItem({ class = "HandWeapon", tags = { DullKnife = true } })
        eq("nearby: sharp beats a carried dull one", IPers.findTool(IPers.Nearby.items(chr), bat) == knife, true)
        table.remove(items)

        -- An equipped bag is listed as a container of its own. One that isn't stays out of reach.
        local bag = mkInventory({})
        local bagKnife = mkItem({ tags = { SharpKnife = true } })
        bagKnife.container = bag
        bag.list = { bagKnife }
        crate.list = {}
        eq("nearby: not from an unequipped bag", hint(find(open(bat), "Etch")), "trueTooltip_IPers_NeedTool")
        windows:add(bag)
        eq("nearby: from an equipped bag", IPers.findTool(IPers.Nearby.items(chr), bat) == bagKnife, true)
        table.remove(windows.items)
        crate.list = { knife }

        -- Thousands of nails: gone through once per menu, with the tags checked once for all of them.
        local tagChecks, nails = 0, {}
        for i = 1, 50 do
            nails[i] = put(crate, { fullType = "Base.NailsInACrate" })
            nails[i].hasTag = function() tagChecks = tagChecks + 1; return false end
        end
        local marked = mkItem({ fullType = "Base.Toolbox", category = "Tool" })
        IPers.adminAddMark(marked, "etch", "image", "Hi")
        IPers.adminAddMark(marked, "paint", "image", "Hi", { r = 1, g = 0, b = 0 })
        listings = 0
        eq("nearby: finds the knife among nails", find(open(marked), "Etch").notAvailable, false)
        eq("nearby: one listing per menu", listings, 1)
        local firstMenu = tagChecks
        open(marked)
        eq("nearby: nails' tags are checked once", tostring(firstMenu > 0 and firstMenu < 50) .. tagChecks - firstMenu,
            "true0")
        eq("nearby: nails aren't searched", IPers.Nearby.items(chr):contains(nails[1]), false)
        listings = 0
        open(mkItem({ fullType = "Base.Bullets9mm", category = "Ammo" }))
        eq("nearby: no listing for an item that can't be marked", listings, 0)
        crate.list = { knife }

        -- Materials from two places.
        local shirt = mkItem({ class = "Clothing", fabric = "Cotton" })
        put(crate, { tags = { SewingNeedle = true } })
        eq("nearby: still no thread", hint(find(open(shirt), "Embroider")), "trueTooltip_IPers_NeedThread")
        put(floor, { tags = { Thread = true }, uses = 5, name = "Spool" })
        getText = function(key, ...) return table.concat({ key, ... }, "=") end
        eq("menu: names the thread", hint(find(open(shirt), "Embroider")),
            "falseTooltip_IPers_UsingTool=Spool <LINE> Tooltip_IPers_UsesThread")
        getText = function(key, ...) return key end

        -- Two colors: a list, and the picked one is used.
        local red = put(crate, { tags = { Thread = true }, uses = 5, name = "Red", color = { 1, 0, 0 } })
        eq("menu: no direct option with several threads", find(open(shirt), "Embroider"), nil)
        local list = find(open(shirt), "EmbroiderWith").sub.options
        eq("menu: one entry per thread", #list .. list[1].itemForTexture.name .. list[2].itemForTexture.name,
            "2RedSpool")
        eq("menu: with its icon", list[1].itemForTexture == red, true)
        getText = function(key, ...) return table.concat({ key, ... }, "=") end
        list = find(open(shirt), "EmbroiderWith").sub.options
        eq("menu: names the spool's color", list[1].label, "ContextMenu_IPers_ThreadColor=Red=Red")
        eq("menu: no color name without a color", list[2].label, "Spool")
        eq("menu: a listed thread's tooltip doesn't repeat it", hint(list[2]), "falseTooltip_IPers_UsesThread")
        getText = function(key, ...) return key end
        queued = {}
        choose(list[1])
        boxes[#boxes]:ok("Hi")
        eq("menu: uses the picked thread", steps(), "fetch, fetch, mark, to crate, to crate")
        eq("menu: that one", queued[3].thread == red, true)
        choose(list[1])
        table.remove(crate.list)
        queued = {}
        local before = #halos
        boxes[#boxes]:ok("Hi")
        eq("menu: picked thread gone", #queued .. halos[before + 1], "0IGUI_IPers_NoThread")
        queued = {}
        choose(find(open(shirt), "Embroider"))
        boxes[#boxes]:ok("Hi")
        eq("nearby: needle and thread each go back", steps(), "fetch, fetch, mark, to crate, to floor")

        -- Paint that's out of reach by the time the text is entered.
        local red = put(floor, { fullType = "Base.MarkerRed" })
        local entry
        for _, o in ipairs(find(open(bat), "Paint").sub.options) do if o.itemForTexture == red then entry = o end end
        eq("nearby: marker on the floor is listed", entry ~= nil, true)
        choose(entry)
        table.remove(floor.list)
        queued = {}
        local told = #halos
        boxes[#boxes]:ok("Hi")
        eq("nearby: paint gone", #queued .. halos[told + 1], "0IGUI_IPers_NoPaint")

        -- Weld-marking: a mask nearby is put on and stays on.
        local sheet = mkItem({ fullType = "Base.SheetMetal", category = "Material", metal = true, weight = 5 })
        put(crate, { tags = { BlowTorch = true }, uses = 5 })
        put(crate, { fullType = "Base.WeldingRods", uses = 5 })
        local welderMask = put(crate, { class = "Clothing", tags = { WeldingMask = true } })
        queued = {}
        choose(find(open(sheet), "Weld"))
        boxes[#boxes]:ok("Hi")
        eq("nearby: torch and rods go back", steps(), "fetch, fetch, mark, to crate, to crate")
        eq("nearby: mask put on", wornNow[#wornNow] == welderMask, true)
        eq("nearby: the action needs the mask on or carried", IPers.findWeldingMask(chr, sheet), nil)
        wornNow = {}
        windows.items = { chr:getInventory() }
    end)()

    -- Welding.
    local plate = mkItem({ fullType = "Base.SheetMetal", category = "Material", metal = true, weight = 5 })
    local torch = mkItem({ tags = { BlowTorch = true }, uses = 5 })
    local rods = mkItem({ fullType = "Base.WeldingRods", uses = 5 })
    local mask = mkItem({ class = "Clothing", tags = { WeldingMask = true } })
    eq("menu: no welding on other items", find(open(mkItem()), "Weld"), nil)
    eq("menu: welding needs a torch", hint(find(open(plate), "Weld")), "trueTooltip_IPers_NeedTorch")
    items[#items + 1] = torch
    eq("menu: welding needs rods", hint(find(open(plate), "Weld")), "trueTooltip_IPers_NeedRods")
    items[#items + 1] = rods
    eq("menu: welding needs a mask", hint(find(open(plate), "Weld")), "trueTooltip_IPers_NeedWeldingMask")
    items[#items + 1] = mask
    eq("menu: can weld", hint(find(open(plate), "Weld")), "falseTooltip_IPers_UsesTorchAndRods")
    queued = {}
    choose(find(open(plate), "Weld"))
    boxes[#boxes]:ok("Unit 7")
    eq("menu: puts the mask on, then welds", tostring(wornNow[1] == mask) .. queued[1].Type,
        "trueItemPersonalizationWeldAction")
    items[#items + 1] = plate
    queued[1]:complete()
    eq("menu: no scratching a weld out", find(open(plate), "ScratchOut"), nil)
    chr.worn[mask] = true
    rods.uses = 0
    local remove = find(open(plate), "RemoveWeld").sub.options[1]
    eq("menu: removing needs no rods", remove.notAvailable, false)
    eq("menu: says it may damage the item", remove.toolTip.description:find("WeldDamage") ~= nil, true)
    local condition = plate.cond
    plate.cond = 0
    eq("menu: not if it's broken", hint(find(open(plate), "RemoveWeld").sub.options[1]), "falseTooltip_IPers_UsesTorch")
    plate.cond = condition
    choose(remove)
    eq("menu: a worn mask stays on", #wornNow, 1)
    eq("menu: removes the weld", queued[2]:complete() and #IPers.getMarks(plate), 0)
    IPers.adminAddMark(plate, "weld", "image", "Hi")
    chr.dark = true
    eq("menu: no welding in the dark", hint(find(open(plate), "Weld")), "trueContextMenu_TooDarkToSee")
    eq("menu: no removing welds in the dark", hint(find(open(plate), "RemoveWeld").sub.options[1]),
        "trueContextMenu_TooDarkToSee")
    chr.dark = false
    local tank = mkItem({ fullType = "Base.PropaneTank", metal = true, uses = 1 })
    IPers.adminAddMark(tank, "weld", "image", "Hi")
    eq("menu: filled tank", hint(find(open(tank), "Weld")), "trueTooltip_IPers_WeldRiskFilled")
    eq("menu: removing from a filled tank", hint(find(open(tank), "RemoveWeld").sub.options[1]),
        "trueTooltip_IPers_WeldRiskFilled")
    local jerry = mkItem({ fullType = "Base.JerryCan", metal = true, fluid = mkFluid({ Petrol = 1 }) })
    local flask = mkItem({ fullType = "Base.Flask", metal = true, fluid = mkFluid({ Whiskey = 1 }) })
    eq("menu: strong alcohol inside", hint(find(open(flask), "Weld")), "trueTooltip_IPers_WeldRiskAlcohol")
    local spray = mkItem({ fullType = "Base.InsectRepellent", tags = { Aerosol = true }, metal = true })
    IPers.adminAddMark(spray, "weld", "image", "Hi")
    eq("menu: no weld options on an aerosol can",
        tostring((find(open(spray), "Weld"))) .. tostring((find(open(spray), "RemoveWeld"))), "nilnil")
    for _, name in ipairs({ "Camera", "Lighter", "CarBattery2", "WoodenMallet" }) do
        local tags = ({ Camera = { Camera = true }, Lighter = { StartFire = true } })[name]
        eq("menu: no welding on " .. name,
            find(open(mkItem({ fullType = "Base." .. name, metal = true, tags = tags })), "Weld"), nil)
    end
    eq("menu: gasoline inside", hint(find(open(jerry), "Weld")), "trueTooltip_IPers_WeldRiskGasoline")
    SandboxVars.ItemPersonalization.EnableWelding = false
    eq("menu: welding turned off", tostring((find(open(plate), "Weld"))) .. tostring((find(open(plate), "RemoveWeld"))),
        "nilnil")
    SandboxVars.ItemPersonalization.EnableWelding = nil
    for _ = 1, 4 do table.remove(items) end

    -- The part, then the material, and no submenu for a single choice.
    ;(function()
        local function labels(option)
            local out = {}
            for i, o in ipairs(option.sub and option.sub.options or {}) do out[i] = o.label .. (o.notAvailable and "!" or "") end
            return table.concat(out, ", ")
        end
        local knife = mkItem({ tags = { SharpKnife = true } })
        local pike = mkItem({ fullType = "Base.SpearLargeKnife", weight = 3, metal = true })
        local cooler = mkItem({ fullType = "Base.Cooler" })
        items[#items + 1], items[#items + 2], items[#items + 3] = knife, pike, cooler
        eq("menu: parts to etch", labels(find(open(pike), "EtchOn")), "Large Knife Blade, Small Handle, Long Stick")
        queued = {}
        choose(find(open(pike), "EtchOn").sub.options[3])
        boxes[#boxes]:ok("S")
        eq("menu: the action gets the part", queued[1].part .. " " .. queued[1].material, "handle:Base.LongStick hard")
        queued[1]:complete()
        eq("menu: marked there", IPers.getMarks(pike)[1].part, "handle:Base.LongStick")
        eq("menu: lists name the part", find(open(pike), "ScratchOut").sub.options[1].label:match("Tooltip_IPers_OnPart$") ~= nil, true)
        queued = {}
        choose(find(open(pike), "ScratchOut").sub.options[1])
        eq("menu: scratching finds the part by itself", tostring(queued[1].part) .. queued[1].method .. queued[1]:perk(), "niletchCarving")
        for i = 1, 2 do IPers.addEtching(pike, "image", "s" .. i, 5, "handle:Base.LongStick") end
        eq("menu: a full part is greyed out", labels(find(open(pike), "EtchOn")), "Large Knife Blade, Small Handle, Long Stick!")
        eq("menu: paints under each part", labels(find(open(pike), "Paint")), "Large Knife Blade, Small Handle, Long Stick!")
        eq("menu: paints", #find(open(pike), "Paint").sub.options[1].sub.options > 1, true)
        choose(find(open(pike), "Paint").sub.options[2].sub.options[1])
        boxes[#boxes]:ok("P")
        eq("menu: paints the part", queued[#queued].part, "head:Base.LargeKnife/handle:Base.SmallHandle")

        local belt = mkItem({ fullType = "Base.Belt2", class = "Clothing", loc = "base:belt", fabric = "Leather" })
        items[#items + 1] = belt
        local etch = find(open(belt), "Etch")
        eq("menu: one part, no submenu", tostring(etch.sub) .. etch.toolTip.description:sub(1, 22), "nilTooltip_IPers_OnlyPart")
        IPers.addEtching(belt, "image", "E")
        eq("menu: the only part is full", tostring(find(open(belt), "Etch").notAvailable) .. find(open(belt), "Etch").toolTip.description, "trueTooltip_IPers_NoRoom")
        eq("menu: the other part isn't", find(open(belt), "Score").notAvailable, false)

        eq("menu: materials to paint", labels(find(open(cooler), "Paint")),
            "ContextMenu_IPers_Material_plastic, ContextMenu_IPers_Material_metal")
        choose(find(open(cooler), "Paint").sub.options[2].sub.options[1])
        boxes[#boxes]:ok("M")
        eq("menu: paints the material", tostring(queued[#queued].part) .. tostring(queued[#queued].material), "nilmetal")
        eq("menu: one material, no submenu", tostring(find(open(cooler), "Score").sub), "nil")
        for _ = 1, 4 do table.remove(items) end
    end)()

    -- Darkness: only markings are greyed out.
    local awl = mkItem({ tags = { Awl = true } })
    items[#items + 1] = awl
    eq("menu: etching with light", find(open(shotgun), "Etch").notAvailable, false)
    chr.dark = true
    local dark = open(shotgun)
    local function why(option) return tostring(option.notAvailable) .. tostring(option.toolTip.description) end
    local tooDark = "trueContextMenu_TooDarkToSee"
    eq("menu: no etching in the dark", why(find(dark, "Etch")), tooDark)
    eq("menu: no painting in the dark", why(find(dark, "Paint")), tooDark)
    eq("menu: no scratching out in the dark", why(find(dark, "ScratchOut").sub.options[1]), tooDark)
    eq("menu: no painting over in the dark", why(find(dark, "PaintOver").sub.options[1]), tooDark)
    eq("menu: no scrubbing in the dark", why(find(dark, "ScrubOff").sub.options[1]), tooDark)
    local tee = mkItem({ class = "Clothing", category = "Clothing", loc = "base:tshirt", fabric = "Cotton" })
    IPers.giveMarks(tee, { { method = "embroider", kind = "image", text = "Hi" } })
    dark = open(tee)
    eq("menu: no embroidery in the dark", why(find(dark, "Embroider")), tooDark)
    eq("menu: no unpicking in the dark", why(find(dark, "Unpick").sub.options[1]), tooDark)
    eq("menu: renaming works in the dark", find(dark, "Rename").notAvailable, nil)
    isDebugEnabled = function() return true end
    eq("menu: admin options work in the dark", find(find(open(shotgun), "Admin").sub, "Etch").notAvailable, nil)
    isDebugEnabled = oldDebug
    chr.dark = false
    table.remove(items)

    -- Admins.
    eq("menu: no admin menu for players", find(open(shotgun), "Admin"), nil)
    isDebugEnabled = function() return true end
    local crate = mkItem({ fullType = "Base.NailsBox", dcr = "OpenBox100" })
    items[#items + 1] = crate
    choose(find(find(open(crate), "Admin").sub, "Paint"))
    local modal = boxes[#boxes]
    modal.colorBtn.click()
    pickers[#pickers].pick({ r = 1, g = 0.5, b = 0 })
    eq("menu: picker closes", pickers[#pickers].closed, true)
    modal:ok("Mine")
    eq("menu: admin picks the color", IPers.getMarks(crate)[1].color.g, 0.5)
    choose(find(find(open(crate), "Admin").sub, "Etch"))
    boxes[#boxes]:ok("a skull")
    eq("menu: admin markings on a box", #IPers.getMarks(crate) .. IPers.getMarks(crate)[2].text, "2a skull")
    choose(find(find(open(crate), "Admin").sub, "AdminRemove").sub.options[1])
    eq("menu: admin removes one", IPers.getMarks(crate)[1].text, "a skull")
    choose(find(find(open(crate), "Admin").sub, "Custom"))
    modal = boxes[#boxes]
    modal.colorBtn.click()
    pickers[#pickers].pick({ r = 0.6, g = 0.8, b = 1 })
    modal:ok("Encrusted with diamonds.")
    eq("menu: admin adds a custom marking", IPers.formatMark(IPers.getMarks(crate)[2])
        .. IPers.getMarks(crate)[2].color.r, "Encrusted with diamonds.0.6")
    eq("menu: no sheen unless it's ticked", IPers.isMasterful(IPers.getMarks(crate)[2]), false)
    eq("menu: custom markings have no word to pick", tostring(modal.skillCombo) .. modal.sheenBox.options[1], "nilIGUI_IPers_Sheen")
    IPers.adminRemoveMark(crate, 2, IPers.markKey(IPers.getMarks(crate)[2]))
    choose(find(find(open(crate), "Admin").sub, "Custom"))
    boxes[#boxes].sheenBox.selected[1] = true
    boxes[#boxes]:ok("Gold-plated.")
    eq("menu: a custom marking with the sheen", tostring(IPers.isMasterful(IPers.getMarks(crate)[2]))
        .. IPers.formatMark(IPers.getMarks(crate)[2]), "trueGold-plated.")
    IPers.adminRemoveMark(crate, 2, IPers.markKey(IPers.getMarks(crate)[2]))

    -- The word for skill.
    for _, name in ipairs({ "Etch", "Score", "Weld", "Embroider", "Paint" }) do
        choose(find(find(open(crate), "Admin").sub, name))
        modal = boxes[#boxes]
        local words = {}
        for i, o in ipairs(modal.skillCombo.options) do words[i] = o.text:gsub("IGUI_IPers_Skill", "") end
        eq("menu: words to pick, " .. name, table.concat(words, " ") .. modal.skillCombo.selected .. tostring(modal.sheenBox),
            "None Crude Expert Masterful1nil")
        modal:ok("none")
        eq("menu: no word by default, " .. name, IPers.getMarks(crate)[2].skill, nil)
        IPers.adminRemoveMark(crate, 2, IPers.markKey(IPers.getMarks(crate)[2]))
        choose(find(find(open(crate), "Admin").sub, name))
        boxes[#boxes].skillCombo.selected = 3
        boxes[#boxes]:ok("expert")
        eq("menu: with a word, " .. name, IPers.formatMark(IPers.getMarks(crate)[2]):match("_Expert$"), "_Expert")
        IPers.adminRemoveMark(crate, 2, IPers.markKey(IPers.getMarks(crate)[2]))
    end
    ;(function()
        local combo = modal.skillCombo
        eq("text box: the word is under the text", combo.x .. " " .. combo.y .. " " .. #modal.added, "11 124 1")
        eq("text box: the buttons are under it", modal.yes.y .. " " .. modal.no.y .. " " .. modal.height, "154 154 190")
        -- With a gamepad: text, word, buttons, and back.
        modal.joyfocus = {}
        modal:onGainJoypadFocus({})
        local function at()
            modal:updateButtons()
            return modal.joypadIndexY .. tostring(modal.entry.joypadFocused) .. tostring(combo.joypadFocused)
                .. tostring(modal.ISButtonA == modal.yes)
        end
        eq("gamepad: the word has its row", modal.rows[2] == combo, true)
        eq("gamepad: starts in the text", at(), "1truefalsefalse")
        modal:onJoypadDirDown({})
        eq("gamepad: down to the word, where A isn't OK", at(), "2falsetruefalse")
        combo.expanded = true
        modal:onJoypadDirDown({})
        eq("gamepad: moves in the open list", combo.popupMoved .. at(), "down2falsetruefalse")
        modal:onJoypadDirUp({})
        eq("gamepad: and back up", combo.popupMoved .. at(), "up2falsetruefalse")
        combo.expanded = false
        modal:onJoypadDirDown({})
        eq("gamepad: down to the buttons", at(), "0falsefalsetrue")
        modal:onJoypadDirDown({})
        eq("gamepad: that's the end", at(), "0falsefalsetrue")
        modal:onJoypadDirUp({})
        eq("gamepad: up to the word", at(), "2falsetruefalse")
        modal:onJoypadDirUp({})
        eq("gamepad: up to the text", at(), "1truefalsefalse")
    end)()

    -- The part and the material, also where the rules allow no marking.
    ;(function()
        local STICK = "handle:Base.LongStick"
        local function labels(option)
            local out = {}
            for i, o in ipairs(option.sub and option.sub.options or {}) do out[i] = o.label .. (o.notAvailable and "!" or "") end
            return table.concat(out, ", ")
        end
        local function adminOption(item, label) return find(find(open(item), "Admin").sub, label) end
        local pike = mkItem({ fullType = "Base.SpearLargeKnife", weight = 3, metal = true })
        local cooler = mkItem({ fullType = "Base.Cooler" })
        items[#items + 1], items[#items + 2] = pike, cooler
        for _, label in ipairs({ "EtchOn", "ScoreOn", "WeldOn", "EmbroiderWith", "Paint", "CustomOn" }) do
            eq("menu: admin picks a part, " .. label, labels(adminOption(pike, label)), "Large Knife Blade, Small Handle, Long Stick")
        end
        choose(adminOption(pike, "WeldOn").sub.options[3])
        boxes[#boxes].skillCombo.selected = 4
        boxes[#boxes]:ok("W")
        local mark = IPers.getMarks(pike)[1]
        eq("menu: admin welds the stick", mark.method .. mark.part .. tostring(mark.material) .. mark.skill, "weld" .. STICK .. "nil10")
        for i = 1, 5 do IPers.adminAddMark(pike, "etch", "image", "s" .. i, nil, nil, STICK, "hard") end
        eq("menu: a full part stays open to admins", labels(adminOption(pike, "EtchOn")), "Large Knife Blade, Small Handle, Long Stick")
        choose(adminOption(pike, "CustomOn").sub.options[1])
        boxes[#boxes]:ok("Glowing.")
        mark = IPers.getMarks(pike)[7]
        eq("menu: a custom marking keeps its part, unnamed", mark.part .. IPers.markText(pike, mark), "head:Base.LargeKnife/head:Base.LargeKnifeBladeGlowing.")

        eq("menu: admin picks a material", labels(adminOption(cooler, "Paint")),
            "ContextMenu_IPers_Material_plastic, ContextMenu_IPers_Material_metal")
        choose(adminOption(cooler, "Paint").sub.options[2])
        boxes[#boxes]:ok("M")
        eq("menu: admin paints the material", tostring(IPers.getMarks(cooler)[1].part) .. IPers.getMarks(cooler)[1].material, "nilmetal")
        eq("menu: no material for a custom marking", tostring(adminOption(cooler, "Custom").sub), "nil")
        eq("menu: no choice, no submenu", tostring(adminOption(crate, "Etch").sub), "nil")
        table.remove(items)
        table.remove(items)
    end)()

    -- Renaming with Admin: furniture and locked items, also with renaming turned off.
    SandboxVars.ItemPersonalization.EnableRename = false
    local chair = mkItem({ class = "Moveable", name = "Chair" })
    chair.getWorldSprite = function() return "furniture_01" end
    chair.getScriptItem = function()
        return { getDisplayName = function() return "Chair" end, getFullName = function() return "Base.Chair" end,
                 getActualWeight = function() return 5 end }
    end
    chair.getLockedBy = function() return "bob" end
    items[#items + 1] = chair
    eq("menu: chair can't be renamed", find(open(chair), "Rename"), nil)
    eq("menu: nothing to restore", find(find(open(chair), "Admin").sub, "RestoreName"), nil)
    choose(find(find(open(chair), "Admin").sub, "Rename"))
    boxes[#boxes]:ok("Throne")
    eq("menu: admin renames it", chair.name .. tostring(chair.customName) .. chair.synced, "Thronetrue1")
    choose(find(find(open(chair), "Admin").sub, "RestoreName"))
    eq("menu: admin restores its name", chair.name .. tostring(chair.customName), "Chairfalse")
    choose(find(find(open(chair), "Admin").sub, "Rename"))
    isDebugEnabled = oldDebug
    boxes[#boxes]:ok("Late")
    eq("menu: no longer an admin when the rename box closes", chair.name, "Chair")
    isDebugEnabled = function() return true end
    table.remove(items)
    SandboxVars.ItemPersonalization.EnableRename = nil

    choose(find(find(open(crate), "Admin").sub, "Etch"))
    table.remove(items)
    boxes[#boxes]:ok("gone")
    eq("menu: item dropped before the box closes", #IPers.getMarks(crate), 1)
    choose(find(find(open(shotgun), "Admin").sub, "Score"))
    isDebugEnabled = oldDebug
    boxes[#boxes]:ok("late")
    eq("menu: no longer an admin when the box closes", #IPers.getMarks(shotgun), 1)
    getText = oldGetText
end)()

;(function() -- choosing the part and the material (PartList.lua)
    local function places(item, method)
        local out = {}
        for i, spot in ipairs(IPers.spots(item, method)) do
            out[i] = IPers.partName(spot) .. "=" .. table.concat(spot.materials, "+")
        end
        return table.concat(out, ", ")
    end
    local function thing(name, opts)
        opts = opts or {}
        opts.fullType = "Base." .. name
        return mkItem(opts)
    end
    local STICK, GRIP, BLADE = "handle:Base.LongStick", "head:Base.LargeKnife/handle:Base.SmallHandle",
        "head:Base.LargeKnife/head:Base.LargeKnifeBlade"
    local pike = thing("SpearLargeKnife", { weight = 3, metal = true })
    eq("places: parts of parts", places(pike, "etch"), "Large Knife Blade=metal, Small Handle=hard, Long Stick=hard")
    eq("places: weld on the blade only", places(pike, "weld"), "Large Knife Blade=metal")
    eq("places: none to score", places(pike, "score"), "")
    eq("places: a belt", places(thing("Belt2"), "etch") .. "; " .. places(thing("Belt2"), "score"), "Buckle=hard; Leather Strips=leather")
    local function materialsOf(item, method)
        local spot = IPers.spots(item, method)[1]
        return spot and tostring(spot.part) .. " " .. table.concat(spot.materials, "+") or "none"
    end
    eq("materials: one piece, default first", materialsOf(thing("SpearPlain", { metal = true }), "etch"), "nil metal")
    eq("materials: several to paint", materialsOf(thing("Cooler"), "paint"), "nil plastic+metal")
    eq("materials: umbrella", materialsOf(thing("UmbrellaRed"), "paint"), "nil metal+cloth")
    eq("materials: leather's lining isn't asked for", materialsOf(mkItem({ class = "Clothing", fabric = "Leather", loc = "base:jacket",
        fullType = "Base.Jacket_Leather" }), "paint"), "nil leather")
    IPers.setMaterials("MyMod.Shield", "rubber", "leather", "wax")
    eq("materials: another mod's, in the order of SCORABLE", materialsOf(mkItem({ fullType = "MyMod.Shield" }), "score"),
        "nil wax+leather+rubber")

    -- What the server refuses.
    eq("refused: a part it doesn't have", IPers.canEtch(pike, "handle:Base.LongHandle"), false)
    eq("refused: a part that has parts", IPers.canEtch(pike, "head:Base.LargeKnife"), false)
    eq("refused: a marking type the part doesn't take", IPers.canWeld(pike, STICK), false)
    eq("refused: a material the part doesn't have", IPers.canEtch(pike, STICK, "metal"), false)
    eq("refused: a material that doesn't take the marking", IPers.canEtch(thing("Plunger"), nil, "rubber"), false)
    eq("refused: a part on an item in one piece", IPers.canEtch(thing("Plunger"), STICK), false)
    eq("allowed: the same material for another marking", IPers.canScore(thing("Plunger"), nil, "rubber"), true)

    -- Slots: each part its own.
    eq("slots: all parts together", IPers.maxMarks(pike), 8)
    eq("slots: of a part", IPers.maxMarks(pike, GRIP), 2)
    for i = 1, 3 do IPers.addEtching(pike, "image", "s" .. i, 5, STICK) end
    eq("slots: the stick is full", IPers.addEtching(pike, "image", "s4", 5, STICK), false)
    eq("slots: the blade isn't", IPers.addEtching(pike, "image", "b1", 5, BLADE), true)
    eq("slots: without a part, the first with room", IPers.addEtching(pike, "image", "b2") and IPers.getMarks(pike)[5].part, BLADE)
    local old = thing("Axe", { weight = 3 })
    IPers.giveMarks(old, { { method = "weld", kind = "image", text = "1" }, { method = "etch", kind = "image", text = "2" },
        { method = "paint", kind = "image", text = "3" } })
    eq("slots: markings without a part count on the heaviest that takes them", tostring(IPers.hasRoom(old, "head:Base.FireAxeHead"))
        .. tostring(IPers.hasRoom(old, "handle:Base.LongHandle")), "falsetrue")
    SandboxVars.ItemPersonalization.ScaleSlots = false
    eq("slots: not scaled", IPers.maxMarks(pike) .. IPers.maxMarks(pike, STICK), "31")
    SandboxVars.ItemPersonalization.ScaleSlots = nil

    -- The tooltip.
    eq("tooltip: names the part", IPers.tooltipLines(pike)[1].text:match("%(.*") or IPers.tooltipLines(pike)[1].text,
        IPers.formatMark(IPers.getMarks(pike)[1]) .. " Tooltip_IPers_OnPart")
    local plunger = thing("Plunger")
    IPers.addEtching(plunger, "image", "x")
    eq("tooltip: nothing to name on one piece", IPers.markPartName(plunger, IPers.getMarks(plunger)[1]), nil)
    IPers.adminAddMark(pike, "custom", "image", "As written", { r = 1, g = 1, b = 1 })
    local linked = IPers.linkMarks({ pike }, { [pike] = "head" })
    IPers.giveMarks(plunger, linked)
    eq("tooltip: a custom marking stays as written", IPers.markText(pike, linked[#linked]), "As written")

    -- The action: tools, skill, and speed by the part and its material.
    local Etch = ItemPersonalizationEtchAction
    local knife = mkItem({ tags = { SharpKnife = true } })
    local spear = thing("SpearLargeKnife", { weight = 3, metal = true })
    local chr = mkChar(mkInventory({ spear, knife }), 0, 0, 0)
    local function etch(part, material) return Etch:new(chr, spear, knife, "image", "x", 0, "etch", part, material) end
    eq("action: skill of the blade", etch(BLADE):perk(), "Blacksmith")
    eq("action: skill of the stick", etch(STICK):perk(), "Carving")
    eq("action: part and material arrive under their names", etch(STICK, "hard").part .. etch(STICK, "hard").material, STICK .. "hard")
    eq("action: not in a material it hasn't", tostring(etch(STICK, "metal"):isValid()) .. tostring(etch(STICK, "metal"):complete()), "falsefalse")
    chr.levels.Blacksmith = 10
    eq("action: faster with the blade's skill", etch(BLADE).maxTime < etch(STICK).maxTime, true)
    local given = #xpGiven
    eq("action: done", etch(BLADE):complete(), true)
    eq("action: XP in the blade's skill", xpGiven[given + 1][1], "Blacksmith")
    local made = IPers.getMarks(spear)[1]
    eq("action: saved", made.part .. " " .. made.material .. made.skill, BLADE .. " metal10")
    eq("scratch: in the same skill", Etch:new(chr, spear, knife, "scratch", IPers.markKey(IPers.getMarks(spear)[1]), 1, "etch"):perk(), "Blacksmith")
    IPers.scratchOut(spear, 1, IPers.markKey(IPers.getMarks(spear)[1]))
    made = IPers.getMarks(spear)[1]
    eq("scratch: keeps its place", made.kind .. made.part .. made.material, "scratched" .. BLADE .. "metal")

    -- The material of a marking decides how it comes off.
    local red = { r = 1, g = 0, b = 0 }
    local cooler, umbrella = thing("Cooler"), thing("UmbrellaRed")
    IPers.addPainting(cooler, "image", "p", red, 5, nil, "plastic")
    IPers.addPainting(cooler, "image", "m", red, 5, nil, "metal")
    eq("scratch: painting on plastic", IPers.scratchMethod(cooler, IPers.getMarks(cooler)[1]), "score")
    eq("scratch: painting on metal", IPers.scratchMethod(cooler, IPers.getMarks(cooler)[2]), "etch")
    IPers.addPainting(umbrella, "image", "f", red, 5, nil, "cloth")
    eq("scratch: not on fabric", #IPers.targets(umbrella, "scratch"), 0)
    eq("scratch: fabric can be scrubbed", IPers.canRemove(umbrella, "scrub", 1, ""), 1)
    local shield = mkItem({ fullType = "MyMod.Shield" })
    IPers.addPainting(shield, "image", "w", red, 5, nil, "wax")
    eq("scrub: not off wax", IPers.canRemove(shield, "scrub", 1, ""), nil)
    shield = mkItem({ fullType = "MyMod.Shield" })
    IPers.addPainting(shield, "image", "r", red, 5, nil, "rubber")
    eq("scrub: off rubber", IPers.canRemove(shield, "scrub", 1, ""), 1)
    local fired = mkItem({ fullType = "Base.ClayBowl" })
    IPers.giveMarks(fired, { { method = "score", kind = "image", text = "x", material = "clay" } })
    eq("material that's gone: the default", tostring(IPers.markMaterial(fired, IPers.getMarks(fired)[1]))
        .. IPers.scratchMethod(fired, IPers.getMarks(fired)[1]), "niletch")
    local copy = thing("Cooler")
    IPers.copyMarks(cooler, copy)
    eq("copies keep the material", IPers.getMarks(copy)[2].material, "metal")
    eq("key: tells two places apart", IPers.markKey(IPers.getMarks(cooler)[1]) ~= IPers.markKey({ method = "paint", kind = "image", text = "p", material = "metal" }), true)

    -- The list itself.
    local wrong, count = {}, 0
    for fullType, parts in pairs(IPers.ITEM_PARTS) do
        count = count + 1
        for _, part in ipairs(parts) do
            if part.type == fullType or not part.type:match("^Base%.[%w_]+$") then wrong[#wrong + 1] = fullType end
        end
        if #parts ~= 2 then wrong[#wrong + 1] = fullType end
    end
    eq("list: every line was read", count .. table.concat(wrong, " "), "113")

    -- Other mods.
    local said
    local realPrint = print
    local function set(...)
        said = nil
        print = function(text) said = text end
        local ok = IPers.setParts(...)
        print = realPrint
        return ok
    end
    eq("setParts", set("MyMod.Trident", "head:Base.LargeKnifeBlade", "handle:Base.LongStick"), true)
    local trident = mkItem({ fullType = "MyMod.Trident" })
    eq("setParts: places", places(trident, "etch"), "Large Knife Blade=metal, Long Stick=hard")
    eq("setParts: can come apart", IPers.isSeparable(trident), true)
    for _, bad in ipairs({ "Base.LongStick", "arm:Base.LongStick", "handle:LongStick", "handle:Base.Long/Stick" }) do
        eq("setParts: refuses " .. bad, tostring(set("MyMod.Trident", bad)) .. tostring(said ~= nil), "falsetrue")
    end
    eq("setParts: refuses nil", set("MyMod.Trident", nil), false)
    eq("setParts: refuses a bad type", set("Trident", "handle:Base.LongStick"), false)
    eq("setParts: a mistake changes nothing", #IPers.partsOf(trident), 2)
    eq("setParts: none", set("MyMod.Trident") and IPers.partsOf(trident), nil)
    set("MyMod.Ring", "head:MyMod.Ring")
    eq("setParts: a part of itself", #(IPers.partsOf(mkItem({ fullType = "MyMod.Ring" })) or {}), 0)
    IPers.setMaterials("Base.SpearLargeKnife", "plastic")
    eq("setMaterials: the item is one piece", places(thing("SpearLargeKnife"), "score") .. tostring(IPers.partsOf(pike)),
        "Base.SpearLargeKnife=plasticnil")
end)()

-- Food in containers ---------------------------------------------------------------------------------
;(function()
    ItemTag.PRESERVED_FOOD = "PreservedFood"
    for name, opts in pairs({
        TinCanEmpty = { metal = true, weight = 0.2, name = "Tin Can" }, WaterRationCanEmpty = { metal = true, weight = 0.2 },
        EmptyJar = { tags = { Glass = true }, weight = 0.2, name = "Jar" }, JarLid = { metal = true, weight = 0.1, name = "Jar Lid" },
        BakingTray = { metal = true, weight = 1, category = "Cooking", name = "Baking Tray" },
        Dough = { class = "Food", category = "Food", weight = 0.3, name = "Dough" },
        MayonnaiseEmpty = { weight = 0.2, name = "Empty Mayonnaise Jar" },
        PumpkinSeed = { class = "Food", category = "Food", weight = 0.1 },
        CannedCornOpen = { class = "Food", rou = "Base.TinCanEmpty" },
        OpenHash = { class = "Food", rou = "Base.TinCanEmpty" }, JarOlivesOpen = { class = "Food", rou = "Base.EmptyJar" },
        WaferPackOpen = { class = "Food" },
    }) do
        opts.fullType = "Base." .. name
        PART_TYPES[opts.fullType] = opts
    end
    -- canned: CannedFood = true in the script.
    local function food(name, opts)
        opts = opts or {}
        opts.fullType = name:find(".", 1, true) and name or "Base." .. name
        opts.class, opts.category = opts.class or "Food", opts.category or "Food"
        opts.customName, opts.name = opts.name ~= nil, opts.name or "Default"
        opts.weight = opts.weight or 0.8
        local it = mkItem(opts)
        function it:getStringItemType() return opts.canned and "CannedFood" or "Food" end
        return it
    end
    local function plain(name, custom)
        local opts = {}
        for k, v in pairs(PART_TYPES["Base." .. name]) do opts[k] = v end
        opts.customName, opts.name = custom ~= nil, custom or opts.name
        return mkItem(opts)
    end
    local function jar(name, custom) return food(name, { tags = { PreservedFood = true }, metal = true, name = custom }) end
    local function openJar(name) return food(name, { rou = "Base.EmptyJar" }) end
    local function cookies(custom) return food("CookiesSugarDough", { rou = "Base.BakingTray", metal = true, weight = 1.9, name = custom }) end
    local function can(name, custom) return food(name, { canned = true, metal = true, name = custom }) end
    local function openCan(name, custom) return food(name, { canned = true, metal = true, rou = "Base.TinCanEmpty", name = custom }) end

    -- What takes which marking: e(tch), s(core), w(eld), p(aint), with the material of the first two.
    local function takes(it)
        local out = {}
        for _, method in ipairs({ "etch", "score" }) do
            for _, spot in ipairs(IPers.spots(it, method)) do out[#out + 1] = table.concat(spot.materials, "/") end
        end
        if IPers.isWeldable(it) then out[#out + 1] = "weld" end
        if IPers.isEmbroiderable(it) then out[#out + 1] = "embroider" end
        if IPers.isPaintable(it) then out[#out + 1] = "paint" end
        return table.concat(out, " ")
    end
    for _, c in ipairs({
        { "sealed can", can("CannedCorn"), "metal paint" },
        { "sealed can, opened name in front", can("Hash"), "metal paint" },
        { "can without an opened version", can("DentedCan"), "metal paint" },
        { "open can", openCan("CannedCornOpen"), "metal paint" },
        { "sealed can without the metal tag", food("MyMod.Pie", { canned = true }), "" },
        { "sealed jar that a mod calls canned", food("JarOlives", { canned = true }), "glass paint" },
        { "candy pack that a mod calls canned", food("WaferPack", { canned = true }), "" },
        { "metal food that's nothing known", food("MyMod.Quesadilla", { metal = true }), "" },
        { "pot of soup", food("PotOfSoup", { rou = "Pot", metal = true }), "metal paint" },
        { "bowl of soup", food("SoupBowl", { rou = "Base.Bowl" }), "ceramic paint" },
        { "cake batter isn't a Food item", food("CakeBatter", { class = "InventoryItem" }), "ceramic paint" },
        { "mayonnaise", food("MayonnaiseFull", { rou = "Base.MayonnaiseEmpty" }), "plastic paint" },
        { "pumpkin", food("Pumpkin", { rou = "Base.PumpkinSeed" }), "plant" },
        { "apple", food("Apple"), "plant" },
        { "ketchup", food("Ketchup"), "plastic paint" },
        { "vinegar isn't a Food item", food("Vinegar2", { class = "DrainableComboItem" }), "plastic paint" },
        { "dried basil in a shaker", food("Seasoning_Basil"), "plastic paint" },
        { "basil", food("Basil"), "" },
        { "olive oil", food("OilOlive"), "glass paint" },
        { "gravy", food("Gravy"), "ceramic paint" },
        { "caviar", food("Caviar", { metal = true }), "metal paint" },
        { "caviar is a can, whatever its tags", food("Caviar"), "metal paint" },
        { "wasabi", food("Wasabi"), "" }, { "guacamole", food("Guacamole"), "" }, { "lard", food("Lard"), "" },
        { "icing", food("Icing"), "" },
        { "home-canned jar: the jar, then the lid", jar("CannedTomato"), "glass metal paint" },
        { "a mod's home-canned jar", jar("MyMod.JarPlums"), "glass metal paint" },
        { "opened home-canned jar", openJar("CannedTomato_Open"), "glass paint" },
        { "cookie dough on a tray", cookies(), "metal dough paint" },
        { "pipe with tobacco", food("CanPipe_Tobacco", { category = "Junk", rou = "Base.TinCanEmpty" }), "metal paint" },
    }) do eq("food: " .. c[1], takes(c[2]), c[3]) end
    eq("food: glass trains Glassmaking", IPers.etchingPerk(food("SoupJar", { rou = "Base.EmptyJar" })), "Glassmaking")
    eq("food: gravy trains Pottery", IPers.etchingPerk(food("Gravy")), "Pottery")
    eq("food: a mod's own word goes first", IPers.setMaterials("MyMod.Tub", "plastic")
        and takes(food("MyMod.Tub", { canned = true, metal = true })), "plastic paint")

    -- Slots are the container's, so none are lost or gained by emptying it.
    eq("slots: soup as its pot", IPers.maxMarks(food("PotOfSoup", { rou = "Base.Pot", weight = 4.5 })), IPers.maxMarks(plain("Pot")))
    eq("slots: sealed can as the empty one", IPers.maxMarks(can("CannedCorn")), IPers.maxMarks(plain("TinCanEmpty")))
    eq("slots: jar and lid", IPers.maxMarks(jar("CannedTomato")), IPers.maxMarks(plain("EmptyJar")) + IPers.maxMarks(plain("JarLid")))

    -- Crafting, through the hook. made: what Java puts in the inventory. The used-up items leave it.
    local inv, onCreate = mkInventory({}), {}
    Actions = { addOrDropItem = function(_, it) inv.list[#inv.list + 1] = it end }
    ISHandcraftAction = {}
    function ISHandcraftAction:performRecipe()
        for _, out in ipairs(self.outputs) do Actions.addOrDropItem(self.character, out) end
        for _, it in ipairs(onCreate) do inv.list[#inv.list + 1] = it end
        local left = {}
        for _, it in ipairs(inv.list) do if not self.used[it] then left[#left + 1] = it end end
        for it in pairs(self.used) do it.container = nil end
        inv.list = left
    end
    package.loaded["ItemPersonalization/Crafting"] = nil
    require "ItemPersonalization/Crafting"
    -- have: other items in the inventory before the craft.
    local function craft(sources, outputs, made, have)
        local inputs, used = {}, {}
        inv = mkInventory({})
        for _, it in ipairs(have or {}) do inv.list[#inv.list + 1] = it end
        for i, it in ipairs(sources) do
            inputs[i] = { items = { it }, destroy = true }
            used[it], it.container = true, inv
            inv.list[#inv.list + 1] = it
        end
        onCreate = made or {}
        local data = mkCraftData(inputs)
        function data:getAllConsumedItems() return mkList(sources) end
        local logic = { getRecipeData = function() return data end,
                        getCreatedOutputItems = function(_, l) for _, o in ipairs(outputs) do l:add(o) end end }
        ISHandcraftAction.performRecipe({ logic = logic, outputs = outputs, used = used, character = mkChar(inv) })
        return outputs[1]
    end
    -- Text and, where it's on a part, that part's name.
    local function marksOf(it)
        local out = {}
        for i, m in ipairs(IPers.getMarks(it)) do
            out[i] = (m.text or m.kind) .. (m.part and "@" .. tostring(IPers.markPartName(it, m)) or "")
        end
        return table.concat(out, ",")
    end
    local function etch(it, text, part, material)
        assert(IPers.addEtching(it, "image", text, nil, part, material), "not etched: " .. text)
        return it
    end
    local function nameOf(it) return it.customName and it.name or nil end
    local JAR, LID, TRAY, DOUGH = ":Base.EmptyJar", ":Base.JarLid", ":Base.BakingTray", ":Base.Dough"

    -- Cans: the same one sealed, opened, and empty.
    local corn = craft({ etch(can("CannedCorn", "Ration 7"), "X") }, { openCan("CannedCornOpen") })
    eq("can opened", marksOf(corn) .. "|" .. tostring(nameOf(corn)), "X|Ration 7")
    eq("can emptied by a craft", marksOf(craft({ corn }, { plain("TinCanEmpty") })), "X")
    local mystery = etch(can("MysteryCan", "Dare"), "M")
    local beans, old = openCan("CannedBeansOpen"), openCan("CannedCornOpen")
    craft({ mystery }, {}, { beans }, { old, plain("Pot") })
    eq("can without a label: Java's item", marksOf(beans) .. "|" .. tostring(nameOf(beans)), "M|Dare")
    eq("can without a label: an older open can is left alone", marksOf(old), "")
    old = openCan("CannedCornOpen")
    craft({ etch(can("MysteryCan"), "M") }, {}, {}, { old })
    eq("can thrown away: an older open can is left alone", marksOf(old), "")
    local many = {}
    for i = 1, 60 do many[i] = openCan("CannedCornOpen") end
    beans = openCan("CannedBeansOpen")
    craft({ etch(can("MysteryCan"), "M") }, {}, { beans }, many)
    eq("can without a label: full inventory", marksOf(beans) .. "|" .. marksOf(many[60]) .. "|" .. marksOf(many[1]), "M||")
    local wasServer = isServer
    isServer = function() return true end
    beans = openCan("CannedBeansOpen")
    craft({ etch(can("MysteryCan"), "M") }, {}, { beans })
    eq("can without a label: synced", beans.synced, 1)
    isServer = wasServer
    local water = plain("WaterRationCanEmpty")
    craft({ etch(can("WaterRationCan", "Last Drop"), "W") }, {}, { water })
    eq("water ration", marksOf(water) .. "|" .. tostring(nameOf(water)), "W|Last Drop")

    -- Home canning: jar and lid keep their own, the vegetables' go.
    local pepper = food("BellPepper", { weight = 1 })
    IPers.giveMarks(pepper, { { method = "custom", kind = "image", text = "P" } })
    local sealed = craft({ etch(plain("EmptyJar", "Gran's Jar"), "J"), etch(plain("JarLid"), "L"), pepper }, { jar("CannedBellPepper") })
    eq("jar sealed", marksOf(sealed), "J@Jar,L@Jar Lid")
    eq("jar sealed: only the lid marked", marksOf(craft({ plain("EmptyJar"), etch(plain("JarLid"), "L") }, { jar("CannedBellPepper") })), "L@Jar Lid")
    eq("jar sealed: a crafted jar", marksOf(craft({ etch(mkItem({ fullType = "Base.JarCrafted", tags = { Glass = true } }), "C"),
        plain("JarLid") }, { jar("CannedBellPepper") })), "C@Jar")
    IPers.setCustomName(sealed, "Hot Ones")
    local lid, oldLid = plain("JarLid"), plain("JarLid")
    local opened = craft({ sealed }, { openJar("CannedBellPepper_Open") }, { lid }, { oldLid })
    eq("jar opened", marksOf(opened) .. "|" .. marksOf(lid) .. "|" .. marksOf(oldLid), "J|L|")
    eq("jar opened: name", nameOf(opened), "Hot Ones")
    local emptied = craft({ opened }, { plain("EmptyJar") })
    eq("jar emptied: its own name is back", marksOf(emptied) .. "|" .. tostring(nameOf(emptied)), "J|Gran's Jar")
    sealed = etch(etch(jar("CannedTomato"), "J", JAR), "L", LID)
    eq("jar: each part is marked in its material", IPers.getMarks(sealed)[1].material .. " " .. IPers.getMarks(sealed)[2].material, "glass metal")

    -- Cookie dough on a tray.
    local dough = craft({ etch(plain("BakingTray", "Hot Tray"), "T") }, { cookies() })
    eq("tray filled", marksOf(dough), "T@Baking Tray")
    eq("dough scored", IPers.addScoring(dough, "image", "D", nil, DOUGH), true)
    eq("tray etched with dough on it", IPers.addEtching(dough, "image", "U", nil, TRAY), true)
    eq("tray isn't welded with dough on it", IPers.addWeld(dough, "image", "W", nil, TRAY), false)
    local six = {}
    for i = 1, 6 do six[i] = food("CookiesSugar", { weight = 0.3 }) end
    six[7] = plain("BakingTray")
    craft({ dough }, six)
    eq("cookies taken off", marksOf(six[1]) .. "|" .. marksOf(six[7]) .. "|" .. tostring(nameOf(six[7])), "|T,U|Hot Tray")
    -- From before trays had parts: marks without one.
    local before = cookies()
    IPers.giveMarks(before, { { method = "score", kind = "image", text = "D", material = "dough" }, { method = "etch", kind = "image", text = "T" } })
    eq("older markings: only the tray's come back", marksOf(craft({ before }, { plain("BakingTray") })), "T")
    -- Baked: the same item, and only the tray's are left. Burnt isn't cooked to the game.
    for _, state in ipairs({ "cooked", "burnt" }) do
        local opts = { rou = "Base.BakingTray", metal = true, weight = 1.9 }
        local batch = food("CookiesSugarDough", opts)
        etch(batch, "T", TRAY)
        IPers.addScoring(batch, "image", "D", nil, DOUGH)
        IPers.addEtching(batch, "image", "U", nil, TRAY)
        eq(state .. " cookies: before", marksOf(batch), "T@Baking Tray,D@Dough,U@Baking Tray")
        opts[state] = true
        eq(state .. " cookies: only the tray's are left", marksOf(batch), "T@Baking Tray,U@Baking Tray")
        eq(state .. " cookies: only the tray takes markings", takes(batch), "metal paint")
        eq(state .. " cookies: slots", IPers.maxMarks(batch), IPers.maxMarks(plain("BakingTray")))
        eq(state .. " cookies: scratched out the right one", tostring(IPers.scratchOut(batch, 2)) .. IPers.getMarks(batch)[1].kind
            .. " " .. IPers.getMarks(batch)[2].kind, "trueimage scratched")
        eq(state .. " cookies: then the dough's are gone from the data", #batch:getModData()[IPers.DATA_KEY], 2)
        eq(state .. " cookies taken off", #IPers.getMarks(craft({ batch }, { plain("BakingTray") })), 2)
    end
    local old = food("CookiesSugarDough", { rou = "Base.BakingTray", cooked = true })
    old:getModData()[IPers.DATA_KEY] = { { method = "score", kind = "image", text = "D", material = "dough" }, { method = "etch", kind = "image", text = "T" } }
    eq("baked cookies: markings without a part", marksOf(old), "T")
    local bread = food("BreadDough", { cooked = true })
    IPers.addScoring(bread, "image", "B")
    eq("baked bread keeps its scorings", marksOf(bread), "B")
    -- Eaten: vanilla copies everything.
    local function eaten(it)
        local tray = plain("BakingTray")
        for k, v in pairs(it:getModData()) do if tostring(k):sub(1, 10) == "condition:" then tray:getModData()[k] = v end end
        return tray
    end
    local tray = eaten(dough)
    eq("dough eaten: changed", IPers.dropEatenMarks(tray), true)
    eq("dough eaten: the tray's are left", marksOf(tray), "T,U")
    eq("dough eaten: the eaten item's list is untouched", #IPers.getMarks(dough), 3)
    eq("dough eaten: once", IPers.dropEatenMarks(tray), false)
    tray = eaten(before)
    eq("dough eaten, older markings", tostring(IPers.dropEatenMarks(tray)) .. marksOf(tray), "trueT")
    local only = cookies()
    IPers.addScoring(only, "image", "D", nil, DOUGH)
    tray = eaten(only)
    eq("dough eaten: nothing of the tray's", tostring(IPers.dropEatenMarks(tray)) .. marksOf(tray), "true")
    eq("dropEatenMarks: bread baked from scored dough keeps them", (function()
        local bread = food("Bread")
        IPers.giveMarks(bread, { { method = "score", kind = "image", text = "B", material = "dough" } })
        return tostring(IPers.dropEatenMarks(bread)) .. marksOf(bread)
    end)(), "falseB")

    -- What food is packed in stays out of the meal.
    local mustard = food("Mustard", { weight = 1 })
    IPers.addScoring(mustard, "image", "S")
    eq("sauce used up", marksOf(craft({ mustard, food("Ham", { weight = 1 }) }, { food("Sandwich", { weight = 1 }) })), "")
    eq("can used up in a meal", marksOf(craft({ etch(can("CannedCorn"), "X") }, { food("Chowder") })), "")
    eq("filled pot keeps the pot's", marksOf(craft({ etch(plain("Pot"), "P"), mustard }, { food("PotOfSoup", { rou = "Base.Pot" }) })), "P")
end)()

-- Flesh and plants -------------------------------------------------------------------------------------
;(function()
    ItemTag.ANIMAL_HEAD = "AnimalHead"
    local function food(name, opts)
        opts = opts or {}
        opts.fullType = name:find(".", 1, true) and name or "Base." .. name
        opts.class, opts.category, opts.weight = opts.class or "Food", opts.category or "Food", opts.weight or 1
        opts.customName, opts.name = opts.name ~= nil, opts.name or "Default"
        return mkItem(opts)
    end
    local function head(name, custom) return food(name, { category = "AnimalPart", tags = { AnimalHead = true }, weight = 1.5, name = custom }) end
    local function trophy(fullType, sprite)
        return mkItem({ fullType = fullType, class = "Moveable", category = "Furniture", sprite = sprite, wos = sprite, weight = 3, name = "Default" })
    end
    local function crafted() return trophy("Base.Mov_HuntingTrophy", "camping_01_18") end

    local SEED = { IsSeed = true }
    ItemTag.IS_SEED = ItemTag.IS_SEED or "IsSeed"
    ItemTag.FISH_MEAT = "FishMeat"
    local eatenMouse = food("DeadMouse", { weight = 0.02 }) -- partly eaten
    eatenMouse.typeWeight = 0.05
    for _, c in ipairs({
        { "ham", food("Ham"), "flesh" }, { "bluegill", food("Bluegill"), "flesh" }, { "dead bird", food("DeadBird"), "flesh" },
        { "skinned mouse", food("DeadMouseSkinned"), "flesh" }, { "hotdog wiener", food("Hotdog_single"), "flesh" },
        { "severed head", head("Deer_Buck_Head"), "flesh" }, { "another mod's head", head("MyMod.MooseHead"), "flesh" },
        { "trophy", crafted(), "flesh" }, { "trophy off the wall", trophy("Moveables.camping_01_17", "camping_01_17"), "flesh" },
        { "apple", food("Apple"), "plant" }, { "watermelon slice", food("WatermelonSliced"), "plant" },
        { "pumpkin", food("Pumpkin", { rou = "Base.PumpkinSeed" }), "plant" }, { "jack-o'-lantern", food("HalloweenPumpkin"), "plant" },
        { "tofu", food("Tofu"), "plant" }, { "mushrooms", food("MushroomGeneric3"), "plant" },
        { "potato, a seed to vanilla", food("Potato", { tags = SEED }), "plant" },
        { "basil, a seed too", food("Basil", { tags = SEED }), nil }, { "pumpkin seeds", food("PumpkinSeed", { tags = SEED }), nil },
        { "berries", food("BerryBlack"), nil }, { "lettuce", food("Lettuce"), "plant" }, { "kale", food("Kale"), nil }, { "beans", food("Blackbeans"), nil },
        { "ground beef", food("MincedMeat"), nil }, { "worm", food("Worm"), nil }, { "bacon strip", food("BaconRashers"), nil },
        { "bacon", food("Bacon"), "flesh" }, { "fish fillet", food("FishFillet"), "flesh" }, { "fried chicken", food("ChickenFried"), "flesh" },
        { "fried fish", food("FishFried"), "flesh" }, { "nuggets", food("ChickenNuggets"), "flesh" }, { "hot dog", food("Hotdog"), "flesh" },
        { "jerky", food("BeefJerky"), "flesh" }, { "beef patty", food("MeatPatty"), "flesh" },
        { "partly eaten mouse", eatenMouse, "flesh" }, { "mouse pups", food("DeadMousePups", { weight = 0.03 }), nil },
        { "watermelon chunks", food("WatermelonSmashed"), "plant" }, { "pumpkin chunks", food("PumpkinSmashed"), "plant" },
        { "fried tofu", food("TofuFried"), "plant" }, { "dried jalapeno", food("PepperJalapenoDried"), "plant" },
        { "dried apricots", food("DriedApricots"), "plant" }, { "cherry", food("Cherry"), nil }, { "spinach", food("Spinach"), nil },
        { "dried corn", food("CornSeed", { weight = 0.02 }), nil },
        { "another mod's ham in Base", food("Base.HoneyHam", { foodType = "Meat", modded = true }), nil },
        { "another mod's fish", food("MyMod.Perch", { tags = { FishMeat = true } }), "flesh" },
        { "another mod's dead animal", food("MyMod.Seagull", { eatSound = "EatingDeadAnimal" }), "flesh" },
        { "another mod's tiny one", food("MyMod.Shrew", { eatSound = "EatingDeadAnimal", weight = 0.02 }), nil },
        { "live animal", mkItem({ fullType = "Base.Animal", class = "AnimalInventoryItem", category = "Animal" }), nil },
        { "another mod's yam", food("MyMod.Yam", { foodType = "Vegetables" }), nil },
        { "other furniture", trophy("Moveables.chair_0", "chair_0"), nil },
    }) do
        eq("flesh and plants: " .. c[1], IPers.scoringMaterial(c[2]), c[3])
        eq("only scored: " .. c[1], tostring(IPers.isEtchable(c[2])) .. tostring(IPers.isWeldable(c[2])) .. tostring(IPers.isPaintable(c[2]))
            .. tostring(IPers.isEmbroiderable(c[2])), "falsefalsefalsefalse")
    end
    local openCan = food("CannedCornOpen", { rou = "Base.TinCanEmpty", tags = { HideUncooked = true } })
    eq("open can: not a plant", IPers.materialsOf(openCan).plant, nil)
    local openFish = food("MyMod.CannedPerchOpen", { rou = "Base.TinCanEmpty", tags = { FishMeat = true } })
    eq("another mod's open can of fish: not flesh", IPers.materialsOf(openFish).flesh, nil)
    eq("flesh trains Butchering", IPers.scoringPerk(food("Ham")), "Butchering")
    eq("plants train Agriculture", IPers.scoringPerk(food("Apple")), "Farming")
    eq("a mod's seed potato, stated", IPers.setMaterials("MyMod.Spud", "plant")
        and IPers.scoringMaterial(food("MyMod.Spud", { tags = SEED })), "plant")
    eq("trophy: renamable", IPers.isRenamable(crafted()), true)

    local function score(it, text)
        assert(IPers.addScoring(it, "image", text), "not scored: " .. text)
        return it
    end
    local function craft(sources, outputs)
        local plans = IPers.planCraft(sources, outputs, { tags = {} })
        for _, output in ipairs(outputs) do IPers.applyCraft(plans[output], output) end
        return outputs[1]
    end
    local function textOf(it)
        local out = {}
        for i, m in ipairs(IPers.getMarks(it)) do out[i] = m.text end
        return table.concat(out, ",") .. "|" .. (it.customName and it.name or "")
    end
    -- Crafts: cut up or skinned, nothing is left. Carved or mounted, it's the same one.
    eq("skinned bird", textOf(craft({ score(food("DeadBird"), "B") }, { food("Smallbirdmeat") })), "|")
    eq("sliced fish", textOf(craft({ score(food("Bluegill"), "F") }, { food("FishFillet") })), "|")
    eq("head cut to a skull", textOf(craft({ score(head("Deer_Buck_Head"), "H") }, { mkItem({ fullType = "Base.Deer_Skull", weight = 1.5 }) })), "|")
    eq("vegetables in a meal", textOf(craft({ score(food("Carrots"), "C") }, { food("Salad") })), "|")
    eq("jack-o'-lantern", textOf(craft({ score(food("Pumpkin", { rou = "Base.PumpkinSeed", name = "Jack" }), "Boo") }, { food("HalloweenPumpkin") })), "Boo|Jack")
    eq("seeds taken out", textOf(craft({ score(food("Pumpkin", { rou = "Base.PumpkinSeed", name = "Jack" }), "Boo") }, { food("PumpkinSeed", { tags = SEED }) })), "|")
    local plank = mkItem({ fullType = "Base.Plank", weight = 3, category = "Material" })
    IPers.addEtching(plank, "image", "P")
    local mounted = craft({ plank, score(head("Deer_Buck_Head", "Bambi's Dad"), "H"), plank }, { crafted() })
    eq("trophy: the head's only, and its name", textOf(mounted), "H|Bambi's Dad")

    -- On the wall and off it again, as Radios.lua does.
    IPers.holdPlacedName(mounted)
    local object = mkItem()
    for k, v in pairs(mounted:getModData()) do object:getModData()[k] = v end
    local back = trophy("Moveables.camping_01_17", "camping_01_17")
    eq("trophy taken down", tostring(IPers.carryPlaced(object, back)) .. textOf(back), "trueH|Bambi's Dad")
    eq("chair taken down", IPers.carryPlaced(object, trophy("Moveables.chair_0", "chair_0")), false)

    -- A pumpkin that's eaten: vanilla copies its markings to the seeds.
    local seeds, pumpkin = food("PumpkinSeed", { tags = SEED }), score(food("Pumpkin", { rou = "Base.PumpkinSeed" }), "Boo")
    eq("pumpkin: markings stay", IPers.dropEatenMarks(pumpkin), false)
    seeds:getModData()[IPers.DATA_KEY] = pumpkin:getModData()[IPers.DATA_KEY]
    eq("seeds: cleared", tostring(IPers.dropEatenMarks(seeds)) .. #IPers.getMarks(seeds), "true0")
    eq("seeds: once", IPers.dropEatenMarks(seeds), false)
    eq("pumpkin: its own list is untouched", #IPers.getMarks(pumpkin), 1)
end)()

print(fails == 0 and "\nall passed" or ("\n" .. fails .. " failed"))
os.exit(fails == 0 and 0 or 1)
