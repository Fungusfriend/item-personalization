-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: which parts an item has, and where on it a marking can go.

    A player picks the part to mark, and the material if the part has several that fit. An item is asked about its parts
    (IPers.partsOf), and each part is asked what it takes as an item of its own type (Materials.lua). So a spear with a
    metal knife can be weld-marked on the knife, and etched there or on the stick.

    The game has no list of an item's parts, so the vanilla ones are here: what the item breaks into, is taken apart into,
    or is made from (OnBreak.lua and the recipes, build 27379912). Small things such as nails, tape, and the strips a head
    is tied on with are left out. Those of items from other mods are worked out (DetectedParts.lua), or stated (setParts).

    A part's name is its path, as in Parts.lua: "handle:Base.LongStick", or "head:Base.HuntingKnife/handle:Base.SmallHandle".
]]

local IPers = ItemPersonalization

IPers.ROLE_HEAD = "head"
IPers.ROLE_HANDLE = "handle"
-- Halves that look the same and come apart.
IPers.ROLE_LEFT = "left"
IPers.ROLE_RIGHT = "right"

local SIDES = { [IPers.ROLE_LEFT] = true, [IPers.ROLE_RIGHT] = true }
function IPers.isSide(role) return SIDES[role] == true end

-- { [full type] = list of { role, type } }. A part without a role ("") is only known by its type.
IPers.ITEM_PARTS = {}
local function list(fullType, ...)
    local parts = {}
    for i, part in ipairs({ ... }) do parts[i] = { role = part[1], type = "Base." .. part[2] } end
    IPers.ITEM_PARTS["Base." .. fullType] = parts
end

