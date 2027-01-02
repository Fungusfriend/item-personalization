-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: shared rules and data.

    Loaded on clients and the server. Everything that decides whether a rename or a marking is
    allowed, how long it takes, and what it costs lives here, so the server checks the same rules the
    client used to build the menu.

    Markings: etchings, scorings, welds, embroideries, and paintings share one list in the item's mod data, under
    DATA_KEY. How many fit goes by the item's size, or each part's (IPers.maxMarks):
        { { method = "etch",      kind = "image", text = "a stylized image of an orchid", skill = 7 },
          { method = "etch",      kind = "scratched" },
          { method = "weld",      kind = "image", text = "the number 7" },
          { method = "embroider", kind = "image", text = '"Property of Bob"', color = { r = 1, g = 1, b = 1 } },
          { method = "paint",     kind = "image", text = '"KEEP OUT"', color = { r = 0.63, g = 0.1, b = 0.1 } },
          { method = "paint",     kind = "paintedover", color = { r = 0.92, g = 0.92, b = 0.92 } } }
    skill is the maker's level (0-10) in the marking's skill when it was made: see "How well a marking was made" below.
    part, on an item made of parts, says which part the marking is on: see Parts.lua and PartList.lua. The tooltip shows
    them all. material says what it was made in, as Materials.lua names it. Markings from before 0.27.0 have none.
    Hard goods take etching, soft goods embroidery, items with both hard and soft parts (shoes, hard
    hats) both; anything that takes either can be painted. Metal hard goods can be welded too.
    The prefix ("Etched with ", "Painted with ", ...) is added when the tooltip is drawn, so it follows the
    viewer's language. Mod data is saved with the item and travels with it between
    containers and players. Renames use vanilla's own name field (setName + setCustomName).

    Sync (Build 42 multiplayer): syncItemModData() only sends from the server, and a client's
    item:syncItemFields() is how vanilla's own Rename reaches the server (it carries name, custom name
    flag, condition, and mod data). So:
      * Rename runs on the client and calls item:syncItemFields(), as vanilla's Rename does.
      * Markings change in the complete() of ItemPersonalizationEtchAction, ...EmbroiderAction and
        ...PaintAction and ...WeldAction. The server runs those in multiplayer (the client in single player), then calls
        item:syncItemFields() to send the result to the owner.
]]

ItemPersonalization = ItemPersonalization or {}
local IPers = ItemPersonalization

