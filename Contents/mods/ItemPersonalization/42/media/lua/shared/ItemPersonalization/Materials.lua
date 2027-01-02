-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: which markings an item takes.

      1. What it's made of: materialsOf(item) gives the materials the markings go by.
      2. Rules: MARKING_RULES says which materials each marking type needs, and which rule it out.
      3. Never: items that take no markings at all (isUnmarkable), or never a certain type (NEVER_TAKES), whatever
         they're made of. They get no option in the menu.
      4. Not now, or not that removal: weldRisk and isDelicate. The menu greys the option out and says why.
      5. The answers: isEtchable, isScorable, isWeldable, isEmbroiderable, isPaintable, and the skill that etching or
         scoring trains (etchingPerk, scoringPerk).
      6. For other mods: setMaterials and setMaterialsByTag replace 1 for their items, block and blockByTag add to 3.

    Core.lua loads this file. Sandbox options and free slots are checked there (canEtch and the like).
]]

local IPers = ItemPersonalization
local hasAnyTag = IPers.hasAnyTag

local function nonEmpty(s)
    return s ~= nil and s ~= ""
end

-- 1. What it's made of --------------------------------------------------------------------------------------
-- The materials. An item can have several: a leather jacket is { leather, cloth }, a metal helmet { metal, cloth }.
--   clay, dough, wax, cardboard, leather, plastic, rubber, flesh, plant   soft enough to score (SCORABLE). With several, the first
--                                                  decides the skill and tools: in the order of ITEM_MATERIALS, else of
--                                                  SCORABLE. With a hard material too, the item can be both etched and
--                                                  scored.
--   metal, bone                                    hard
--   wood, stone, glass, ceramic                    hard. Only ITEM_MATERIALS, armor sounds (wood), and other mods state
--                                                  these here.
--   hard                                           hard, and nothing says here what it is. What it's etched as, for the
--                                                  skill, is in etchingMaterial.
--   cloth                                          can be sewn: fabric, and the soft parts of shoes, hats, and armor
--   paper, film, cord                              cutting would ruin them, but they can be painted: thin paper (maps,
--                                                  letters, paper bags), thin plastic (plastic bags), and rope
-- Food goes by what it's in (section 1b), such as a can, a pot, or a bottle. Food without a container is flesh or plant if
-- its data says so (foodMaterial), or if it's listed. Other food, live animals, and the like have none.
IPers.SCORABLE = { "clay", "dough", "wax", "cardboard", "leather", "plastic", "rubber", "flesh", "plant" }

