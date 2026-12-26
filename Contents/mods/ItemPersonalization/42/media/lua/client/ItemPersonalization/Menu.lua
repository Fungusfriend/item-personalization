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
      Etch Image...           "Etched with <description>."  (hard goods, needs an etching tool)
      Etch Text...            "Etching: <text>"
      Score Image...          "Scored with <description>."  (clay, dough, paper, leather; same tools, + clay tool on clay and dough)
      Score Text...           "Scoring: <text>"
      Scratch Out >           one entry per etching, scoring, or painting still readable (items that can be
                              etched or scored)
      Weld Image...           "Welded with <description>."  (metal hard goods, needs a welding torch, rods, and mask)
      Weld Text...            "Welding: <text>"
      Remove Weld >           one entry per weld; removes it (welding torch and mask, may damage the item)
      Embroider Image...      "Embroidered with <description>."  (clothing and soft goods, needle + thread)
      Embroider Text...       "Embroidery: <text>"
      Unpick >                one entry per embroidery; removes it (needle, scissors, razor, knife, or awl)
      Paint Image >           one entry per paint: "Painted with <description>." in the paint's color
      Paint Text >            one entry per paint: "Painted: <text>"
      Paint Over >            one entry per painting, then per paint: "A painted-over marking."
      Scrub Off >             one entry per painting; removes it (scrubber + gasoline; not off delicate items)
      Admin >                 for admins (canEditMarks): any marking on any item, and Remove >, at once and without
                              tools or limits. Client side + syncItemFields, like Rename
    Paints are listed with their icon, which shows a spray can's color. Only Admin > Paint picks a color.
    Items with hard and soft parts (shoes, hard hats) get etching and embroidery.
    Too dark to read: every marking option but Admin is greyed out. Renaming works in the dark.

    The item (and tools) are moved to the main inventory first, as vanilla does for its actions:
    the timed action and a client-side syncItemFields both need them there.
]]

require "ISUI/ISInventoryPaneContextMenu"
require "ISUI/ISTextBox"
require "ISUI/ISColorPickerHSB"
require "ItemPersonalization/Core"
require "TimedActions/ItemPersonalizationEtchAction"
require "TimedActions/ItemPersonalizationEmbroiderAction"
require "TimedActions/ItemPersonalizationPaintAction"
require "TimedActions/ItemPersonalizationWeldAction"

local IPers = ItemPersonalization
IPers.Menu = IPers.Menu or {}
local Menu = IPers.Menu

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

-- onClick(target, button, playerObj, item, kind, extra)
local function openTextBox(playerNum, title, default, maxChars, onClick, item, kind, extra)
    local playerObj = getSpecificPlayer(playerNum)
    local modal = ISTextBox:new(0, 0, 320, 180, title, default or "", nil, onClick, playerNum, playerObj, item, kind,
        extra)
    modal.maxChars = maxChars
    modal.noEmpty = true
    modal:initialise()
    modal:addToUIManager()
    focusAfterModal(playerNum, modal)
    return modal
end

local function transfer(playerObj, ...)
    for _, i in ipairs({ ... }) do
        if i then ISInventoryPaneContextMenu.transferIfNeeded(playerObj, i) end
    end
end

-- Adds an option per marking at the given indexes; onPick(item, playerNum, index, key[, extra]).
local function addMarkList(menu, item, playerNum, indexes, onPick, blocker, hint, extra)
    local marks = IPers.getMarks(item)
    local opts = {}
    for _, i in ipairs(indexes) do
        local o = menu:addOption(shorten(IPers.formatMark(marks[i]), MENU_LABEL_MAX), item, onPick, playerNum, i,
            IPers.markKey(marks[i]), extra)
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

local function noRoomText(item)
    return getText("Tooltip_IPers_NoRoom", IPers.maxMarks(item))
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
        image = "ContextMenu_IPers_EtchImage", text = "ContextMenu_IPers_EtchText",
        imageTitle = "IGUI_IPers_EtchImageTitle", textTitle = "IGUI_IPers_EtchTextTitle",
        noTool = "IGUI_IPers_NoTool",
    },
    [IPers.METHOD_SCORE] = {
        image = "ContextMenu_IPers_ScoreImage", text = "ContextMenu_IPers_ScoreText",
        imageTitle = "IGUI_IPers_ScoreImageTitle", textTitle = "IGUI_IPers_ScoreTextTitle",
        noTool = "IGUI_IPers_NoScoringTool",
    },
}

