-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    RP Item Manipulation: shared rules and data.

    Loaded on clients and the server. Everything that decides whether a rename or carving is allowed,
    how long it takes and what it costs lives here, so the server checks the same rules the client
    used to build the menu.

    Data: carvings and embroideries ("marks") share one list in the item's mod data, under DATA_KEY:
        { { kind = "image", text = "a stylized image of an orchid" },
          { kind = "text",  text = "Bitch Stick" },
          { kind = "scratched" },
          { method = "embroider", kind = "text", text = "Property of Bob" } }
    An entry without a method is a carving (the format before embroidery existed). An item takes
    either carvings (hard goods) or embroidery (clothing and soft goods), never both, so the limit
    (PersonalizationSlots) counts whichever it has.
    The prefix ("Engraved with ", "Engraving: ", "Embroidered with ", "Embroidery: ") is added when
    the tooltip is drawn, so it follows the viewer's language. Mod data is saved with the item and travels with it between containers and
    players. Renames use vanilla's own name field (setName + setCustomName).

    Sync (Build 42 multiplayer): syncItemModData() only sends from the server, and a client's
    item:syncItemFields() is how vanilla's own Rename reaches the server (it carries name, custom name
    flag, condition and mod data). So:
      * Rename runs on the client and calls item:syncItemFields(), as vanilla's Rename does.
      * Carving runs in RPItemManipulationCarveAction:complete(), and embroidery in
        RPItemManipulationEmbroiderAction:complete(). The server runs those in multiplayer (the
        client in single player), then calls item:syncItemFields() to send the result to the owner.
]]

RPItemManipulation = RPItemManipulation or {}
local RPIM = RPItemManipulation

RPIM.DATA_KEY = "RPIM_Carvings"

RPIM.KIND_IMAGE = "image"
RPIM.KIND_TEXT = "text"
RPIM.KIND_SCRATCHED = "scratched"
-- Action kinds: add an image or text (the KIND_ values), scratch out a carving, unpick an embroidery.
RPIM.ACTION_SCRATCH = "scratch"
RPIM.ACTION_UNPICK = "unpick"

RPIM.METHOD_CARVE = "carve"
RPIM.METHOD_EMBROIDER = "embroider"

-- Sandbox defaults, used when SandboxVars has no value (e.g. an old save before the mod was added).
RPIM.DEFAULTS = {
    EnableRename = true,
    EnableCarving = true,
    EnableEmbroidery = true,
    PersonalizationSlots = 3,
    PersonalizationLength = 60,
    MaxNameLength = 32,
    CarvingXp = 5,
    EmbroideryXp = 3,
    ConditionLossChance = 20,
}

function RPIM.option(name)
    local sv = SandboxVars and SandboxVars.RPItemManipulation
    local v = sv and sv[name]
    if v == nil then return RPIM.DEFAULTS[name] end
    return v
end

-- Tools ---------------------------------------------------------------------------------------------
-- ItemTag constant names (Build 42). Looked up by name so a tag removed in a game update is skipped
-- instead of erroring.
RPIM.SHARP_TOOL_TAGS = {
    "SHARP_KNIFE", "AWL", "SCREWDRIVER",
    "CARPENTRY_CHISEL", "CRUDE_CHISEL", "MASONS_CHISEL", "METALWORKING_CHISEL",
}
RPIM.DULL_TOOL_TAGS = { "DULL_KNIFE" }

local function hasAnyTag(item, names)
    if not ItemTag then return false end
    for _, n in ipairs(names) do
        local tag = ItemTag[n]
        if tag and item:hasTag(tag) then return true end
    end
    return false
end

-- "sharp", "dull", or nil if the item can't carve (not a tool, or broken).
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

-- Best carving tool in the inventory (nested bags included), never the item being carved.
-- Sharp beats dull; then the one in better condition.
function RPIM.findTool(inventory, carvedItem)
    local skipId = carvedItem and carvedItem:getID()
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

-- Best sewing needle in the inventory (nested bags included), or nil.
function RPIM.findNeedle(inventory)
    local tag = ItemTag and ItemTag.SEWING_NEEDLE
    if not tag then return nil end
    return inventory:getFirstTagEvalRecurse(tag, function(i) return not i:isBroken() end)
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
    local skipId = item and item:getID()
    for _, name in ipairs(RPIM.UNPICK_TOOL_TAGS) do
        local tag = ItemTag and ItemTag[name]
        if tag then
            local found = inventory:getFirstTagEvalRecurse(tag, function(i)
                return i:getID() ~= skipId and not i:isBroken()
            end)
            if found then return found end
        end
    end
    return nil
end