-- Starts with "condition:" so vanilla copies it when an item is used up and replaced (see "Items the
-- game replaces" below).
IPers.DATA_KEY = "condition:ItemPersonalization_Marks"

IPers.METHOD_ETCH = "etch"
IPers.METHOD_EMBROIDER = "embroider"
IPers.METHOD_PAINT = "paint"
IPers.METHOD_SCORE = "score"
IPers.METHOD_WELD = "weld"
IPers.METHOD_CUSTOM = "custom" -- admins only: any text, shown as written, in any color

-- What the player described: an image, or words in double quotes.
IPers.KIND_IMAGE = "image"
IPers.KIND_SCRATCHED = "scratched"
IPers.KIND_PAINTED_OVER = "paintedover"
-- Action kinds besides adding a marking (KIND_IMAGE).
IPers.ACTION_SCRATCH = "scratch"
IPers.ACTION_UNPICK = "unpick"
IPers.ACTION_PAINT_OVER = "paintover"
IPers.ACTION_SCRUB = "scrub"
IPers.ACTION_UNWELD = "unweld"

-- Sandbox defaults, used when SandboxVars has no value (e.g. an old save before the mod was added).
IPers.DEFAULTS = {
    EnableRename = true,
    EnableEtching = true,
    EnableEmbroidery = true,
    EnablePainting = true,
    EnableScoring = true,
    EnableWelding = true,
    ScaleSlots = true,
    MinimumSlots = 1,
    PersonalizationLength = 80,
    MaxNameLength = 32,
    AgricultureXp = 5,
    BlacksmithingXp = 5,
    ButcheringXp = 5,
    CarpentryXp = 3,
    CarvingXp = 5,
    CookingXp = 5,
    GlassmakingXp = 5,
    MasonryXp = 5,
    PotteryXp = 5,
    TailoringXp = 5,
    WeldingXp = 5,
    WeldDamageChance = 90,
    CraftSizeThreshold = 60,
}

function IPers.option(name)
    local sv = SandboxVars and SandboxVars.ItemPersonalization
    local v = sv and sv[name]
    if v == nil then return IPers.DEFAULTS[name] end
    return v
end

-- Skill (Perks field name) -> the sandbox option for its XP per marking. Farming is Agriculture in game.
IPers.XP_OPTIONS = {
    Blacksmith = "BlacksmithingXp",
    Butchering = "ButcheringXp",
    Carving = "CarvingXp",
    Cooking = "CookingXp",
    Farming = "AgricultureXp",
    Glassmaking = "GlassmakingXp",
    Masonry = "MasonryXp",
    MetalWelding = "WeldingXp",
    Pottery = "PotteryXp",
    Tailoring = "TailoringXp",
    Woodwork = "CarpentryXp",
}

-- Gives the XP for a finished marking in the skill it trains (a Perks entry, or nil for none).
function IPers.giveXp(character, perk)
    if not perk then return end
    for name, option in pairs(IPers.XP_OPTIONS) do
        if Perks[name] == perk then
            local xp = IPers.option(option)
            if xp > 0 then addXp(character, perk, xp) end
            return
        end
    end
end

-- Tags ----------------------------------------------------------------------------------------------
-- ItemTag constant names (Build 42). Looked up by name so a tag removed in a game update is skipped
-- instead of erroring.
local function hasAnyTag(item, names)
    if not ItemTag then return false end
    for _, n in ipairs(names) do
        local tag = ItemTag[n]
        if tag and item:hasTag(tag) then return true end
    end
    return false
end
IPers.hasAnyTag = hasAnyTag -- for Materials.lua

-- The find... functions below search items, an ArrayList such as the client's Nearby.items, and never return the item
-- being marked (skip).

-- First item that passes ok(item), or nil.
local function findFirst(items, skip, ok)
    local skipId = skip and skip:getID()
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if item:getID() ~= skipId and ok(item) then return item end
    end
    return nil
end

-- First item with one of the tags, in the tags' order, that passes ok(item), or nil.
local function findFirstByTags(items, names, skip, ok)
    for _, name in ipairs(names) do
        local tag = ItemTag and ItemTag[name]
        local found = tag and findFirst(items, skip, function(i) return i:hasTag(tag) and ok(i) end)
        if found then return found end
    end
    return nil
end

local function notBroken(i) return not i:isBroken() end

local function round2(v) return math.floor(v * 100 + 0.5) / 100 end

-- { r, g, b } of an item that has a color of its own (spray paint, spools of thread), else nil.
local function ownColor(item)
    if not item:isCustomColor() then return nil end
    return { r = round2(item:getColorRed()), g = round2(item:getColorGreen()), b = round2(item:getColorBlue()) }
end

-- The items that pass ok(item), only the first of each type and color. colorKey(item) returns a string.
local function onePerColor(items, skip, ok, colorKey)
    local skipId = skip and skip:getID()
    local out, seen = {}, {}
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if item:getID() ~= skipId and ok(item) then
            local key = item:getFullType() .. ":" .. colorKey(item)
            if not seen[key] then
                seen[key] = true
                out[#out + 1] = item
            end
        end
    end
    return out
end

-- Etching tools ---------------------------------------------------------------------------------------
IPers.SHARP_TOOL_TAGS = {
    "SHARP_KNIFE", "AWL",
    "CARPENTRY_CHISEL", "CRUDE_CHISEL", "MASONS_CHISEL", "METALWORKING_CHISEL",
    "METALWORKING_PUNCH",
}
IPers.DULL_TOOL_TAGS = { "DULL_KNIFE", "SCREWDRIVER" }
-- Scoring takes the etching tools, and for each material (see scoringMaterial) these too, as sharp.
IPers.SCORING_TOOL_TAGS = {
    clay = { "CLAY_TOOL" }, dough = { "CLAY_TOOL" }, wax = { "CLAY_TOOL" }, cardboard = { "CLAY_TOOL" },
    leather = { "CLAY_TOOL" }, plastic = { "CLAY_TOOL" }, rubber = { "CLAY_TOOL" }, flesh = { "CLAY_TOOL" },
    plant = { "CLAY_TOOL" },
}
-- Scratching out takes all of those, and these too, as sharp. They can't etch or score.
IPers.SCRATCH_TOOL_TAGS = { "FILE" }

-- Dull tools that are neither weapons nor metal, such as the plastic knife, are too weak to etch, or to scratch anything
-- out of an item that takes etching. They can still score. (hasMetal also counts the script's MetalValue: the butter
-- knife has no HasMetal tag.)
local function isStrongEnough(tool)
    return instanceof(tool, "HandWeapon") or tool:hasMetal()
end

-- "sharp", "dull", or nil if the item can't etch, or with method METHOD_SCORE score target (not a
-- tool, too weak, a scoring tool for another material, or broken). Without a target only the etching tools count.
-- scratching: true to scratch a marking out instead. material: the one that's cut, nil for the target's default.
function IPers.toolGrade(item, method, target, scratching, material)
    if not item or item:isBroken() then return nil end
    if hasAnyTag(item, IPers.SHARP_TOOL_TAGS) then return "sharp" end
    if scratching and hasAnyTag(item, IPers.SCRATCH_TOOL_TAGS) then return "sharp" end
    if method == IPers.METHOD_SCORE and target then
        local tags = IPers.SCORING_TOOL_TAGS[material or IPers.scoringMaterial(target) or ""]
        if tags and hasAnyTag(item, tags) then return "sharp" end
    end
    if hasAnyTag(item, IPers.DULL_TOOL_TAGS) and (method == IPers.METHOD_SCORE or isStrongEnough(item)) then
        return "dull"
    end
    return nil
end

local function conditionRatio(item)
    local max = item:getConditionMax()
    if not max or max <= 0 then return 1 end
    return item:getCondition() / max
end

-- Best etching (or with METHOD_SCORE scoring, or with scratching scratch-out) tool, or nil. Sharp beats dull, then a
-- carried one beats one nearby, then the one in better condition wins. material: as for toolGrade.
function IPers.findTool(items, etchedItem, method, scratching, material)
    local skipId = etchedItem and etchedItem:getID()
    local best, bestScore
    for i = 0, items:size() - 1 do
        local t = items:get(i)
        local grade = t:getID() ~= skipId and IPers.toolGrade(t, method, etchedItem, scratching, material)
        if grade then
            local score = (grade == "sharp" and 10 or 0) + (t:isInPlayerInventory() and 5 or 0) + conditionRatio(t)
            if not best or score > bestScore then best, bestScore = t, score end
        end
    end
    return best
end

-- Embroidery tools ------------------------------------------------------------------------------------
IPers.NEEDLE_TAGS = { "SEWING_NEEDLE" }
IPers.THREAD_TAGS = { "THREAD" }
-- Stronger thread, worth saving: aramid, sinew, and premium fishing line.
IPers.HEAVY_THREAD_TAGS = { "HEAVY_THREAD" }

function IPers.findNeedle(items)
    return findFirstByTags(items, IPers.NEEDLE_TAGS, nil, notBroken)
end

function IPers.isNeedle(item)
    return item ~= nil and not item:isBroken() and hasAnyTag(item, IPers.NEEDLE_TAGS)
end

-- Anything that can pick or cut stitches out. In order of preference: the first found is used.
IPers.UNPICK_TOOL_TAGS = { "SEWING_NEEDLE", "SCISSORS", "RAZOR", "SHARP_KNIFE", "AWL" }

function IPers.isUnpickTool(item)
    return item ~= nil and not item:isBroken() and hasAnyTag(item, IPers.UNPICK_TOOL_TAGS)
end

-- Tool to unpick embroidery with, or nil.
function IPers.findUnpickTool(items, item)
    return findFirstByTags(items, IPers.UNPICK_TOOL_TAGS, item, notBroken)
end

function IPers.isUsableThread(item)
    return item ~= nil and hasAnyTag(item, IPers.THREAD_TAGS) and item:getCurrentUses() > 0
end

-- The color of thread that has none of its own, matching its icon.
IPers.THREAD_COLORS = {
    ["Base.Thread_Aramid"]      = { r = 0.81, g = 0.77, b = 0.50 }, -- yellowish
    ["Base.Thread_Sinew"]       = { r = 0.78, g = 0.75, b = 0.55 }, -- pale yellowish
    ["Base.DentalFloss"]        = { r = 0.54, g = 0.84, b = 0.53 }, -- light green
    ["Base.FishingLine"]        = { r = 0.49, g = 0.84, b = 0.30 }, -- green
    ["Base.PremiumFishingLine"] = { r = 0.95, g = 0.78, b = 0.38 }, -- gold
}

-- { r, g, b } the thread sews in: its own color (spools), else the one above, else nil.
function IPers.threadColor(item)
    return ownColor(item) or IPers.THREAD_COLORS[item:getFullType()]
end

-- The game's named colors, which spools get at random: { name, r, g, b }, with the name in words ("Dark Red").
local namedColors
local function getNamedColors()
    if namedColors then return namedColors end
    namedColors = {
        { name = "Black", r = 0, g = 0, b = 0 },
        { name = "Ecru", r = 0.76, g = 0.7, b = 0.5 }, -- thread spun from flax; the game has no name for it
    }
    local names = Colors.GetColorNames()
    for i = 0, names:size() - 1 do
        local info = Colors.GetColorInfo(names:get(i))
        if info and info:getColorSetIndex() == 1 then -- the standard set; 0 has colors of the game's UI
            local words = info:getName():gsub("(%l)(%u)", "%1 %2")
            namedColors[#namedColors + 1] = { name = words, r = info:getR(), g = info:getG(), b = info:getB() }
        end
    end
    return namedColors
end

-- The name of the thread's own color, or nil if it has none. The closest one, since saving an item rounds its color.
function IPers.threadColorName(item)
    local c = ownColor(item)
    if not c then return nil end
    local best, bestDistance
    for _, named in ipairs(getNamedColors()) do
        local distance = (c.r - named.r) ^ 2 + (c.g - named.g) ^ 2 + (c.b - named.b) ^ 2
        if not best or distance < bestDistance then best, bestDistance = named.name, distance end
    end
    return best
end

-- 1 for plain thread, 2 for other light thread, 3 for heavy thread.
local function threadRank(item)
    if item:getFullType() == "Base.Thread" then return 1 end
    return hasAnyTag(item, IPers.HEAVY_THREAD_TAGS) and 3 or 2
end

-- Usable threads (each embroidery uses one use), one per type and color name. Plain thread first, as in vanilla's
-- clothing repair, then others such as dental floss, and heavy thread last.
function IPers.findThreads(items)
    local usable = onePerColor(items, nil, IPers.isUsableThread, function(thread)
        return IPers.threadColorName(thread) or ""
    end)
    local out = {}
    for rank = 1, 3 do
        for _, thread in ipairs(usable) do
            if threadRank(thread) == rank then out[#out + 1] = thread end
        end
    end
    return out
end

-- Paint -------------------------------------------------------------------------------------------------
-- style: "can" (needs a brush, or fingers), "spray", or "marker" (apply themselves).
-- Colors of the cans are vanilla's wall-paint colors (ISPaintCursor). Spray paint takes the can's own color, which
-- vanilla picks at random when the can is made (onCreateSprayPaint), else black. Markers never run out.
IPers.PAINTS = {
    ["Base.PaintBlack"]      = { style = "can", r = 0.20, g = 0.20, b = 0.20 },
    ["Base.PaintBlue"]       = { style = "can", r = 0.35, g = 0.35, b = 0.80 },
    ["Base.PaintBrown"]      = { style = "can", r = 0.45, g = 0.23, b = 0.11 },
    ["Base.PaintCyan"]       = { style = "can", r = 0.50, g = 0.80, b = 0.80 },
    ["Base.PaintGreen"]      = { style = "can", r = 0.41, g = 0.80, b = 0.41 },
    ["Base.PaintGrey"]       = { style = "can", r = 0.50, g = 0.50, b = 0.50 },
    ["Base.PaintLightBlue"]  = { style = "can", r = 0.55, g = 0.55, b = 0.87 },
    ["Base.PaintLightBrown"] = { style = "can", r = 0.59, g = 0.44, b = 0.21 },
    ["Base.PaintOrange"]     = { style = "can", r = 0.79, g = 0.44, b = 0.19 },
    ["Base.PaintPink"]       = { style = "can", r = 0.81, g = 0.60, b = 0.60 },
    ["Base.PaintPurple"]     = { style = "can", r = 0.61, g = 0.40, b = 0.63 },
    ["Base.PaintRed"]        = { style = "can", r = 0.63, g = 0.10, b = 0.10 },
    ["Base.PaintTurquoise"]  = { style = "can", r = 0.49, g = 0.70, b = 0.80 },
    ["Base.PaintWhite"]      = { style = "can", r = 0.92, g = 0.92, b = 0.92 },
    ["Base.PaintYellow"]     = { style = "can", r = 0.84, g = 0.78, b = 0.30 },
    ["Base.SprayPaint"]      = { style = "spray", r = 0.20, g = 0.20, b = 0.20 },
    ["Base.MarkerBlack"]     = { style = "marker", r = 0.20, g = 0.20, b = 0.20 },
    ["Base.MarkerBlue"]      = { style = "marker", r = 0.25, g = 0.35, b = 0.85 },
    ["Base.MarkerGreen"]     = { style = "marker", r = 0.25, g = 0.70, b = 0.30 },
    ["Base.MarkerRed"]       = { style = "marker", r = 0.80, g = 0.15, b = 0.15 },
}
-- Paint from other mods: anything with the vanilla Paint tag counts as a can, in its own color if
-- set, else grey.
IPers.OTHER_PAINT_TAGS = { "PAINT" }
IPers.BRUSH_TAGS = { "PAINTBRUSH" }

local function paintEntry(item)
    if not item then return nil end
    local e = IPers.PAINTS[item:getFullType()]
    if e then return e end
    if hasAnyTag(item, IPers.OTHER_PAINT_TAGS) then return { style = "can", r = 0.5, g = 0.5, b = 0.5 } end
    return nil
end

-- "can", "spray", "marker", or nil if the item isn't paint.
function IPers.paintStyle(item)
    local e = paintEntry(item)
    return e and e.style
end

-- { r, g, b } the paint writes in, or nil if the item isn't paint.
function IPers.paintColor(item)
    local e = paintEntry(item)
    if not e then return nil end
    -- Spray paint and other mods' paint: the item's own color wins when it has one.
    local own = (e.style ~= "can" or not IPers.PAINTS[item:getFullType()]) and ownColor(item)
    return own or { r = round2(e.r), g = round2(e.g), b = round2(e.b) }
end

-- Markers don't run out; cans and spray paint lose one use per marking.
function IPers.paintUsesUp(item)
    return IPers.paintStyle(item) ~= "marker"
end

function IPers.isUsablePaint(item)
    if not IPers.paintStyle(item) then return false end
    return not IPers.paintUsesUp(item) or item:getCurrentUses() > 0
end

-- Paint Over needs real paint, not a marker.
function IPers.canCoverWith(item)
    return IPers.isUsablePaint(item) and IPers.paintStyle(item) ~= "marker"
end

-- Usable paints, one per type and color, for the menu.
function IPers.findPaints(items, skip)
    return onePerColor(items, skip, IPers.isUsablePaint, function(paint)
        local c = IPers.paintColor(paint)
        return c and c.r .. "," .. c.g .. "," .. c.b or ""
    end)
end

function IPers.isBrush(item)
    return item ~= nil and not item:isBroken() and hasAnyTag(item, IPers.BRUSH_TAGS)
end

function IPers.findBrush(items, skip)
    return findFirstByTags(items, IPers.BRUSH_TAGS, skip, notBroken)
end

-- How paint goes on: "brush", "fingers" (a can without a brush: slower, dirty hands), or "self"
-- (spray paint and markers).
function IPers.paintMethod(paint, brush)
    if IPers.paintStyle(paint) ~= "can" then return "self" end
    if IPers.isBrush(brush) then return "brush" end
    return "fingers"
end

-- Scrubbing paint off ------------------------------------------------------------------------------------
IPers.SCRUBBER_TAGS = { "CLEAN_STAINS" }
-- Liters of gasoline per scrub: 0.25, a hair under so that rounding can't leave a container just short, as
-- vanilla does. Vanilla's graffiti removal takes 1.25 for a whole wall.
IPers.SCRUB_GASOLINE = 0.24999

function IPers.isScrubber(item)
    return item ~= nil and not item:isBroken() and hasAnyTag(item, IPers.SCRUBBER_TAGS)
end

function IPers.findScrubber(items, skip)
    return findFirstByTags(items, IPers.SCRUBBER_TAGS, skip, notBroken)
end

-- A fluid container with gasoline (Fluid.Petrol) in it, and enough fluid to scrub with. Same check as
-- vanilla's graffiti removal (ISCleanGraffiti): a mixture with another fuel counts.
function IPers.isGasoline(item)
    if not item or not Fluid then return false end
    local fc = item:getFluidContainer()
    if not fc or fc:getAmount() < IPers.SCRUB_GASOLINE then return false end
    return fc:contains(Fluid.Petrol)
end

function IPers.findGasoline(items, skip)
    return findFirst(items, skip, IPers.isGasoline)
end

-- Welding supplies ---------------------------------------------------------------------------------------
IPers.WELDING_TORCH_TAGS = { "BLOW_TORCH" }
IPers.WELDING_MASK_TAGS = { "WELDING_MASK" }
-- Vanilla's rods have no tag.
IPers.WELDING_ROD_TYPES = { ["Base.WeldingRods"] = true }

function IPers.isUsableTorch(item)
    return item ~= nil and hasAnyTag(item, IPers.WELDING_TORCH_TAGS) and item:getCurrentUses() > 0
end

function IPers.findTorch(items, skip)
    return findFirstByTags(items, IPers.WELDING_TORCH_TAGS, skip, IPers.isUsableTorch)
end

function IPers.isUsableRods(item)
    return item ~= nil and IPers.WELDING_ROD_TYPES[item:getFullType()] == true and item:getCurrentUses() > 0
end

function IPers.findRods(items, skip)
    return findFirst(items, skip, IPers.isUsableRods)
end

-- The welder mask the character wears, else one among the items (default: their main inventory), or nil.
function IPers.findWeldingMask(character, skip, items)
    items = items or character:getInventory():getItems()
    return findFirstByTags(items, IPers.WELDING_MASK_TAGS, skip, function(i) return IPers.isWorn(character, i) end)
        or findFirstByTags(items, IPers.WELDING_MASK_TAGS, skip, notBroken)
end

-- Items worth searching ------------------------------------------------------------------------------------
-- Every tag that the find... functions above look for. A new list of tags for them has to be added here too.
local function supplyTagLists()
    local lists = { IPers.SHARP_TOOL_TAGS, IPers.DULL_TOOL_TAGS, IPers.SCRATCH_TOOL_TAGS, IPers.NEEDLE_TAGS,
        IPers.THREAD_TAGS, IPers.UNPICK_TOOL_TAGS, IPers.OTHER_PAINT_TAGS, IPers.BRUSH_TAGS, IPers.SCRUBBER_TAGS,
        IPers.WELDING_TORCH_TAGS, IPers.WELDING_MASK_TAGS }
    for _, tags in pairs(IPers.SCORING_TOOL_TAGS) do lists[#lists + 1] = tags end
    return lists
end

-- Full type -> could an item of that type be a tool or material? Tags belong to the type, so one check each is enough.
local supplyTypes = {}

-- Could a find... function pick the item? A quick check, so that thousands of nails nearby don't slow down the menu.
-- Broken or empty ones pass: the find... functions still decide.
function IPers.maybeSupply(item)
    local fullType = item:getFullType()
    local known = supplyTypes[fullType]
    if known == nil then
        known = IPers.PAINTS[fullType] ~= nil or IPers.WELDING_ROD_TYPES[fullType] == true
        for _, tags in ipairs(supplyTagLists()) do known = known or hasAnyTag(item, tags) end
        supplyTypes[fullType] = known
    end
    -- Not by type: furniture that's picked up brings its fluid container along.
    return known or item:getFluidContainer() ~= nil
end

-- Types that turn into each other -------------------------------------------------------------------------
local function nonEmpty(s)
    return s ~= nil and s ~= ""
end

-- The types that lit light sources turn into when they're put out. Read from the item scripts once.
local unlitTypes
local function isUnlitType(fullType)
    if not unlitTypes then
        local manager = getScriptManager and getScriptManager()
        local all = manager and manager.getAllItems and manager:getAllItems()
        if not all then return false end
        unlitTypes = {}
        for i = 0, all:size() - 1 do
            local script = all:get(i)
            local unlit = script:getReplaceOnExtinguish()
            if nonEmpty(unlit) then
                if not unlit:find(".", 1, true) then unlit = script:getModuleName() .. "." .. unlit end
                unlitTypes[unlit] = true
            end
        end
    end
    return unlitTypes[fullType] == true
end

-- A light source that's lit and put out: a candle or hurricane lantern, lit or not.
function IPers.isFlameSource(item)
    return nonEmpty(item:getReplaceOnExtinguish()) or isUnlitType(item:getFullType())
end

-- Seed packets. Opening one gives the seeds and the same packet empty (Base.CarrotBagSeed2_Empty), which can be
-- filled again.
IPers.SEED_PACKET_PATTERN = "BagSeed%d*$"
IPers.EMPTY_PACKET_SUFFIX = "_Empty"

function IPers.isSeedPacket(item)
    return item:getFullType():match(IPers.SEED_PACKET_PATTERN) ~= nil
end

-- The type an empty seed packet turns into when it's filled. nil for other items.
local function fullPacketType(item)
    local full = item:getFullType():match("^(.+)" .. IPers.EMPTY_PACKET_SUFFIX .. "$")
    return full and full:match(IPers.SEED_PACKET_PATTERN) and full or nil
end

-- Is output the same seed packet as source, opened or filled again?
local function isSamePacket(source, output)
    return fullPacketType(output) == source:getFullType() or fullPacketType(source) == output:getFullType()
end

-- Which items take which marking ------------------------------------------------------------------
require "ItemPersonalization/RecipeMaterials"
require "ItemPersonalization/Materials"
require "ItemPersonalization/PartList"
require "ItemPersonalization/Parts"
require "ItemPersonalization/DetectedParts"

-- Worn clothing can't be marked: vanilla's own patch action skips its item sync for worn clothing,
-- so that's not a path this mod relies on.
function IPers.isWorn(character, item)
    return character ~= nil and item ~= nil and character:isEquippedClothing(item)
end

-- Adding and removing markings needs light, by the same rule as vanilla's reading and writing. Always false on a
-- server, which has no light levels: the acting client checks.
function IPers.isTooDark(character)
    return character:tooDarkToRead()
end

-- For an action's isValid: says why and returns true if it's too dark, as vanilla's read and write actions do.
function IPers.stoppedByDark(character)
    if not IPers.isTooDark(character) then return false end
    HaloTextHelper.addBadText(character, getText("ContextMenu_TooDarkToSee"))
    return true
end

-- Marking data ------------------------------------------------------------------------------------------
-- Read-only view; returns an empty table for items without markings and never creates mod data
-- (the tooltip calls this for every hovered item). Without those on the dough of cookies that are baked by now: they're still
-- in the mod data until the list changes, but nothing else reads it.
function IPers.getMarks(item)
    if not item or not item:hasModData() then return {} end
    local list = item:getModData()[IPers.DATA_KEY]
    if type(list) ~= "table" then return {} end
    -- Copy into a plain array: after a load, keys are Kahlua doubles and # may not be reliable.
    local out = {}
    local i = 1
    local baked = list[1] ~= nil and IPers.isBakedCookies(item)
    while list[i] ~= nil do
        local mark = list[i]
        local onDough = mark.part == ":" .. IPers.DOUGH_TYPE or (mark.part == nil and mark.method == "score")
        if not (baked and onDough) then out[#out + 1] = mark end
        i = i + 1
    end
    return out
end

-- Every change stores a new list and never edits an entry in place: after vanilla copies the
-- "condition:" keys, the old and new item share one list until the game is saved and loaded.
local function storeMarks(item, list)
    item:getModData()[IPers.DATA_KEY] = list
end

local function copyMarkList(list)
    local copy = {}
    for i, c in ipairs(list) do
        local color = type(c.color) == "table" and { r = c.color.r, g = c.color.g, b = c.color.b } or nil
        copy[i] = { method = c.method, kind = c.kind, text = c.text, color = color, skill = c.skill, part = c.part,
                    material = c.material }
    end
    return copy
end

-- Gives output a copy of source's markings, unless it has its own or can't be marked. Returns true if any
-- were copied.
function IPers.copyMarks(source, output)
    return IPers.giveMarks(output, IPers.getMarks(source))
end

function IPers.giveMarks(output, marks)
    if #marks == 0 or #IPers.getMarks(output) > 0 or IPers.isUnmarkable(output) then return false end
    storeMarks(output, copyMarkList(marks))
    return true
end

-- The same in place of the item's own markings. An empty list takes them off.
function IPers.replaceMarks(output, marks)
    if #IPers.getMarks(output) > 0 then storeMarks(output, {}) end
    return IPers.giveMarks(output, marks)
end

-- Slots by size: an item has MinimumSlots, plus one for each of these weights it reaches. One with parts (PartList.lua) has
-- as many as they have together, and each part its own. Food has those of the container it's in, so that emptying it doesn't
-- change them.
IPers.SLOT_WEIGHTS = {
    0.3, -- screwdrivers, notebooks, caps (rings, keys, and mugs are under it)
    1,   -- bats, axes, shirts, pots
    4,   -- shotguns, logs
}

-- The item type's own weight: what's in a pot or bag, or left of a drainable, doesn't change its slots.
function IPers.typeWeight(item)
    local script = item:getScriptItem()
    return script and script:getActualWeight() or item:getActualWeight()
end

local function slotsOf(item)
    local slots = IPers.option("MinimumSlots")
    if not IPers.option("ScaleSlots") then return slots end
    local weight = IPers.typeWeight(IPers.heldIn(item) or item) + 0.0001 -- weights are floats: 0.3 may come out just under
    for _, reached in ipairs(IPers.SLOT_WEIGHTS) do
        if weight >= reached then slots = slots + 1 end
    end
    return slots
end

-- How many markings the item can hold, or with a part's name (PartList.lua) that part.
function IPers.maxMarks(item, part)
    local parts = IPers.partsOf(item)
    if not parts then return slotsOf(item) end
    local slots = 0
    for _, p in ipairs(parts) do
        if part == nil or p.id == part then slots = slots + slotsOf(p.item) end
    end
    return slots
end

-- Is there room for one more, on that part, or without one on any?
function IPers.hasRoom(item, part)
    local marks, parts = IPers.getMarks(item), IPers.partsOf(item)
    if not parts then return #marks < slotsOf(item) end
    local used = {}
    for _, mark in ipairs(marks) do
        local on = IPers.partOfMark(parts, mark)
        if on then used[on.id] = (used[on.id] or 0) + 1 end
    end
    for _, p in ipairs(parts) do
        if (part == nil or p.id == part) and (used[p.id] or 0) < slotsOf(p.item) then return true end
    end
    return false
end

function IPers.methodOf(c)
    return c.method or IPers.METHOD_ETCH
end

-- Identifies a marking for an action queued from a menu: removing a marking shifts the ones below it
-- up, so actions check the marking at their index still matches, and look for it otherwise.
function IPers.markKey(c)
    return table.concat({ IPers.methodOf(c), tostring(c.kind or ""), tostring(c.part or ""), tostring(c.material or ""),
        tostring(c.text or "") }, "|")
end

-- What each removal works on.
local PREDICATES = {
    [IPers.ACTION_SCRATCH] = function(c)
        local m = IPers.methodOf(c)
        return (m == IPers.METHOD_ETCH or m == IPers.METHOD_SCORE or m == IPers.METHOD_PAINT)
            and c.kind ~= IPers.KIND_SCRATCHED
    end,
    [IPers.ACTION_UNPICK] = function(c) return IPers.methodOf(c) == IPers.METHOD_EMBROIDER end,
    [IPers.ACTION_PAINT_OVER] = function(c)
        return IPers.methodOf(c) == IPers.METHOD_PAINT and c.kind ~= IPers.KIND_SCRATCHED
            and c.kind ~= IPers.KIND_PAINTED_OVER
    end,
    [IPers.ACTION_SCRUB] = function(c)
        return IPers.methodOf(c) == IPers.METHOD_PAINT and c.kind ~= IPers.KIND_SCRATCHED
    end,
    [IPers.ACTION_UNWELD] = function(c) return IPers.methodOf(c) == IPers.METHOD_WELD end,
}

-- Can the action work on the marking? Scratching out needs one on something that can be etched or scored.
local function fits(item, action, c)
    return PREDICATES[action](c) and (action ~= IPers.ACTION_SCRATCH or IPers.scratchMethod(item, c) ~= nil)
end

-- Indexes of the markings an action (ACTION_SCRATCH, _UNPICK, _PAINT_OVER, _SCRUB, _UNWELD) can work on.
function IPers.targets(item, action)
    if not PREDICATES[action] then return {} end
    local out = {}
    for i, c in ipairs(IPers.getMarks(item)) do
        if fits(item, action, c) then out[#out + 1] = i end
    end
    return out
end

-- Index of the marking an action works on: index itself if it fits and its key is expectKey (or
-- expectKey is empty), else the first fitting marking with that key. nil if none.
function IPers.findMarkIndex(item, action, index, expectKey)
    if not PREDICATES[action] then return nil end
    local list = IPers.getMarks(item)
    local function matches(i)
        local c = list[i]
        return c ~= nil and (expectKey == nil or expectKey == "" or IPers.markKey(c) == expectKey)
            and fits(item, action, c)
    end
    if matches(index) then return index end
    if expectKey == nil or expectKey == "" then return nil end
    for i = 1, #list do
        if matches(i) then return i end
    end
    return nil
end

-- Text ------------------------------------------------------------------------------------------------
local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- One line, trimmed, collapsed whitespace. Returns nil for empty text. Truncates to maxLen bytes
-- (the client's text box already refuses longer text; this guards the server).
function IPers.cleanText(text, maxLen)
    if type(text) ~= "string" then return nil end
    text = trim(text:gsub("[\r\n\t]", " "):gsub("%s%s+", " "))
    if maxLen and #text > maxLen then text = trim(text:sub(1, maxLen)) end
    if text == "" then return nil end
    return text
end

-- Also with a closing quote after it: "KEEP OUT!"
local function endsSentence(s)
    return s:match("[%.!%?]\"?$") ~= nil
end

local MARK_KEYS = {
    [IPers.METHOD_ETCH] = "Tooltip_IPers_EtchedWith",
    [IPers.METHOD_EMBROIDER] = "Tooltip_IPers_EmbroideredWith",
    [IPers.METHOD_PAINT] = "Tooltip_IPers_PaintedWith",
    [IPers.METHOD_SCORE] = "Tooltip_IPers_ScoredWith",
    [IPers.METHOD_WELD] = "Tooltip_IPers_WeldedWith",
}

-- How well a marking was made --------------------------------------------------------------------------
-- A marking keeps the level its maker had, in the skill it trains, and its line says so: "Crudely etched with ...".
-- Ones without a level say nothing: from before 0.17.0, or added by an admin who picked no word.
IPers.CRUDE_SKILL = 2      -- up to this level
IPers.EXPERT_SKILL = 7     -- from this level
IPers.MASTERFUL_SKILL = 10 -- from this level; the line gets a sheen, too (Shine.lua)

-- What's added to a MARK_KEYS text key for the maker's level, or "" if the line says nothing about it. Each level has
-- whole texts of its own, since the word isn't in the same place in every language.
local function skillSuffix(skill)
    if type(skill) ~= "number" then return "" end
    if skill >= IPers.MASTERFUL_SKILL then return "_Masterful" end
    if skill >= IPers.EXPERT_SKILL then return "_Expert" end
    if skill <= IPers.CRUDE_SKILL then return "_Crude" end
    return ""
end

-- The words an admin can pick for a marking: the last part of the word's text key (IGUI_IPers_Skill...), and the level
-- that gives it.
IPers.ADMIN_SKILLS = {
    { "Crude", IPers.CRUDE_SKILL }, { "Expert", IPers.EXPERT_SKILL }, { "Masterful", IPers.MASTERFUL_SKILL },
}

function IPers.isMasterful(c)
    return type(c.skill) == "number" and c.skill >= IPers.MASTERFUL_SKILL
end

-- Tooltip line for one marking.
function IPers.formatMark(c)
    local m = IPers.methodOf(c)
    if c.kind == IPers.KIND_PAINTED_OVER then return getText("Tooltip_IPers_PaintedOver") end
    if c.kind == IPers.KIND_SCRATCHED then
        if m == IPers.METHOD_PAINT then return getText("Tooltip_IPers_ScratchedOutPainting") end
        if m == IPers.METHOD_SCORE then return getText("Tooltip_IPers_ScratchedOutScoring") end
        return getText("Tooltip_IPers_ScratchedOut")
    end
    local t = tostring(c.text or "")
    if m == IPers.METHOD_CUSTOM then return t end
    if not endsSentence(t) then t = t .. "." end
    return getText((MARK_KEYS[m] or MARK_KEYS[IPers.METHOD_ETCH]) .. skillSuffix(c.skill), t)
end

-- The marking's text, then the part it's on, if it's on one: "Etched with a star. (Long Stick)". text: a shorter version of
-- the marking's own text, or nil. Custom markings show nothing but what the admin wrote.
function IPers.markText(item, c, text)
    text = text or IPers.formatMark(c)
    local part = IPers.methodOf(c) ~= IPers.METHOD_CUSTOM and IPers.markPartName(item, c)
    if not part then return text end
    return text .. " " .. getText("Tooltip_IPers_OnPart", part)
end

-- Paint or thread too dark to read on the dark tooltip (black paint, navy thread) gets a grey band behind its line.
-- Under this brightness, text reads better on the band than on the tooltip's background.
IPers.DARK_COLOR_LIMIT = 0.075
IPers.BACKDROP = { r = 0.6, g = 0.6, b = 0.6, a = 0.9 }

-- How bright a color looks, 0-1: the relative luminance of the WCAG accessibility guidelines. Blue and red look darker
-- than green of the same strength.
local function brightness(color)
    local function linear(v)
        v = v or 0
        return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)
end

function IPers.needsBackdrop(color)
    if type(color) ~= "table" then return false end
    return brightness(color) < IPers.DARK_COLOR_LIMIT
end

-- One entry per marking: text, and style ("etched", "scored", "welded", "embroidered", "painted", "custom",
-- "scratched"); painted lines (painted over too) carry the paint's color, custom ones their own, and embroidered ones
-- the thread's, if it had one, and backdrop = true when it's too dark to read. masterful = true for the best ones.
function IPers.tooltipLines(item)
    local lines = {}
    for _, c in ipairs(IPers.getMarks(item)) do
        local m = IPers.methodOf(c)
        local style = "etched"
        if c.kind == IPers.KIND_SCRATCHED then
            style = "scratched"
        elseif m == IPers.METHOD_SCORE then
            style = "scored"
        elseif m == IPers.METHOD_WELD then
            style = "welded"
        elseif m == IPers.METHOD_EMBROIDER then
            style = "embroidered"
        elseif m == IPers.METHOD_PAINT then
            style = "painted"
        elseif m == IPers.METHOD_CUSTOM then
            style = "custom"
        end
        local colored = style == "painted" or style == "embroidered" or style == "custom"
        local color = colored and type(c.color) == "table" and c.color or nil
        lines[#lines + 1] = { text = IPers.markText(item, c), style = style, color = color,
                              backdrop = IPers.needsBackdrop(color), masterful = IPers.isMasterful(c) }
    end
    return lines
end

-- Cost ------------------------------------------------------------------------------------------------
-- Etching wears the item and the tool as vanilla's crafting wears a tool: a chance of 1 in (resilience * multiplier +
-- skill) to lose 1 condition. Resilience is getConditionLowerChance, from the script's ConditionLowerChanceOneIn (10 if
-- it sets none). The multiplier is that of the MayDegradeLight flag, which most of vanilla's carving recipes have on the
-- cutting tool.
IPers.WEAR_MULTIPLIER = 3

-- The game gives every item 10 of 10 condition and a resilience of 10 if its script sets nothing else, also those that
-- never use it, such as a toolbox.
local UNSET_CONDITION = 10

-- Does the marked item really have condition? If its script sets either value, or the game shows it in the tooltip.
function IPers.hasCondition(item)
    local max = item:getConditionMax()
    if max <= 0 then return false end
    if max ~= UNSET_CONDITION or item:getConditionLowerChance() ~= UNSET_CONDITION then return true end
    if hasAnyTag(item, { "SHOW_CONDITION" }) then return true end
    local script = item:getScriptItem()
    local bodies = script and script:getLoadedScriptBodies()
    if not bodies then return false end
    -- Pairs of a mod ID and the script text loaded from it.
    for i = 1, bodies:size() - 1, 2 do
        local text = bodies:get(i):lower()
        if text:find("conditionmax", 1, true) or text:find("conditionlowerchanceonein", 1, true) then return true end
    end
    return false
end

-- The skill part, as in vanilla's crafting: the craft's skill, Maintenance, and for a weapon half its weapon skill.
local function wearSkill(item, character, skillLevel)
    return skillLevel + item:getMaintenanceMod(false, character)
end

-- The etched item loses 1 condition 1 in this many times.
local function itemWearOdds(item, character, skillLevel)
    return math.floor(item:getConditionLowerChance() * IPers.WEAR_MULTIPLIER + wearSkill(item, character, skillLevel))
end

-- Percent chance (0-100) that the etched item loses condition.
function IPers.itemWearChance(item, character, skillLevel)
    return 100 / itemWearOdds(item, character, skillLevel)
end

-- Percent chance (0-100) that the tool loses condition in InventoryItem.damageCheck.
-- A blade with no sharpness left loses condition on the sharpness roll too.
function IPers.toolWearChance(tool, character, skillLevel)
    local resilience, skill = tool:getConditionLowerChance(), wearSkill(tool, character, skillLevel)
    local kept = 1 - 1 / math.floor(resilience * IPers.WEAR_MULTIPLIER + skill)
    if tool:hasSharpness() and tool:getSharpness() <= 0 and not tool:hasHeadCondition() then
        kept = kept * (1 - 1 / (2 * math.floor(resilience * IPers.WEAR_MULTIPLIER / 2 + math.floor(skill / 2))))
    end
    return 100 * (1 - kept)
end

-- Rolls for the etched item. Returns true if it lost condition.
function IPers.wearItem(item, character, skillLevel)
    return ZombRand(itemWearOdds(item, character, skillLevel)) == 0 and IPers.wear(item)
end

-- Rolls for the tool with vanilla's own check, which also dulls a sharp blade. As in crafting, a tool whose script sets no
-- condition (the stone chisel) wears too: hasCondition is only for the marked item. Returns true if anything changed.
function IPers.wearTool(tool, character, skillLevel)
    if tool:getConditionMax() <= 0 then return false end
    return tool:damageCheck(wearSkill(tool, character, skillLevel), IPers.WEAR_MULTIPLIER, false)
end

-- Etching (and scoring) length in ticks. Longer text takes longer; each level of the material's skill is 4% faster; a
-- dull tool takes half again as long.
function IPers.duration(kind, textLength, skillLevel, dull)
    local t
    if kind == IPers.ACTION_SCRATCH then
        t = 100
    else
        t = 120 + 5 * (textLength or 0)
    end
    t = t * (1 - 0.04 * (skillLevel or 0))
    if dull then t = t * 1.5 end
    return math.floor(t)
end

-- Embroidery length in ticks: 150 + 5 per character (vanilla's patch is 150), unpicking 80. Each
-- Tailoring level is 4% faster (vanilla's patch takes 6 ticks off per level, about the same).
function IPers.embroideryDuration(kind, textLength, tailoringLevel)
    local t
    if kind == IPers.ACTION_UNPICK then
        t = 80
    else
        t = 150 + 5 * (textLength or 0)
    end
    return math.floor(t * (1 - 0.04 * (tailoringLevel or 0)))
end

-- Painting length in ticks: 100 + 4 per character, painting over 80, scrubbing 150. Fingers
-- (method "fingers") take twice as long; spray paint (style "spray") a quarter less. No skill applies.
function IPers.paintDuration(kind, textLength, method, style)
    if kind == IPers.ACTION_SCRUB then return 150 end
    local t
    if kind == IPers.ACTION_PAINT_OVER then
        t = 80
    else
        t = 100 + 4 * (textLength or 0)
    end
    if method == "fingers" then t = t * 2 end
    if style == "spray" then t = t * 0.75 end
    return math.floor(t)
end

-- Welding length in ticks: 200 + 5 per character, removing a weld 150. Each Welding level is 4% faster.
function IPers.weldDuration(kind, textLength, weldingLevel)
    local t = kind == IPers.ACTION_UNWELD and 150 or 200 + 5 * (textLength or 0)
    return math.floor(t * (1 - 0.04 * (weldingLevel or 0)))
end

-- Welding and Maintenance levels, added together, that make removing a weld safe.
IPers.NO_WELD_DAMAGE_LEVELS = 10

-- Percent chance (0-100) that removing a weld takes 1 condition off the item. Each level takes the same share of the
-- sandbox chance off.
function IPers.weldDamageChance(weldingLevel, maintenanceLevel)
    local levels = (weldingLevel or 0) + (maintenanceLevel or 0)
    return IPers.option("WeldDamageChance") * math.max(0, 1 - levels / IPers.NO_WELD_DAMAGE_LEVELS)
end

-- Changes (authoritative side) ----------------------------------------------------------------------
local ADD_OPTION = {
    [IPers.METHOD_ETCH] = "EnableEtching",
    [IPers.METHOD_SCORE] = "EnableScoring",
    [IPers.METHOD_WELD] = "EnableWelding",
    [IPers.METHOD_EMBROIDER] = "EnableEmbroidery",
    [IPers.METHOD_PAINT] = "EnablePainting",
}

-- The place for a new marking and its material (findSpot), or nil if it can't be made there now. This is what the server
-- checks: that the item has the part, the part the material, and that the material takes the marking type.
local function openSpot(item, method, part, material)
    if not IPers.option(ADD_OPTION[method]) then return nil end
    if method == IPers.METHOD_WELD and IPers.weldRisk(item) then return nil end
    local spot, found = IPers.findSpot(item, method, part, material)
    if not spot or not IPers.hasRoom(item, spot.part) then return nil end
    return spot, found
end

-- part and material for these and the add... functions below: where the marking goes. nil for the default.
function IPers.canEtch(item, part, material)
    return openSpot(item, IPers.METHOD_ETCH, part, material) ~= nil
end

function IPers.canEmbroider(item, part, material)
    return openSpot(item, IPers.METHOD_EMBROIDER, part, material) ~= nil
end

function IPers.canPaint(item, part, material)
    return openSpot(item, IPers.METHOD_PAINT, part, material) ~= nil
end

function IPers.canScore(item, part, material)
    return openSpot(item, IPers.METHOD_SCORE, part, material) ~= nil
end

function IPers.canWeld(item, part, material)
    return openSpot(item, IPers.METHOD_WELD, part, material) ~= nil
end

local ACTION_OPTION = {
    [IPers.ACTION_UNWELD] = "EnableWelding",
    [IPers.ACTION_UNPICK] = "EnableEmbroidery",
    [IPers.ACTION_PAINT_OVER] = "EnablePainting",
    [IPers.ACTION_SCRUB] = "EnablePainting",
}

-- Sandbox option that allows the action on this marking. Scratch Out follows how the marking is scratched out
-- (scratchMethod): Allow etching or Allow scoring.
local function actionOption(item, action, mark)
    if action == IPers.ACTION_SCRATCH then
        return IPers.scratchMethod(item, mark) == IPers.METHOD_SCORE and "EnableScoring" or "EnableEtching"
    end
    return ACTION_OPTION[action]
end

-- Index the removal action would work on, or nil if it can't (sandbox off, no matching marking, scrubbing a
-- delicate item, or using a torch on one that it would ruin or set off).
function IPers.canRemove(item, action, index, expectKey)
    local found = IPers.findMarkIndex(item, action, index, expectKey)
    local opt = found and actionOption(item, action, IPers.getMarks(item)[found])
    if not opt or not IPers.option(opt) then return nil end
    if action == IPers.ACTION_SCRUB and IPers.isDelicate(item, IPers.getMarks(item)[found]) then return nil end
    if action == IPers.ACTION_UNWELD and (IPers.weldRisk(item) or not IPers.isWeldable(item)) then return nil end
    return found
end

-- skill: the maker's level, or nil to say nothing about it. part and material: where it is, or nil.
local function addMark(item, method, kind, text, color, skill, part, material)
    if kind ~= IPers.KIND_IMAGE then return false end
    text = IPers.cleanText(text, IPers.option("PersonalizationLength"))
    if not text then return false end
    local list = IPers.getMarks(item)
    list[#list + 1] = { method = method, kind = kind, text = text, color = color, skill = skill, part = part,
                        material = material }
    storeMarks(item, list)
    return true
end

-- Adds a marking by the rules. part and material: as for canEtch.
local function addAt(item, method, kind, text, color, skill, part, material)
    local spot, found = openSpot(item, method, part, material)
    if not spot then return false end
    return addMark(item, method, kind, text, color, skill, spot.part, found)
end

-- Each returns true if the marking was added. skill: the maker's level.
function IPers.addEtching(item, kind, text, skill, part, material)
    return addAt(item, IPers.METHOD_ETCH, kind, text, nil, skill, part, material)
end

function IPers.addScoring(item, kind, text, skill, part, material)
    return addAt(item, IPers.METHOD_SCORE, kind, text, nil, skill, part, material)
end

-- color: the thread's (IPers.threadColor), or nil if it has none.
function IPers.addEmbroidery(item, kind, text, color, skill, part, material)
    color = color and { r = color.r, g = color.g, b = color.b }
    return addAt(item, IPers.METHOD_EMBROIDER, kind, text, color, skill, part, material)
end

function IPers.addPainting(item, kind, text, color, skill, part, material)
    if type(color) ~= "table" then return false end
    color = { r = color.r, g = color.g, b = color.b }
    return addAt(item, IPers.METHOD_PAINT, kind, text, color, skill, part, material)
end

function IPers.addWeld(item, kind, text, skill, part, material)
    return addAt(item, IPers.METHOD_WELD, kind, text, nil, skill, part, material)
end

-- Replaces an etching, scoring, or painting with a scratched-out mark. It still takes a slot.
function IPers.scratchOut(item, index, expectKey)
    index = IPers.canRemove(item, IPers.ACTION_SCRATCH, index, expectKey)
    if not index then return false end
    local list = IPers.getMarks(item)
    local mark = list[index]
    list[index] = { method = IPers.methodOf(mark), kind = IPers.KIND_SCRATCHED, part = mark.part,
                    material = mark.material }
    storeMarks(item, list)
    return true
end

-- Pulls an embroidery's thread out: the entry is removed and its slot freed.
function IPers.unpick(item, index, expectKey)
    index = IPers.canRemove(item, IPers.ACTION_UNPICK, index, expectKey)
    if not index then return false end
    local list = IPers.getMarks(item)
    table.remove(list, index)
    storeMarks(item, list)
    return true
end

-- Covers a painting with paint of the given color. It still takes a slot.
function IPers.paintOver(item, index, expectKey, color)
    if type(color) ~= "table" then return false end
    index = IPers.canRemove(item, IPers.ACTION_PAINT_OVER, index, expectKey)
    if not index then return false end
    local list = IPers.getMarks(item)
    list[index] = { method = IPers.METHOD_PAINT, kind = IPers.KIND_PAINTED_OVER,
                    color = { r = color.r, g = color.g, b = color.b }, part = list[index].part,
                    material = list[index].material }
    storeMarks(item, list)
    return true
end

-- Washes a painting (or painted-over patch) off: the entry is removed and its slot freed.
function IPers.scrubOff(item, index, expectKey)
    index = IPers.canRemove(item, IPers.ACTION_SCRUB, index, expectKey)
    if not index then return false end
    local list = IPers.getMarks(item)
    table.remove(list, index)
    storeMarks(item, list)
    return true
end

-- Takes a weld off: the entry is removed and its slot freed.
function IPers.unweld(item, index, expectKey)
    index = IPers.canRemove(item, IPers.ACTION_UNWELD, index, expectKey)
    if not index then return false end
    local list = IPers.getMarks(item)
    table.remove(list, index)
    storeMarks(item, list)
    return true
end

-- Admins ------------------------------------------------------------------------------------------------
-- Who can add and remove markings freely: the same as vanilla's Edit Item option, a role with the EditItem
-- capability on a server, or anyone in debug mode.
function IPers.canEditMarks(character)
    if isDebugEnabled() then return true end
    if not isClient() or not character or not Capability then return false end
    local role = character:getRole()
    return role ~= nil and role:hasCapability(Capability.EditItem)
end

-- Adds any marking to any item, whatever its slots, its material, and the sandbox options. The text limit still
-- applies. A painting or custom marking needs a color. skill: the level its line goes by, or nil for no word and no
-- sheen. A custom marking has no word, so there it only decides the sheen. part and material: where it is, or nil.
-- Returns true if it was added.
function IPers.adminAddMark(item, method, kind, text, color, skill, part, material)
    if method == IPers.METHOD_PAINT or method == IPers.METHOD_CUSTOM then
        if type(color) ~= "table" then return false end
        color = { r = round2(color.r), g = round2(color.g), b = round2(color.b) }
    else
        color = nil
    end
    return addMark(item, method, kind, text, color, skill, part, material)
end

-- Removes any marking for good, and frees its slot. index and expectKey: as for findMarkIndex.
function IPers.adminRemoveMark(item, index, expectKey)
    local list = IPers.getMarks(item)
    if not list[index] or IPers.markKey(list[index]) ~= expectKey then
        index = nil
        for i, c in ipairs(list) do
            if IPers.markKey(c) == expectKey then
                index = i
                break
            end
        end
    end
    if not index then return false end
    table.remove(list, index)
    storeMarks(item, list)
    return true
end

function IPers.adminRemoveAllMarks(item)
    if #IPers.getMarks(item) == 0 then return false end
    storeMarks(item, {})
    return true
end

-- Can the marked item lose condition? A broken one has none left.
function IPers.canWear(item)
    return IPers.hasCondition(item) and item:getCondition() > 0
end

-- Takes 1 condition off an item that can lose it. Returns true if it did.
function IPers.wear(item)
    if IPers.canWear(item) then
        item:setCondition(item:getCondition() - 1)
        return true
    end
    return false
end

-- Items that turn into another ---------------------------------------------------------------------------

local function qualifiedType(item, t)
    if not nonEmpty(t) then return nil end
    if not t:find(".", 1, true) then t = item:getModule() .. "." .. t end
    return t
end

-- The type a lit light source turns into when it's put out (ReplaceOnExtinguish). nil for other items.
function IPers.unlitType(item)
    return qualifiedType(item, item and item:getReplaceOnExtinguish())
end

-- Is output the same light source as source: lit, put out, or (a lantern) refilled?
local function isSameLight(source, output)
    local from, to = source:getFullType(), output:getFullType()
    if from == to then return hasAnyTag(source, { "UNLIT_LANTERN", "LIT_LANTERN" }) end
    return IPers.unlitType(source) == to or IPers.unlitType(output) == from
end

-- The open umbrella's type for a closed one. nil for other items.
local function openedType(item)
    local module, name = item:getFullType():match("^(.-%.)Closed(Umbrella.*)$")
    return module and module .. name
end

-- Is output the same umbrella as source, opened or closed?
local function isSameUmbrella(source, output)
    return openedType(source) == output:getFullType() or openedType(output) == source:getFullType()
end

-- Made in a bowl that recipes give back, with nothing in the item's script to say so.
IPers.HELD_IN = { ["Base.CakeBatter"] = "Base.Bowl", ["Base.BrainTan"] = "Base.Bowl" }

-- Containers that vanilla fills like another type, and that come back as that type when they're emptied.
IPers.FILLS_LIKE = {
    ["Base.BucketEmpty"] = "Base.Bucket", ["Base.BucketWaterDebug"] = "Base.Bucket", ["Base.ClayBowl"] = "Base.Bowl",
    ["Base.JarCrafted"] = "Base.EmptyJar",
}

-- The type an item leaves behind when it's used up: the pot of a soup, the mug of a coffee, the empty sack
-- of a sack of sand, the crucible of molten iron. nil for other items.
function IPers.emptyType(item)
    return qualifiedType(item, item:getReplaceOnUse())
        or qualifiedType(item, item.getReplaceOnDeplete and item:getReplaceOnDeplete())
        or IPers.HELD_IN[item:getFullType()]
end

-- Names that say more than the player typed -----------------------------------------------------------------
-- Some renamed items show the player's name plus a part that says what vanilla's default name does:
--   * a lit candle or hurricane lantern: "(Lit)", as lanterns have the same icon lit and unlit;
--   * an empty seed packet: "(Empty)", as packets have the same icon full and empty;
--   * a filled sack, bucket, crucible, or other type in CONTENTS_NAMES: what's in it, as in "Black Hole of Dirt".
-- Cooked food (soups, coffee) keeps the name vanilla gives it, and the container's own name waits until it's
-- empty again.
--
-- NAME_KEY in mod data keeps the player's part, so the rest never has to be cut off a name that another
-- language added it to:
--   { base = "Black Hole", shown = "Black Hole of Dirt" }  a name this item shows
--   { base = "Bob's Mug", held = "Base.HotDrink" }          a name waiting while the item is of type held
-- The key starts with "condition:", so vanilla copies it to the container an item leaves behind when it's
-- used up (see "Items the game replaces" below). restoreName then puts the name on the container.
--
-- A radio or TV that's on shows "(On)", but the game adds that itself whenever it's asked for the name, so it only
-- has to be kept out of the player's part. While one is placed as furniture, NAME_KEY holds its name (holdPlacedName).
IPers.NAME_KEY = "condition:ItemPersonalization_Name"

IPers.CONTENTS_NAMES = {
    ["Base.Dirtbag"] = "IGUI_IPers_DirtName", ["Base.Gravelbag"] = "IGUI_IPers_GravelName",
    ["Base.Sandbag"] = "IGUI_IPers_SandName", ["Base.Claybag"] = "IGUI_IPers_ClayName",
    ["Base.CompostBag"] = "IGUI_IPers_CompostName", ["Base.AnimalFeedBag"] = "IGUI_IPers_AnimalFeedName",
    ["Base.GrassBag"] = "IGUI_IPers_GrassName",
    ["Base.CeramicCrucible_Iron"] = "IGUI_IPers_IronName", ["Base.CeramicCrucibleSmall_Iron"] = "IGUI_IPers_IronName",
    ["Base.CeramicCrucible_Steel"] = "IGUI_IPers_SteelName",
    ["Base.CeramicCrucibleSmall_Steel"] = "IGUI_IPers_SteelName",
    ["Base.CeramicCrucibleWithGlass"] = "IGUI_IPers_GlassName",
    ["Base.BucketConcreteFull"] = "IGUI_IPers_ConcreteName",
    ["Base.BucketCarvedConcreteFull"] = "IGUI_IPers_ConcreteName",
    ["Base.BucketClayCement"] = "IGUI_IPers_ClayCementName",
    ["Base.BucketCarvedClayCement"] = "IGUI_IPers_ClayCementName",
    ["Base.BucketPlasterFull"] = "IGUI_IPers_PlasterName",
    ["Base.BucketCarvedPlasterFull"] = "IGUI_IPers_PlasterName",
    ["Base.BucketWallpaperPaste"] = "IGUI_IPers_WallpaperPasteName",
    ["Base.BucketCarvedWallpaperPaste"] = "IGUI_IPers_WallpaperPasteName",
    ["Base.GardeningSprayMilk"] = "IGUI_IPers_MildewSprayName",
    ["Base.GardeningSprayAphids"] = "IGUI_IPers_AphidsSprayName",
    ["Base.GardeningSprayCigarettes"] = "IGUI_IPers_FliesSprayName",
    ["Base.BrainTan"] = "IGUI_IPers_BrainTanName",
    ["Base.SmokingPipe_Tobacco"] = "IGUI_IPers_TobaccoName", ["Base.CanPipe_Tobacco"] = "IGUI_IPers_TobaccoName",
}

-- The text key for the name an item shows ("%1 (Lit)", "%1 of Dirt"), or nil if it shows only what's typed.
local function shownNameKey(item)
    if IPers.unlitType(item) then return "IGUI_IPers_LitName" end
    if fullPacketType(item) then return "IGUI_IPers_EmptyName" end
    return IPers.CONTENTS_NAMES[item:getFullType()]
end

local function storedName(item)
    if not item:hasModData() then return nil end
    local stored = item:getModData()[IPers.NAME_KEY]
    return type(stored) == "table" and stored or nil
end

-- Takes a typed "(Lit)" or "of Dirt" off the end, so it isn't added twice.
local function withoutSuffix(name, key)
    local suffix = getText(key, "")
    if #suffix > 0 and #name > #suffix and name:sub(-#suffix) == suffix then return name:sub(1, -#suffix - 1) end
    return name
end

-- Takes the game's "(On)" off a radio's name (Moveable.getName). A language may put it in front.
local function withoutOn(name)
    local pattern = getText("IGUI_ClothingNaming", getText("Tooltip_activated"), "\1")
    local at = pattern:find("\1", 1, true)
    if not at then return name end
    local before, after = pattern:sub(1, at - 1), pattern:sub(at + 1)
    if #name <= #before + #after or name:sub(1, #before) ~= before then return name end
    if name:sub(#name - #after + 1) ~= after then return name end
    return name:sub(#before + 1, #name - #after)
end

-- Takes the stored name out of an item's mod data. False, not nil: syncItemFields leaves out empty mod data, so the
-- other side would keep the old name.
local function forgetName(item)
    item:getModData()[IPers.NAME_KEY] = false
end

-- Forgets the name an item showed. A container's waiting name stays.
local function dropShownName(item)
    local stored = storedName(item)
    if stored and not stored.held then forgetName(item) end
end

-- Gives an item a custom name, shown with what shownNameKey adds. A container's waiting name stays.
function IPers.setCustomName(item, name)
    local key = shownNameKey(item)
    if key then
        local base = withoutSuffix(name, key)
        name = getText(key, base)
        item:getModData()[IPers.NAME_KEY] = { base = base, shown = name }
    else
        if instanceof(item, "Radio") then name = withoutOn(name) end
        dropShownName(item)
    end
    item:setName(name)
    item:setCustomName(true)
end

-- Puts a default name back. A container's waiting name stays. The caller syncs the item, as for setCustomName, but
-- syncItemFields only sends a name while the item has a custom one (SyncItemFieldsPacket.write, build 27379912).
-- Without the sync here, the server would keep the old name and send it back once the item moves.
function IPers.clearCustomName(item, name)
    dropShownName(item)
    item:setName(name)
    item:setCustomName(true)
    item:syncItemFields()
    item:setCustomName(false)
end

-- The player's part of an item's custom name. The stored name counts only while the item still shows the
-- name made from it: something else may have renamed it. getDisplayName is the name as given: getName can
-- add to it, such as "(Worn)". Only for a radio that's on do both add "(On)".
function IPers.customName(item)
    local name = item:getDisplayName()
    local key = shownNameKey(item)
    if not key then return instanceof(item, "Radio") and withoutOn(name) or name end
    local stored = storedName(item)
    if stored and stored.shown == name then return stored.base end
    return withoutSuffix(name, key)
end

-- The name the Rename box starts with, without what the game adds, such as "(On)". For an item that adds to its
-- name, the player's part, or the default name of its unlit or empty type (for an empty seed packet, the full one:
-- its own says "Empty").
function IPers.nameToEdit(item)
    if not shownNameKey(item) then return IPers.customName(item) end
    if item:isCustomName() then return IPers.customName(item) end
    local plain = IPers.unlitType(item) or fullPacketType(item) or IPers.emptyType(item)
    local script = plain and getScriptManager():getItem(plain)
    return script and script:getDisplayName() or item:getName()
end

-- How output, the item that replaced source, relates to it:
IPers.SAME = "same"       -- the same item, or the same container with something else in it
IPers.FILLED = "filled"   -- source is the container, and output is it with something in it
IPers.EMPTIED = "emptied" -- the reverse

-- Hands source's custom name to output, the item it turned into (SAME, FILLED, or EMPTIED). What's in a
-- container never gives the container its name: vanilla names soups and such after their ingredients. A sealed can or jar
-- keeps its name when it's opened, since only a player can have given it one, and so does what's in SAME_FOOD.
-- Returns true if a name was copied, also one that waits.
function IPers.carryName(source, output, relation)
    if not IPers.isRenamable(output) then return false end
    local stored = storedName(source)
    local waiting = stored and stored.held and stored.base
    local own
    local sealed = IPers.isSealed(source) or IPers.isSameFood(source, output)
    if source:isCustomName() and (sealed or not instanceof(source, "Food")) then own = IPers.customName(source) end

    local show, wait
    if relation == IPers.FILLED then
        if IPers.CONTENTS_NAMES[output:getFullType()] then show = own or waiting else wait = own or waiting end
    elseif relation == IPers.EMPTIED then
        show = waiting or ((sealed or shownNameKey(source)) and own)
    else
        show, wait = own, waiting
    end

    if wait then output:getModData()[IPers.NAME_KEY] = { base = wait, held = output:getFullType() } end
    if show and not output:isCustomName() then
        IPers.setCustomName(output, show)
        return true
    end
    return wait and true or false
end

-- Puts a name on a container that vanilla emptied (it copied NAME_KEY, not the name). Returns true if it did.
function IPers.restoreName(item)
    local stored = storedName(item)
    if not stored or not stored.base or item:isCustomName() then return false end
    if instanceof(item, "Food") or stored.held == item:getFullType() then return false end
    forgetName(item)
    IPers.setCustomName(item, stored.base)
    return true
end

-- Before a radio, TV, or trophy is placed as furniture: puts its custom name in its mod data, which vanilla copies to the
-- placed object.
function IPers.holdPlacedName(item)
    if not IPers.keepsMarksPlaced(item) then return end
    dropShownName(item)
    if not item:isCustomName() then return end
    local name = IPers.customName(item)
    item:getModData()[IPers.NAME_KEY] = { base = name, shown = name }
end

-- Gives a picked-up radio, TV, or trophy the name and markings of the placed object. Returns true if there were any.
function IPers.carryPlaced(object, item)
    if not IPers.keepsMarksPlaced(item) then return false end
    local carried = IPers.copyMarks(object, item)
    local stored = storedName(object)
    if not stored or not stored.base or item:isCustomName() then return carried end
    IPers.setCustomName(item, stored.base)
    return true
end

-- One item for another --------------------------------------------------------------------------------

-- Food that a craft leaves whole, so that the product still shows its markings: full type -> that of the product.
IPers.SAME_FOOD = { ["Base.Pumpkin"] = "Base.HalloweenPumpkin", ["Base.Deer_Buck_Head"] = "Base.Mov_HuntingTrophy" }

function IPers.isSameFood(source, output)
    return IPers.SAME_FOOD[source:getFullType()] == output:getFullType()
end

-- What output is to source, or nil if they're different things. exact: the full types match.
function IPers.relationOf(source, output)
    local from, to = source:getFullType(), output:getFullType()
    if from == to then return IPers.SAME, true end
    if isSameLight(source, output) or isSamePacket(source, output) or isSameUmbrella(source, output)
        or IPers.isSameFood(source, output) then
        return IPers.SAME
    end
    if IPers.isUnfired(source) and from:gsub(IPers.UNFIRED_PATTERN, "") == to then return IPers.SAME end
    local fromEmpty, toEmpty = IPers.containerType(source), IPers.containerType(output)
    if fromEmpty == to then return IPers.EMPTIED end
    if toEmpty and (toEmpty == from or toEmpty == IPers.FILLS_LIKE[from]) then return IPers.FILLED end
    if fromEmpty and fromEmpty == toEmpty then return IPers.SAME end
    return nil
end

-- Copies markings and name from source to the item that took its place. also: as for containerMarks. Returns true if anything
-- was copied.
function IPers.carryAll(source, output, relation, also)
    local marks = IPers.giveMarks(output, IPers.containerMarks(source, output, also))
    local name = IPers.carryName(source, output, relation)
    return marks or name
end

-- Copies markings and name from a light source to the item that replaces it (LightSources.lua). Returns true if
-- anything was copied.
function IPers.carryLight(source, output)
    if not source or not output or source == output or not isSameLight(source, output) then return false end
    return IPers.carryAll(source, output, IPers.SAME)
end

-- Filling a sack (Sacks.lua) or starting an evolved recipe (EvolvedRecipes.lua): output holds source,
-- even when it empties into another type (every filled sack leaves the same empty sack).
function IPers.carryFilled(source, output)
    if not source or not output or source == output then return false end
    local relation = IPers.relationOf(source, output)
        or (IPers.emptyType(output) and IPers.FILLED) or IPers.SAME
    return IPers.carryAll(source, output, relation)
end

-- Items the game replaces -------------------------------------------------------------------------
-- When an item is used up and turns into another (ReplaceOnUse, ReplaceOnDeplete: a towel turning
-- wet, a paint can turning into an empty bucket, a sandbag into an empty sack), vanilla copies the
-- mod data keys that start with "condition:" onto the new item (InventoryItem.copyConditionModData).
-- DATA_KEY starts with "condition:" so markings ride along; nothing here is needed for that.
-- Vanilla only reads its own "condition:<item type>" keys, which hold numbers. NAME_KEY rides along the
-- same way, and restoreName turns it back into a name.
--
-- Three gaps are left:
-- * Drying and machine washing: a wet towel or dish cloth turns back into a dry one in Java
--   (InventoryItem.update, ClothingDryerLogic.update), and a washing machine turns a dirty strip or
--   rag into a clean one (ClothingWasherLogic.update), as a fresh item with no mod data, and no Lua
--   hook names it. Carry.lua's scan (every game minute, single player and server) remembers marked
--   items that will turn into another (replaceType) and, when one is gone, copies its markings onto
--   the new item of that type in the same place. Carried items: carryScan. Items put down, in a
--   container, a dryer, a washer, or a vehicle: awayUpdate, with a list kept in global mod data.
-- * Hand washing: ISWashClothing:complete() swaps a dirty strip or rag for a new clean one. Wash.lua
--   copies the markings there (carryWashMarks) before vanilla sends the new item.
-- * Multiplayer: the server sends the new item to the client before copying the "condition:" keys,
--   so the owner wouldn't see the markings. The scan syncs each marked item once.

-- The full type a wet item turns into when it dries, or nil.
function IPers.dryType(item)
    return qualifiedType(item, item.getItemWhenDry and item:getItemWhenDry())
end

-- The full type a dirty item turns into when it's washed (dirty strips, rags, bandages), or nil.
function IPers.cleanType(item)
    return qualifiedType(item, item.getItemAfterCleaning and item:getItemAfterCleaning())
end

-- The full type the game swaps an item for by itself, drying or in a washer, or nil.
function IPers.replaceType(item)
    return IPers.dryType(item) or IPers.cleanType(item)
end

-- Hand washing: copies source's markings onto output, the new item washing source made. Only when
-- output is of source's clean type and has no markings yet. Returns true if markings were copied.
function IPers.carryWashMarks(source, output)
    if not source or not output then return false end
    local clean = IPers.cleanType(source)
    if not clean or output:getFullType() ~= clean then return false end
    local marks = IPers.getMarks(source)
    if #marks == 0 or #IPers.getMarks(output) > 0 then return false end
    storeMarks(output, copyMarkList(marks))
    return true
end

function IPers.newCarryState()
    return { wet = {}, seen = {} }
end

-- One scan. items: Lua array of every item in the scanned inventories (bags included). Returns the
-- items to send with syncItemFields (in multiplayer): marked items not seen before, and dry items
-- that just got their markings back; and the marked wet items that left the scanned inventories but
-- still exist (put down, put in a container), as { item, dryType, marks }, for awayUpdate.
-- "Wet" and "dry" here and in awayUpdate stand for any item with a replaceType and the item it turns
-- into: dirty strips and rags count as wet, their clean versions as dry.
function IPers.carryScan(state, items)
    local present, toSync, left = {}, {}, {}
    for _, it in ipairs(items) do present[it] = true end

    -- Marked wet items gone since the last scan: dried (or destroyed) if they're nowhere, moved if
    -- they're somewhere else. A dried one left a new dry item in its container.
    local claimed = {}
    for wet, w in pairs(state.wet) do
        if not present[wet] then
            if wet:getContainer() == nil and wet:getWorldItem() == nil then
                for _, it in ipairs(items) do
                    if not state.seen[it] and not claimed[it] and it:getFullType() == w.dryType
                            and it:getContainer() == w.container and #IPers.getMarks(it) == 0 then
                        storeMarks(it, copyMarkList(w.marks))
                        claimed[it] = true
                        toSync[#toSync + 1] = it
                        break
                    end
                end
            else
                left[#left + 1] = { item = wet, dryType = w.dryType, marks = w.marks }
            end
        end
    end

    local wet, seen = {}, {}
    for _, it in ipairs(items) do
        local marks = IPers.getMarks(it)
        if #marks > 0 then
            if not state.seen[it] and not claimed[it] then toSync[#toSync + 1] = it end
            local dry = IPers.replaceType(it)
            if dry then wet[it] = { container = it:getContainer(), dryType = dry, marks = marks } end
        end
        seen[it] = true
    end
    state.wet, state.seen = wet, seen
    return toSync, left
end

-- Drying away from players ------------------------------------------------------------------------
-- A marked wet item that leaves the carried inventories but still exists gets an entry in a list
-- that Carry.lua keeps in global mod data, so it outlasts saves and unloaded areas. Carry.lua follows
-- the item itself while it can, and after a reload or an unload finds it again by item ID on the
-- square it was last seen on. Where the dry item lands (checked in build 26486631):
-- * on the floor, IsoWorldInventoryObject.swapItem puts it in the same world object and gives it
--   the wet item's ID;
-- * in a container (crate, bag, vehicle, dryer), it's a new item with a new ID in the same container.
--   A washer does the same with a dirty item (ClothingWasherLogic.update, build 27379912).
-- Drying and washing run only while the area is loaded and don't catch up on load, so the wet item
-- is always seen on its square first. Each scan records which dry-type items are at its spot ("known"), so
-- the dry item it becomes is the one that wasn't there a minute ago.
--
-- An entry: { id, dryType, marks, seen (world age in hours), known = { [awayKey(id)] = true },
-- x, y, z }. No x, y, z when the spot moves (a vehicle, a character, a corpse): only the live
-- object can follow it there.
IPers.AWAY_MAX_HOURS = 365 * 24 -- drop entries not seen for an in-game year

function IPers.awayKey(id)
    return tostring(id)
end

-- A plain array from a list that may have come out of saved mod data (keys are Kahlua doubles).
local function arrayOf(list)
    local out, i = {}, 1
    while type(list) == "table" and list[i] ~= nil do
        out[i] = list[i]
        i = i + 1
    end
    return out
end

function IPers.newAwayEntry(item, dryType, marks, now)
    return { id = item:getID(), dryType = dryType, marks = copyMarkList(marks), seen = now, known = {} }
end

local function dryIds(items, dryType)
    local ids = {}
    for _, it in ipairs(items or {}) do
        if it:getFullType() == dryType then ids[IPers.awayKey(it:getID())] = true end
    end
    return ids
end

-- One pass over the entries (the mod data table, changed in place). obs[key] is what Carry.lua saw
-- this minute for entries[key]:
--   nil: nothing (area not loaded, or a moving spot with no live object): only the age check;
--   { carried = true }: back in a carried inventory, where carryScan takes over;
--   { present = true, items, x, y, z }: the wet item still exists; items: everything at its spot;
--   { present = false, items }: the wet item is gone from its loaded spot; items: everything there.
-- A gone entry gives its markings to a dry item of its type that has none: the one with its ID (the
-- floor), else one that isn't known. Two that dry in one spot in the same minute may swap markings.
-- Returns the dry items that got markings.
function IPers.awayUpdate(entries, obs, now)
    local restored, claimed, drop, gone = {}, {}, {}, {}
    for key, e in pairs(entries) do
        local o = obs[key]
        if o == nil then
            if now - (tonumber(e.seen) or now) > IPers.AWAY_MAX_HOURS then drop[#drop + 1] = key end
        elseif o.carried then
            drop[#drop + 1] = key
        elseif o.present then
            e.seen, e.x, e.y, e.z = now, o.x, o.y, o.z
            e.known = dryIds(o.items, e.dryType)
        else
            gone[#gone + 1] = key
            drop[#drop + 1] = key
        end
    end
    table.sort(gone)

    local goneIds, done = {}, {}
    for _, key in ipairs(gone) do goneIds[IPers.awayKey(entries[key].id)] = true end
    local function restore(key, it)
        storeMarks(it, copyMarkList(arrayOf(entries[key].marks)))
        claimed[it], done[key] = true, true
        restored[#restored + 1] = it
    end
    -- The floor first: the dry item kept the wet one's ID.
    for _, key in ipairs(gone) do
        local e = entries[key]
        for _, it in ipairs(obs[key].items or {}) do
            if not claimed[it] and it:getID() == e.id and it:getFullType() == e.dryType then
                restore(key, it)
                break
            end
        end
    end
    for _, key in ipairs(gone) do
        if not done[key] then
            local e = entries[key]
            local known = type(e.known) == "table" and e.known or {}
            for _, it in ipairs(obs[key].items or {}) do
                local id = IPers.awayKey(it:getID())
                if not claimed[it] and it:getFullType() == e.dryType and not known[id] and not goneIds[id]
                        and #IPers.getMarks(it) == 0 then
                    restore(key, it)
                    break
                end
            end
        end
    end

    for _, key in ipairs(drop) do entries[key] = nil end
    return restored
end

-- Magazines -------------------------------------------------------------------------------------------
-- A magazine in a gun isn't an item: inserting deletes it, and ejecting makes a new one. Its name and
-- markings wait in the gun's mod data in between (see Magazines.lua).
IPers.MAGAZINE_KEY = "ItemPersonalization_Magazine"

-- An item's custom name and markings as a table that mod data can hold, or nil if it has neither.
function IPers.identityOf(item)
    local marks = IPers.getMarks(item)
    local name = item:isCustomName() and IPers.customName(item) or nil
    if not name and #marks == 0 then return nil end
    return { name = name, marks = copyMarkList(marks) }
end

-- Gives item what identityOf returned for another one. Returns true if it got anything.
function IPers.applyIdentity(item, identity)
    local changed = IPers.giveMarks(item, arrayOf(identity.marks))
    if identity.name and not item:isCustomName() and IPers.isRenamable(item) then
        IPers.setCustomName(item, identity.name)
        changed = true
    end
    return changed
end

-- Always overwrites: a plain magazine clears what an earlier one left.
function IPers.storeMagazine(gun, magazine)
    local identity = IPers.identityOf(magazine)
    if identity or gun:hasModData() then gun:getModData()[IPers.MAGAZINE_KEY] = identity end
end

function IPers.takeMagazine(gun)
    if not gun:hasModData() then return nil end
    local data = gun:getModData()
    local identity = data[IPers.MAGAZINE_KEY]
    data[IPers.MAGAZINE_KEY] = nil
    return type(identity) == "table" and identity or nil
end

-- Names -----------------------------------------------------------------------------------------------
-- Vanilla's write lock on literature (Literature.lockedBy): the journal's lock button sets it to the
-- writer's username, and writing a base:lockonwrite item (a blank ID card) sets it to a random
-- number, so no one can edit it again. Vanilla (ISUIWriteJournal) and Project Writing let only the
-- locker and admins edit the title; Rename and Restore Original Name follow the same rule.
function IPers.isLockedFor(item, character)
    if not item or not instanceof(item, "Literature") then return false end
    local by = item:getLockedBy()
    if by == nil or by == "" then return false end
    if isAdmin and isAdmin() then return false end
    return character == nil or by ~= character:getUsername()
end

-- The items to rename together with item: those among items (an array) of its type that show the same name, as the
-- inventory stacks them. Without the ones that character can't rename.
function IPers.stackOf(items, item, character)
    local stack = {}
    local fullType, name = item:getFullType(), item:getName()
    for _, other in ipairs(items) do
        if other:getFullType() == fullType and other:getName() == name and IPers.isRenamable(other)
            and not IPers.isLockedFor(other, character) then
            stack[#stack + 1] = other
        end
    end
    return stack
end

-- The item's script display name, or nil if it has none. With no DisplayName and no ItemName
-- translation, the game falls back to the full type ("Base.X"), which isn't a name to restore.
function IPers.originalName(item)
    local script = item and item:getScriptItem()
    if not script then return nil end
    local name = script:getDisplayName()
    if name == nil or name == "" or name == script:getFullName() then return nil end
    return name
end

-- Logging ---------------------------------------------------------------------------------------------
function IPers.log(msg)
    if isDebugEnabled() then print("[ItemPersonalization] " .. tostring(msg)) end
end