-- Which tools marking item needs: the etching tools, and the clay tool too when the item's scoring
-- material takes it (SCORING_TOOL_TAGS). scratching: which tools scratching it out needs, files included.
local function needToolText(item, method, scratching)
    if method == IPers.METHOD_SCORE then
        for _, tag in ipairs(IPers.SCORING_TOOL_TAGS[IPers.scoringMaterial(item) or ""] or {}) do
            if tag == "CLAY_TOOL" then
                return getText(scratching and "Tooltip_IPers_NeedScratchClayTool" or "Tooltip_IPers_NeedClayTool")
            end
        end
    end
    return getText(scratching and "Tooltip_IPers_NeedScratchTool" or "Tooltip_IPers_NeedTool")
end

local function queueCut(playerObj, item, kind, text, index, method)
    local scratching = kind == IPers.ACTION_SCRATCH
    local tool = IPers.findTool(playerObj:getInventory(), item, method, scratching)
    if not tool then
        HaloTextHelper.addBadText(playerObj, getText(scratching and "IGUI_IPers_NoScratchTool" or CUT_TEXT[method].noTool))
        return
    end
    transfer(playerObj, item, tool)
    ISTimedActionQueue.add(ItemPersonalizationEtchAction:new(playerObj, item, tool, kind, text or "", index or 0,
        method))
end

function Menu.onCutClick(_, button, playerObj, item, kind, method)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = IPers.cleanText(button.parent.entry:getText(), IPers.option("PersonalizationLength"))
        if text then queueCut(playerObj, item, kind, text, 0, method) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onCut(item, playerNum, kind, method)
    local t = CUT_TEXT[method]
    local title = getText(kind == IPers.KIND_IMAGE and t.imageTitle or t.textTitle)
    openTextBox(playerNum, title, "", IPers.option("PersonalizationLength"), Menu.onCutClick, item, kind, method)
end

function Menu.onScratch(item, playerNum, index, key)
    queueCut(getSpecificPlayer(playerNum), item, IPers.ACTION_SCRATCH, key, index, IPers.cutMethod(item))
end

local function toolTooltip(playerObj, item, method, scratching)
    local tool = IPers.findTool(playerObj:getInventory(), item, method, scratching)
    if not tool then return needToolText(item, method, scratching) end
    local text = getText("Tooltip_IPers_UsingTool", tool:getDisplayName())
    if IPers.toolGrade(tool, method, item, scratching) == "dull" then
        text = text .. " <LINE> " .. getText("Tooltip_IPers_DullTool")
    end
    return text
end

local function addCutOptions(sub, playerObj, playerNum, item, blocked, method)
    local haveTool = IPers.findTool(playerObj:getInventory(), item, method) ~= nil
    local blocker = blocked
    if not blocker and not IPers.hasRoom(item) then blocker = noRoomText(item) end
    if not blocker and not haveTool then blocker = needToolText(item, method) end
    local hint = blocker or toolTooltip(playerObj, item, method)
    for _, kind in ipairs({ IPers.KIND_IMAGE, IPers.KIND_TEXT }) do
        local label = kind == IPers.KIND_IMAGE and CUT_TEXT[method].image or CUT_TEXT[method].text
        local opt = sub:addOption(getText(label), item, Menu.onCut, playerNum, kind, method)
        opt.notAvailable = blocker ~= nil
        addTooltip(opt, hint)
    end
end

-- Scratch Out covers etchings or scorings and, on items that can be etched or scored, paintings.
-- method: the item's IPers.cutMethod.
local function addScratchOptions(sub, playerObj, playerNum, item, blocked, method)
    local indexes = IPers.targets(item, IPers.ACTION_SCRATCH)
    if #indexes == 0 then return end
    local menu = subMenu(sub, getText("ContextMenu_IPers_ScratchOut"))
    local blocker = blocked
    if not blocker and not IPers.findTool(playerObj:getInventory(), item, method, true) then
        blocker = needToolText(item, method, true)
    end
    addMarkList(menu, item, playerNum, indexes, Menu.onScratch, blocker, toolTooltip(playerObj, item, method, true))