-- Clothing body locations (lower case, as tostring(item:getBodyLocation()) gives them).
-- Clothing without a vanilla FabricType has hard parts (shoes, hard hats, helmets, belts, armor), so
-- it takes etching as well as embroidery, except garments listed as soft only. Jewelry, watches, and
-- glasses have no soft part: etching only.
IPers.HARD_ONLY_LOCATIONS = {
    ["base:necklace"] = true, ["base:necklace_long"] = true, ["base:ears"] = true, ["base:eartop"] = true,
    ["base:nose"] = true, ["base:bellybutton"] = true, ["base:eyes"] = true,
    ["base:left_ringfinger"] = true, ["base:right_ringfinger"] = true,
    ["base:left_middlefinger"] = true, ["base:right_middlefinger"] = true,
    ["base:leftwrist"] = true, ["base:rightwrist"] = true,
}
IPers.SOFT_ONLY_LOCATIONS = {
    ["base:underweartop"] = true, ["base:underwear"] = true, ["base:underwearbottom"] = true,
    ["base:underwearextra1"] = true, ["base:underwearextra2"] = true, ["base:socks"] = true,
    ["base:tshirt"] = true, ["base:shortsleeveshirt"] = true, ["base:shirt"] = true, ["base:tanktop"] = true,
    ["base:sweater"] = true, ["base:sweaterhat"] = true, ["base:jacket"] = true, ["base:jacket_bulky"] = true,
    ["base:jacket_down"] = true, ["base:jackethat"] = true, ["base:jackethat_bulky"] = true, ["base:dress"] = true, ["base:longdress"] = true, ["base:skirt"] = true,
    ["base:longskirt"] = true, ["base:pants"] = true, ["base:pants_skinny"] = true, ["base:pantsextra"] = true,
    ["base:shortpants"] = true, ["base:shortsshort"] = true, ["base:legs1"] = true, ["base:torso1legs1"] = true,
    ["base:fulltop"] = true, ["base:bathrobe"] = true, ["base:boilersuit"] = true, ["base:jacketsuit"] = true,
    ["base:jersey"] = true, ["base:neck"] = true, ["base:scarf"] = true, ["base:tail"] = true,
    -- Worn items the game draws as a texture on the body: ties, shin pads, and waistcoats.
    ["base:neck_texture"] = true, ["base:calf_left_texture"] = true, ["base:calf_right_texture"] = true,
    ["base:vesttexture"] = true,
    -- Hunting and high-visibility vests, aprons, and eyepatches.
    ["base:torsoextravest"] = true, ["base:torsoextra"] = true,
    ["base:lefteye"] = true, ["base:righteye"] = true,
}
-- Clothing-class items that aren't real garments: wounds, zombie damage, stubble, worn bandages,
-- makeup. They never show in an inventory; this only guards against debug-spawned copies.
IPers.PSEUDO_CLOTHING_CATEGORIES = {
    ZedDmg = true, Wound = true, Bandage = true, MaleBody = true, Appearance = true,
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
-- Teddy bears share the category "Teddy Bear"; other plush toys are listed below.
IPers.SOFT_CATEGORIES = { Bag = true, ["Teddy Bear"] = true }
-- Pillows, burlap sacks (the empty one, wheat, dead rats, ...), and large sacks (gunny, laundry, mail).
IPers.SOFT_TAGS = { "PILLOW", "BURLAP_BAG", "LARGE_SACK" }
-- Items that leave one of these behind when they're used up are full sacks: sand, gravel, dirt, compost, ...
IPers.EMPTY_SACK_TYPES = { ["Base.EmptySandbag"] = true }
IPers.SOFT_TYPES = {
    ["Base.Sheet"] = true, ["Base.SheetRope"] = true, ["Base.BathTowel"] = true, ["Base.BathTowelWet"] = true,
    ["Base.DishCloth"] = true, ["Base.DishClothWet"] = true, ["Base.Doll"] = true,
    -- Plush toys (their display categories are animal names that also hold keyrings and specimens).
    ["Base.Spiffo"] = true, ["Base.SpiffoBig"] = true, ["Base.BorisBadger"] = true,
    ["Base.FluffyfootBunny"] = true, ["Base.FreddyFox"] = true, ["Base.FurbertSquirrel"] = true,
    ["Base.JacquesBeaver"] = true, ["Base.MoleyMole"] = true, ["Base.PancakeHedgehog"] = true,
    ["Base.PanchoDog"] = true, ["Base.Plushabug"] = true, ["Base.TrashGoblin"] = true,
    ["Base.EyeOfCthulhu"] = true,
    -- Costume ears: clothing without a FabricType in the hat location, but all soft.
    ["Base.Hat_BunnyEarsBlack"] = true, ["Base.Hat_BunnyEarsWhite"] = true, ["Base.Hat_FurryEars"] = true,
}
-- Fabric and tarps, cloth bags and pouches, and other things of fabric: rag filters, ammo straps, the mouse toy.
for name in ("BurlapPiece CheeseCloth OvenMitt Doily Tarp TarpPiece Bag_TarpSack Bag_Dancer Tote Tote_Bags "
    .. "Tote_Clothing DiceBag GemBag SeedBag SeedBag_Farming ToolRoll_Fabric FirstAidKit_Military RagFilter AmmoStraps "
    .. "CatToy"):gmatch("%S+") do
    IPers.SOFT_TYPES["Base." .. name] = true
end
-- More clothing without a FabricType that's all soft, in locations that hard items share: hats, masks, gloves, shoes, ...
for name in ("Hat_Beany Hat_WoolyHat Hat_ChefHat Hat_SurgicalCap Hat_ShowerCap Hat_FishermanRainHat Hat_TarpHat "
    .. "Hat_Raccoon Hat_EarMuffs Hat_Sweatband Hat_WeddingVeil Hat_HeadSack_Burlap Hat_HeadSack_Cotton "
    .. "Hat_HeadSack_Garbage Hat_HeadSack_Tarp Hat_BalaclavaFace Hat_BalaclavaFull Hat_SurgicalMask Hat_DustMask "
    .. "Hat_Cowboy Hat_Cowboy_Black Hat_Cowboy_White Hat_Ranger Hat_Pilgrim Hat_Pirate Hat_Witch Hat_Wizard "
    .. "Hat_StrawHat Hat_SummerHat Hat_SummerFlowerHat Hat_Jay Hat_Spiffo Hat_Police Hat_Police_Grey Hat_Sheriff "
    .. "Hat_PeakedCapArmy Hat_PeakedCapYacht Hat_BoxingRed Hat_BoxingBlue Gloves_BoxingRed Gloves_BoxingBlue "
    .. "Gloves_FingerlessGloves Gloves_Surgical Shoes_Slippers Shoes_BurlapWrap Shoes_Twine RopeBelt Gorget_Burlap "
    .. "IceHockeyNeckGuard HazmatSuit SpiffoSuit HolsterSimple_Green Holster_DuctTape Hat_Antlers "
    .. "Hat_GoldStar"):gmatch("%S+") do
    IPers.SOFT_TYPES["Base." .. name] = true
end
-- Lua patterns on the full type, for soft items with many versions.
IPers.SOFT_PATTERNS = {
    "^Base%.Hat_BaseballCap", "^Base%.Hat_BonnieHat", "^Base%.Hat_BucketHat", "^Base%.Hat_Beret", "^Base%.Hat_GolfHat",
    "^Base%.Hat_WinterHat", "^Base%.Hat_SantaHat", "^Base%.Hat_Shemagh", "^Base%.Hat_Fedora", "^Base%.Hat_Stovepipe",
    "^Base%.Hat_Visor", "^Base%.Hat_FastFood", "^Base%.Animal_Bowtie",
    "^Base%.Bracelet_%a+Friendship", "^Base%.FabricRoll_", "^Base%.FirstAidKit_Camping", "^Base%.NormalCarSeat%d$",
}

local function isSoftType(item)
    local fullType = item:getFullType()
    if IPers.SOFT_TYPES[fullType] then return true end
    for _, pattern in ipairs(IPers.SOFT_PATTERNS) do
        if fullType:match(pattern) then return true end
    end
    return false
end

-- Can it be put on a wound? Bandages, strips, and rags: clean, dirty, and sterilized. Only the clean strips and rags
-- have a FabricType. Adhesive bandages count too, but are never marked (UNMARKABLE_TYPES).
local function isBandage(item)
    return item.isCanBandage ~= nil and item:isCanBandage()
end

local function isFullSack(item)
    return IPers.EMPTY_SACK_TYPES[IPers.emptyType(item) or ""] == true
end

local function isClothing(item)
    return instanceof(item, "Clothing")
end

local function isPseudoClothing(item)
    return IPers.PSEUDO_CLOTHING_CATEGORIES[item:getDisplayCategory() or ""] == true
end

-- Soft goods that aren't clothing.
local function isSoftGood(item)
    if hasFabric(item) then return true end
    if instanceof(item, "InventoryContainer") and item:canBeEquipped() then return true end
    if IPers.SOFT_CATEGORIES[item:getDisplayCategory() or ""] then return true end
    return isSoftType(item) or hasAnyTag(item, IPers.SOFT_TAGS) or isBandage(item) or isFullSack(item)
end

-- cloth: soft goods, and clothing unless it's all hard. Friendship bracelets are soft, though jewelry isn't.
local function hasSoftPart(item)
    if isClothing(item) then
        if isPseudoClothing(item) then return false end
        return hasFabric(item) or isSoftType(item) or not IPers.HARD_ONLY_LOCATIONS[bodyLocation(item)]
    end
    return isSoftGood(item)
end

-- Soft material: the first of these that fits. All but paper, film, and cord can be scored. Wood isn't one: it's hard.
--   listed             MATERIAL_TYPES, MATERIAL_PATTERNS, and RUBBER_TAGS, clothing included (hard hats, rubber boots)
--   clothing           FabricType Leather
--   cardboard          thick literature, such as books, magazines, and notebooks: THICK_PAPER_WEIGHT or more, or several
--                      pages
--   paper              other literature (letters, cards, photos, seed packets) and maps
--   clay               Base.Clay and unfired pottery (every vanilla type ending in "Unfired")
--   dough              food whose type ends in "Dough" (bread, pie, and cookie dough; not doughnuts)
--   flesh              severed heads (the ANIMAL_HEAD tag) and mounted ones (isTrophy)
--   flesh, plant       fish and dead animals, and vanilla's meat, fruit, and vegetables (foodMaterial)
--   leather            other items with FabricType Leather (leather strips), LEATHER_TYPES (leather without a
--                      FabricType), and hides and leather (the LEATHER_* tags)
IPers.THICK_PAPER_WEIGHT = 0.3
IPers.CLAY_TYPES = { ["Base.Clay"] = true }
IPers.UNFIRED_PATTERN = "Unfired$"
IPers.DOUGH_PATTERN = "Dough$"
IPers.LEATHER_TYPES = { ["Base.LeatherStripsDirty"] = true }
-- Vanilla's tags for hides and leather: LEATHER_CRUDE_LARGE, LEATHER_FUR_TANNED_SMALL, ...
IPers.LEATHER_TAGS = {}
for _, kind in ipairs({ "CRUDE", "CRUDE_TANNED", "CRUDE_WET", "FULL", "FUR", "FUR_TANNED", "FUR_WET" }) do
    for _, size in ipairs({ "LARGE", "MEDIUM", "SMALL" }) do
        IPers.LEATHER_TAGS[#IPers.LEATHER_TAGS + 1] = "LEATHER_" .. kind .. "_" .. size
    end
end
-- Plastic and rubber items. Of these, vanilla only has a tag for car tires (RUBBER_TAGS), so the rest are listed: only
-- those that are mostly plastic or rubber, and not too thin to score (plastic bags, tarps, rubber bands). A bottle, tube,
-- box, or bag of something goes by what holds it: glue is plastic, and plaster powder is paper.
IPers.RUBBER_TAGS = { "WHOLE_TIRE" }
IPers.MATERIAL_TYPES = {}
for material, names in pairs({
    plastic = "Bleach CleaningLiquid2 PetrolCan HalloweenCandyBucket WateredCan Funnel WaterBottle Sportsbottle "
        .. "FeedingBottle WaterDispenserBottle PlasticCup PlasticFork PlasticKnife PlasticSpoon PlasticTray Spork "
        .. "CuttingBoardPlastic Pipe Tacklebox Pills PillsAntiDep PillsBeta PillsSleepingTablets "
        .. "PillsVitamins CDplayer Disc_Retail VHS_Home VHS_Retail CameraFilm LighterDisposable Comb Toothbrush Toothbrush_Shiv ToiletBrush CreditCard "
        .. "CreditCard_Stolen PokerChips GamePieceBlack GamePieceRed GamePieceWhite Dice Dice_00 Dice_10 Dice_12 "
        .. "Dice_20 Dice_4 Dice_6 Dice_8 GuitarPick Bricktoys Yoyo Cube Pen BluePen GreenPen RedPen PenMultiColor "
        .. "PenSpiffo MarkerBlack MarkerBlue MarkerGreen MarkerRed Hat_Cowboy_Plastic RadioRed RadioBlack "
        .. "RadioMakeShift TvBlack TvWideScreen MayonnaiseEmpty RemouladeEmpty FountainCup FountainCupWater "
        .. "Disinfectant CorrectionFluid SlugRepellent Glue Woodglue Epoxy Toothpaste IndustrialDye "
        .. "IDcard IDcard_Blank IDcard_Female IDcard_Male IDcard_Stolen PressID "
        .. "WaterPurificationTablets TobaccoChewing Fertilizer MakeupCase_Professional PencilCase PencilCase_Gaming "
        .. "TakeoutBox_Styrofoam Suitcase MeasuringTape Bobber MinnowLure PoolBall Keytar RadioReceiver RadioTransmitter "
        .. "ScannerModule RespiratorFilters RespiratorFiltersRecharged Glasses_Groucho Glasses_Novelty_Xray "
        .. "Glasses_SafetyGoggles Glasses_SkiGoggles Glasses_SwimmingGoggles WeldingMask Hat_RidingHelmet "
        .. "Hat_EarMuff_Protectors Hat_ImprovisedGasMask Hat_ImprovisedGasMask_nofilter Hat_JokeArrow Hat_JokeKnife "
        -- Eyewear with plastic lenses and frames, helmets with a composite shell, and a hard-shell guitar case.
        .. "Glasses Glasses_Prescription Glasses_Macho Glasses_NewWave Glasses_Shooting Glasses_Prescription_Shooting "
        .. "Glasses_SunCheap Glasses_Venetian Glasses_JackieO Glasses_Sun Glasses_CatsEye_Sun Glasses_Cosmetic_CatsEye "
        .. "Glasses_Cosmetic_Normal Glasses_Cosmetic_Normal_HornRimmed Glasses_Cosmetic_Round_Normal Hat_Army "
        .. "Hat_ArmyDesert Hat_ArmyDesertNew Hat_SWAT Hat_SPHhelmet Hat_Fireman GolfBall Birdie Guitarcase "
        -- Bottles, tubs, and shakers of food that leave nothing behind, so nothing else says what they are. The bottles that
        -- sound like glass are plastic too.
        .. "BBQSauce BalsamicVinegar RiceVinegar Vinegar2 Vinegar_Jug OilVegetable SesameOil Soysauce Marinara MapleSyrup "
        .. "TomatoPaste Ketchup Mustard Honey Dip_NachoCheese Dip_Ranch Dip_Salsa PeanutButter Margarine SourCream Yoghurt "
        .. "SeasoningSalt PowderedGarlic PowderedOnion",
    wax = "Candle CandleLit Soap2",
    rubber = "Rubberducky KeyRing_RubberDuck RubberSpider RubberHose HotWaterBottle Eraser DogChew TirePiece "
        .. "Gloves_Dish Shoes_Wellies Shoes_FlipFlop Shoes_TireSandals Hat_GasMask Hat_GasMask_nofilter "
        .. "Basketball TennisBall RecoilPad Hat_BuildersRespirator "
        .. "Hat_BuildersRespirator_nofilter Hat_NBCmask Hat_NBCmask_nofilter",
    -- Leather and hide without a FabricType: clothing, shoes, holsters, bags, wallets, and balls. The pads are here
    -- because they sound like the plastic ones (ARMOR_SOUNDS).
    leather = "Hat_LeatherStripTied Hat_HideHat Hat_Cowboy_CowHide Hat_Cowboy_Angus Hat_Cowboy_Holstein "
        .. "Hat_Cowboy_Simmental Gloves_FingerlessLeatherGloves Gloves_FingerlessLeatherGloves_Black "
        .. "Gloves_FingerlessLeatherGloves_Brown Shoes_CrudeLeatherFootwear Shoes_HideBoots "
        .. "Gorget_LeatherWrap Shoes_ArmyBoots Shoes_ArmyBootsDesert Shoes_Black Shoes_BlackBoots Shoes_BlueTrainers "
        .. "Shoes_Bowling Shoes_Brown Shoes_Fancy Shoes_HikingBoots Shoes_Random Shoes_RedTrainers Shoes_RidingBoots "
        .. "Shoes_Sandals Shoes_Strapped Shoes_TrainerTINT Shoes_WorkBoots HolsterAnkle HolsterDouble HolsterSimple "
        .. "HolsterSimple_Black HolsterSimple_Brown Holster_Hide ElbowPad_Left_Leather "
        .. "ElbowPad_Right_Leather Kneepad_Left_Leather Kneepad_Right_Leather Handbag Purse ToolRoll_Leather Bag_HideSack "
        .. "Bag_DoctorBag Bag_LeatherWaterBag Baseball Football SoccerBall BookFancy_Prop",
    -- Boxes, decks of cards, and what comes in a box.
    cardboard = "Shoebox Hatbox TakeoutBox_Chinese Garbagebag_box PhotoAlbum PhotoAlbum_Old CardDeck "
        .. "TarotCardDeck CigarettePack TissueBox Matchbox Matches BakingSoda RatPoison Sparklers Crayons Book_Prop "
        .. "Firecracker Firecracker_Crafted SuspiciousPackage Glasses_3dGlasses",
    -- Paper hats, paper bags, and aluminum foil, which is as thin and flexible as paper. The sewing pattern is as heavy as
    -- thick literature, but thin.
    paper = "Hat_NewspaperHat Hat_PartyHat_Stars Hat_PartyHat_TINT Hat_TinFoilHat Aluminum PaperBag Lunchbag "
        .. "CigaretteRollingPapers Money PaperNapkins2 ToiletPaper PlasterPowder ConcretePowder WallpaperPastePowder "
        .. "AlcoholWipes SewingPattern",
    film = "Garbagebag Bag_TrashBag",
    cord = "Rope",
    -- Food that foodMaterial can't tell: vanilla gives it no fitting FoodType.
    flesh = "ChickenFoot ChickenFried Corndog DehydratedMeatStick Squid SquidCalamari",
    plant = "FrenchFries Fries Garlic HalloweenPumpkin Lettuce Pickles PotatoPancakes Pumpkin PumpkinSliced PumpkinSmashed "
        .. "Squash TatoDots",
}) do
    for name in names:gmatch("%S+") do IPers.MATERIAL_TYPES["Base." .. name] = material end
end
-- Lua patterns on the full type, for items with many versions.
IPers.MATERIAL_PATTERNS = {
    { "^Base%.WalkieTalkie", "plastic" }, { "^Base%.Cooler", "plastic" }, { "^Base%.Bag_ProtectiveCase", "plastic" },
    { "^Base%.Hat_BaseballHelmet", "plastic" }, { "^Base%.Hat_BicycleHelmet", "plastic" },
    { "^Base%.Hat_CrashHelmet", "plastic" }, { "^Base%.Hat_FootballHelmet", "plastic" },
    { "^Base%.Hat_RiotHelmet", "plastic" }, { "^Base%.Hat_JockeyHelmet", "plastic" },
    { "^Base%.Hat_HalloweenMask", "plastic" }, { "^Base%.Shinpad_HockeyGoalie_", "plastic" },
    { "^Base%.Vest_CatcherVest", "plastic" },
    { "^Base%.RifleCase%d$", "plastic" }, { "^Base%.ShotgunCase%d$", "plastic" }, { "^Base%.GardeningSpray", "plastic" },
    { "^Base%.GloveBox%d$", "plastic" }, { "^Base%.Lightbar", "plastic" },
    { "^Base%.Shoes_CowboyBoots", "leather" }, { "^Base%.Wallet", "leather" },
    { "^Base%.Paperbag_", "paper" }, { "^Base%.Parcel_", "cardboard" }, { "^Base%.Present_", "cardboard" },
    { "^Base%.ProduceBox_", "cardboard" }, { "^Base%.Wallpaper_", "paper" },
    { "^Base%.Plasticbag", "film" }, { "^Base%.GroceryBag", "film" }, { "^Base%.Seasoning_", "plastic" },
}
-- The material the item is listed with, or nil.
local function listedMaterial(item)
    local fullType = item:getFullType()
    if IPers.MATERIAL_TYPES[fullType] then return IPers.MATERIAL_TYPES[fullType] end
    for _, entry in ipairs(IPers.MATERIAL_PATTERNS) do
        if fullType:match(entry[1]) then return entry[2] end
    end
    return hasAnyTag(item, IPers.RUBBER_TAGS) and "rubber" or nil
end

function IPers.isUnfired(item)
    return item ~= nil and item:getFullType():match(IPers.UNFIRED_PATTERN) ~= nil
end

-- Thick enough to score: by the type's weight, or the pages of a notebook, whatever it has in it.
local function isThickPaper(item)
    return IPers.typeWeight(item) + 0.0001 >= IPers.THICK_PAPER_WEIGHT -- weights are floats: 0.3 may come out just under
        or item:getNumberOfPages() > 1 or item:getPageToWrite() > 1
end

-- Flesh and plants, raw, cooked, dried, fried, or breaded: by the fish tag or the sound of eating a dead animal, also in other
-- mods, or by FoodType. That one only for vanilla's food: other mods also give it to soup packets and bags of berries.
-- MATERIAL_TYPES has the rest.
IPers.FISH_TAGS = { "FISH_MEAT" }
IPers.DEAD_ANIMAL_SOUND = "EatingDeadAnimal"
IPers.FOOD_TYPES = {
    Bacon = "flesh", Beef = "flesh", Fish = "flesh", Game = "flesh", Meat = "flesh", Poultry = "flesh", Sausage = "flesh",
    Venison = "flesh",
    Citrus = "plant", Fruits = "plant", HotPepper = "plant", Mushroom = "plant", Vegetables = "plant",
}
-- What those rules get wrong: loose or thin meat, small fruit, beans, loose leaves, and bags.
IPers.NOT_FLESH_OR_PLANT = {}
for name in ("BaconRashers MincedMeat BrusselSprouts Cherry CornFrozen DriedLentils DriedSplitPeas Edamame GrapeLeaves Grapes "
    .. "Greenpeas MixedVegetables Peas Spinach"):gmatch("%S+") do
    IPers.NOT_FLESH_OR_PLANT["Base." .. name] = true
end
-- Lighter types are too small: seeds, mouse pups, and slices of baloney. A dead mouse is just heavy enough.
IPers.MIN_FOOD_WEIGHT = 0.05

local function foodMaterial(item)
    if not instanceof(item, "Food") or IPers.NOT_FLESH_OR_PLANT[item:getFullType()] then return nil end
    local material
    if hasAnyTag(item, IPers.FISH_TAGS) or item:getCustomEatSound() == IPers.DEAD_ANIMAL_SOUND then
        material = "flesh"
    else
        -- Not item:isVanilla(), which is false for a vanilla item that another mod changes.
        local script = item:getScriptItem()
        material = script and script:getExistsAsVanilla() and IPers.FOOD_TYPES[item:getFoodType() or ""]
    end
    if not material or IPers.typeWeight(item) + 0.0001 < IPers.MIN_FOOD_WEIGHT then return nil end
    return not IPers.containerType(item) and material or nil -- cans and jars go by what the food is in
end

IPers.HEAD_TAGS = { "ANIMAL_HEAD" }

-- The Deer Head Trophy, which hangs on a wall as furniture. Told by its tiles, one for each direction it faces: taken off the
-- wall, it's another item type than the crafted one.
IPers.TROPHY_SPRITES = { camping_01_17 = true, camping_01_18 = true }

function IPers.isTrophy(item)
    return instanceof(item, "Moveable") and IPers.TROPHY_SPRITES[item:getWorldSprite() or ""] == true
end

local function softMaterial(item)
    local fullType = item:getFullType()
    local listed = listedMaterial(item)
    if listed then return listed end
    if isClothing(item) then
        if isPseudoClothing(item) then return nil end
        return item:getFabricType() == "Leather" and "leather" or nil
    end
    if instanceof(item, "MapItem") then return "paper" end
    if instanceof(item, "Literature") then return isThickPaper(item) and "cardboard" or "paper" end
    if IPers.CLAY_TYPES[fullType] or IPers.isUnfired(item) then return "clay" end
    if (instanceof(item, "Food") or item:getDisplayCategory() == "Food") and fullType:match(IPers.DOUGH_PATTERN) then
        return "dough"
    end
    if item:getFabricType() == "Leather" or IPers.LEATHER_TYPES[fullType] then return "leather" end
    if hasAnyTag(item, IPers.LEATHER_TAGS) then return "leather" end
    if hasAnyTag(item, IPers.HEAD_TAGS) or IPers.isTrophy(item) then return "flesh" end
    return foodMaterial(item)
end

-- Classes and display categories without hard parts: food, paper, animals, and body parts.
IPers.NO_HARD_PARTS_CLASSES = { "Food", "Literature", "MapItem", "AnimalInventoryItem" }
IPers.NO_HARD_PARTS_CATEGORIES = {
    Food = true, Clothing = true, Literature = true, SkillBook = true, Cartography = true,
    Bag = true, Ammo = true, AnimalPart = true, AnimalPartWeapon = true, Animal = true, Corpse = true,
    -- Never in an inventory (character visuals, internal items); guards against debug-spawned copies.
    Bandage = true, Wound = true, ZedDmg = true, MaleBody = true, Appearance = true, Hidden = true,
}

-- Gun magazines share the Ammo category with loose rounds, but keep their markings in a gun (Magazines.lua).
-- Rounds don't: loading deletes them.
function IPers.isMagazine(item)
    return item:getMaxAmmo() > 0 and not instanceof(item, "HandWeapon")
end

-- Bone and tusk share their categories with heads, brains, and feathers, but are hard goods. Not bone pieces and
-- teeth, which are a handful of small bits.
IPers.BONE_TAGS = { "ANIMAL_BONE", "ANIMAL_SKULL" }
IPers.BONE_TYPES = {
    ["Base.PigTusk"] = true, ["Base.JawboneBovide"] = true, ["Base.BoneClub"] = true,
    ["Base.BoneClub_Spiked"] = true, ["Base.LargeBoneClub"] = true, ["Base.LargeBoneClub_Spiked"] = true,
}

function IPers.isBone(item)
    return IPers.BONE_TYPES[item:getFullType()] == true or hasAnyTag(item, IPers.BONE_TAGS)
end

-- Aerosol cans: never weldable, but they take the other markings, also hairspray, which shares its
-- category with worn makeup.
IPers.AEROSOL_TAGS = { "AEROSOL" }

function IPers.isAerosol(item)
    return hasAnyTag(item, IPers.AEROSOL_TAGS)
end

-- Vanilla items with a hard material that vanilla's data doesn't name, or with several materials. For each marking type, the
-- first material that fits counts, so the main one comes first: a plunger is etched as wood and scored as rubber. Only
-- parts big enough to mark are listed: not a pencil's ferrule, or a fishing rod's reel. Spears and such with a head of stone,
-- glass, or bone go by the head, those with a metal one by the shaft. Cloth is added for clothing with a soft part.
-- It's a list, since vanilla's hasMetal alone says too little: tires, unfired clay, and some cookie dough have it too.
-- Items of one soft material are in MATERIAL_TYPES. Armor that vanilla gives a sound for its material is in neither
-- (ARMOR_SOUNDS).
IPers.ITEM_MATERIALS = {} -- { [full type] = list of materials }
for _, entry in ipairs({
    -- Glasses: the lenses, then the frame.
    { "glass metal", "Glasses_70s_Gold Glasses_Aviators Glasses_Prescription_Aviators Glasses_HalfMoon Glasses_Reading "
        .. "Glasses_Round_Shades Glasses_Prescription_Round_Shades Glasses_MonocleLeft Glasses_MonocleRight" },
    { "glass plastic", "Glasses_Normal Glasses_CatsEye Glasses_Normal_HornRimmed Glasses_Round_Normal "
        .. "Glasses_Prescription_CatsEye_Sun Glasses_Prescription_JackieO Glasses_Prescription_Sun" },
    { "plastic metal", "Glasses_Cosmetic_70s_Gold Glasses_Cosmetic_HalfMoon Glasses_Cosmetic_MonocleLeft "
        .. "Glasses_Cosmetic_MonocleRight Glasses_Round_HoloSkulls" },
    { "glass leather metal", "Glasses_OldWeldingGoggles" },
    -- Wood: sports gear, tools, instruments, furniture parts, boxes, games, and raw wood.
    { "wood", "BaseballBat BaseballBat_Broken Poolcue FieldHockeyStick FieldHockeyStick_Broken IceHockeyStick Gavel "
        .. "Nightstick RollingPin Broom Broom_Twig Mop HobbyHorse Drumstick GuitarAcoustic Violin BanjoNeck_Broken "
        .. "GuitarAcousticNeck_Broken GuitarElectricBassNeck_Broken GuitarElectricNeck_Broken Branch_Broken ChairLeg "
        .. "TableLeg TableLeg_Broken GardenToolHandle_Broken LongHandle_Broken LongStick_Broken Plank_Broken "
        .. "WoodenStick_Broken Log LargePlank Firewood LargeBranch Sapling UnusableWood Drawer WoodenBenchAnvilMold "
        .. "WoodenBlockAnvilMold BucketCarvedClayCement BucketCarvedConcreteFull BucketCarvedPlasterFull "
        .. "BucketCarvedWallpaperPaste Chopsticks SkewersWooden TongueDepressor Pencil PencilSpiffo BastingBrush Brush "
        .. "Paintbrush PaintbrushCrafted CigarBox CigarBox_Gaming CigarBox_Keepsakes CigarBox_Kids Humidor JewelleryBox "
        .. "JewelleryBox_Fancy BackgammonBoard CheckerBoard ChessBlack ChessWhite OujaBoard Cork Pinecone "
        .. "DryFirestarterBlock" },
    { "wood rubber", "Plunger Spear_Plunger" },
    { "wood plastic", "CanoePadel CanoePadelX2 CanoePadelX2_Broken LaCrosseStick TennisRacket BadmintonRacket BowlingPin" },
    { "plastic wood", "FishingRod FishingRodBreak" },
    { "wood leather", "Bellows" },
    { "wood metal", "SpearHandFork Clipboard" },
    { "wood glass", "TvAntique Frame BobPic CaseyPic ChrisPic CortmanPic HankPic JamesPic KatePic MariannePic" },
    { "wood bone", "Cudgel_Bone TreeBranch_Bone" },
    -- Stone, glass, and bone, also where crafting gives Carving XP, which says wood (RecipeMaterials.lua). The hominid
    -- skulls are fossils.
    { "stone", "Hominid_Skull Hominid_Skull_Partial Hominid_Skull_Fragment" },
    { "stone wood", "SpearStone SpearStoneLong" },
    { "glass wood", "SpearGlass" },
    { "bone wood", "Spear_Bone Spear_BoneLong Hatchet_Bone JawboneBovide_Axe JawboneBovide_Club" },
    { "bone", "Earring_BirdSkull Hat_DeerHeadress NecklaceLong_SkullMammal NecklaceLong_SkullMammal_Multi "
        .. "NecklaceLong_SkullSmall NecklaceLong_SkullSmall_Multi Necklace_SkullMammal Necklace_SkullMammal_Multi "
        .. "Necklace_SkullSmall Necklace_SkullSmall_Multi NecklaceLong_Teeth Necklace_Teeth "
        .. "Necklace_BoarTusk Necklace_BoarTusk_Multi Earring_BoarTusk Awl_Bone BoneBead_Large Dice_Bone DullBoneKnife "
        .. "Fleshing_Tool_Bone Fork_Bone Spoon_Bone HatchetHead_Bone KnittingNeedles_Bone SharpBone_Long Whistle_Bone" },
    { "ceramic", "BrainTan Gravy" }, -- the bowl, and the gravy boat
    { "glass", "OilOlive Hotsauce JamFruit JamMarmalade Salt Pepper" },
    { "metal", "HamRadio1 HamRadio2 HamRadioMakeShift BarricadeCube_Folded" },
    { "metal cloth", "ClosedUmbrellaBlack ClosedUmbrellaBlue ClosedUmbrellaRed ClosedUmbrellaTINTED ClosedUmbrellaWhite "
        .. "UmbrellaBlack UmbrellaBlue UmbrellaRed UmbrellaTINTED UmbrellaWhite" },
    { "plastic metal", "PenFancy Cooler Cooler_Beer Cooler_Meat Cooler_Seafood Cooler_Soda Lunchbox Lunchbox2 HandTorch "
        .. "Torch FlashLight_AngleHead FlashLight_AngleHead_Army Hat_CrashHelmetFULL_Spiked "
        .. "Hat_CrashHelmetFULL_Black_Spiked" },
    { "leather metal", "Belt2" },
}) do
    local materials = {}
    for material in entry[1]:gmatch("%S+") do materials[#materials + 1] = material end
    for name in entry[2]:gmatch("%S+") do IPers.ITEM_MATERIALS["Base." .. name] = materials end
end

-- Armor: the sound of a hit on it (WeaponHitArmourSound in its script) says what it's made of, in the same form as
-- ITEM_MATERIALS. Armor of leather or padding that counts as containing metal has metal parts too, such as spikes.
-- Tire armor also counts, but stays rubber only. Kevlar is fabric: a vest's plates are inside.
local PADDING_SOUND = "ArmourMeleeHitSportsPadding"
IPers.ARMOR_SOUNDS = {
    ArmourMeleeHitMetal = { "metal" }, ArmourMeleeHitChainmail = { "metal" }, ArmourMeleeHitBone = { "bone" },
    ArmourMeleeHitWood = { "wood" }, ArmourMeleeHitLeather = { "leather" }, [PADDING_SOUND] = { "plastic" },
    ArmourMeleeHitRubber = { "rubber" }, ArmourMeleeHitMagazine = { "cardboard" }, ArmourMeleeHitKevlar = { "cloth" },
}
IPers.ARMOR_SOUNDS_WITH_METAL = { ArmourMeleeHitLeather = { "leather", "metal" }, [PADDING_SOUND] = { "plastic", "metal" } }
-- Bulletproof vests have no sound for a hit, only for breaking. That one isn't used for other materials: the hide hockey
-- mask breaks like wood.
IPers.KEVLAR_BREAK_SOUND = "ArmourBreakKevlar"

-- What the sound says, or nil. The lists and the FabricType go first. Padding is also the sound of soft things, such as the
-- athletic cup, so a soft body location goes before that one.
local function armorMaterials(item)
    if not isClothing(item) or hasFabric(item) or isSoftType(item) or listedMaterial(item) then return nil end
    local sound = item:getWeaponHitArmourSound()
    if not nonEmpty(sound) then
        return item:getBreakSound() == IPers.KEVLAR_BREAK_SOUND and IPers.ARMOR_SOUNDS.ArmourMeleeHitKevlar or nil
    end
    if sound == PADDING_SOUND and IPers.SOFT_ONLY_LOCATIONS[bodyLocation(item)] then return nil end
    return item:hasMetal() and IPers.ARMOR_SOUNDS_WITH_METAL[sound] or IPers.ARMOR_SOUNDS[sound]
end

-- The item's materials as a list, the main one first, or nil if neither ITEM_MATERIALS nor its sound says.
local function knownMaterials(item)
    return IPers.ITEM_MATERIALS[item:getFullType()] or armorMaterials(item)
end

-- 1b. What food is in ----------------------------------------------------------------------------------------
-- A marking on food is on its container, and the container is what's left in the end. So food is asked about as the empty
-- container: soup as the pot, a can of beans as the tin can. That way nothing changes when it's emptied. Sauces and such that
-- leave nothing behind are in the lists above. Flesh and plants are scored themselves, and everything else (a bag of chips) takes
-- nothing.
function IPers.isFood(item)
    return instanceof(item, "Food") or item:getDisplayCategory() == "Food"
end

-- Home-canned food: a sealed jar with a lid, which vanilla's recipe OpenJarOfFood opens. Mods' own jars have the tag too.
IPers.PRESERVED_TAGS = { "PRESERVED_FOOD" }
IPers.JAR_TYPE = "Base.EmptyJar"
IPers.JAR_LID_TYPE = "Base.JarLid"

function IPers.isPreservedJar(item)
    return instanceof(item, "Food") and hasAnyTag(item, IPers.PRESERVED_TAGS)
end

IPers.CAN_TYPE = "Base.TinCanEmpty"
-- Sealed cans that the rules below get wrong: one that doesn't leave the usual tin can, and the tin of caviar, which vanilla
-- doesn't call CannedFood. Caviar is eaten straight from it, and vanilla leaves no tin.
IPers.SEALED_IN = { ["Base.WaterRationCan"] = "Base.WaterRationCanEmpty", ["Base.Caviar"] = IPers.CAN_TYPE }
-- What the opened version of a sealed can or jar leaves behind, or nil if there's no such version, or it leaves nothing. It's
-- told by its name: CannedCornOpen, CannedRoe_Open, or OpenBeans.
local function leftByOpened(fullType)
    local module, name = fullType:match("^(.-%.)(.+)$")
    for _, openedType in ipairs(module and { fullType .. "Open", fullType .. "_Open", module .. "Open" .. name } or {}) do
        local opened = IPers.sampleOf(openedType)
        local empty = opened and instanceof(opened, "Food") and IPers.emptyType(opened)
        if empty then return empty end
    end
    return nil
end

-- What sealed food is in, by type: false for none. CannedFood in an item's script, which getStringItemType tells, isn't enough
-- by itself: other mods also set it for candy packs and for glass jars. So the opened version decides, or else metal.
local sealedIn = {}
local function sealedType(item)
    local fullType = item:getFullType()
    if sealedIn[fullType] == nil then
        ---@type any
        local container = false
        if IPers.isPreservedJar(item) then
            container = IPers.JAR_TYPE
        elseif IPers.SEALED_IN[fullType] then
            container = IPers.SEALED_IN[fullType]
        elseif instanceof(item, "Food") and item:getStringItemType() == "CannedFood" then
            container = leftByOpened(fullType) or (item:hasMetal() and IPers.CAN_TYPE) or false
        end
        sealedIn[fullType] = container
    end
    return sealedIn[fullType] or nil
end

-- The type of the container an item is, with something in it: what it leaves when it's used up, or for a sealed can or jar,
-- once it's been opened and emptied. nil for other items.
function IPers.containerType(item)
    return IPers.emptyType(item) or sealedType(item)
end

-- A can or jar of food that hasn't been opened yet.
function IPers.isSealed(item)
    return not IPers.emptyType(item) and sealedType(item) ~= nil
end

-- The empty container to ask about the food in it, or nil: for an item that isn't food, food that leaves food (a pumpkin its
-- seeds), dough, and what's listed or stated by itself.
function IPers.heldIn(item)
    if not IPers.isFood(item) or IPers.hasStatedMaterials(item) then return nil end
    local container = IPers.containerType(item)
    if not container or knownMaterials(item) or softMaterial(item) then return nil end
    local sample = IPers.sampleOf(container)
    return sample and not IPers.isFood(sample) and sample or nil
end

-- Flesh and plants: food, severed heads, and the trophy made of one.
function IPers.isFleshOrPlant(item)
    local materials = IPers.materialsOf(item)
    return materials.flesh == true or materials.plant == true
end

-- Food whose markings don't go to what's made of it: they're on what it's packed in, or cut up with it.
function IPers.losesMarksInCraft(item)
    if IPers.isFleshOrPlant(item) then return true end
    if not IPers.isFood(item) then return false end
    if IPers.heldIn(item) or IPers.containerPart(item) then return true end
    return (knownMaterials(item) or listedMaterial(item)) ~= nil
end

-- metal, bone, or hard: clothing with hard parts, and everything else that's neither soft nor in the lists
-- above.
local function hasHardPart(item)
    if isClothing(item) then
        if isPseudoClothing(item) or hasFabric(item) or isSoftType(item) then return false end
        return not IPers.SOFT_ONLY_LOCATIONS[bodyLocation(item)]
    end
    for _, cls in ipairs(IPers.NO_HARD_PARTS_CLASSES) do
        if instanceof(item, cls) then return false end
    end
    if IPers.NO_HARD_PARTS_CATEGORIES[item:getDisplayCategory() or ""] and not IPers.isMagazine(item)
        and not IPers.isBone(item) and not IPers.isAerosol(item) then
        return false
    end
    -- Toolboxes, crates, and cases aren't wearable, so they aren't soft goods.
    return not isSoftGood(item)
end

-- What other mods say their items are made of (section 6).
local materialsByType = {} -- { [full type] = set of materials }
local materialsByTag = {} -- { { tag = ItemTag, set = set of materials }, ... }

-- Puts what the item's entries in byTag say into set. Returns true if there were any.
local function addFromTags(item, byTag, set)
    local found = false
    for _, entry in ipairs(byTag) do
        if item:hasTag(entry.tag) then
            found = true
            for name in pairs(entry.set) do set[name] = true end
        end
    end
    return found
end

-- What another mod says the item is made of, as a new set, or nil: by type, else by all of the item's tags together.
local function statedMaterials(item)
    local materials = {}
    local set = materialsByType[item:getFullType()]
    if set then
        for name in pairs(set) do materials[name] = true end
        return materials
    end
    return addFromTags(item, materialsByTag, materials) and materials or nil
end

function IPers.hasStatedMaterials(item) return statedMaterials(item) ~= nil end

-- What the item is made of, as a set: { metal = true, cloth = true }. Metal is what vanilla counts as containing metal
-- (InventoryItem.hasMetal: a MetalValue or the HasMetal tag), so also wooden weapons with metal parts. An item of soft
-- material only has a hard material too where that's stated: in ITEM_MATERIALS, by its armor sound, or by another mod.
-- What another mod says comes first, and replaces all of it, ITEM_MATERIALS included.
function IPers.materialsOf(item)
    local stated = statedMaterials(item)
    if stated then return stated end
    local materials = {}
    if hasSoftPart(item) then materials.cloth = true end
    local listed = knownMaterials(item)
    if listed then
        for _, name in ipairs(listed) do materials[name] = true end
        return materials
    end
    local soft = softMaterial(item)
    if soft then
        materials[soft] = true
    elseif IPers.heldIn(item) then
        return IPers.materialsOf(IPers.heldIn(item))
    elseif hasHardPart(item) then
        if item:hasMetal() then materials.metal = true end
        if IPers.isBone(item) then materials.bone = true end
        if not (materials.metal or materials.bone) then materials.hard = true end
    end
    return materials
end

-- 2. Rules --------------------------------------------------------------------------------------------------
-- An item takes a marking type if it has one of the materials it needs, and none that rule it out.
IPers.ETCHABLE = { "metal", "stone", "glass", "ceramic", "bone", "wood", "hard" }
IPers.MARKING_RULES = {
    [IPers.METHOD_ETCH] = { needs = IPers.ETCHABLE },
    [IPers.METHOD_SCORE] = { needs = IPers.SCORABLE },
    [IPers.METHOD_WELD] = { needs = { "metal" } },
    [IPers.METHOD_EMBROIDER] = { needs = { "cloth" } },
    [IPers.METHOD_PAINT] = {
        needs = { "metal", "stone", "glass", "ceramic", "bone", "wood", "hard", "cloth", "clay", "wax", "cardboard",
            "leather", "plastic", "rubber", "paper", "film", "cord" },
        ruledOutBy = { "dough", "flesh", "plant" }, -- it's food
    },
}

local function contains(names, name)
    for _, n in ipairs(names) do
        if n == name then return true end
    end
    return false
end

-- The first of the listed materials in the set, or nil.
local function firstOf(names, materials)
    for _, name in ipairs(names) do
        if materials[name] then return name end
    end
    return nil
end

-- The first of the item's knownMaterials that's one of names, or nil if there's none, or another mod says what it's made of.
local function firstListed(item, names)
    local listed = knownMaterials(item)
    if not listed or statedMaterials(item) then return nil end
    for _, material in ipairs(listed) do
        for _, name in ipairs(names) do
            if name == material then return material end
        end
    end
    return nil
end

-- Skill each material trains and speeds up (Perks field names).
IPers.SCORING_PERKS = { clay = "Pottery", dough = "Cooking", wax = "Carving", cardboard = "Carving", leather = "Tailoring",
    plastic = "Carving", rubber = "Carving", flesh = "Butchering", plant = "Farming" } -- Farming: Agriculture in game
IPers.ETCHING_PERKS = { metal = "Blacksmith", stone = "Masonry", glass = "Glassmaking", ceramic = "Pottery",
    bone = "Carving", wood = "Carving", hard = "Carving" }

-- The material an item is etched as, for the skill only. It doesn't change which markings the item takes: a car door is
-- metal here, but vanilla doesn't count it as containing metal, so it can't be weld-marked. Most come from vanilla's data
-- (etchingMaterial). Listed here are those it gets wrong or says nothing about.
IPers.ETCHING_TYPES = {}
for material, names in pairs({
    metal = "Jack LugWrench TirePump Pliers IceAxe SprayPaint Cashbox HandDrill CarvingFork2 Spatula UnusableMetal "
        .. "HolePuncher CanPipe Gaffhook Hat_HeadMirrorDOWN Hat_HeadMirrorUP JigLure SCBA SCBA_notank Flightcase "
        .. "VanSeatsTrunk2",
    ceramic = "MugWhite Mugl MugSpiffo Plate Teacup Bowl CookieJar CookieJar_Bear PotScrubberFrog ClayJarGlazed "
        .. "CanteenClay IronBarMold IronIngotMold SteelBarMold SteelIngotMold",
    glass = "GlassShiv Molotov SnowGlobe Perfume Cologne GunPowder", -- gunpowder comes in a jar
    stone = "FlatStone LargeStone HammerStone FlintKnife StoneKnifeLong AxeStone StoneAxeLarge StoneMaul Mace_Stone "
        .. "LongMace_Stone Crystal Crystal_Large MortarPestle NecklaceLong_Amber Necklace_YingYang",
    -- Mostly wood, but vanilla counts them as containing metal. Nailed bats and such are told by their recipes.
    wood = "SpearCrude SpearCrudeLong SpearFightingKnife SpearHuntingKnife SpearKnife SpearKnifeSmall SpearLargeKnife "
        .. "SpearLong SpearScissors SpearScrapKnife SpearScrewdriver SpearShort SpearSteakKnife Rake LeafRake "
        .. "WoodenMallet BucketWood Banjo GuitarElectric GuitarElectricBass Splint Broom_BarbedWire "
        .. "IceHockeyStick_BarbedWire Plunger_BarbedWire LongHandle_Railspike TreeBranch_Railspike ShortBat_RailSpike "
        .. "TableLeg_Chain",
}) do
    for name in names:gmatch("%S+") do IPers.ETCHING_TYPES["Base." .. name] = material end
end
-- Lua patterns on the full type, for items with many versions.
IPers.ETCHING_PATTERNS = {
    -- Car parts, paint cans, and homemade bombs.
    { "^Base%.%a+GasTank%d$", "metal" }, { "^Base%.%a+CarMuffler%d$", "metal" }, { "^Base%.%a+Suspension%d$", "metal" },
    { "^Base%.BigTrunk%d$", "metal" }, { "^Base%.NormalTrunk%d$", "metal" }, { "^Base%.SmallTrunk%d$", "metal" },
    { "^Base%.TrailerTrunk%d$", "metal" }, { "^Base%.%a+Door%d$", "metal" }, { "^Base%.RearCarDoorDouble%d$", "metal" },
    { "^Base%.HoodOrnament_", "metal" }, { "^Base%.Paint%u%l+$", "metal" }, { "^Base%.PaintLight%a+$", "metal" },
    { "^Base%.PipeBomb", "metal" }, { "^Base%.Aerosolbomb", "metal" }, { "^Base%.NoiseTrap", "metal" },
    { "^Base%.FlameTrap", "metal" }, { "^Base%.SmokeBomb", "metal" },
    { "^Base%.ChristmasOrnament_", "glass" }, { "^Base%.LightBulb", "glass" },
    { "^Base%.CeramicCrucible", "ceramic" }, -- also with iron, steel, or glass in them
}
-- Vanilla's tags that say what an item is made of.
IPers.ETCHING_TAGS = { { "GLASS", "glass" }, { "STONE", "stone" }, { "WHETSTONE", "stone" } }

-- 3. Never --------------------------------------------------------------------------------------------------
-- Bundles: a clump of separate items tied or stacked together (strip and rag bundles, twigs, rope and
-- wire stacks, log stacks, firewood, money). Never markable: unbundling makes new items anyway. Lua
-- patterns on the full type.
IPers.BUNDLE_PATTERNS = { "Bundle$", "Stacks?%d*$" }

function IPers.isBundle(item)
    local fullType = item:getFullType()
    for _, pattern in ipairs(IPers.BUNDLE_PATTERNS) do
        if fullType:match(pattern) then return true end
    end
    return false
end

-- Other items that are never markable: adhesive bandages (thin, temporary, and a marking would make a
-- weak bandage weaker), and what has nothing firm to mark: loose fibers, tobacco, cotton balls, poultices, tissues,
-- sponges, cold packs, charcoal, fishing nets, Christmas greenery, and frogs.
IPers.UNMARKABLE_TYPES = {}
for name in ("Bandaid FurTuft_Black FurTuft_Browndark FurTuft_Brownlight FurTuft_Grey FurTuft_White DryerLint FlaxBroken "
    .. "FlaxDried FlaxHeckled FlaxScutched FlaxTow HempBroken HempScutched Dogbane WoolRaw TobaccoLoose TobaccoDried "
    .. "CottonBalls AlcoholedCottonBalls ComfreyCataplasm PlantainCataplasm WildGarlicCataplasm Tissue Sponge Coldpack "
    .. "Charcoal CharcoalCrafted Coke FishingNet BrokenFishingNet FishingTrash ChristmasHanging ChristmasWreath "
    .. "Frog"):gmatch("%S+") do
    IPers.UNMARKABLE_TYPES["Base." .. name] = true
end

-- Thread, fishing line, twine, wire, steel wool (a mesh of fine wire), tape, zip ties, rubber bands, drinking
-- straws, and twigs: too thin to mark.
IPers.THIN_TAGS = { "THREAD", "FISHING_LINE", "TWINE", "WIRE" }
IPers.THIN_TYPES = {
    ["Base.String"] = true, ["Base.Yarn"] = true, ["Base.AnimalSinew"] = true, ["Base.ElectricWire"] = true,
    ["Base.BarbedWire"] = true, ["Base.SteelWool"] = true, ["Base.DuctTape"] = true,
    ["Base.Scotchtape"] = true, ["Base.FiberglassTape"] = true, ["Base.Zipties"] = true, ["Base.RubberBand"] = true,
    ["Base.Straw2"] = true, ["Base.Twigs"] = true,
}

function IPers.isThin(item)
    return IPers.THIN_TYPES[item:getFullType()] == true or hasAnyTag(item, IPers.THIN_TAGS)
end

-- Too small to mark: seeds, needles, fishing hooks, tiny hardware, cut gems, buttons, splinters, cap gun caps, cocktail
-- umbrellas, and quicklime and glitter, piles of tiny particles. A list, not a weight limit: keys, coins, and business cards weigh as little, and can be marked.
IPers.TINY_TAGS = { "IS_SEED", "SEWING_NEEDLE", "FISHING_HOOK" }
IPers.TINY_TYPES = {
    ["Base.Nails"] = true, ["Base.Screws"] = true, ["Base.Paperclip"] = true, ["Base.GoldScrap"] = true,
    ["Base.SilverScrap"] = true, ["Base.GolfTee"] = true, ["Base.CigaretteSingle"] = true,
    ["Base.CigaretteRolled"] = true, ["Base.Cigarillo"] = true, ["Base.SutureNeedle"] = true,
    ["Base.Amethyst"] = true, ["Base.Diamond"] = true, ["Base.Emerald"] = true, ["Base.Ruby"] = true,
    ["Base.Sapphire"] = true, ["Base.Quicklime"] = true, ["Base.Button"] = true, ["Base.Splinters"] = true,
    ["Base.CapGunCap"] = true, ["Base.CocktailUmbrella"] = true, ["Base.Clitter"] = true, -- vanilla's name for glitter
}

-- Vanilla also tags what can be planted whole as a seed, such as potatoes and corn. Those are plants.
local function isWholePlant(item)
    local stated = statedMaterials(item)
    if stated then return stated.plant == true end
    return (listedMaterial(item) or foodMaterial(item)) == "plant"
end

function IPers.isTiny(item)
    if isWholePlant(item) then return false end
    return IPers.TINY_TYPES[item:getFullType()] == true or hasAnyTag(item, IPers.TINY_TAGS)
end

-- Items placed through their own systems rather than as moveables: traps turn into a trap object and
-- come back as a fresh item (TrapBO:create, ISRemoveTrapAction:complete).
IPers.PLACED_TYPES = {
    ["Base.TrapBox"] = true, ["Base.TrapCage"] = true, ["Base.TrapCrate"] = true, ["Base.TrapMouse"] = true,
    ["Base.TrapSnare"] = true, ["Base.TrapStick"] = true,
}

-- Placeable items: furniture, appliances, TVs, radios, placed tents, unpacked sleeping bags, hide rugs
-- (the Moveable class, Radio included, with a world sprite), generators (a script world sprite), and
-- PLACED_TYPES. Nothing shows markings or a name on a placed object. Most items also lose them, or have them hidden, when
-- they're placed and picked up (ISMoveableSpriteProps, ISTakeGenerator). TVs, radios, and trophies don't: see
-- keepsMarksPlaced.
function IPers.isPlaceable(item)
    if IPers.PLACED_TYPES[item:getFullType()] then return true end
    if nonEmpty(item:getWorldObjectSprite()) then return true end
    return instanceof(item, "Moveable") and nonEmpty(item:getWorldSprite())
end

-- Placeable radios, walkie-talkies, ham radios, and TVs: Radios.lua keeps their names and markings through placing
-- and picking up, so they can be marked and renamed. Not a TV of several tiles (vanilla has none, a mod might):
-- vanilla finds the item to place by its name (ISMoveableSpriteProps:findInInventoryMultiSprite).
function IPers.isPlaceableRadio(item)
    if not instanceof(item, "Radio") or not IPers.isPlaceable(item) then return false end
    local sprite = nonEmpty(item:getWorldSprite()) and getSprite(item:getWorldSprite())
    return not (sprite and sprite:getSpriteGrid())
end

-- Placeable items that Radios.lua keeps the name and markings of: the radios and TVs above, and trophies.
function IPers.keepsMarksPlaced(item)
    return IPers.isPlaceableRadio(item) or IPers.isTrophy(item)
end

-- Lua patterns on the full type for items that a craft unpacks before use: packed tents and sleeping bags.
IPers.CRAFT_USE_PATTERNS = { "_Packed$" }

function IPers.isPacked(item)
    local fullType = item:getFullType()
    for _, pattern in ipairs(IPers.CRAFT_USE_PATTERNS) do
        if fullType:match(pattern) then return true end
    end
    return false
end

-- Items that have to go through crafting to be used or moved: a double-click recipe (opening a box, carton,
-- or pack, unstacking a bundle) or CRAFT_USE_PATTERNS. Most of these crafts take one item apart into many, so
-- markings would be lost. Lighting and putting out a candle or lantern, and opening a seed packet, are such
-- recipes too, but keep the markings (carryLight, isSamePacket).
function IPers.isCraftUsed(item)
    if IPers.isPacked(item) then return true end
    return nonEmpty(item:getDoubleClickRecipe()) and not IPers.isFlameSource(item) and not IPers.isSeedPacket(item)
end

-- Bundles, placeable items (not radios, TVs, and trophies), craft-used items, thin and tiny items, and UNMARKABLE_TYPES: no
-- etching, scoring, embroidery, or painting, whatever else matches.
function IPers.isUnmarkable(item)
    return IPers.UNMARKABLE_TYPES[item:getFullType()] == true or IPers.isBundle(item)
        or (IPers.isPlaceable(item) and not IPers.keepsMarksPlaced(item))
        or IPers.isCraftUsed(item) or IPers.isThin(item) or IPers.isTiny(item)
end

-- Rename: any item but placeable ones, which come back from the world as a fresh item with its
-- default name (not radios, TVs, and trophies), and packed ones, which unpack into a placeable item.
function IPers.isRenamable(item)
    if IPers.isPacked(item) then return false end
    return not IPers.isPlaceable(item) or IPers.keepsMarksPlaced(item)
end

-- Welding: hard goods that vanilla counts as containing metal (InventoryItem.hasMetal: a MetalValue or the HasMetal
-- tag), so also wooden weapons with metal parts. Not items that count only for a small metal part, or that a torch
-- would ruin or set off: aerosol cans, electronics, and the lists below. Those get no weld options at all. Only what a
-- player can change (weldRisk) greys them out and says why.
-- Vanilla puts electronics in many display categories (a calculator is Household), so its tags count too.
IPers.NOT_WELDABLE_CATEGORIES = { Electronics = true }
IPers.NOT_WELDABLE_TAGS = { "MISC_ELECTRONIC", "USES_BATTERY", "FLASHLIGHT", "OPTICS", "MAGNIFIER", "CAMERA",
    "START_FIRE", "LIGHTER_FLUID", "IS_FIRE_TINDER" } -- lighters and fire starters, their fluid, and thin metal that burns
IPers.NOT_WELDABLE_CLASSES = { "AlarmClock", "AlarmClockClothing" } -- clocks, and pocket and wrist watches
IPers.NOT_WELDABLE_TYPES = {}
for name in ("WoodenMallet Splint StoneMaul StoneAxeLarge Mace_Stone Cudgel_Bone Banjo GuitarElectric "
    .. "GuitarElectricBass WoodenCrudeBenchVisePartsMold ClayCrudeBenchVisePartsMold "
    .. "GasmaskFilter GasmaskFilterCrafted BBQStarterFluid Laser TritiumSights "
    .. "CarBatteryCharger Timer Stethoscope CompassDirectional WeldingRods Clipboard PenFancy"):gmatch("%S+") do
    IPers.NOT_WELDABLE_TYPES["Base." .. name] = true
end
-- Lua patterns on the full type: specimen jars, clay crucibles, bone and wooden knitting needles, umbrellas, glasses,
-- and car batteries.
IPers.NOT_WELDABLE_PATTERNS = { "^Base%.Specimen_", "^Base%.CeramicCrucible", "^Base%.KnittingNeedles_",
    "^Base%.Umbrella", "^Base%.ClosedUmbrella", "^Base%.Glasses", "^Base%.CarBattery%d*$" }

local function isNeverWeldable(item)
    if IPers.isAerosol(item) or IPers.isFood(item) then return true end -- a torch would burn the food
    local fullType = item:getFullType()
    if IPers.isElectricalProduct(fullType) then return true end
    if IPers.NOT_WELDABLE_TYPES[fullType] or IPers.NOT_WELDABLE_CATEGORIES[item:getDisplayCategory() or ""] then
        return true
    end
    if hasAnyTag(item, IPers.NOT_WELDABLE_TAGS) then return true end
    for _, class in ipairs(IPers.NOT_WELDABLE_CLASSES) do
        if instanceof(item, class) then return true end
    end
    for _, pattern in ipairs(IPers.NOT_WELDABLE_PATTERNS) do
        if fullType:match(pattern) then return true end
    end
    return false
end

-- Marking type -> function(item) that returns true if the item never takes it, whatever it's made of.
IPers.NEVER_TAKES = { [IPers.METHOD_WELD] = isNeverWeldable }

-- Marking types that other mods ruled out for their items (section 6).
local blockedByType = {} -- { [full type] = set of marking types }
local blockedByTag = {} -- { { tag = ItemTag, set = set of marking types }, ... }

local function isBlocked(item, method)
    local set = blockedByType[item:getFullType()]
    if set and set[method] then return true end
    for _, entry in ipairs(blockedByTag) do
        if entry.set[method] and item:hasTag(entry.tag) then return true end
    end
    return false
end

-- 4. Not now, or not that removal ---------------------------------------------------------------------------
-- Metal items filled with fuel or pressurized gas: weldable only once they're empty (no uses left).
IPers.WELD_WHEN_EMPTY_TYPES = {
    ["Base.BlowTorch"] = true, ["Base.PropaneTank"] = true, ["Base.Propane_Refill"] = true,
    ["Base.Lantern_Propane"] = true, ["Base.Oxygen_Tank"] = true, ["Base.Extinguisher"] = true,
}
for _, kind in ipairs({ "", "_Copper", "_Forged", "_Gold", "_Silver" }) do
    IPers.WELD_WHEN_EMPTY_TYPES["Base.Lantern_Hurricane" .. kind] = true
    IPers.WELD_WHEN_EMPTY_TYPES["Base.Lantern_Hurricane" .. kind .. "Lit"] = true
end

-- Alcohol content from which a liquid burns. Vanilla's spirits are 0.4, cologne 0.7, perfume 0.8, and rubbing alcohol
-- 1.0; wine and beer are well under.
IPers.FLAMMABLE_ALCOHOL = 0.4

-- Why a torch near the item could start a fire or an explosion now: "Filled" (WELD_WHEN_EMPTY_TYPES),
-- "Gasoline" (any amount, also mixed), "Alcohol" (the whole mixture is strong enough, by the same formula as vanilla's
-- disinfecting in ISHealthPanel), or nil. No welding and no removing welds then.
function IPers.weldRisk(item)
    if IPers.WELD_WHEN_EMPTY_TYPES[item:getFullType()] and item:getCurrentUses() > 0 then return "Filled" end
    local fc = Fluid and item:getFluidContainer()
    if not fc or fc:getAmount() <= 0 then return nil end
    if fc:contains(Fluid.Petrol) then return "Gasoline" end
    -- The container's alcohol is the total of its liquids. The 0.001 is for rounding.
    if fc:getProperties():getAlcohol() / fc:getAmount() + 0.001 >= IPers.FLAMMABLE_ALCOHOL then return "Alcohol" end
    return nil
end

-- Paint can't be scrubbed off an item, or a part, that gasoline and scrubbing would ruin: paper, cardboard, clay (unfired
-- pottery too), dough, and wax (gasoline dissolves it), and pictures. DELICATE_TYPES is for other mods' items.
IPers.DELICATE_MATERIALS = { "paper", "cardboard", "clay", "dough", "wax" }
IPers.DELICATE_TYPES = {}
-- Lua patterns on the full type.
IPers.DELICATE_PATTERNS = { "^Base%.%a+Pic$" }

-- mark: the painting, which goes by what it's on and the material it was made in. Without one, the whole item counts.
function IPers.isDelicate(item, mark)
    local target, material = mark and IPers.markTarget(item, mark) or item, mark and IPers.markMaterial(item, mark)
    local materials = material and { [material] = true } or IPers.materialsOf(target)
    if firstOf(IPers.DELICATE_MATERIALS, materials) then return true end
    local fullType = item:getFullType()
    if IPers.DELICATE_TYPES[fullType] then return true end
    for _, pattern in ipairs(IPers.DELICATE_PATTERNS) do
        if fullType:match(pattern) then return true end
    end
    return false
end

-- 5. The answers --------------------------------------------------------------------------------------------
-- Does the item never take the marking type, whatever it's made of?
function IPers.isRuledOut(item, method)
    local never = IPers.NEVER_TAKES[method]
    return (never ~= nil and never(item)) or isBlocked(item, method)
end

-- The materials the marking type can be made in on the item, taken as one piece: a list, the default first. Empty if it
-- doesn't take it. A hard material that isn't stated is the one it's etched as. Paint on leather is on the leather: the
-- cloth is the lining.
function IPers.materialChoices(item, method)
    local rule, out = IPers.MARKING_RULES[method], {}
    if not rule or not item or IPers.isUnmarkable(item) or IPers.isRuledOut(item, method) then return out end
    local container = IPers.heldIn(item)
    if container then return IPers.materialChoices(container, method) end
    local materials = IPers.materialsOf(item)
    if rule.ruledOutBy and firstOf(rule.ruledOutBy, materials) then return out end
    local stated = IPers.hasStatedMaterials(item)
    local listed = not stated and knownMaterials(item) or nil
    local seen = {}
    local function add(names)
        for _, name in ipairs(names) do
            if materials[name] and contains(rule.needs, name) and not (name == "cloth" and seen.leather) then
                if not stated and not listed and method ~= IPers.METHOD_WELD and contains(IPers.ETCHABLE, name) then
                    name = IPers.etchingMaterial(item)
                end
                if not seen[name] then out[#out + 1] = name end
                seen[name] = true
            end
        end
    end
    add(listed or {})
    add(rule.needs)
    if seen.leather and seen.cloth then -- the cloth came first
        for i, name in ipairs(out) do
            if name == "cloth" then
                table.remove(out, i)
                break
            end
        end
    end
    return out
end

-- Is the material (also "metal" for a car door, see etchingMaterial) one the item has, taken as one piece?
function IPers.hasMaterial(item, material)
    if IPers.materialsOf(item)[material] then return true end
    return contains(IPers.ETCHABLE, material) and #IPers.materialChoices(item, IPers.METHOD_ETCH) > 0
        and IPers.etchingMaterial(item) == material
end

-- Does the item, or one of its parts, take the marking type (METHOD_ETCH and so on)?
function IPers.takesMarking(item, method)
    return #IPers.spots(item, method) > 0
end

function IPers.isEtchable(item) return IPers.takesMarking(item, IPers.METHOD_ETCH) end
function IPers.isScorable(item) return IPers.takesMarking(item, IPers.METHOD_SCORE) end
function IPers.isWeldable(item) return IPers.takesMarking(item, IPers.METHOD_WELD) end
function IPers.isEmbroiderable(item) return IPers.takesMarking(item, IPers.METHOD_EMBROIDER) end
function IPers.isPaintable(item) return IPers.takesMarking(item, IPers.METHOD_PAINT) end

-- The material the item is scored as by default (one of SCORABLE), or nil if it can't be scored.
function IPers.scoringMaterial(item)
    local spot = IPers.spots(item, IPers.METHOD_SCORE)[1]
    return spot and spot.materials[1]
end

-- The Perks entry scoring this item trains, or nil. material: the one it's scored in, nil for the default.
function IPers.scoringPerk(item, material)
    local name = IPers.SCORING_PERKS[material or IPers.scoringMaterial(item) or ""]
    return name and Perks and Perks[name] or nil
end

-- The material the item, taken as one piece, is etched as (one of ETCHABLE) by default, which decides the skill. The first that says something counts:
--   another mod (setMaterials); a mix goes by the first in ETCHABLE
--   what the food is in (heldIn)
--   ITEM_MATERIALS, else the armor sound (ARMOR_SOUNDS); a mix goes by the first listed
--   ETCHING_TYPES and ETCHING_PATTERNS
--   bone (isBone), and vanilla's tags for glass and stone (ETCHING_TAGS)
--   fired pottery: there's an unfired version of it
--   the XP for crafting it (RecipeMaterials.lua)
--   metal: what vanilla counts as containing metal
-- "hard" if nothing does.
function IPers.etchingMaterial(item)
    local stated = statedMaterials(item)
    if stated then return firstOf(IPers.ETCHABLE, stated) or "hard" end
    local container = IPers.heldIn(item)
    if container then return IPers.etchingMaterial(container) end
    local listed = firstListed(item, IPers.ETCHABLE)
    if listed then return listed end
    local fullType = item:getFullType()
    if IPers.ETCHING_TYPES[fullType] then return IPers.ETCHING_TYPES[fullType] end
    for _, entry in ipairs(IPers.ETCHING_PATTERNS) do
        if fullType:match(entry[1]) then return entry[2] end
    end
    if IPers.isBone(item) then return "bone" end
    for _, entry in ipairs(IPers.ETCHING_TAGS) do
        if hasAnyTag(item, { entry[1] }) then return entry[2] end
    end
    if getScriptManager():getItem(fullType .. "Unfired") then return "ceramic" end
    return IPers.craftedMaterial(fullType) or (item:hasMetal() and "metal") or "hard"
end

-- The Perks entry etching this item trains. material: the one it's etched in, nil for the default.
function IPers.etchingPerk(item, material)
    return Perks[IPers.ETCHING_PERKS[material or IPers.etchingMaterial(item)]] or Perks.Carving
end

-- How a marking on the item is scratched out: METHOD_ETCH or METHOD_SCORE, which decides the tools, the wear, and the
-- sandbox option, or nil if it can't be cut out. It goes by the part the marking is on and the material it was made in: one
-- on fabric can't be cut out. For one without a material, an etching or scoring goes by its own method. Anything else, such
-- as a painting, goes by what the part takes: if that's both, by scoring, the gentler one, unless the sandbox has it off.
-- So does an etching on an item that can only be scored, such as one from before the mod knew its material.
function IPers.scratchMethod(item, mark)
    if IPers.isUnmarkable(item) then return nil end
    local target, material = IPers.markTarget(item, mark), IPers.markMaterial(item, mark)
    local etch, score = IPers.isEtchable(target), IPers.isScorable(target)
    if material then
        if contains(IPers.SCORABLE, material) then return score and IPers.METHOD_SCORE or nil end
        return etch and contains(IPers.ETCHABLE, material) and IPers.METHOD_ETCH or nil
    end
    if not (etch and score) then
        return etch and IPers.METHOD_ETCH or score and IPers.METHOD_SCORE or nil
    end
    local own = IPers.methodOf(mark)
    if own == IPers.METHOD_ETCH or own == IPers.METHOD_SCORE then return own end
    return IPers.option("EnableScoring") and IPers.METHOD_SCORE or IPers.METHOD_ETCH
end

-- 6. For other mods -----------------------------------------------------------------------------------------
-- Call these from media/lua/shared, so that the client and the server agree, in Events.OnGameBoot: by then every mod's
-- Lua has loaded. A call with a mistake in it changes nothing, returns false, and says why in the console, also without
-- debug mode.
--   setMaterials("MyMod.Jug", "plastic")               what an item type is made of, in place of what the mod works out
--   setMaterialsByTag("mymod:plastic", "plastic")      the same for all items with a tag of your own
--   block("MyMod.Radar", "weld")                       marking types it never takes, or "all"
--   blockByTag("mymod:electronic", "weld")             the same for all items with a tag of your own
--   setParts("MyMod.Trident", "head:MyMod.TridentHead", "handle:Base.LongStick")    what it consists of (PartList.lua)
IPers.MATERIALS = { "metal", "bone", "wood", "stone", "glass", "ceramic", "hard", "cloth", "paper", "film",
    "cord" }
for _, name in ipairs(IPers.SCORABLE) do IPers.MATERIALS[#IPers.MATERIALS + 1] = name end
IPers.MARKING_TYPES = { IPers.METHOD_ETCH, IPers.METHOD_SCORE, IPers.METHOD_WELD, IPers.METHOD_EMBROIDER,
    IPers.METHOD_PAINT }

local function say(func, target, message)
    print("[ItemPersonalization] " .. func .. "(" .. tostring(target) .. "): " .. message)
end

-- The arguments as a set, or nil and what's wrong with them. known: the names allowed.
local function toSet(known, ...)
    local count = select("#", ...) -- counts a nil too, such as a misspelled variable
    local set = {}
    for i = 1, count do
        local name = select(i, ...)
        if not contains(known, name) then
            return nil, "unknown name " .. tostring(name) .. ". Use: " .. table.concat(known, ", ")
        end
        set[name] = true
    end
    if count == 0 then return nil, "no names given. Use: " .. table.concat(known, ", ") end
    return set
end

local BLOCKABLE = { "all" }
for _, method in ipairs(IPers.MARKING_TYPES) do BLOCKABLE[#BLOCKABLE + 1] = method end

local function toMethods(...)
    local set, problem = toSet(BLOCKABLE, ...)
    if not set then return nil, problem end
    if set.all then
        set = {}
        for _, method in ipairs(IPers.MARKING_TYPES) do set[method] = true end
    end
    return set
end

local function typeProblem(fullType)
    if type(fullType) == "string" and fullType:match("^[^%.]+%..+$") then return nil end
    return "not a full item type, such as MyMod.Jug"
end

-- The ItemTag with that id, or nil and what's wrong. A tag that isn't registered must never get through: the game puts
-- nil in the tags of an item whose script names one, so hasTag(nil) is true for all such items (Item.DoParam, build
-- 27379912). Vanilla's tags would change the items of vanilla and of other mods.
local function findTag(id)
    local namespace = type(id) == "string" and id:match("^([^:]+):.+$")
    if not namespace then return nil, "not a tag id, such as mymod:plastic" end
    if namespace:lower() == "base" then return nil, "vanilla's tags can't be used here, only a mod's own" end
    local tag = ItemTag.get(ResourceLocation.of(id))
    if not tag then return nil, "no such tag. Register it in your mod's media/registries.lua" end
    return tag
end

local function entryFor(byTag, tag)
    for _, entry in ipairs(byTag) do
        if entry.tag == tag then return entry end
    end
    local entry = { tag = tag, set = {} }
    byTag[#byTag + 1] = entry
    return entry
end

-- The materials replace those of an earlier call for the same type.
function IPers.setMaterials(fullType, ...)
    local set, problem = toSet(IPers.MATERIALS, ...)
    problem = typeProblem(fullType) or problem
    if problem or not set then
        say("setMaterials", fullType, problem)
        return false
    end
    materialsByType[fullType] = set
    return true
end

-- An item with several such tags has all of their materials. If more than one can be scored, the first in SCORABLE
-- counts. setMaterials for the item's type beats its tags.
function IPers.setMaterialsByTag(tagId, ...)
    local set, problem = toSet(IPers.MATERIALS, ...)
    local tag, tagProblem = findTag(tagId)
    problem = tagProblem or problem
    if problem or not set then
        say("setMaterialsByTag", tagId, problem)
        return false
    end
    entryFor(materialsByTag, tag).set = set
    return true
end

-- Adds to what earlier calls blocked.
function IPers.block(fullType, ...)
    local set, problem = toMethods(...)
    problem = typeProblem(fullType) or problem
    if problem or not set then
        say("block", fullType, problem)
        return false
    end
    blockedByType[fullType] = blockedByType[fullType] or {}
    for method in pairs(set) do blockedByType[fullType][method] = true end
    return true
end

function IPers.blockByTag(tagId, ...)
    local set, problem = toMethods(...)
    local tag, tagProblem = findTag(tagId)
    problem = tagProblem or problem
    if problem or not set then
        say("blockByTag", tagId, problem)
        return false
    end
    local entry = entryFor(blockedByTag, tag)
    for method in pairs(set) do entry.set[method] = true end
    return true
end
