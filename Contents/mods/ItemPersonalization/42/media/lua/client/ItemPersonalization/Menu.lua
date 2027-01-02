-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: inventory right-click menu.

    Adds a "Personalize" submenu (OnFillInventoryObjectContextMenu) with:
      Rename...               any item but placeable and packed ones (isRenamable); same mechanism as vanilla's Rename
                              (client side + syncItemFields)
      Restore Original Name   when the item has a custom name and its script has a display name
      Rename Stack (n)...     when several items of the same type and name are picked (a whole stack), and
      Restore Original Names  the same for all of them
    All are greyed out on literature someone else locked (vanilla's journal lock, written ID cards).
    One option per method adds a marking. The player describes it, with any words in double quotes:
      Etch...                 "Etched with <description>."  (hard goods, needs an etching tool)
      Score...                "Scored with <description>."  (clay, dough, cardboard and books, leather, plastic,
                              rubber; same tools,
                              + clay tool on clay and dough)
      Scratch Out >           one entry per etching, scoring, or painting still readable (items that can be
                              etched or scored)
      Weld-mark...            "Welded with <description>."  (metal hard goods, needs a welding torch, rods, and mask)
      Remove Weld-mark >      one entry per weld; removes it (welding torch and mask, may damage the item)
      Embroider...            "Embroidered with <description>." in the thread's color  (clothing and soft goods, needle
                              + thread). With several threads: Embroider >, one entry per type and color
      Unpick >                one entry per embroidery; removes it (needle, scissors, razor, knife, or awl)
      Paint >                 one entry per paint: "Painted with <description>." in the paint's color
      Paint Over >            one entry per painting, then per paint: "A painted-over marking."
      Scrub Off >             one entry per painting; removes it (scrubber + gasoline; not off delicate items)
      Admin >                 for admins (canEditMarks): any marking on any item, a custom one (any text and color, shown
                              as written), Rename... on any item, and Remove >, at once and without
                              tools or limits. Client side + syncItemFields, like Rename
    Paints and threads are listed with their icon, which shows a spray can's or spool's color. Only Admin >
    Paint and Custom Marking... pick a color.
    Items with hard and soft parts (metal helmets) get etching and embroidery. Those with a scorable material and a
    stated hard part (a leather belt's buckle) get both etching and scoring.
    Too dark to read: every marking option but Admin is greyed out. Renaming works in the dark.

    The item (and tools and materials, which can be nearby: Nearby.lua) are moved to the main inventory first, as
    vanilla does for its actions: the timed action and a client-side syncItemFields both need them there. Tools and
    materials are put back afterward. The item stays.
]]

require "ISUI/ISInventoryPaneContextMenu"
require "ISUI/ISTextBox"
require "ISUI/ISColorPickerHSB"
require "ItemPersonalization/Core"
require "ItemPersonalization/Nearby"
require "TimedActions/ItemPersonalizationEtchAction"
require "TimedActions/ItemPersonalizationEmbroiderAction"
require "TimedActions/ItemPersonalizationPaintAction"
require "TimedActions/ItemPersonalizationWeldAction"

local IPers = ItemPersonalization
IPers.Menu = IPers.Menu or {}
local Menu = IPers.Menu
local Nearby = IPers.Nearby

local MENU_LABEL_MAX = 40

local function addTooltip(option, text)
    local tooltip = ISInventoryPaneContextMenu.addToolTip()
    tooltip.description = text
    option.toolTip = tooltip
end

local function shorten(s, max)
    if #s <= max then return s end
    return s:sub(1, max - 3) .. "..."
end

local function refreshInventories(playerNum)
    local pdata = getPlayerData(playerNum)
    if pdata then
        pdata.playerInventory:refreshBackpacks()
        pdata.lootInventory:refreshBackpacks()
    end
end

local function focusAfterModal(playerNum, modal)
    if JoypadState.players[playerNum + 1] then
        setJoypadFocus(playerNum, modal)
    end
end

local function restoreInventoryFocus(playerNum)
    if JoypadState.players[playerNum + 1] then
        setJoypadFocus(playerNum, getPlayerInventory(playerNum))
    end
end

-- Runs fn(item, playerNum) now if the item is in the main inventory, else after moving it there.
local function withItemInInventory(playerObj, item, playerNum, fn)
    if luautils.haveToBeTransfered(playerObj, item) then
        local action = ISInventoryTransferUtil.newInventoryTransferAction(playerObj, item, item:getContainer(),
            playerObj:getInventory())
        action:setOnComplete(fn, item, playerNum)
        ISTimedActionQueue.add(action)
        return
    end
    fn(item, playerNum)
end