end

-- Welding ---------------------------------------------------------------------------------------------
-- The torch, rods, and mask for welding item, or for removing a weld (no rods). If something is missing: nil, nil,
-- nil, and its name in the texts' keys (Tooltip_IPers_Need..., IGUI_IPers_No...).
local function weldingSupplies(playerObj, item, removing)
    local inv = playerObj:getInventory()
    local torch = IPers.findTorch(inv, item)
    if not torch then return nil, nil, nil, "Torch" end
    local rods
    if not removing then
        rods = IPers.findRods(inv, item)
        if not rods then return nil, nil, nil, "Rods" end
    end
    local mask = IPers.findWeldingMask(playerObj, item)
    if not mask then return nil, nil, nil, "WeldingMask" end
    return torch, rods, mask
end

local function queueWeld(playerObj, item, kind, text, index)
    local torch, rods, mask, missing = weldingSupplies(playerObj, item, kind == IPers.ACTION_UNWELD)
    if missing then
        HaloTextHelper.addBadText(playerObj, getText("IGUI_IPers_No" .. missing))
        return
    end
    transfer(playerObj, item, torch, rods)
    -- As before vanilla's welding: put the mask on.
    if not IPers.isWorn(playerObj, mask) then
        ISInventoryPaneContextMenu.wearItem(mask, playerObj:getPlayerNum())
    end
    ISTimedActionQueue.add(ItemPersonalizationWeldAction:new(playerObj, item, torch, rods, kind, text or "", index or 0))
end

function Menu.onWeldClick(_, button, playerObj, item, kind)
    if button.internal == "OK" then
        local text = IPers.cleanText(button.parent.entry:getText(), IPers.option("PersonalizationLength"))
        if text then queueWeld(playerObj, item, kind, text, 0) end
    end
    restoreInventoryFocus(playerObj:getPlayerNum())
end

function Menu.onWeld(item, playerNum, kind)
    local title = getText(kind == IPers.KIND_IMAGE and "IGUI_IPers_WeldImageTitle" or "IGUI_IPers_WeldTextTitle")
    openTextBox(playerNum, title, "", IPers.option("PersonalizationLength"), Menu.onWeldClick, item, kind)
end

function Menu.onUnweld(item, playerNum, index, key)
    queueWeld(getSpecificPlayer(playerNum), item, IPers.ACTION_UNWELD, key, index)
end

local function addWeldOptions(sub, playerObj, playerNum, item, blocked)
    local risk = IPers.weldRisk(item)
    if risk then blocked = getText("Tooltip_IPers_WeldRisk" .. risk) end
    local blocker = blocked
    if not blocker and not IPers.hasRoom(item) then blocker = noRoomText(item) end
    if not blocker then
        local _, _, _, missing = weldingSupplies(playerObj, item, false)
        blocker = missing and getText("Tooltip_IPers_Need" .. missing)
    end
    for _, kind in ipairs({ IPers.KIND_IMAGE, IPers.KIND_TEXT }) do
        local label = kind == IPers.KIND_IMAGE and "ContextMenu_IPers_WeldImage" or "ContextMenu_IPers_WeldText"
        local opt = sub:addOption(getText(label), item, Menu.onWeld, playerNum, kind)
        opt.notAvailable = blocker ~= nil
        addTooltip(opt, blocker or getText("Tooltip_IPers_UsesTorchAndRods"))
    end

    local indexes = IPers.targets(item, IPers.ACTION_UNWELD)
    if #indexes == 0 then return end
    local menu = subMenu(sub, getText("ContextMenu_IPers_RemoveWeld"))
    local removeBlocker = blocked
    if not removeBlocker then
        local _, _, _, missing = weldingSupplies(playerObj, item, true)
        removeBlocker = missing and getText("Tooltip_IPers_Need" .. missing)
    end
    local hint = getText("Tooltip_IPers_UsesTorch")
    if item:getConditionMax() > 0 then
        local chance = math.floor(IPers.weldDamageChance(playerObj:getPerkLevel(Perks.MetalWelding)) + 0.5)
        hint = hint .. " <LINE> " .. getText("Tooltip_IPers_WeldDamage", chance .. "%")
    end
    addMarkList(menu, item, playerNum, indexes, Menu.onUnweld, removeBlocker, hint)
