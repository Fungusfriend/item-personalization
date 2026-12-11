-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    RP Item Manipulation: shared rules and data.

    Loaded on clients and the server. Everything that decides whether a rename or a marking is
    allowed, how long it takes and what it costs lives here, so the server checks the same rules the
    client used to build the menu.

    Markings: etchings, embroideries and paintings share one list in the item's mod data, under
    DATA_KEY, and one limit (PersonalizationSlots):
        { { method = "etch",      kind = "image", text = "a stylized image of an orchid" },
          { method = "etch",      kind = "scratched" },
          { method = "embroider", kind = "text",  text = "Property of Bob" },
          { method = "paint",     kind = "text",  text = "KEEP OUT", color = { r = 0.63, g = 0.1, b = 0.1 } },
          { method = "paint",     kind = "paintedover", color = { r = 0.92, g = 0.92, b = 0.92 } } }
    Hard goods take etching, soft goods embroidery, items with both hard and soft parts (shoes, hard
    hats) both; anything that takes either can be painted.
    The prefix ("Etched with ", "Embroidery: ", "Painted: ", ...) is added when the tooltip is drawn,
    so it follows the viewer's language. Mod data is saved with the item and travels with it between
    containers and players. Renames use vanilla's own name field (setName + setCustomName).

    Sync (Build 42 multiplayer): syncItemModData() only sends from the server, and a client's
    item:syncItemFields() is how vanilla's own Rename reaches the server (it carries name, custom name
    flag, condition and mod data). So:
      * Rename runs on the client and calls item:syncItemFields(), as vanilla's Rename does.
      * Markings change in the complete() of RPItemManipulationEtchAction, ...EmbroiderAction and
        ...PaintAction. The server runs those in multiplayer (the client in single player), then calls
        item:syncItemFields() to send the result to the owner.
]]

RPItemManipulation = RPItemManipulation or {}
local RPIM = RPItemManipulation

RPIM.DATA_KEY = "RPIM_Marks"

RPIM.METHOD_ETCH = "etch"
RPIM.METHOD_EMBROIDER = "embroider"
RPIM.METHOD_PAINT = "paint"

RPIM.KIND_IMAGE = "image"
RPIM.KIND_TEXT = "text"
RPIM.KIND_SCRATCHED = "scratched"
RPIM.KIND_PAINTED_OVER = "paintedover"
-- Action kinds besides adding an image or text (the KIND_ values).
RPIM.ACTION_SCRATCH = "scratch"
RPIM.ACTION_UNPICK = "unpick"
RPIM.ACTION_PAINT_OVER = "paintover"
RPIM.ACTION_SCRUB = "scrub"

-- Sandbox defaults, used when SandboxVars has no value (e.g. an old save before the mod was added).
RPIM.DEFAULTS = {
    EnableRename = true,
    EnableEtching = true,
    EnableEmbroidery = true,
    EnablePainting = true,
    PersonalizationSlots = 3,
    PersonalizationLength = 60,
    MaxNameLength = 32,
    EtchingXp = 5,
    EmbroideryXp = 3,
    ConditionLossChance = 20,
}

function RPIM.option(name)
    local sv = SandboxVars and SandboxVars.RPItemManipulation
    local v = sv and sv[name]
    if v == nil then return RPIM.DEFAULTS[name] end
    return v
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

-- First item in the inventory (nested bags included) with one of the tags, in the tags' order,
-- that passes ok(item), never the item skip. nil if none.
local function findFirstByTags(inventory, names, skip, ok)
    local skipId = skip and skip:getID()
    for _, name in ipairs(names) do
        local tag = ItemTag and ItemTag[name]
        if tag then
            local found = inventory:getFirstTagEvalRecurse(tag, function(i)
                return i:getID() ~= skipId and (ok == nil or ok(i))
            end)
            if found then return found end
        end
    end
    return nil
end

local function notBroken(i) return not i:isBroken() end