-- Runs fn(items, playerNum) once all the items are in the main inventory.
local function withItemsInInventory(playerObj, items, playerNum, fn)
    local transfers = {}
    for _, item in ipairs(items) do
        if luautils.haveToBeTransfered(playerObj, item) then
            transfers[#transfers + 1] = ISInventoryTransferUtil.newInventoryTransferAction(playerObj, item,
                item:getContainer(), playerObj:getInventory())
        end
    end
    if #transfers == 0 then
        fn(items, playerNum)
        return
    end
    -- Only the last one gets the callback: vanilla merges the ones without into one bulk transfer.
    transfers[#transfers]:setOnComplete(fn, items, playerNum)
    for _, action in ipairs(transfers) do ISTimedActionQueue.add(action) end
end

-- Opens vanilla's color picker. onPick(color) gets { r, g, b }.
local function openColorPicker(playerNum, color, onPick, focusAfter)
    local picker = ISColorPickerHSB:new(getMouseX(), getMouseY(), ColorInfo.new(color.r, color.g, color.b, 1))
    picker:initialise()
    picker.keepOnScreen = true
    picker.resetFocusTo = focusAfter
    picker:setPickedFunc(function(_, picked)
        local result = { r = picked.r, g = picked.g, b = picked.b }
        picker:removeSelf()
        onPick(result)
    end)
    picker:addToUIManager()
    picker:bringToTop()
    focusAfterModal(playerNum, picker)
end

-- Gives a text box vanilla's color button, set to color. Its onClick reads modal.pickedColor.
local function addColorButton(modal, playerNum, color)
    local function setColor(c)
        modal.pickedColor = c
        modal.colorBtn.backgroundColor = { r = c.r, g = c.g, b = c.b, a = 1 }
    end
    modal:enableColorPicker()
    modal.colorBtn:setOnClick(function() openColorPicker(playerNum, modal.pickedColor, setColor, modal) end)
    setColor(color)
end

-- onClick(target, button, playerObj, item, extra, place)
local function openTextBox(playerNum, title, default, maxChars, onClick, item, extra, place)
    local playerObj = getSpecificPlayer(playerNum)
    local modal = ISTextBox:new(0, 0, 320, 180, title, default or "", nil, onClick, playerNum, playerObj, item,
        extra, place)
    modal.maxChars = maxChars
    modal.noEmpty = true
    modal:initialise()
    modal:addToUIManager()
    focusAfterModal(playerNum, modal)
    return modal
end

-- Queues the action, with the item and the supplies moved to the main inventory before it, and the supplies put back
-- after it. second: another supply, or nil. before(): queues more to do just before the action, or nil.
local function queueAction(playerObj, item, action, first, second, before)
    Nearby.fetch(playerObj, item)
    local firstHome = Nearby.fetch(playerObj, first)
    local secondHome = second and Nearby.fetch(playerObj, second)
    if before then before() end
    ISTimedActionQueue.add(action)
    Nearby.putBack(playerObj, first, firstHome)
    Nearby.putBack(playerObj, second, secondHome)
end

-- A marking in a list: the start of its text, and the part it's on.
local function markLabel(item, mark)
    return IPers.markText(item, mark, shorten(IPers.formatMark(mark), MENU_LABEL_MAX))
end

-- Adds an option per marking at the given indexes; onPick(item, playerNum, index, key[, extra]).
local function addMarkList(menu, item, playerNum, indexes, onPick, blocker, hint, extra)
    local marks = IPers.getMarks(item)
    local opts = {}
    for _, i in ipairs(indexes) do
        local o = menu:addOption(markLabel(item, marks[i]), item, onPick, playerNum, i, IPers.markKey(marks[i]), extra)
        o.notAvailable = blocker ~= nil
        if blocker or hint then addTooltip(o, blocker or hint) end
        opts[#opts + 1] = o
    end
    return opts
end

local function subMenu(parent, label)
    local opt = parent:addOption(label)
    local menu = ISContextMenu:getNew(parent)
    parent:addSubMenu(opt, menu)
    return menu, opt
end

local function noRoomText(item, part)
    return getText("Tooltip_IPers_NoRoom", IPers.maxMarks(item, part))
end

-- Adds an option that can't be picked, and why.
local function addBlocked(menu, label, why)
    local option = menu:addOption(label)
    option.notAvailable = true
    addTooltip(option, why)
end

local function materialName(material)
    return getText("ContextMenu_IPers_Material_" .. material)
end

-- Adds the options to add a marking: the part to put it on, then the material if the part has several that fit. Whatever
-- leaves only one choice gets no submenu. label: for a single option. title: for a submenu. blocker: why there's nothing to
-- pick now, or nil.
-- add(menu, label, place, hint) adds the option, or the submenu, for one place: { part, material, item } for
-- IPers.findSpot, with item for what it's asked about. hint: text for its tooltip that names the part, if no submenu does.
local function addPlaces(sub, item, method, label, title, blocker, add)
    if not blocker and not IPers.hasRoom(item) then blocker = noRoomText(item) end
    if blocker then
        addBlocked(sub, label, blocker)
        return
    end
    local spots = IPers.spots(item, method)
    -- The only part that takes this may be full while others have room.
    if #spots == 1 and not IPers.hasRoom(item, spots[1].part) then
        addBlocked(sub, label, noRoomText(item, spots[1].part))
        return
    end
    local function addMaterials(menu, spot, name)
        for _, material in ipairs(spot.materials) do
            local place = { part = spot.part, material = material, item = spot.item }
            local hint = #spots == 1 and spot.part and getText("Tooltip_IPers_OnlyPart", IPers.partName(spot)) or nil
            add(menu, name or materialName(material), place, hint)
        end
    end
    if #spots == 1 and #spots[1].materials == 1 then
        addMaterials(sub, spots[1], label)
        return
    end
    local menu = subMenu(sub, title)
    for _, spot in ipairs(spots) do
        local name = spot.part and IPers.partName(spot)
        if not IPers.hasRoom(item, spot.part) then
            addBlocked(menu, name, noRoomText(item, spot.part))
        elseif #spots == 1 then
            addMaterials(menu, spot)
        elseif #spot.materials == 1 then
            addMaterials(menu, spot, name)
        else
            addMaterials(subMenu(menu, name), spot)
        end
    end
end

-- Puts the lines that there are under each other.
local function joinLines(...)
    local lines = {}
    for i = 1, select("#", ...) do
        local line = select(i, ...)
        if line then lines[#lines + 1] = line end
    end
    return #lines > 0 and table.concat(lines, " <LINE> ") or nil
end

-- Rename ----------------------------------------------------------------------------------------------
function Menu.onRenameClick(_, button, playerObj, item)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" and not IPers.isLockedFor(item, playerObj) then
        local name = IPers.cleanText(button.parent.entry:getText(), IPers.option("MaxNameLength"))
        if name then
            IPers.setCustomName(item, name)
            item:syncItemFields()
            refreshInventories(playerNum)
        end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.openRename(item, playerNum)
    openTextBox(playerNum, getText("IGUI_IPers_RenameTitle"), IPers.nameToEdit(item), IPers.option("MaxNameLength"),
        Menu.onRenameClick, item)
end

function Menu.onRename(item, playerNum)
    withItemInInventory(getSpecificPlayer(playerNum), item, playerNum, Menu.openRename)
end

function Menu.restoreName(item, playerNum)
    local name = IPers.originalName(item)
    if not name or IPers.isLockedFor(item, getSpecificPlayer(playerNum)) then return end
    IPers.clearCustomName(item, name)
    item:syncItemFields()
    refreshInventories(playerNum)
end

function Menu.onRestoreName(item, playerNum)
    withItemInInventory(getSpecificPlayer(playerNum), item, playerNum, Menu.restoreName)
end

-- Runs change(item) on the items that are still in the main inventory and may be renamed.
local function changeNames(items, playerNum, change)
    local playerObj = getSpecificPlayer(playerNum)
    local inv = playerObj:getInventory()
    for _, item in ipairs(items) do
        if inv:contains(item) and not IPers.isLockedFor(item, playerObj) then
            change(item)
            item:syncItemFields()
        end
    end
    refreshInventories(playerNum)
end

function Menu.onRenameStackClick(_, button, playerObj, items)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local name = IPers.cleanText(button.parent.entry:getText(), IPers.option("MaxNameLength"))
        if name then
            changeNames(items, playerNum, function(item) IPers.setCustomName(item, name) end)
        end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.openRenameStack(items, playerNum)
    openTextBox(playerNum, getText("IGUI_IPers_RenameTitle"), IPers.nameToEdit(items[1]), IPers.option("MaxNameLength"),
        Menu.onRenameStackClick, items)
end

function Menu.onRenameStack(items, playerNum)
    withItemsInInventory(getSpecificPlayer(playerNum), items, playerNum, Menu.openRenameStack)
end

function Menu.restoreStackNames(items, playerNum)
    local name = IPers.originalName(items[1])
    if not name then return end
    changeNames(items, playerNum, function(item) IPers.clearCustomName(item, name) end)
end

function Menu.onRestoreStack(items, playerNum)
    withItemsInInventory(getSpecificPlayer(playerNum), items, playerNum, Menu.restoreStackNames)
end

-- Etching and scoring ---------------------------------------------------------------------------------
-- Both cut lines with a tool and share one action; method is IPers.METHOD_ETCH or IPers.METHOD_SCORE.
local CUT_TEXT = {
    [IPers.METHOD_ETCH] = {
        label = "ContextMenu_IPers_Etch", menu = "ContextMenu_IPers_EtchOn", title = "IGUI_IPers_EtchTitle",
        noTool = "IGUI_IPers_NoTool",
    },
    [IPers.METHOD_SCORE] = {
        label = "ContextMenu_IPers_Score", menu = "ContextMenu_IPers_ScoreOn", title = "IGUI_IPers_ScoreTitle",
        noTool = "IGUI_IPers_NoScoringTool",
    },
}

-- Which tools marking item needs: the etching tools, and the clay tool too when the material that's scored (nil for its
-- default) takes it (SCORING_TOOL_TAGS). scratching: which tools scratching it out needs, files included.
local function needToolText(item, method, scratching, material)
    if method == IPers.METHOD_SCORE then
        for _, tag in ipairs(IPers.SCORING_TOOL_TAGS[material or IPers.scoringMaterial(item) or ""] or {}) do
            if tag == "CLAY_TOOL" then
                return getText(scratching and "Tooltip_IPers_NeedScratchClayTool" or "Tooltip_IPers_NeedClayTool")
            end
        end
    end
    return getText(scratching and "Tooltip_IPers_NeedScratchTool" or "Tooltip_IPers_NeedTool")
end

-- material: the one that's cut, or nil for the item's default. part: where a new marking goes.
local function queueCut(playerObj, item, kind, text, index, method, material, part)
    local scratching = kind == IPers.ACTION_SCRATCH
    local tool = IPers.findTool(Nearby.items(playerObj), item, method, scratching, material)
    if not tool then
        HaloTextHelper.addBadText(playerObj, getText(scratching and "IGUI_IPers_NoScratchTool" or CUT_TEXT[method].noTool))
        return
    end
    queueAction(playerObj, item, ItemPersonalizationEtchAction:new(playerObj, item, tool, kind, text or "", index or 0,
        method, part, not scratching and material or nil), tool)
end

function Menu.onCutClick(_, button, playerObj, item, method, place)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = IPers.cleanText(button.parent.entry:getText(), IPers.option("PersonalizationLength"))
        if text then queueCut(playerObj, item, IPers.KIND_IMAGE, text, 0, method, place.material, place.part) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onCut(item, playerNum, method, place)
    openTextBox(playerNum, getText(CUT_TEXT[method].title), "", IPers.option("PersonalizationLength"), Menu.onCutClick,
        item, method, place)
end

-- The material that scratching the marking out cuts, or nil if that's the item's default.
local function cutMaterial(item, mark)
    local method, target = IPers.scratchMethod(item, mark), IPers.markTarget(item, mark)
    return IPers.markMaterial(item, mark) or (method == IPers.METHOD_SCORE and IPers.scoringMaterial(target)) or nil
end

function Menu.onScratch(item, playerNum, index, key)
    local found = IPers.findMarkIndex(item, IPers.ACTION_SCRATCH, index, key)
    if not found then return end
    local mark = IPers.getMarks(item)[found]
    queueCut(getSpecificPlayer(playerNum), item, IPers.ACTION_SCRATCH, key, index, IPers.scratchMethod(item, mark),
        cutMaterial(item, mark))
end

-- A chance as tooltip text, such as "45%". A tiny chance shows as 1%, not as none.
local function percent(chance)
    if chance > 0 then chance = math.max(1, chance) end
    return math.floor(chance + 0.5) .. "%"
end

-- The chances that etching, or scratching out, costs the item and the tool condition. nil if neither can lose any. The whole
-- item has one condition. place: what's cut, as for addPlaces.
local function etchDamageText(playerObj, item, tool, place)
    local itemWears, toolWears = IPers.canWear(item), tool:getConditionMax() > 0
    if not itemWears and not toolWears then return nil end
    local perk = IPers.etchingPerk(place.item, place.material)
    local level, skill = playerObj:getPerkLevel(perk), perk:getName()
    local itemChance = percent(IPers.itemWearChance(item, playerObj, level))
    local toolChance = percent(IPers.toolWearChance(tool, playerObj, level))
    if not toolWears then return getText("Tooltip_IPers_EtchDamageItem", itemChance, skill) end
    if not itemWears then return getText("Tooltip_IPers_EtchDamageTool", toolChance, skill) end
    return getText("Tooltip_IPers_EtchDamage", itemChance, toolChance, skill)
end

local function toolTooltip(playerObj, item, tool, method, place, scratching)
    local text = getText("Tooltip_IPers_UsingTool", tool:getDisplayName())
    if IPers.toolGrade(tool, method, place.item, scratching, place.material) == "dull" then
        text = text .. " <LINE> " .. getText("Tooltip_IPers_DullTool")
    end
    -- Scoring never costs condition.
    local damage = method ~= IPers.METHOD_SCORE and etchDamageText(playerObj, item, tool, place)
    if damage then text = text .. " <LINE> " .. damage end
    return text
end

-- supplies: Nearby.items, from Menu.fill. The same for the other marking options below.
local function addCutOptions(sub, playerObj, playerNum, item, blocked, method, supplies)
    local texts = CUT_TEXT[method]
    addPlaces(sub, item, method, getText(texts.label), getText(texts.menu), blocked, function(menu, label, place, hint)
        local tool = IPers.findTool(supplies, item, method, false, place.material)
        if not tool then
            addBlocked(menu, label, needToolText(place.item, method, false, place.material))
            return
        end
        local opt = menu:addOption(label, item, Menu.onCut, playerNum, method, place)
        opt.notAvailable = false
        addTooltip(opt, joinLines(hint, toolTooltip(playerObj, item, tool, method, place)))
    end)
end

-- Scratch Out covers etchings, scorings, and, on items that can be etched or scored, paintings. Each marking has its own
-- tool and tooltip, since an item can have both etchings and scorings. One whose method the sandbox has off isn't listed.
local function addScratchOptions(sub, playerObj, playerNum, item, blocked, supplies)
    local marks, menu = IPers.getMarks(item), nil
    for _, index in ipairs(IPers.targets(item, IPers.ACTION_SCRATCH)) do
        if IPers.canRemove(item, IPers.ACTION_SCRATCH, index) then
            local mark = marks[index]
            local method = IPers.scratchMethod(item, mark)
            local place = { item = IPers.markTarget(item, mark), material = cutMaterial(item, mark) }
            local tool = IPers.findTool(supplies, item, method, true, place.material)
            local blocker = blocked or (not tool and needToolText(place.item, method, true, place.material)) or nil
            local hint = tool and toolTooltip(playerObj, item, tool, method, place, true) or nil
            menu = menu or subMenu(sub, getText("ContextMenu_IPers_ScratchOut"))
            addMarkList(menu, item, playerNum, { index }, Menu.onScratch, blocker, hint)
        end
    end
end

-- Weld-marking (welding in the code) -----------------------------------------------------------------
-- The torch, rods, and mask for welding item, or for removing a weld (no rods). If something is missing: nil, nil,
-- nil, and its name in the texts' keys (Tooltip_IPers_Need..., IGUI_IPers_No...).
local function weldingSupplies(playerObj, items, item, removing)
    local torch = IPers.findTorch(items, item)
    if not torch then return nil, nil, nil, "Torch" end
    local rods
    if not removing then
        rods = IPers.findRods(items, item)
        if not rods then return nil, nil, nil, "Rods" end
    end
    local mask = IPers.findWeldingMask(playerObj, item, items)
    if not mask then return nil, nil, nil, "WeldingMask" end
    return torch, rods, mask
end

local function queueWeld(playerObj, item, kind, text, index, place)
    local torch, rods, mask, missing = weldingSupplies(playerObj, Nearby.items(playerObj), item,
        kind == IPers.ACTION_UNWELD)
    if missing then
        HaloTextHelper.addBadText(playerObj, getText("IGUI_IPers_No" .. missing))
        return
    end
    queueAction(playerObj, item,
        ItemPersonalizationWeldAction:new(playerObj, item, torch, rods, kind, text or "", index or 0,
            place and place.part, place and place.material), torch, rods,
        function()
            -- As before vanilla's welding: put the mask on. It stays on.
            if not IPers.isWorn(playerObj, mask) then
                ISInventoryPaneContextMenu.wearItem(mask, playerObj:getPlayerNum())
            end
        end)
end

function Menu.onWeldClick(_, button, playerObj, item, _extra, place)
    if button.internal == "OK" then
        local text = IPers.cleanText(button.parent.entry:getText(), IPers.option("PersonalizationLength"))
        if text then queueWeld(playerObj, item, IPers.KIND_IMAGE, text, 0, place) end
    end
    restoreInventoryFocus(playerObj:getPlayerNum())
end

function Menu.onWeld(item, playerNum, place)
    openTextBox(playerNum, getText("IGUI_IPers_WeldTitle"), "", IPers.option("PersonalizationLength"), Menu.onWeldClick,
        item, nil, place)
end

function Menu.onUnweld(item, playerNum, index, key)
    queueWeld(getSpecificPlayer(playerNum), item, IPers.ACTION_UNWELD, key, index)
end

local function addWeldOptions(sub, playerObj, playerNum, item, blocked, supplies)
    local risk = IPers.weldRisk(item)
    if risk then blocked = getText("Tooltip_IPers_WeldRisk" .. risk) end
    local blocker = blocked
    if not blocker and not IPers.hasRoom(item) then blocker = noRoomText(item) end
    if not blocker then
        local _, _, _, missing = weldingSupplies(playerObj, supplies, item, false)
        blocker = missing and getText("Tooltip_IPers_Need" .. missing)
    end
    addPlaces(sub, item, IPers.METHOD_WELD, getText("ContextMenu_IPers_Weld"), getText("ContextMenu_IPers_WeldOn"), blocker,
        function(menu, label, place, hint)
            local opt = menu:addOption(label, item, Menu.onWeld, playerNum, place)
            opt.notAvailable = false
            addTooltip(opt, joinLines(hint, getText("Tooltip_IPers_UsesTorchAndRods")))
        end)

    local indexes = IPers.targets(item, IPers.ACTION_UNWELD)
    if #indexes == 0 then return end
    local menu = subMenu(sub, getText("ContextMenu_IPers_RemoveWeld"))
    local removeBlocker = blocked
    if not removeBlocker then
        local _, _, _, missing = weldingSupplies(playerObj, supplies, item, true)
        removeBlocker = missing and getText("Tooltip_IPers_Need" .. missing)
    end
    local hint = getText("Tooltip_IPers_UsesTorch")
    if IPers.canWear(item) then
        local chance = IPers.weldDamageChance(playerObj:getPerkLevel(Perks.MetalWelding),
            playerObj:getPerkLevel(Perks.Maintenance))
        hint = hint .. " <LINE> " .. getText("Tooltip_IPers_WeldDamage", percent(chance))
    end
    addMarkList(menu, item, playerNum, indexes, Menu.onUnweld, removeBlocker, hint)
end

-- Embroidery ------------------------------------------------------------------------------------------
-- thread: the one picked from the menu, nil for an unpick.
local function queueEmbroider(playerObj, item, kind, text, index, thread, place)
    local items = Nearby.items(playerObj)
    local unpicking = kind == IPers.ACTION_UNPICK
    local tool
    if unpicking then tool = IPers.findUnpickTool(items, item) else tool = IPers.findNeedle(items) end
    if not tool then
        HaloTextHelper.addBadText(playerObj, getText(unpicking and "IGUI_IPers_NoUnpickTool" or "IGUI_IPers_NoNeedle"))
        return
    end
    if not unpicking and not (items:contains(thread) and IPers.isUsableThread(thread)) then
        HaloTextHelper.addBadText(playerObj, getText("IGUI_IPers_NoThread"))
        return
    end
    queueAction(playerObj, item, ItemPersonalizationEmbroiderAction:new(playerObj, item, tool, kind, text or "",
        index or 0, thread, place and place.part, place and place.material), tool, thread)
end

function Menu.onEmbroiderClick(_, button, playerObj, item, thread, place)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = IPers.cleanText(button.parent.entry:getText(), IPers.option("PersonalizationLength"))
        if text then queueEmbroider(playerObj, item, IPers.KIND_IMAGE, text, 0, thread, place) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onEmbroider(item, playerNum, thread, place)
    openTextBox(playerNum, getText("IGUI_IPers_EmbroiderTitle"), "", IPers.option("PersonalizationLength"),
        Menu.onEmbroiderClick, item, thread, place)
end

function Menu.onUnpick(item, playerNum, index, key)
    queueEmbroider(getSpecificPlayer(playerNum), item, IPers.ACTION_UNPICK, key, index)
end

local function addEmbroideryOptions(sub, playerNum, item, blocked, items)
    local blocker = blocked
    if not blocker and not IPers.hasRoom(item) then blocker = noRoomText(item) end
    if not blocker and not IPers.findNeedle(items) then blocker = getText("Tooltip_IPers_NeedNeedle") end
    local threads = IPers.findThreads(items)
    if not blocker and #threads == 0 then blocker = getText("Tooltip_IPers_NeedThread") end
    -- A list of threads only if there's something to pick.
    local several = #threads > 1
    local title = getText("ContextMenu_IPers_EmbroiderWith")
    local single = getText(several and "ContextMenu_IPers_EmbroiderWith" or "ContextMenu_IPers_Embroider")
    if blocker then single = getText("ContextMenu_IPers_Embroider") end
    addPlaces(sub, item, IPers.METHOD_EMBROIDER, single, title, blocker, function(parent, label, place, hint)
        local menu = several and subMenu(parent, label) or parent
        for _, thread in ipairs(threads) do
            local name = thread:getDisplayName()
            local text = label
            if several then
                local color = IPers.threadColorName(thread)
                text = color and getText("ContextMenu_IPers_ThreadColor", name, color) or name
            end
            local opt = menu:addOption(text, item, Menu.onEmbroider, playerNum, thread, place)
            opt.itemForTexture = thread -- the icon shows a spool's color
            opt.notAvailable = false
            -- In the list, the option itself names the thread.
            addTooltip(opt, joinLines(hint, not several and getText("Tooltip_IPers_UsingTool", name),
                getText("Tooltip_IPers_UsesThread")))
        end
    end)

    local indexes = IPers.targets(item, IPers.ACTION_UNPICK)
    if #indexes == 0 then return end
    local menu = subMenu(sub, getText("ContextMenu_IPers_Unpick"))
    local tool = IPers.findUnpickTool(items, item)
    local unpickBlocker = blocked or (not tool and getText("Tooltip_IPers_NeedUnpickTool")) or nil
    local unpickHint = tool and getText("Tooltip_IPers_UsingTool", tool:getDisplayName())
    addMarkList(menu, item, playerNum, indexes, Menu.onUnpick, unpickBlocker, unpickHint)
end

-- Painting --------------------------------------------------------------------------------------------
local function queuePaint(playerObj, item, kind, text, index, paint, place)
    local items = Nearby.items(playerObj)
    if not paint or not items:contains(paint) or not IPers.isUsablePaint(paint) then
        HaloTextHelper.addBadText(playerObj, getText("IGUI_IPers_NoPaint"))
        return
    end
    local brush
    if IPers.paintStyle(paint) == "can" then brush = IPers.findBrush(items, item) end
    queueAction(playerObj, item, ItemPersonalizationPaintAction:new(playerObj, item, kind, text or "", index or 0, paint,
        brush, place and place.part, place and place.material), paint, brush)
end

function Menu.onPaintClick(_, button, playerObj, item, paint, place)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = IPers.cleanText(button.parent.entry:getText(), IPers.option("PersonalizationLength"))
        if text then queuePaint(playerObj, item, IPers.KIND_IMAGE, text, 0, paint, place) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onPaint(item, playerNum, paint, _index, _key, place)
    openTextBox(playerNum, getText("IGUI_IPers_PaintTitle"), "", IPers.option("PersonalizationLength"),
        Menu.onPaintClick, item, paint, place)
end

function Menu.onPaintOver(item, playerNum, paint, index, key)
    queuePaint(getSpecificPlayer(playerNum), item, IPers.ACTION_PAINT_OVER, key, index, paint)
end

function Menu.onScrub(item, playerNum, index, key)
    local playerObj = getSpecificPlayer(playerNum)
    local items = Nearby.items(playerObj)
    local scrubber, gasoline = IPers.findScrubber(items, item), IPers.findGasoline(items, item)
    if not scrubber or not gasoline then
        HaloTextHelper.addBadText(playerObj, getText(scrubber and "IGUI_IPers_NoGasoline" or "IGUI_IPers_NoScrubber"))
        return
    end
    queueAction(playerObj, item, ItemPersonalizationPaintAction:new(playerObj, item, IPers.ACTION_SCRUB, key, index,
        gasoline, scrubber), scrubber, gasoline)
end

-- Tooltip for painting with this paint: what applies it, unless that's the paint itself, which the option names, and
-- what it costs. Nil if there's nothing to say (markers).
local function paintHint(paint, brush)
    local method = IPers.paintMethod(paint, brush)
    local cost = IPers.paintUsesUp(paint) and getText("Tooltip_IPers_UsesPaint") or nil
    local text
    if method == "brush" then
        text = getText("Tooltip_IPers_UsingTool", brush:getDisplayName())
    elseif method == "fingers" then
        text = getText("Tooltip_IPers_FingerPaint")
    end
    if text and cost then return text .. " <LINE> " .. cost end
    return text or cost
end

-- One option per paint under menu; onPick(target, playerNum, paint, index, key, place). where: text for the tooltips, or nil.
local function addPaintList(menu, paints, brush, target, onPick, playerNum, index, key, place, where)
    for _, paint in ipairs(paints) do
        local o = menu:addOption(paint:getDisplayName(), target, onPick, playerNum, paint, index, key, place)
        o.itemForTexture = paint -- the icon tells spray cans of different colors apart
        o.notAvailable = false
        local hint = joinLines(where, paintHint(paint, brush))
        if hint then addTooltip(o, hint) end
    end
end

local function addPaintingOptions(sub, playerNum, item, blocked, items)
    local paints = IPers.findPaints(items, item)
    local brush = IPers.findBrush(items, item)
    local blocker = blocked
    if not blocker and not IPers.hasRoom(item) then blocker = noRoomText(item) end
    if not blocker and #paints == 0 then blocker = getText("Tooltip_IPers_NeedPaint") end
    local paintLabel = getText("ContextMenu_IPers_Paint")
    addPlaces(sub, item, IPers.METHOD_PAINT, paintLabel, paintLabel, blocker, function(parent, label, place, hint)
        addPaintList(subMenu(parent, label), paints, brush, item, Menu.onPaint, playerNum, nil, nil, place, hint)
    end)

    local overIndexes = IPers.targets(item, IPers.ACTION_PAINT_OVER)
    if #overIndexes > 0 then
        local menu = subMenu(sub, getText("ContextMenu_IPers_PaintOver"))
        local covers = {}
        for _, p in ipairs(paints) do
            if IPers.canCoverWith(p) then covers[#covers + 1] = p end
        end
        local marks = IPers.getMarks(item)
        for _, i in ipairs(overIndexes) do
            local label = markLabel(item, marks[i])
            if blocked or #covers == 0 then
                local o = menu:addOption(label)
                o.notAvailable = true
                addTooltip(o, blocked or getText("Tooltip_IPers_NeedCoverPaint"))
            else
                local paintMenu = subMenu(menu, label)
                addPaintList(paintMenu, covers, brush, item, Menu.onPaintOver, playerNum, i,
                    IPers.markKey(marks[i]))
            end
        end
    end

    local scrubIndexes = IPers.targets(item, IPers.ACTION_SCRUB)
    if #scrubIndexes > 0 then
        local menu = subMenu(sub, getText("ContextMenu_IPers_ScrubOff"))
        local scrubber, gasoline = IPers.findScrubber(items, item), IPers.findGasoline(items, item)
        local scrubBlocker = blocked
        if not scrubBlocker and not scrubber then scrubBlocker = getText("Tooltip_IPers_NeedScrubber") end
        if not scrubBlocker and not gasoline then scrubBlocker = getText("Tooltip_IPers_NeedGasoline") end
        local hint = scrubber and getText("Tooltip_IPers_UsingTool", scrubber:getDisplayName()) .. " <LINE> "
            .. getText("Tooltip_IPers_UsesGasoline", FluidUtil.getAmountFormatted(IPers.SCRUB_GASOLINE))
        local marks = IPers.getMarks(item)
        for _, i in ipairs(scrubIndexes) do
            local why = IPers.isDelicate(item, marks[i]) and getText("Tooltip_IPers_Delicate") or scrubBlocker
            addMarkList(menu, item, playerNum, { i }, Menu.onScrub, why, hint)
        end
    end
end

-- Admin -----------------------------------------------------------------------------------------------
-- Changes an item at once, if it's still in the main inventory, and tells the server.
local function adminChange(playerObj, item, change)
    if not IPers.canEditMarks(playerObj) or not playerObj:getInventory():contains(item) or not change() then return end
    item:syncItemFields()
    refreshInventories(playerObj:getPlayerNum())
end

function Menu.onAdminAddClick(_, button, playerObj, item, method)
    if button.internal == "OK" then
        adminChange(playerObj, item, function()
            return IPers.adminAddMark(item, method, IPers.KIND_IMAGE, button.parent.entry:getText(),
                button.parent.pickedColor)
        end)
    end
    restoreInventoryFocus(playerObj:getPlayerNum())
end

-- method, the name in the text box title and menu label keys (shared with the normal options), and its own tooltip.
local ADMIN_ADD = {
    { IPers.METHOD_ETCH, "Etch" }, { IPers.METHOD_SCORE, "Score" }, { IPers.METHOD_WELD, "Weld" },
    { IPers.METHOD_EMBROIDER, "Embroider" }, { IPers.METHOD_PAINT, "Paint" },
    { IPers.METHOD_CUSTOM, "Custom", "Tooltip_IPers_AdminCustom" },
}
local PICKS_COLOR = { [IPers.METHOD_PAINT] = true, [IPers.METHOD_CUSTOM] = true }

function Menu.onAdminRenameClick(_, button, playerObj, item)
    local name = IPers.cleanText(button.parent.entry:getText(), IPers.option("MaxNameLength"))
    if button.internal == "OK" and name then
        adminChange(playerObj, item, function()
            IPers.setCustomName(item, name)
            return true
        end)
    end
    restoreInventoryFocus(playerObj:getPlayerNum())
end

function Menu.onAdminRename(item, playerNum)
    withItemInInventory(getSpecificPlayer(playerNum), item, playerNum, function()
        openTextBox(playerNum, getText("IGUI_IPers_RenameTitle"), IPers.nameToEdit(item), IPers.option("MaxNameLength"),
            Menu.onAdminRenameClick, item)
    end)
end

function Menu.onAdminRestoreName(item, playerNum)
    local playerObj = getSpecificPlayer(playerNum)
    withItemInInventory(playerObj, item, playerNum, function()
        adminChange(playerObj, item, function()
            local name = IPers.originalName(item)
            if name then IPers.clearCustomName(item, name) end
            return name ~= nil
        end)
    end)
end

function Menu.onAdminAdd(item, playerNum, method, titleKey)
    withItemInInventory(getSpecificPlayer(playerNum), item, playerNum, function()
        local modal = openTextBox(playerNum, getText(titleKey), "", IPers.option("PersonalizationLength"),
            Menu.onAdminAddClick, item, method)
        if PICKS_COLOR[method] then addColorButton(modal, playerNum, { r = 0.92, g = 0.92, b = 0.92 }) end
    end)
end

function Menu.onAdminRemove(item, playerNum, index, key)
    local playerObj = getSpecificPlayer(playerNum)
    withItemInInventory(playerObj, item, playerNum, function()
        adminChange(playerObj, item, function() return IPers.adminRemoveMark(item, index, key) end)
    end)
end

function Menu.onAdminRemoveAll(item, playerNum)
    local playerObj = getSpecificPlayer(playerNum)
    withItemInInventory(playerObj, item, playerNum, function()
        adminChange(playerObj, item, function() return IPers.adminRemoveAllMarks(item) end)
    end)
end

local function addAdminOptions(sub, playerNum, item)
    local menu = subMenu(sub, getText("ContextMenu_IPers_Admin"))
    addTooltip(menu:addOption(getText("ContextMenu_IPers_Rename"), item, Menu.onAdminRename, playerNum),
        getText("Tooltip_IPers_AdminRename"))
    if item:isCustomName() and IPers.originalName(item) then
        menu:addOption(getText("ContextMenu_IPers_RestoreName"), item, Menu.onAdminRestoreName, playerNum)
    end
    for _, add in ipairs(ADMIN_ADD) do
        local opt = menu:addOption(getText("ContextMenu_IPers_" .. add[2]), item, Menu.onAdminAdd, playerNum, add[1],
            "IGUI_IPers_" .. add[2] .. "Title")
        addTooltip(opt, getText(add[3] or "Tooltip_IPers_Admin"))
    end
    local marks = IPers.getMarks(item)
    if #marks == 0 then return end
    local indexes = {}
    for i = 1, #marks do indexes[i] = i end
    local removeMenu = subMenu(menu, getText("ContextMenu_IPers_AdminRemove"))
    addMarkList(removeMenu, item, playerNum, indexes, Menu.onAdminRemove)
    if #marks > 1 then
        removeMenu:addOption(getText("ContextMenu_IPers_AdminRemoveAll"), item, Menu.onAdminRemoveAll, playerNum)
    end
end

-- Menu ------------------------------------------------------------------------------------------------
function Menu.fill(playerNum, context, items)
    local renameOn, etchOn, embroiderOn, paintOn = IPers.option("EnableRename"), IPers.option("EnableEtching"),
        IPers.option("EnableEmbroidery"), IPers.option("EnablePainting")
    local scoreOn, weldOn = IPers.option("EnableScoring"), IPers.option("EnableWelding")
    local playerObj = getSpecificPlayer(playerNum)
    if not playerObj or playerObj:isDead() then return end
    local admin = IPers.canEditMarks(playerObj)
    if not (renameOn or etchOn or embroiderOn or paintOn or scoreOn or weldOn or admin) then return end

    local picked = ISInventoryPane.getActualItems(items)
    local item = picked[1]
    if not item then return end

    local etchable = etchOn and IPers.isEtchable(item)
    local scorable = scoreOn and IPers.isScorable(item)
    local weldable = weldOn and IPers.isWeldable(item)
    local embroiderable = embroiderOn and IPers.isEmbroiderable(item)
    local paintable = paintOn and IPers.isPaintable(item)
    local renamable = renameOn and IPers.isRenamable(item)
    if not (renamable or etchable or scorable or weldable or embroiderable or paintable or admin) then return end

    local parent = context:addOption(getText("ContextMenu_IPers_Personalize"))
    local sub = ISContextMenu:getNew(context)
    context:addSubMenu(parent, sub)

    if renamable then
        local opts = { sub:addOption(getText("ContextMenu_IPers_Rename"), item, Menu.onRename, playerNum) }
        if item:isCustomName() and IPers.originalName(item) then
            opts[2] = sub:addOption(getText("ContextMenu_IPers_RestoreName"), item, Menu.onRestoreName, playerNum)
        end
        if IPers.isLockedFor(item, playerObj) then
            for _, o in ipairs(opts) do
                o.notAvailable = true
                addTooltip(o, getText("Tooltip_IPers_Locked"))
            end
        end
        local stack = #picked > 1 and IPers.stackOf(picked, item, playerObj) or {}
        if #stack > 1 then
            sub:addOption(getText("ContextMenu_IPers_RenameStack", #stack), stack, Menu.onRenameStack, playerNum)
            if item:isCustomName() and IPers.originalName(item) then
                sub:addOption(getText("ContextMenu_IPers_RestoreStack", #stack), stack, Menu.onRestoreStack, playerNum)
            end
        end
    end

    local blocked -- why no marking can be added or removed now, if so
    if IPers.isTooDark(playerObj) then
        blocked = getText("ContextMenu_TooDarkToSee")
    elseif IPers.isWorn(playerObj, item) then
        blocked = getText("Tooltip_IPers_TakeOffFirst")
    end
    if etchable or scorable or weldable or embroiderable or paintable then
        local supplies = Nearby.items(playerObj)
        if etchable or scorable then
            if etchable then
                addCutOptions(sub, playerObj, playerNum, item, blocked, IPers.METHOD_ETCH, supplies)
            end
            if scorable then
                addCutOptions(sub, playerObj, playerNum, item, blocked, IPers.METHOD_SCORE, supplies)
            end
            addScratchOptions(sub, playerObj, playerNum, item, blocked, supplies)
        end
        if weldable then addWeldOptions(sub, playerObj, playerNum, item, blocked, supplies) end
        if embroiderable then addEmbroideryOptions(sub, playerNum, item, blocked, supplies) end
        if paintable then addPaintingOptions(sub, playerNum, item, blocked, supplies) end
    end
    if admin then addAdminOptions(sub, playerNum, item) end
end

Events.OnFillInventoryObjectContextMenu.Add(Menu.fill)