end

-- Embroidery ------------------------------------------------------------------------------------------
local function queueEmbroider(playerObj, item, kind, text, index)
    local inv = playerObj:getInventory()
    local unpicking = kind == IPers.ACTION_UNPICK
    local tool
    if unpicking then tool = IPers.findUnpickTool(inv, item) else tool = IPers.findNeedle(inv) end
    if not tool then
        HaloTextHelper.addBadText(playerObj, getText(unpicking and "IGUI_IPers_NoUnpickTool" or "IGUI_IPers_NoNeedle"))
        return
    end
    local thread
    if not unpicking then
        thread = IPers.findThread(inv)
        if not thread then
            HaloTextHelper.addBadText(playerObj, getText("IGUI_IPers_NoThread"))
            return
        end
    end
    transfer(playerObj, thread, item, tool)
    ISTimedActionQueue.add(ItemPersonalizationEmbroiderAction:new(playerObj, item, tool, kind, text or "",
        index or 0, thread))
end

function Menu.onEmbroiderClick(_, button, playerObj, item, kind)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = IPers.cleanText(button.parent.entry:getText(), IPers.option("PersonalizationLength"))
        if text then queueEmbroider(playerObj, item, kind, text, 0) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onEmbroider(item, playerNum, kind)
    local title = kind == IPers.KIND_IMAGE and getText("IGUI_IPers_EmbroiderImageTitle")
        or getText("IGUI_IPers_EmbroiderTextTitle")
    openTextBox(playerNum, title, "", IPers.option("PersonalizationLength"), Menu.onEmbroiderClick, item, kind)
end

function Menu.onUnpick(item, playerNum, index, key)
    queueEmbroider(getSpecificPlayer(playerNum), item, IPers.ACTION_UNPICK, key, index)
end

local function addEmbroideryOptions(sub, playerObj, playerNum, item, blocked)
    local inv = playerObj:getInventory()
    local blocker = blocked
    if not blocker and not IPers.hasRoom(item) then blocker = noRoomText(item) end
    if not blocker and not IPers.findNeedle(inv) then blocker = getText("Tooltip_IPers_NeedNeedle") end
    if not blocker and not IPers.findThread(inv) then blocker = getText("Tooltip_IPers_NeedThread") end
    local hint = blocker or getText("Tooltip_IPers_UsesThread")
    for _, kind in ipairs({ IPers.KIND_IMAGE, IPers.KIND_TEXT }) do
        local label = kind == IPers.KIND_IMAGE and "ContextMenu_IPers_EmbroiderImage"
            or "ContextMenu_IPers_EmbroiderText"
        local opt = sub:addOption(getText(label), item, Menu.onEmbroider, playerNum, kind)
        opt.notAvailable = blocker ~= nil
        addTooltip(opt, hint)
    end

    local indexes = IPers.targets(item, IPers.ACTION_UNPICK)
    if #indexes == 0 then return end
    local menu = subMenu(sub, getText("ContextMenu_IPers_Unpick"))
    local tool = IPers.findUnpickTool(inv, item)
    local unpickBlocker = blocked or (not tool and getText("Tooltip_IPers_NeedUnpickTool")) or nil
    local unpickHint = tool and getText("Tooltip_IPers_UsingTool", tool:getDisplayName())
    addMarkList(menu, item, playerNum, indexes, Menu.onUnpick, unpickBlocker, unpickHint)
end

-- Painting --------------------------------------------------------------------------------------------
local function queuePaint(playerObj, item, kind, text, index, paint)
    local inv = playerObj:getInventory()
    if not paint or not inv:containsRecursive(paint) or not IPers.isUsablePaint(paint) then
        HaloTextHelper.addBadText(playerObj, getText("IGUI_IPers_NoPaint"))
        return
    end
    local brush
    if IPers.paintStyle(paint) == "can" then brush = IPers.findBrush(inv, item) end
    transfer(playerObj, item, paint, brush)
    ISTimedActionQueue.add(ItemPersonalizationPaintAction:new(playerObj, item, kind, text or "", index or 0, paint,
        brush))
end

