-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    RP Item Manipulation: shared rules and data.

    Loaded on clients and the server. Everything that decides whether a rename or carving is allowed,
    how long it takes and what it costs lives here, so the server checks the same rules the client
    used to build the menu.

    Data: carvings are a list in the item's mod data, under DATA_KEY:
        { { kind = "image", text = "a stylized image of an orchid" },
          { kind = "text",  text = "Bitch Stick" },
          { kind = "scratched" } }
    The prefix ("Engraved with ", "Engraving: ") is added when the tooltip is drawn, so it follows the
    viewer's language. Mod data is saved with the item and travels with it between containers and
    players. Renames use vanilla's own name field (setName + setCustomName).

    Sync (Build 42 multiplayer): syncItemModData() only sends from the server, and a client's
    item:syncItemFields() is how vanilla's own Rename reaches the server (it carries name, custom name
    flag, condition and mod data). So:
      * Rename runs on the client and calls item:syncItemFields(), as vanilla's Rename does.
      * Carving runs in RPItemManipulationCarveAction:complete(), which the server runs in
        multiplayer (and the client in single player), then calls item:syncItemFields() to send the
        result to the owner.
]]

RPItemManipulation = RPItemManipulation or {}
local RPIM = RPItemManipulation

RPIM.DATA_KEY = "RPIM_Carvings"

RPIM.KIND_IMAGE = "image"
RPIM.KIND_TEXT = "text"
RPIM.KIND_SCRATCHED = "scratched"
-- Action kinds: carve an image, carve text, or scratch one out.
RPIM.ACTION_SCRATCH = "scratch"

-- Sandbox defaults, used when SandboxVars has no value (e.g. an old save before the mod was added).
RPIM.DEFAULTS = {
    EnableRename = true,
    EnableCarving = true,
    MaxCarvings = 3,
    MaxEngravingLength = 60,
    MaxNameLength = 32,
    CarvingXp = 5,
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

-- Which items take a carving ------------------------------------------------------------------------
-- "Hard goods": not food, clothing, paper, wearable bags, animals or body parts.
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
    -- Wearable bags (backpacks, purses) are fabric; toolboxes, crates and cases aren't wearable.
    if instanceof(item, "InventoryContainer") and item:canBeEquipped() then return false end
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
    return #RPIM.getCarvings(item) < RPIM.option("MaxCarvings")
end

-- Indexes of carvings that can still be scratched out.
function RPIM.scratchable(item)
    local out = {}
    for i, c in ipairs(RPIM.getCarvings(item)) do
        if c.kind ~= RPIM.KIND_SCRATCHED then out[#out + 1] = i end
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

-- Tooltip line for one carving.
function RPIM.formatCarving(c)
    if c.kind == RPIM.KIND_IMAGE then
        local t = tostring(c.text or "")
        if not endsSentence(t) then t = t .. "." end
        return getText("Tooltip_RPIM_EngravedWith", t)
    elseif c.kind == RPIM.KIND_TEXT then
        return getText("Tooltip_RPIM_Engraving", tostring(c.text or ""))
    end
    return getText("Tooltip_RPIM_ScratchedOut")
end

function RPIM.tooltipLines(item)
    local lines = {}
    for _, c in ipairs(RPIM.getCarvings(item)) do
        lines[#lines + 1] = { text = RPIM.formatCarving(c), scratched = c.kind == RPIM.KIND_SCRATCHED }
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

-- Changes (authoritative side) ----------------------------------------------------------------------
function RPIM.canCarve(item)
    return RPIM.option("EnableCarving") and RPIM.isCarvable(item) and RPIM.hasRoom(item)
end

function RPIM.canScratch(item, index)
    if not RPIM.option("EnableCarving") then return false end
    local c = RPIM.getCarvings(item)[index]
    return c ~= nil and c.kind ~= RPIM.KIND_SCRATCHED
end

-- Adds a carving. Returns true if it was added.
function RPIM.addCarving(item, kind, text)
    if kind ~= RPIM.KIND_IMAGE and kind ~= RPIM.KIND_TEXT then return false end
    if not RPIM.canCarve(item) then return false end
    text = RPIM.cleanText(text, RPIM.option("MaxEngravingLength"))
    if not text then return false end
    local list = RPIM.getCarvings(item)
    list[#list + 1] = { kind = kind, text = text }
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