-- Etching tools ---------------------------------------------------------------------------------------
RPIM.SHARP_TOOL_TAGS = {
    "SHARP_KNIFE", "AWL", "SCREWDRIVER",
    "CARPENTRY_CHISEL", "CRUDE_CHISEL", "MASONS_CHISEL", "METALWORKING_CHISEL",
}
RPIM.DULL_TOOL_TAGS = { "DULL_KNIFE" }

-- "sharp", "dull", or nil if the item can't etch (not a tool, or broken).
function RPIM.toolGrade(item)
    if not item or item:isBroken() then return nil end
    if hasAnyTag(item, RPIM.SHARP_TOOL_TAGS) then return "sharp" end
    if hasAnyTag(item, RPIM.DULL_TOOL_TAGS) then return "dull" end
    return nil
end

local function conditionRatio(item)
    local max = item:getConditionMax()
    if not max or max <= 0 then return 1 end
    return item:getCondition() / max
end

-- Best etching tool in the inventory (nested bags included), never the item being etched.
-- Sharp beats dull; then the one in better condition.
function RPIM.findTool(inventory, etchedItem)
    local skipId = etchedItem and etchedItem:getID()
    local found = inventory:getAllEvalRecurse(function(i)
        return i:getID() ~= skipId and RPIM.toolGrade(i) ~= nil
    end, ArrayList.new())
    local best, bestScore
    for i = 0, found:size() - 1 do
        local t = found:get(i)
        local score = (RPIM.toolGrade(t) == "sharp" and 10 or 0) + conditionRatio(t)
        if not best or score > bestScore then best, bestScore = t, score end
    end
    return best
end

-- Embroidery tools ------------------------------------------------------------------------------------
function RPIM.findNeedle(inventory)
    return findFirstByTags(inventory, { "SEWING_NEEDLE" }, nil, notBroken)
end

function RPIM.isNeedle(item)
    return item ~= nil and not item:isBroken() and hasAnyTag(item, { "SEWING_NEEDLE" })
end

-- Anything that can pick or cut stitches out. In order of preference: the first found is used.
RPIM.UNPICK_TOOL_TAGS = { "SEWING_NEEDLE", "SCISSORS", "RAZOR", "SHARP_KNIFE", "AWL" }

function RPIM.isUnpickTool(item)
    return item ~= nil and not item:isBroken() and hasAnyTag(item, RPIM.UNPICK_TOOL_TAGS)
end

-- Tool to unpick embroidery with, never the embroidered item itself, or nil.
function RPIM.findUnpickTool(inventory, item)
    return findFirstByTags(inventory, RPIM.UNPICK_TOOL_TAGS, item, notBroken)
end

function RPIM.isUsableThread(item)
    local tag = ItemTag and ItemTag.THREAD
    return item ~= nil and tag ~= nil and item:hasTag(tag) and item:getCurrentUses() > 0
end

-- A thread item with at least one use left, or nil. Each embroidery uses one.
function RPIM.findThread(inventory)
    return findFirstByTags(inventory, { "THREAD" }, nil, function(i) return i:getCurrentUses() > 0 end)
end