function Menu.onPaintClick(_, button, playerObj, item, kind, paint)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = IPers.cleanText(button.parent.entry:getText(), IPers.option("PersonalizationLength"))
        if text then queuePaint(playerObj, item, kind, text, 0, paint) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onPaint(item, playerNum, kind, paint)
    local title = kind == IPers.KIND_IMAGE and getText("IGUI_IPers_PaintImageTitle")
        or getText("IGUI_IPers_PaintTextTitle")
    openTextBox(playerNum, title, "", IPers.option("PersonalizationLength"), Menu.onPaintClick, item, kind, paint)
end

function Menu.onPaintOver(item, playerNum, index, key, paint)
    queuePaint(getSpecificPlayer(playerNum), item, IPers.ACTION_PAINT_OVER, key, index, paint)
end

function Menu.onScrub(item, playerNum, index, key)
    local playerObj = getSpecificPlayer(playerNum)
    local inv = playerObj:getInventory()
    local scrubber, gasoline = IPers.findScrubber(inv, item), IPers.findGasoline(inv, item)
    if not scrubber or not gasoline then
        HaloTextHelper.addBadText(playerObj, getText(scrubber and "IGUI_IPers_NoGasoline" or "IGUI_IPers_NoScrubber"))
        return
    end
    transfer(playerObj, item, scrubber, gasoline)
    ISTimedActionQueue.add(ItemPersonalizationPaintAction:new(playerObj, item, IPers.ACTION_SCRUB, key, index, gasoline,
        scrubber))
end

-- Tooltip for painting with this paint: what applies it, and what it costs.
local function paintHint(paint, brush)
    local method = IPers.paintMethod(paint, brush)
    local text
    if method == "brush" then
        text = getText("Tooltip_IPers_UsingTool", brush:getDisplayName())
    elseif method == "fingers" then
        text = getText("Tooltip_IPers_FingerPaint")
    else
        text = getText("Tooltip_IPers_UsingTool", paint:getDisplayName())
    end
    if IPers.paintUsesUp(paint) then text = text .. " <LINE> " .. getText("Tooltip_IPers_UsesPaint") end
    return text
end

-- One option per paint under menu; onPick(target, playerNum, a, b, paint) via args.
local function addPaintList(menu, paints, brush, blocker, target, onPick, playerNum, a, b)
    for _, paint in ipairs(paints) do
        local o
        if b ~= nil then
            o = menu:addOption(paint:getDisplayName(), target, onPick, playerNum, a, b, paint)
        else
            o = menu:addOption(paint:getDisplayName(), target, onPick, playerNum, a, paint)
        end
        o.itemForTexture = paint -- the icon tells spray cans of different colors apart
        o.notAvailable = blocker ~= nil
        addTooltip(o, blocker or paintHint(paint, brush))
    end
end