function RPIM.isUsableThread(item)
    local tag = ItemTag and ItemTag.THREAD
    return item ~= nil and tag ~= nil and item:hasTag(tag) and item:getCurrentUses() > 0
end

-- A thread item with at least one use left, or nil. Each embroidery uses one.
function RPIM.findThread(inventory)
    local tag = ItemTag and ItemTag.THREAD
    if not tag then return nil end
    return inventory:getFirstTagEvalRecurse(tag, function(i) return i:getCurrentUses() > 0 end)
end

-- Which items take embroidery -----------------------------------------------------------------------
-- Every clothing item (even hard hats have a fabric strap), anything with a vanilla FabricType (the
-- same test vanilla uses for patching: rags, aprons, ...), bags, and the soft goods below.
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

function RPIM.isEmbroiderable(item)
    if not item then return false end
    if instanceof(item, "Clothing") then return true end
    local fabric = item:getFabricType()
    if fabric and fabric ~= "" then return true end
    if instanceof(item, "InventoryContainer") and item:canBeEquipped() then return true end
    if RPIM.SOFT_CATEGORIES[item:getDisplayCategory() or ""] then return true end
    local fullType = item:getFullType()
    if RPIM.SOFT_TYPES[fullType] then return true end
    for _, pattern in ipairs(RPIM.SOFT_TYPE_PATTERNS) do
        if fullType:match(pattern) then return true end
    end
    return false
end

-- Which items take a carving ------------------------------------------------------------------------
-- "Hard goods": not food, clothing or other soft goods, paper, animals or body parts.
RPIM.EXCLUDED_CLASSES = { "Food", "Clothing", "Literature", "MapItem", "AnimalInventoryItem" }
RPIM.EXCLUDED_CATEGORIES = {
    Food = true, Clothing = true, Literature = true, SkillBook = true, Cartography = true,
    Bag = true, Bandage = true, Wound = true, Ammo = true, Hidden = true,
    AnimalPart = true, AnimalPartWeapon = true, Animal = true, Corpse = true, MaleBody = true,
    ZedDmg = true, Bug = true, Ears = true, Tail = true, Eye = true,
}

function RPIM.isCarvable(item)
    if not item then return false end
    for _, cls in ipairs(RPIM.EXCLUDED_CLASSES) do
        if instanceof(item, cls) then return false end
    end
    if RPIM.EXCLUDED_CATEGORIES[item:getDisplayCategory() or ""] then return false end
    -- Soft goods take embroidery instead (wearable bags, rags, plushies, ...). Toolboxes, crates and
    -- cases aren't wearable, so they stay carvable.
    if RPIM.isEmbroiderable(item) then return false end
    return true
end

-- Carvings data --------------------------------------------------------------------------------------
-- Read-only view; returns an empty table for items without carvings and never creates mod data
-- (the tooltip calls this for every hovered item).
function RPIM.getCarvings(item)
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

local function storeCarvings(item, list)
    item:getModData()[RPIM.DATA_KEY] = list
end

function RPIM.hasRoom(item)
    return #RPIM.getCarvings(item) < RPIM.option("PersonalizationSlots")
end

-- How a mark was made. Entries from before embroidery existed have no method: they are carvings.
function RPIM.methodOf(c)
    return c.method or RPIM.METHOD_CARVE
end