-- Paint -------------------------------------------------------------------------------------------------
-- style: "can" (needs a brush, or fingers), "spray" or "marker" (apply themselves).
-- Colors of the cans are vanilla's wall-paint colors (ISPaintCursor). Spray paint takes the item's
-- own color when it has one set (vanilla sets none in this build), else black. Markers never run out.
RPIM.PAINTS = {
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
RPIM.OTHER_PAINT_TAGS = { "PAINT" }
RPIM.BRUSH_TAGS = { "PAINTBRUSH" }

local function paintEntry(item)
    if not item then return nil end
    local e = RPIM.PAINTS[item:getFullType()]
    if e then return e end
    if hasAnyTag(item, RPIM.OTHER_PAINT_TAGS) then return { style = "can", r = 0.5, g = 0.5, b = 0.5 } end
    return nil
end

-- "can", "spray", "marker", or nil if the item isn't paint.
function RPIM.paintStyle(item)
    local e = paintEntry(item)
    return e and e.style
end

local function round2(v) return math.floor(v * 100 + 0.5) / 100 end

-- { r, g, b } the paint writes in, or nil if the item isn't paint.
function RPIM.paintColor(item)
    local e = paintEntry(item)
    if not e then return nil end
    local r, g, b = e.r, e.g, e.b
    if e.style ~= "can" or not RPIM.PAINTS[item:getFullType()] then
        -- Spray paint and other mods' paint: the item's own color wins when it has one.
        if item:isCustomColor() then r, g, b = item:getColorRed(), item:getColorGreen(), item:getColorBlue() end
    end
    return { r = round2(r), g = round2(g), b = round2(b) }
end

-- Markers don't run out; cans and spray paint lose one use per marking.
function RPIM.paintUsesUp(item)
    return RPIM.paintStyle(item) ~= "marker"
end

function RPIM.isUsablePaint(item)
    if not RPIM.paintStyle(item) then return false end
    return not RPIM.paintUsesUp(item) or item:getCurrentUses() > 0
end

-- Paint Over needs real paint, not a marker.
function RPIM.canCoverWith(item)
    return RPIM.isUsablePaint(item) and RPIM.paintStyle(item) ~= "marker"
end

-- Usable paints in the inventory (nested bags included), one per type and color, for the menu.
function RPIM.findPaints(inventory, skip)
    local skipId = skip and skip:getID()
    local all = inventory:getAllEvalRecurse(function(i)
        return i:getID() ~= skipId and RPIM.isUsablePaint(i)
    end, ArrayList.new())
    local out, seen = {}, {}
    for i = 0, all:size() - 1 do
        local p = all:get(i)
        local c = RPIM.paintColor(p)
        local key = p:getFullType() .. ":" .. c.r .. "," .. c.g .. "," .. c.b
        if not seen[key] then
            seen[key] = true
            out[#out + 1] = p
        end
    end
    return out
end

function RPIM.isBrush(item)
    return item ~= nil and not item:isBroken() and hasAnyTag(item, RPIM.BRUSH_TAGS)
end

function RPIM.findBrush(inventory, skip)
    return findFirstByTags(inventory, RPIM.BRUSH_TAGS, skip, notBroken)
end

-- How paint goes on: "brush", "fingers" (a can without a brush: slower, dirty hands), or "self"
-- (spray paint and markers).
function RPIM.paintMethod(paint, brush)
    if RPIM.paintStyle(paint) ~= "can" then return "self" end
    if RPIM.isBrush(brush) then return "brush" end
    return "fingers"
end

-- Scrubbing paint off ------------------------------------------------------------------------------------
RPIM.SCRUBBER_TAGS = { "CLEAN_STAINS" }
RPIM.SCRUB_WATER = 0.1 -- litres per scrub

function RPIM.isScrubber(item)
    return item ~= nil and not item:isBroken() and hasAnyTag(item, RPIM.SCRUBBER_TAGS)
end

function RPIM.findScrubber(inventory, skip)
    return findFirstByTags(inventory, RPIM.SCRUBBER_TAGS, skip, notBroken)
end

-- A fluid container holding enough clean or tainted water to scrub with.
function RPIM.isWaterSupply(item)
    if not item or not Fluid then return false end
    local fc = item:getFluidContainer()
    if not fc or fc:getAmount() < RPIM.SCRUB_WATER then return false end
    return fc:contains(Fluid.Water) or fc:contains(Fluid.TaintedWater)
end

function RPIM.findWater(inventory, skip)
    local skipId = skip and skip:getID()
    local all = inventory:getAllEvalRecurse(function(i)
        return i:getID() ~= skipId and RPIM.isWaterSupply(i)
    end, ArrayList.new())
    if all:size() == 0 then return nil end
    return all:get(0)
end

-- Which items take which marking ------------------------------------------------------------------
-- Clothing body locations (lower case, as tostring(item:getBodyLocation()) gives them).
-- Clothing without a vanilla FabricType has hard parts (shoes, hard hats, helmets, belts, armor), so
-- it takes etching as well as embroidery, except garments listed as soft only. Jewelry, watches and
-- glasses have no soft part: etching only.
RPIM.HARD_ONLY_LOCATIONS = {
    ["base:necklace"] = true, ["base:necklace_long"] = true, ["base:ears"] = true, ["base:eartop"] = true,
    ["base:nose"] = true, ["base:bellybutton"] = true, ["base:eyes"] = true,
    ["base:left_ringfinger"] = true, ["base:right_ringfinger"] = true,
    ["base:left_middlefinger"] = true, ["base:right_middlefinger"] = true,
    ["base:leftwrist"] = true, ["base:rightwrist"] = true,
}
RPIM.SOFT_ONLY_LOCATIONS = {
    ["base:underweartop"] = true, ["base:underwear"] = true, ["base:underwearbottom"] = true,
    ["base:underwearextra1"] = true, ["base:underwearextra2"] = true, ["base:socks"] = true,
    ["base:tshirt"] = true, ["base:shortsleeveshirt"] = true, ["base:shirt"] = true, ["base:tanktop"] = true,
    ["base:sweater"] = true, ["base:sweaterhat"] = true, ["base:jacket"] = true, ["base:jacket_bulky"] = true,
    ["base:jacket_down"] = true, ["base:jackethat"] = true, ["base:jackethat_bulky"] = true, ["base:dress"] = true, ["base:longdress"] = true, ["base:skirt"] = true,
    ["base:longskirt"] = true, ["base:pants"] = true, ["base:pants_skinny"] = true, ["base:pantsextra"] = true,
    ["base:shortpants"] = true, ["base:shortsshort"] = true, ["base:legs1"] = true, ["base:torso1legs1"] = true,
    ["base:fulltop"] = true, ["base:bathrobe"] = true, ["base:boilersuit"] = true, ["base:jacketsuit"] = true,
    ["base:jersey"] = true, ["base:neck"] = true, ["base:scarf"] = true,
    -- Skin textures (tattoo-like layers), not garments with hard parts.
    ["base:neck_texture"] = true, ["base:calf_left_texture"] = true, ["base:calf_right_texture"] = true,
    ["base:vesttexture"] = true,
}
-- Clothing-class items that aren't real garments (wounds, zombie damage, body parts, bandages).
RPIM.PSEUDO_CLOTHING_CATEGORIES = {
    ZedDmg = true, Wound = true, Bandage = true, MaleBody = true, Ears = true, Tail = true,
    Appearance = true,
}

local function bodyLocation(item)
    local loc = item.getBodyLocation and item:getBodyLocation()
    if loc == nil then return "" end
    return string.lower(tostring(loc))
end

local function hasFabric(item)
    local fabric = item:getFabricType()
    return fabric ~= nil and fabric ~= ""
end

-- Soft goods outside clothing: bags, plushies, sheets, ...
RPIM.SOFT_CATEGORIES = { Bag = true, Teddy = true }
RPIM.SOFT_TYPES = {
    ["Base.Sheet"] = true, ["Base.SheetRope"] = true, ["Base.BathTowel"] = true, ["Base.BathTowelWet"] = true,
    ["Base.Pillow"] = true, ["Base.Pillow_Crafted"] = true, ["Base.Pillow_Happyface"] = true,
    ["Base.Pillow_Heart"] = true, ["Base.Pillow_Star"] = true, ["Base.Doll"] = true,
    -- Plush toys (their display categories are animal names that also hold keyrings and specimens).
    ["Base.Spiffo"] = true, ["Base.SpiffoBig"] = true, ["Base.BorisBadger"] = true,
    ["Base.FluffyfootBunny"] = true, ["Base.FreddyFox"] = true, ["Base.FurbertSquirrel"] = true,
    ["Base.JacquesBeaver"] = true, ["Base.MoleyMole"] = true, ["Base.PancakeHedgehog"] = true,
    ["Base.PanchoDog"] = true, ["Base.Plushabug"] = true, ["Base.TrashGoblin"] = true,
}
-- Lua patterns on the full type, for families of items: sleeping bags (packed and unpacked) and curtains.
RPIM.SOFT_TYPE_PATTERNS = { "^Base%.SleepingBag_", "^Base%.Mov_.*Curtain$" }

local function isClothing(item)
    return instanceof(item, "Clothing")
end

local function isPseudoClothing(item)
    return RPIM.PSEUDO_CLOTHING_CATEGORIES[item:getDisplayCategory() or ""] == true
end

-- Soft goods that aren't clothing.
local function isSoftGood(item)
    if hasFabric(item) then return true end
    if instanceof(item, "InventoryContainer") and item:canBeEquipped() then return true end
    if RPIM.SOFT_CATEGORIES[item:getDisplayCategory() or ""] then return true end
    local fullType = item:getFullType()
    if RPIM.SOFT_TYPES[fullType] then return true end
    for _, pattern in ipairs(RPIM.SOFT_TYPE_PATTERNS) do
        if fullType:match(pattern) then return true end
    end
    return false
end

function RPIM.isEmbroiderable(item)
    if not item then return false end
    if isClothing(item) then
        if isPseudoClothing(item) then return false end
        return hasFabric(item) or not RPIM.HARD_ONLY_LOCATIONS[bodyLocation(item)]
    end
    return isSoftGood(item)
end

-- "Hard goods": not food, soft goods, paper, animals or body parts.
RPIM.EXCLUDED_CLASSES = { "Food", "Literature", "MapItem", "AnimalInventoryItem" }
RPIM.EXCLUDED_CATEGORIES = {
    Food = true, Clothing = true, Literature = true, SkillBook = true, Cartography = true,
    Bag = true, Bandage = true, Wound = true, Ammo = true, Hidden = true,
    AnimalPart = true, AnimalPartWeapon = true, Animal = true, Corpse = true, MaleBody = true,
    ZedDmg = true, Bug = true, Ears = true, Tail = true, Eye = true,
}

function RPIM.isEtchable(item)
    if not item then return false end
    if isClothing(item) then
        if isPseudoClothing(item) or hasFabric(item) then return false end
        return not RPIM.SOFT_ONLY_LOCATIONS[bodyLocation(item)]
    end
    for _, cls in ipairs(RPIM.EXCLUDED_CLASSES) do
        if instanceof(item, cls) then return false end
    end
    if RPIM.EXCLUDED_CATEGORIES[item:getDisplayCategory() or ""] then return false end
    -- Soft goods take embroidery instead. Toolboxes, crates and cases aren't wearable, so they stay.
    return not isSoftGood(item)
end

function RPIM.isPaintable(item)
    return RPIM.isEtchable(item) or RPIM.isEmbroiderable(item)
end

-- Worn clothing can't be marked: vanilla's own patch action skips its item sync for worn clothing,
-- so that's not a path this mod relies on.
function RPIM.isWorn(character, item)
    return character ~= nil and item ~= nil and character:isEquippedClothing(item)
end

-- Marking data ------------------------------------------------------------------------------------------
-- Read-only view; returns an empty table for items without markings and never creates mod data
-- (the tooltip calls this for every hovered item).
function RPIM.getMarks(item)
    if not item or not item:hasModData() then return {} end
    local list = item:getModData()[RPIM.DATA_KEY]
    if type(list) ~= "table" then return {} end
    -- Copy into a plain array: after a load, keys are Kahlua doubles and # may not be reliable.
    local out = {}
    local i = 1
    while list[i] ~= nil do
        out[i] = list[i]
        i = i + 1
    end
    return out
end

local function storeMarks(item, list)
    item:getModData()[RPIM.DATA_KEY] = list
end

function RPIM.hasRoom(item)
    return #RPIM.getMarks(item) < RPIM.option("PersonalizationSlots")
end

function RPIM.methodOf(c)
    return c.method or RPIM.METHOD_ETCH
end

-- Identifies a marking for an action queued from a menu: removing a marking shifts the ones below it
-- up, so actions check the marking at their index still matches, and look for it otherwise.
function RPIM.markKey(c)
    return RPIM.methodOf(c) .. "|" .. tostring(c.kind or "") .. "|" .. tostring(c.text or "")
end

-- What each removal works on.
local PREDICATES = {
    [RPIM.ACTION_SCRATCH] = function(c)
        local m = RPIM.methodOf(c)
        return (m == RPIM.METHOD_ETCH or m == RPIM.METHOD_PAINT) and c.kind ~= RPIM.KIND_SCRATCHED
    end,
    [RPIM.ACTION_UNPICK] = function(c) return RPIM.methodOf(c) == RPIM.METHOD_EMBROIDER end,
    [RPIM.ACTION_PAINT_OVER] = function(c)
        return RPIM.methodOf(c) == RPIM.METHOD_PAINT and (c.kind == RPIM.KIND_IMAGE or c.kind == RPIM.KIND_TEXT)
    end,
    [RPIM.ACTION_SCRUB] = function(c)
        return RPIM.methodOf(c) == RPIM.METHOD_PAINT and c.kind ~= RPIM.KIND_SCRATCHED
    end,
}

-- Indexes of the markings an action (ACTION_SCRATCH, _UNPICK, _PAINT_OVER, _SCRUB) can work on.
-- Scratching out needs an item that can be etched.
function RPIM.targets(item, action)
    local pred = PREDICATES[action]
    if not pred then return {} end
    if action == RPIM.ACTION_SCRATCH and not RPIM.isEtchable(item) then return {} end
    local out = {}
    for i, c in ipairs(RPIM.getMarks(item)) do
        if pred(c) then out[#out + 1] = i end
    end
    return out
end

-- Index of the marking an action works on: index itself if it fits and its key is expectKey (or
-- expectKey is empty), else the first fitting marking with that key. nil if none.
function RPIM.findMarkIndex(item, action, index, expectKey)
    local pred = PREDICATES[action]
    if not pred then return nil end
    if action == RPIM.ACTION_SCRATCH and not RPIM.isEtchable(item) then return nil end
    local list = RPIM.getMarks(item)
    local function matches(i)
        local c = list[i]
        return c ~= nil and pred(c) and (expectKey == nil or expectKey == "" or RPIM.markKey(c) == expectKey)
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
function RPIM.cleanText(text, maxLen)
    if type(text) ~= "string" then return nil end
    text = trim(text:gsub("[\r\n\t]", " "):gsub("%s%s+", " "))
    if maxLen and #text > maxLen then text = trim(text:sub(1, maxLen)) end
    if text == "" then return nil end
    return text
end

local function endsSentence(s)
    return s:match("[%.!%?]$") ~= nil
end

local IMAGE_KEYS = {
    [RPIM.METHOD_ETCH] = "Tooltip_RPIM_EtchedWith",
    [RPIM.METHOD_EMBROIDER] = "Tooltip_RPIM_EmbroideredWith",
    [RPIM.METHOD_PAINT] = "Tooltip_RPIM_PaintedWith",
}
local TEXT_KEYS = {
    [RPIM.METHOD_ETCH] = "Tooltip_RPIM_Etching",
    [RPIM.METHOD_EMBROIDER] = "Tooltip_RPIM_Embroidery",
    [RPIM.METHOD_PAINT] = "Tooltip_RPIM_Painted",
}

-- Tooltip line for one marking.
function RPIM.formatMark(c)
    local m = RPIM.methodOf(c)
    if c.kind == RPIM.KIND_IMAGE then
        local t = tostring(c.text or "")
        if not endsSentence(t) then t = t .. "." end
        return getText(IMAGE_KEYS[m] or IMAGE_KEYS[RPIM.METHOD_ETCH], t)
    elseif c.kind == RPIM.KIND_TEXT then
        return getText(TEXT_KEYS[m] or TEXT_KEYS[RPIM.METHOD_ETCH], tostring(c.text or ""))
    elseif c.kind == RPIM.KIND_PAINTED_OVER then
        return getText("Tooltip_RPIM_PaintedOver")
    end
    if m == RPIM.METHOD_PAINT then return getText("Tooltip_RPIM_ScratchedOutPainting") end
    return getText("Tooltip_RPIM_ScratchedOut")
end

-- Paint too dark to read on the dark tooltip (black paint, spray paint and marker) gets a grey band
-- behind its line. Brightness is the strongest channel, so saturated dark red still counts as readable.
RPIM.DARK_PAINT_LIMIT = 0.35
RPIM.BACKDROP = { r = 0.6, g = 0.6, b = 0.6, a = 0.9 }

function RPIM.needsBackdrop(color)
    if type(color) ~= "table" then return false end
    return math.max(color.r or 0, color.g or 0, color.b or 0) < RPIM.DARK_PAINT_LIMIT
end

-- One entry per marking: text, and style ("etched", "embroidered", "painted", "scratched"); painted
-- lines (painted over too) carry the paint's color, and backdrop = true when it's too dark to read.
function RPIM.tooltipLines(item)
    local lines = {}
    for _, c in ipairs(RPIM.getMarks(item)) do
        local m = RPIM.methodOf(c)
        local style = "etched"
        if c.kind == RPIM.KIND_SCRATCHED then
            style = "scratched"
        elseif m == RPIM.METHOD_EMBROIDER then
            style = "embroidered"
        elseif m == RPIM.METHOD_PAINT then
            style = "painted"
        end
        local color = style == "painted" and type(c.color) == "table" and c.color or nil
        lines[#lines + 1] = { text = RPIM.formatMark(c), style = style, color = color,
                              backdrop = RPIM.needsBackdrop(color) }
    end
    return lines
end

-- Cost ------------------------------------------------------------------------------------------------
-- Percent chance (0-100) that the etched item, and separately the tool, loses 1 condition.
-- Each Carving and Maintenance level takes 5% of the base off (levels 10 + 10 = no loss);
-- a dull tool doubles it.
function RPIM.conditionLossChance(carvingLevel, maintenanceLevel, dull)
    local chance = RPIM.option("ConditionLossChance")
    chance = chance * math.max(0, 1 - 0.05 * ((carvingLevel or 0) + (maintenanceLevel or 0)))
    if dull then chance = chance * 2 end
    return math.max(0, math.min(100, chance))
end

-- Etching length in ticks. Longer text takes longer; each Carving level is 4% faster; a dull tool
-- takes half again as long.
function RPIM.duration(kind, textLength, carvingLevel, dull)
    local t
    if kind == RPIM.ACTION_SCRATCH then
        t = 100
    else
        t = 120 + 5 * (textLength or 0)
    end
    t = t * (1 - 0.04 * (carvingLevel or 0))
    if dull then t = t * 1.5 end
    return math.floor(t)
end

-- Embroidery length in ticks: 150 + 5 per character (vanilla's patch is 150), unpicking 80. Each
-- Tailoring level is 4% faster (vanilla's patch takes 6 ticks off per level, about the same).
function RPIM.embroideryDuration(kind, textLength, tailoringLevel)
    local t
    if kind == RPIM.ACTION_UNPICK then
        t = 80
    else
        t = 150 + 5 * (textLength or 0)
    end
    return math.floor(t * (1 - 0.04 * (tailoringLevel or 0)))
end

-- Painting length in ticks: 100 + 4 per character, painting over 80, scrubbing 150. Fingers
-- (method "fingers") take twice as long; spray paint (style "spray") a quarter less. No skill applies.
function RPIM.paintDuration(kind, textLength, method, style)
    if kind == RPIM.ACTION_SCRUB then return 150 end
    local t
    if kind == RPIM.ACTION_PAINT_OVER then
        t = 80
    else
        t = 100 + 4 * (textLength or 0)
    end
    if method == "fingers" then t = t * 2 end
    if style == "spray" then t = t * 0.75 end
    return math.floor(t)
end

-- Changes (authoritative side) ----------------------------------------------------------------------
function RPIM.canEtch(item)
    return RPIM.option("EnableEtching") and RPIM.isEtchable(item) and RPIM.hasRoom(item)
end

function RPIM.canEmbroider(item)
    return RPIM.option("EnableEmbroidery") and RPIM.isEmbroiderable(item) and RPIM.hasRoom(item)
end

function RPIM.canPaint(item)
    return RPIM.option("EnablePainting") and RPIM.isPaintable(item) and RPIM.hasRoom(item)
end

local ACTION_OPTION = {
    [RPIM.ACTION_SCRATCH] = "EnableEtching",
    [RPIM.ACTION_UNPICK] = "EnableEmbroidery",
    [RPIM.ACTION_PAINT_OVER] = "EnablePainting",
    [RPIM.ACTION_SCRUB] = "EnablePainting",
}

-- Index the removal action would work on, or nil if it can't (sandbox off, no matching marking).
function RPIM.canRemove(item, action, index, expectKey)
    local opt = ACTION_OPTION[action]
    if not opt or not RPIM.option(opt) then return nil end
    return RPIM.findMarkIndex(item, action, index, expectKey)
end

local function addMark(item, method, kind, text, color)
    if kind ~= RPIM.KIND_IMAGE and kind ~= RPIM.KIND_TEXT then return false end
    text = RPIM.cleanText(text, RPIM.option("PersonalizationLength"))
    if not text then return false end
    local list = RPIM.getMarks(item)
    list[#list + 1] = { method = method, kind = kind, text = text, color = color }
    storeMarks(item, list)
    return true
end

-- Each returns true if the marking was added.
function RPIM.addEtching(item, kind, text)
    if not RPIM.canEtch(item) then return false end
    return addMark(item, RPIM.METHOD_ETCH, kind, text)
end

function RPIM.addEmbroidery(item, kind, text)
    if not RPIM.canEmbroider(item) then return false end
    return addMark(item, RPIM.METHOD_EMBROIDER, kind, text)
end

function RPIM.addPainting(item, kind, text, color)
    if not RPIM.canPaint(item) or type(color) ~= "table" then return false end
    return addMark(item, RPIM.METHOD_PAINT, kind, text, { r = color.r, g = color.g, b = color.b })
end

-- Replaces an etching or painting with a scratched-out mark. It still takes a slot.
function RPIM.scratchOut(item, index, expectKey)
    index = RPIM.canRemove(item, RPIM.ACTION_SCRATCH, index, expectKey)
    if not index then return false end
    local list = RPIM.getMarks(item)
    list[index] = { method = RPIM.methodOf(list[index]), kind = RPIM.KIND_SCRATCHED }
    storeMarks(item, list)
    return true
end

-- Pulls an embroidery's thread out: the entry is removed and its slot freed.
function RPIM.unpick(item, index, expectKey)
    index = RPIM.canRemove(item, RPIM.ACTION_UNPICK, index, expectKey)
    if not index then return false end
    local list = RPIM.getMarks(item)
    table.remove(list, index)
    storeMarks(item, list)
    return true
end

-- Covers a painting with paint of the given color. It still takes a slot.
function RPIM.paintOver(item, index, expectKey, color)
    if type(color) ~= "table" then return false end
    index = RPIM.canRemove(item, RPIM.ACTION_PAINT_OVER, index, expectKey)
    if not index then return false end
    local list = RPIM.getMarks(item)
    list[index] = { method = RPIM.METHOD_PAINT, kind = RPIM.KIND_PAINTED_OVER,
                    color = { r = color.r, g = color.g, b = color.b } }
    storeMarks(item, list)
    return true
end

-- Washes a painting (or painted-over patch) off: the entry is removed and its slot freed.
function RPIM.scrubOff(item, index, expectKey)
    index = RPIM.canRemove(item, RPIM.ACTION_SCRUB, index, expectKey)
    if not index then return false end
    local list = RPIM.getMarks(item)
    table.remove(list, index)
    storeMarks(item, list)
    return true
end

-- Takes 1 condition off an item that has condition. Returns true if it did.
function RPIM.wear(item)
    if item:getConditionMax() > 0 and item:getCondition() > 0 then
        item:setCondition(item:getCondition() - 1)
        return true
    end
    return false
end

-- Logging ---------------------------------------------------------------------------------------------
function RPIM.log(msg)
    if isDebugEnabled() then print("[RPItemManipulation] " .. tostring(msg)) end
end