-- Item, head, and handle: the whole handle, though many come back as a broken one.
for line in ([[
    AxeStone SharpedStone TreeBranch2
    HammerStone Stone2 TreeBranch2
    Hatchet_Bone HatchetHead_Bone TreeBranch2
    JawboneBovide_Axe JawboneBovide TreeBranch2
    JawboneBovide_Club JawboneBovide Handle
    JawboneBovide_Morningstar JawboneBovide LongHandle
    Axe FireAxeHead LongHandle
    Axe_Old OldAxeHead LongHandle
    WoodAxe WoodAxeHead LongHandle
    WoodAxeForged WoodAxeHead LongHandle
    StoneAxeLarge StoneAxeHead LongHandle
    HandAxe HandAxeHead Handle
    HandAxeForged HandAxeHead Handle
    HandAxe_Old OldAxeHead Handle
    PickAxe PickAxeHead LongHandle
    PickAxeForged PickAxeHead LongHandle
    BallPeenHammer BallPeenHammerHead Handle
    BallPeenHammerForged BallPeenHammerHead Handle
    ClubHammer ClubHammerHead Handle
    ClubHammerForged ClubHammerHead Handle
    Hammer ClawhammerHead Handle
    HammerForged ClawhammerHead Handle
    SmithingHammer SmithingHammerHead Handle
    Sledgehammer SledgehammerHead LongHandle
    Sledgehammer2 SledgehammerHead LongHandle
    SledgehammerForged SledgehammerHead LongHandle
    StoneMaul StoneMaulHead LongHandle
    Mace MaceHead ShortBat
    Mace_Stone StoneMaceHead ShortBat
    LongMace MaceHead LongHandle
    LongMace_Stone StoneMaceHead LongHandle
    BlockMace PiercedIronBlock SteelRodHalf
    BlockMaul PiercedIronBlock MetalBar
    Axe_ScrapCleaver SmallSheetMetal MetalBar
    MeatCleaver_Scrap SmallSheetMetal SteelRodHalf
    Machete_Crude SheetMetal MetalBar
    GardenFork GardenForkHead LongStick
    GardenFork_Forged GardenForkHead_Forged LongStick
    GardenHoe GardenHoeHead LongStick
    GardenHoeForged GardenHoeHead LongStick
    Rake RakeHead LongStick
    Shovel SpadeHead LongStick
    SpadeForged SpadeHead_Forged LongStick
    Scythe ScytheBlade LongStick
    ScytheForged ScytheBlade LongStick
    HandScythe HandScytheBlade SmallHandle
    HandScytheForged HandScytheBlade SmallHandle
    HuntingKnife HuntingKnifeBlade SmallHandle
    HuntingKnifeForged HuntingKnifeBlade SmallHandle
    KitchenKnife KitchenKnifeBlade SmallHandle
    KitchenKnifeForged KitchenKnifeBlade SmallHandle
    LargeKnife LargeKnifeBlade SmallHandle
    Machete MacheteBlade SmallHandle
    MacheteForged MacheteBlade SmallHandle
    MeatCleaver MeatCleaverBlade SmallHandle
    MeatCleaverForged MeatCleaverBlade SmallHandle
    ShortSword ShortSwordBlade SmallHandle
    CrudeShortSword CrudeShortSwordBlade SmallHandle
    Sword SwordBlade SmallHandle
    Sword_Broken SwordBlade_Broken SmallHandle
    CrudeSword CrudeSwordBlade SmallHandle
    CrudeSword_Broken CrudeSwordBlade_Broken SmallHandle
    Katana Katana_Blade Katana_Handle
    Katana_Broken Katana_Blade_Broken Katana_Handle
    SpearCrude CrudeBlade LongStick
    SpearCrudeLong LongCrudeBlade LongStick
    SpearShort SpearHead LongStick
    SpearLong SpearLongHead LongStick
    SpearStone StoneBlade LongStick
    SpearStoneLong StoneBladeLong LongStick
    Spear_Bone SharpBoneFragment LongStick
    Spear_BoneLong SharpBone_Long LongStick
    SpearGlass SmashedBottle LongStick
    SpearFightingKnife FightingKnife LongStick
    SpearHandFork HandFork LongStick
    SpearHuntingKnife HuntingKnife LongStick
    SpearKnife KitchenKnife LongStick
    SpearKnifeSmall SmallKnife LongStick
    SpearLargeKnife LargeKnife LongStick
    SpearScissors Scissors LongStick
    SpearScrapKnife LargeKnife_Scrap LongStick
    SpearScrewdriver Screwdriver LongStick
    SpearSteakKnife SteakKnife LongStick
    Spear_Plunger Plunger LongStick
    BaseballBat_GardenForkHead GardenForkHead BaseballBat
    BaseballBat_RailSpike RailroadSpike BaseballBat
    BaseballBat_RakeHead RakeHead BaseballBat
    BaseballBat_Sawblade CircularSawblade BaseballBat
    ShortBat_RakeHead RakeHead ShortBat
    ShortBat_Sawblade CircularSawblade ShortBat
    FieldHockeyStick_Sawblade CircularSawblade FieldHockeyStick
    TableLeg_Sawblade CircularSawblade TableLeg
    LongHandle_Brake NormalBrake1 LongHandle
    LongHandle_RakeHead RakeHead LongHandle
    LongHandle_Sawblade CircularSawblade LongHandle
    Plank_Brake NormalBrake1 Plank
    Plank_Saw GardenSaw Plank
    Plank_Sawblade CircularSawblade Plank
    Cudgel_Brake NormalBrake1 LargeBranch
    Cudgel_GardenForkHead GardenForkHead LargeBranch
    Cudgel_Sawblade CircularSawblade LargeBranch
    Cudgel_SpadeHead SpadeHead LargeBranch
]]):gmatch("[^\r\n]+") do
    local item, head, handle = line:match("^%s*(%S+) (%S+) (%S+)%s*$")
    if item then list(item, { IPers.ROLE_HEAD, head }, { IPers.ROLE_HANDLE, handle }) end
end