-- Indexes of carvings that can still be scratched out.
function RPIM.scratchable(item)
    local out = {}
    for i, c in ipairs(RPIM.getCarvings(item)) do
        if RPIM.methodOf(c) == RPIM.METHOD_CARVE and c.kind ~= RPIM.KIND_SCRATCHED then out[#out + 1] = i end
    end
    return out
end

-- Indexes of embroideries that can be unpicked.
function RPIM.unpickable(item)
    local out = {}
    for i, c in ipairs(RPIM.getCarvings(item)) do
        if RPIM.methodOf(c) == RPIM.METHOD_EMBROIDER then out[#out + 1] = i end
    end
    return out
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

-- Tooltip line for one carving or embroidery.
function RPIM.formatCarving(c)
    local embroidered = RPIM.methodOf(c) == RPIM.METHOD_EMBROIDER
    if c.kind == RPIM.KIND_IMAGE then
        local t = tostring(c.text or "")
        if not endsSentence(t) then t = t .. "." end
        return getText(embroidered and "Tooltip_RPIM_EmbroideredWith" or "Tooltip_RPIM_EngravedWith", t)
    elseif c.kind == RPIM.KIND_TEXT then
        return getText(embroidered and "Tooltip_RPIM_Embroidery" or "Tooltip_RPIM_Engraving", tostring(c.text or ""))
    end
    return getText("Tooltip_RPIM_ScratchedOut")
end

function RPIM.tooltipLines(item)
    local lines = {}
    for _, c in ipairs(RPIM.getCarvings(item)) do
        lines[#lines + 1] = { text = RPIM.formatCarving(c), scratched = c.kind == RPIM.KIND_SCRATCHED,
                              embroidered = RPIM.methodOf(c) == RPIM.METHOD_EMBROIDER }
    end
    return lines
end

-- Cost ------------------------------------------------------------------------------------------------
-- Percent chance (0-100) that the carved item, and separately the tool, loses 1 condition.
-- Each Carving and Maintenance level takes 5% of the base off (levels 10 + 10 = no loss);
-- a dull tool doubles it.
function RPIM.conditionLossChance(carvingLevel, maintenanceLevel, dull)
    local chance = RPIM.option("ConditionLossChance")
    chance = chance * math.max(0, 1 - 0.05 * ((carvingLevel or 0) + (maintenanceLevel or 0)))
    if dull then chance = chance * 2 end
    return math.max(0, math.min(100, chance))
end

-- Action length in ticks. Longer text takes longer; each Carving level is 4% faster; a dull tool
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

-- Changes (authoritative side) ----------------------------------------------------------------------
function RPIM.canCarve(item)
    return RPIM.option("EnableCarving") and RPIM.isCarvable(item) and RPIM.hasRoom(item)
end

function RPIM.canScratch(item, index)
    if not RPIM.option("EnableCarving") then return false end
    local c = RPIM.getCarvings(item)[index]
    return c ~= nil and RPIM.methodOf(c) == RPIM.METHOD_CARVE and c.kind ~= RPIM.KIND_SCRATCHED
end

function RPIM.canEmbroider(item)
    return RPIM.option("EnableEmbroidery") and RPIM.isEmbroiderable(item) and RPIM.hasRoom(item)
end

function RPIM.canUnpick(item, index)
    if not RPIM.option("EnableEmbroidery") then return false end
    local c = RPIM.getCarvings(item)[index]
    return c ~= nil and RPIM.methodOf(c) == RPIM.METHOD_EMBROIDER
end

local function addMark(item, method, kind, text)
    if kind ~= RPIM.KIND_IMAGE and kind ~= RPIM.KIND_TEXT then return false end
    text = RPIM.cleanText(text, RPIM.option("PersonalizationLength"))
    if not text then return false end
    local list = RPIM.getCarvings(item)
    -- Carvings keep the original entry format (no method field).
    list[#list + 1] = { method = method ~= RPIM.METHOD_CARVE and method or nil, kind = kind, text = text }
    storeCarvings(item, list)
    return true
end

-- Adds a carving. Returns true if it was added.
function RPIM.addCarving(item, kind, text)
    if not RPIM.canCarve(item) then return false end
    return addMark(item, RPIM.METHOD_CARVE, kind, text)
end

-- Adds an embroidery. Returns true if it was added.
function RPIM.addEmbroidery(item, kind, text)
    if not RPIM.canEmbroider(item) then return false end
    return addMark(item, RPIM.METHOD_EMBROIDER, kind, text)
end

-- Index of the embroidery to unpick: index itself if its text is expectText (or expectText is
-- empty), else the first embroidery with that text. Unpicking shifts later entries up, so a second
-- unpick queued from an older menu would otherwise hit the wrong line. nil if none matches.
function RPIM.findUnpickIndex(item, index, expectText)
    local list = RPIM.getCarvings(item)
    local function matches(i)
        local c = list[i]
        return c ~= nil and RPIM.methodOf(c) == RPIM.METHOD_EMBROIDER
            and (expectText == nil or expectText == "" or c.text == expectText)
    end
    if matches(index) then return index end
    if expectText == nil or expectText == "" then return nil end
    for i = 1, #list do
        if matches(i) then return i end
    end
    return nil
end

-- Pulls an embroidery's thread out: the entry is removed and its slot freed. Returns true if removed.
function RPIM.unpick(item, index, expectText)
    if not RPIM.option("EnableEmbroidery") then return false end
    index = RPIM.findUnpickIndex(item, index, expectText)
    if not index then return false end
    local list = RPIM.getCarvings(item)
    table.remove(list, index)
    storeCarvings(item, list)
    return true
end

-- Replaces a carving with a scratched-out mark. It still takes a slot. Returns true if changed.
function RPIM.scratchOut(item, index)
    if not RPIM.canScratch(item, index) then return false end
    local list = RPIM.getCarvings(item)
    list[index] = { kind = RPIM.KIND_SCRATCHED }
    storeCarvings(item, list)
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