local function addPaintingOptions(sub, playerObj, playerNum, item, blocked)
    local inv = playerObj:getInventory()
    local paints = IPers.findPaints(inv, item)
    local brush = IPers.findBrush(inv, item)
    local blocker = blocked
    if not blocker and not IPers.hasRoom(item) then blocker = noRoomText(item) end

    for _, kind in ipairs({ IPers.KIND_IMAGE, IPers.KIND_TEXT }) do
        local label = getText(kind == IPers.KIND_IMAGE and "ContextMenu_IPers_PaintImage"
            or "ContextMenu_IPers_PaintText")
        if #paints == 0 then
            local opt = sub:addOption(label)
            opt.notAvailable = true
            addTooltip(opt, blocker or getText("Tooltip_IPers_NeedPaint"))
        else
            local menu = subMenu(sub, label)
            addPaintList(menu, paints, brush, blocker, item, Menu.onPaint, playerNum, kind)
        end
    end

    local overIndexes = IPers.targets(item, IPers.ACTION_PAINT_OVER)
    if #overIndexes > 0 then
        local menu = subMenu(sub, getText("ContextMenu_IPers_PaintOver"))
        local covers = {}
        for _, p in ipairs(paints) do
            if IPers.canCoverWith(p) then covers[#covers + 1] = p end
        end
        local marks = IPers.getMarks(item)
        for _, i in ipairs(overIndexes) do
            local label = shorten(IPers.formatMark(marks[i]), MENU_LABEL_MAX)
            if blocked or #covers == 0 then
                local o = menu:addOption(label)
                o.notAvailable = true
                addTooltip(o, blocked or getText("Tooltip_IPers_NeedCoverPaint"))
            else
                local paintMenu = subMenu(menu, label)
                addPaintList(paintMenu, covers, brush, nil, item, Menu.onPaintOver, playerNum, i,
                    IPers.markKey(marks[i]))
            end
        end
    end

    local scrubIndexes = IPers.targets(item, IPers.ACTION_SCRUB)
    if #scrubIndexes > 0 then
        local menu = subMenu(sub, getText("ContextMenu_IPers_ScrubOff"))
        local scrubber, gasoline = IPers.findScrubber(inv, item), IPers.findGasoline(inv, item)
        local scrubBlocker = IPers.isDelicate(item) and getText("Tooltip_IPers_Delicate") or blocked
        if not scrubBlocker and not scrubber then scrubBlocker = getText("Tooltip_IPers_NeedScrubber") end
        if not scrubBlocker and not gasoline then scrubBlocker = getText("Tooltip_IPers_NeedGasoline") end
        local hint = scrubber and getText("Tooltip_IPers_UsingTool", scrubber:getDisplayName())
        addMarkList(menu, item, playerNum, scrubIndexes, Menu.onScrub, scrubBlocker, hint)
    end
end

-- Admin -----------------------------------------------------------------------------------------------
-- Changes an item at once, if it's still in the main inventory, and tells the server.
local function adminChange(playerObj, item, change)
    if not IPers.canEditMarks(playerObj) or not playerObj:getInventory():contains(item) or not change() then return end
    item:syncItemFields()
    refreshInventories(playerObj:getPlayerNum())
end

function Menu.onAdminAddClick(_, button, playerObj, item, kind, method)
    if button.internal == "OK" then
        adminChange(playerObj, item, function()
            return IPers.adminAddMark(item, method, kind, button.parent.entry:getText(), button.parent.pickedColor)
        end)
    end
    restoreInventoryFocus(playerObj:getPlayerNum())
end

-- method and kind -> the title of the text box and the menu label, both shared with the normal options.
local ADMIN_ADD = {
    { IPers.METHOD_ETCH, "Etch" }, { IPers.METHOD_SCORE, "Score" }, { IPers.METHOD_WELD, "Weld" },
    { IPers.METHOD_EMBROIDER, "Embroider" }, { IPers.METHOD_PAINT, "Paint" },
}
local KIND_NAMES = { [IPers.KIND_IMAGE] = "Image", [IPers.KIND_TEXT] = "Text" }

function Menu.onAdminAdd(item, playerNum, method, kind, titleKey)
    withItemInInventory(getSpecificPlayer(playerNum), item, playerNum, function()
        local modal = openTextBox(playerNum, getText(titleKey), "", IPers.option("PersonalizationLength"),
            Menu.onAdminAddClick, item, kind, method)
        if method == IPers.METHOD_PAINT then addColorButton(modal, playerNum, { r = 0.92, g = 0.92, b = 0.92 }) end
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
    for _, add in ipairs(ADMIN_ADD) do
        local method, verb = add[1], add[2]
        for _, kind in ipairs({ IPers.KIND_IMAGE, IPers.KIND_TEXT }) do
            local name = verb .. KIND_NAMES[kind]
            local opt = menu:addOption(getText("ContextMenu_IPers_" .. name), item, Menu.onAdminAdd, playerNum, method, kind,
                "IGUI_IPers_" .. name .. "Title")
            addTooltip(opt, getText("Tooltip_IPers_Admin"))
        end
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

    local cut = IPers.cutMethod(item)
    local etchable = etchOn and cut == IPers.METHOD_ETCH
    local scorable = scoreOn and cut == IPers.METHOD_SCORE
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
    if etchable or scorable then
        addCutOptions(sub, playerObj, playerNum, item, blocked, cut)
        addScratchOptions(sub, playerObj, playerNum, item, blocked, cut)
    end
    if weldable then addWeldOptions(sub, playerObj, playerNum, item, blocked) end
    if embroiderable then addEmbroideryOptions(sub, playerObj, playerNum, item, blocked) end
    if paintable then addPaintingOptions(sub, playerObj, playerNum, item, blocked) end
    if admin then addAdminOptions(sub, playerNum, item) end
end

Events.OnFillInventoryObjectContextMenu.Add(Menu.fill)