-- What cutting up a belt gives (vanilla's tag scrapasbelt).
for name in ("Belt2 AmmoStrap_Bullets AmmoStrap_Brown_Bullets AmmoStrap_Bullets_308 AmmoStrap_Shells "
    .. "AmmoStrap_Brown_Shells HolsterDouble Holster_Hide"):gmatch("%S+") do
    list(name, { "", "Buckle" }, { "", "LeatherStrips" })
end

-- The recipe DivideShoulderpads.
for name, half in pairs({ Shoulderpads_Football = "Shoulderpad_Football", Shoulderpads_FootballOnTop = "Shoulderpad_Football",
    Shoulderpads_FootballOnTop_Spiked = "Shoulderpad_Football_Spiked" }) do
    list(name, { IPers.ROLE_LEFT, half .. "_L" }, { IPers.ROLE_RIGHT, half .. "_R" })
end

-- Parts ------------------------------------------------------------------------------------------------------
-- What other mods say their items consist of (setParts). An empty list: the item has no parts.
local partsByType = {}

-- An item of the type that nobody has, to ask what a part of that type takes. nil if there's no such type.
local samples = {}
function IPers.sampleOf(fullType)
    if samples[fullType] == nil then samples[fullType] = instanceItem and instanceItem(fullType) or false end
    return samples[fullType] or nil
end

-- Food that comes apart into something with markings of its own: a sealed jar and its lid, and cookie dough on its tray. The
-- dough's part is plain dough, since the game has no item for cookie dough without the tray.
IPers.DOUGH_TYPE = "Base.Dough"
IPers.COOKIE_DOUGH_PATTERN = "Cookie.*Dough$"

-- Cookies on a tray that are baked, or burnt, which the game no longer counts as cooked. They rise and spread, so what was
-- scored on the dough is gone. Baking keeps the item, so nothing but this tells it. Bread keeps its shape, and its scorings.
function IPers.isBakedCookies(item)
    return instanceof(item, "Food") and item:getFullType():match(IPers.COOKIE_DOUGH_PATTERN) ~= nil
        and IPers.emptyType(item) ~= nil and (item:isCooked() or item:isBurnt())
end

local function foodParts(item)
    if not IPers.isFood(item) then return nil end
    if IPers.isPreservedJar(item) then
        return { { role = "", type = IPers.JAR_TYPE }, { role = "", type = IPers.JAR_LID_TYPE } }
    end
    local container = IPers.emptyType(item)
    if container and IPers.materialsOf(item).dough then
        local tray = { role = "", type = container }
        return IPers.isBakedCookies(item) and { tray } or { tray, { role = "", type = IPers.DOUGH_TYPE } }
    end
    return nil
end

-- The part that holds the food: its full type, or nil if the item has no parts, or none of them does.
function IPers.containerPart(item)
    local container = IPers.containerType(item)
    for _, part in ipairs(container and IPers.directParts(item) or {}) do
        if part.type == container then return container end
    end
    return nil
end

-- The parts the item directly consists of: a list of { role, type }, or nil. One whose materials another mod stated goes
-- by those, as one piece, unless a mod stated its parts too. What nobody stated or listed is worked out.
function IPers.directParts(item)
    local fullType = item:getFullType()
    local parts = partsByType[fullType]
    if not parts and not IPers.hasStatedMaterials(item) then
        parts = IPers.ITEM_PARTS[fullType] or foodParts(item) or IPers.detectedParts(item)
    end
    return parts and #parts > 0 and parts or nil
end

-- The outermost part of a path, and the path within it, or nil.
function IPers.splitPart(part)
    local first, rest = part:match("^([^/]*)/(.+)$")
    return first or part, rest
end

-- Role and full type of a part's name without the path, "handle:Base.LongStick#2".
local function readPart(name)
    return name:match("^(%a*):([^#]*)")
end

local MAX_DEPTH = 4 -- in case a mod's parts contain each other

-- Adds the item's innermost parts to out. inItem: the paths, within this item, of the parts that already have markings.
local function collect(item, prefix, inItem, depth, out)
    local parts = depth < MAX_DEPTH and IPers.directParts(item)
    if not parts then
        out[#out + 1] = { id = prefix, item = item }
        return
    end
    local seen = {}
    for _, part in ipairs(parts) do
        local name, fullType = part.role .. ":" .. part.type, part.type
        seen[name] = (seen[name] or 0) + 1
        if seen[name] > 1 then name = name .. "#" .. seen[name] end
        -- A marking may know the part under another type, such as the sapling that a spear was made with. There's one
        -- name per part, or only one of them would get its markings back. The side of a pair goes by what it is now,
        -- since spikes change both.
        for _, path in ipairs(inItem) do
            local role, known = readPart((IPers.splitPart(path)))
            if part.role ~= "" and role == part.role then
                name = IPers.splitPart(path)
                if not IPers.isSide(role) and IPers.sampleOf(known) then fullType = known end
                break
            end
        end
        local sample = IPers.sampleOf(fullType)
        if sample then
            local within = {}
            for _, path in ipairs(inItem) do
                local first, rest = IPers.splitPart(path)
                if first == name and rest then within[#within + 1] = rest end
            end
            collect(sample, prefix .. (prefix == "" and "" or "/") .. name, within, depth + 1, out)
        end
    end
end

-- The innermost parts of the item, the head's first: a list of { id, item }, with the part's name and an item of its type.
-- nil if the item is one piece.
function IPers.partsOf(item)
    if not item or not IPers.directParts(item) then return nil end
    local inItem = {}
    for _, mark in ipairs(IPers.getMarks(item)) do
        if mark.part then inItem[#inItem + 1] = mark.part end
    end
    local out = {}
    collect(item, "", inItem, 0, out)
    return #out > 0 and out or nil
end

-- The heaviest of the parts that ok(part) lets through, the first of equally heavy ones, or nil.
local function heaviestPart(parts, ok)
    local best
    for _, part in ipairs(parts) do
        if ok(part) and (not best or IPers.typeWeight(part.item) > IPers.typeWeight(best.item) + 0.0001) then best = part end
    end
    return best
end

-- The entry of parts (partsOf) that a marking is on. One on a part that has parts itself, or on the whole item, as all
-- were before 0.27.0, counts as on the heaviest of them that takes that type of marking. nil: a part that isn't listed,
-- such as the strip of leather that a blade was tied on with.
function IPers.partOfMark(parts, mark)
    local path = mark.part
    for _, part in ipairs(parts) do
        if part.id == path then return part end
    end
    local function inside(part) return not path or part.id:sub(1, #path + 1) == path .. "/" end
    local method = IPers.methodOf(mark)
    return heaviestPart(parts, function(part) return inside(part) and IPers.takesMarking(part.item, method) end)
        or heaviestPart(parts, inside)
end

local function typeName(fullType)
    local script = getScriptManager():getItem(fullType)
    return script and script.getDisplayName and script:getDisplayName() or nil
end

-- A part's name for the player, in their language: "Long Stick". part: an entry of partsOf.
function IPers.partName(part)
    local fullType = part.item:getFullType()
    return typeName(fullType) or fullType
end

-- The name of the part the marking is on, or nil if it isn't on one, or the game doesn't know it.
function IPers.markPartName(item, mark)
    if type(mark.part) ~= "string" then return nil end
    for _, part in ipairs(IPers.partsOf(item) or {}) do
        if part.id == mark.part then return IPers.partName(part) end
    end
    local _, fullType = readPart(mark.part:match("[^/]*$"))
    return fullType and typeName(fullType)
end

-- Where a marking can go -------------------------------------------------------------------------------------
-- The places on the item that take the marking type (METHOD_ETCH and so on): a list of { part, item, materials }.
-- part: its name, nil if the item is one piece. item: one of the part's type, or the item itself. materials: those the
-- marking can be made in, the default first. What the item itself never takes, its parts don't either.
function IPers.spots(item, method)
    if not item or IPers.isUnmarkable(item) or IPers.isRuledOut(item, method) then return {} end
    local out = {}
    for _, part in ipairs(IPers.partsOf(item) or { { item = item } }) do
        local materials = IPers.materialChoices(part.item, method)
        if #materials > 0 then out[#out + 1] = { part = part.id, item = part.item, materials = materials } end
    end
    return out
end

-- The same for an admin's marking, which goes anywhere: every part of the item, or the item if it's one piece. materials is
-- empty where the marking type isn't normally possible, and for custom markings.
function IPers.adminSpots(item, method)
    local out = {}
    for _, part in ipairs(IPers.partsOf(item) or { { item = item } }) do
        out[#out + 1] = { part = part.id, item = part.item, materials = IPers.materialChoices(part.item, method) }
    end
    return out
end

-- The place to mark, and the material to do it in, or nil if the item doesn't have that or can't be marked so.
-- Without a part: the first with room, else the first. Without a material: the part's default.
function IPers.findSpot(item, method, part, material)
    local spots = IPers.spots(item, method)
    local spot
    for _, s in ipairs(spots) do
        if s.part == part or (part == nil and IPers.hasRoom(item, s.part)) then
            spot = s
            break
        end
    end
    if not spot and part == nil then spot = spots[1] end
    if not spot then return nil end
    if material == nil then return spot, spot.materials[1] end
    for _, name in ipairs(spot.materials) do
        if name == material then return spot, material end
    end
    return nil
end

-- What a marking is on, as an item to ask about its material: one of the part's type, or the item itself.
function IPers.markTarget(item, mark)
    local parts = IPers.partsOf(item)
    local part = parts and IPers.partOfMark(parts, mark)
    if part then return part.item end
    local _, fullType = readPart(type(mark.part) == "string" and mark.part:match("[^/]*$") or "")
    return fullType and IPers.sampleOf(fullType) or item
end

-- The material a marking was made in, or nil if it has none, as all before 0.27.0, or what it's on no longer has that
-- material, such as fired clay. Then the default counts.
function IPers.markMaterial(item, mark)
    if mark.material and IPers.hasMaterial(IPers.markTarget(item, mark), mark.material) then return mark.material end
    return nil
end

-- For other mods ---------------------------------------------------------------------------------------------
--   setParts("MyMod.Trident", "head:MyMod.TridentHead", "handle:Base.LongStick")
-- As setMaterials and the others in Materials.lua: in OnGameBoot, from media/lua/shared. Each part is a role and a full
-- type: head, handle, left, right, or nothing before the colon. It replaces the parts of an earlier call, vanilla's, and
-- those the mod works out.
-- With only the item, it has no parts.
local ROLES = { [""] = true, head = true, handle = true, left = true, right = true }

function IPers.setParts(fullType, ...)
    local parts, problem = {}, nil
    if type(fullType) ~= "string" or not fullType:match("^[^%.]+%..+$") then
        problem = "not a full item type, such as MyMod.Trident"
    end
    for i = 1, select("#", ...) do -- counts a nil too, such as a misspelled variable
        local part = select(i, ...)
        local role, partType
        if type(part) == "string" then role, partType = part:match("^(%a*):([^%./#:]+%.[^/#:]+)$") end
        if not role or not ROLES[role] then
            problem = problem or ("not a part: " .. tostring(part) .. ". Use head:, handle:, left:, right:, or : and a "
                .. "full item type, such as handle:Base.LongStick")
        else
            parts[#parts + 1] = { role = role, type = partType }
        end
    end
    if problem then
        print("[ItemPersonalization] setParts(" .. tostring(fullType) .. "): " .. problem)
        return false
    end
    partsByType[fullType] = parts
    return true
end
