-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    RP Item Manipulation: inventory right-click menu.

    Adds a "Personalize" submenu (OnFillInventoryObjectContextMenu) with:
      Rename...               any item; same mechanism as vanilla's Rename (client side + syncItemFields)
      Restore Original Name   when the item has a custom name and its script has a display name
    Both are greyed out on literature someone else locked (vanilla's journal lock, written ID cards).
      Etch Image...           "Etched with <description>."  (hard goods, needs an etching tool)
      Etch Text...            "Etching: <text>"
      Score Image...          "Scored with <description>."  (clay, dough, paper, leather; same tools + clay tool)
      Score Text...           "Scoring: <text>"
      Scratch Out >           one entry per etching, scoring or painting still readable (items that can be
                              etched or scored)
      Embroider Image...      "Embroidered with <description>."  (clothing and soft goods, needle + thread)
      Embroider Text...       "Embroidery: <text>"
      Unpick >                one entry per embroidery; removes it (needle, scissors, razor, knife or awl)
      Paint Image >           one entry per paint: "Painted with <description>." in the paint's color
      Paint Text >            one entry per paint: "Painted: <text>"
      Paint Over >            one entry per painting, then per paint: "A painted-over marking."
      Scrub Off >             one entry per painting; removes it (scrubber + water)
    Items with hard and soft parts (shoes, hard hats) get etching and embroidery.

    The item (and tools) are moved to the main inventory first, as vanilla does for its actions:
    the timed action and a client-side syncItemFields both need them there.
]]

require "ISUI/ISInventoryPaneContextMenu"
require "ISUI/ISTextBox"
require "RPItemManipulation/Core"
require "TimedActions/RPItemManipulationEtchAction"
require "TimedActions/RPItemManipulationEmbroiderAction"
require "TimedActions/RPItemManipulationPaintAction"

local RPIM = RPItemManipulation
RPIM.Menu = RPIM.Menu or {}
local Menu = RPIM.Menu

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
end

local function transfer(playerObj, ...)
    for _, i in ipairs({ ... }) do
        if i then ISInventoryPaneContextMenu.transferIfNeeded(playerObj, i) end
    end
end

-- Adds an option per marking at the given indexes; onPick(item, playerNum, index, key[, extra]).
local function addMarkList(menu, item, playerNum, indexes, onPick, blocker, hint, extra)
    local marks = RPIM.getMarks(item)
    local opts = {}
    for _, i in ipairs(indexes) do
        local o = menu:addOption(shorten(RPIM.formatMark(marks[i]), MENU_LABEL_MAX), item, onPick, playerNum, i,
            RPIM.markKey(marks[i]), extra)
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

local function noRoomText()
    return getText("Tooltip_RPIM_NoRoom", RPIM.option("PersonalizationSlots"))
end

-- Rename ----------------------------------------------------------------------------------------------
function Menu.onRenameClick(_, button, playerObj, item)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" and not RPIM.isLockedFor(item, playerObj) then
        local name = RPIM.cleanText(button.parent.entry:getText(), RPIM.option("MaxNameLength"))
        if name then
            item:setName(name)
            item:setCustomName(true)
            item:syncItemFields()
            refreshInventories(playerNum)
        end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.openRename(item, playerNum)
    openTextBox(playerNum, getText("IGUI_RPIM_RenameTitle"), item:getName(), RPIM.option("MaxNameLength"),
        Menu.onRenameClick, item)
end

function Menu.onRename(item, playerNum)
    withItemInInventory(getSpecificPlayer(playerNum), item, playerNum, Menu.openRename)
end

function Menu.restoreName(item, playerNum)
    local name = RPIM.originalName(item)
    if not name or RPIM.isLockedFor(item, getSpecificPlayer(playerNum)) then return end
    item:setName(name)
    item:setCustomName(false)
    item:syncItemFields()
    refreshInventories(playerNum)
end

function Menu.onRestoreName(item, playerNum)
    withItemInInventory(getSpecificPlayer(playerNum), item, playerNum, Menu.restoreName)
end

-- Etching and scoring ---------------------------------------------------------------------------------
-- Both cut lines with a tool and share one action; method is RPIM.METHOD_ETCH or RPIM.METHOD_SCORE.
local CUT_TEXT = {
    [RPIM.METHOD_ETCH] = {
        image = "ContextMenu_RPIM_EtchImage", text = "ContextMenu_RPIM_EtchText",
        imageTitle = "IGUI_RPIM_EtchImageTitle", textTitle = "IGUI_RPIM_EtchTextTitle",
        noTool = "IGUI_RPIM_NoTool", needTool = "Tooltip_RPIM_NeedTool",
    },
    [RPIM.METHOD_SCORE] = {
        image = "ContextMenu_RPIM_ScoreImage", text = "ContextMenu_RPIM_ScoreText",
        imageTitle = "IGUI_RPIM_ScoreImageTitle", textTitle = "IGUI_RPIM_ScoreTextTitle",
        noTool = "IGUI_RPIM_NoScoringTool", needTool = "Tooltip_RPIM_NeedScoringTool",
    },
}

local function queueCut(playerObj, item, kind, text, index, method)
    local tool = RPIM.findTool(playerObj:getInventory(), item, method)
    if not tool then
        HaloTextHelper.addBadText(playerObj, getText(CUT_TEXT[method].noTool))
        return
    end
    transfer(playerObj, item, tool)
    ISTimedActionQueue.add(RPItemManipulationEtchAction:new(playerObj, item, tool, kind, text or "", index or 0,
        method))
end

function Menu.onCutClick(_, button, playerObj, item, kind, method)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = RPIM.cleanText(button.parent.entry:getText(), RPIM.option("PersonalizationLength"))
        if text then queueCut(playerObj, item, kind, text, 0, method) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onCut(item, playerNum, kind, method)
    local t = CUT_TEXT[method]
    local title = getText(kind == RPIM.KIND_IMAGE and t.imageTitle or t.textTitle)
    openTextBox(playerNum, title, "", RPIM.option("PersonalizationLength"), Menu.onCutClick, item, kind, method)
end

function Menu.onScratch(item, playerNum, index, key)
    queueCut(getSpecificPlayer(playerNum), item, RPIM.ACTION_SCRATCH, key, index, RPIM.cutMethod(item))
end

local function toolTooltip(playerObj, item, method)
    local tool = RPIM.findTool(playerObj:getInventory(), item, method)
    if not tool then return getText(CUT_TEXT[method].needTool) end
    local text = getText("Tooltip_RPIM_UsingTool", tool:getDisplayName())
    if RPIM.toolGrade(tool, method) == "dull" then
        text = text .. " <LINE> " .. getText("Tooltip_RPIM_DullTool")
    end
    return text
end

local function addCutOptions(sub, playerObj, playerNum, item, worn, method)
    local haveTool = RPIM.findTool(playerObj:getInventory(), item, method) ~= nil
    local blocker = worn
    if not blocker and not RPIM.hasRoom(item) then blocker = noRoomText() end
    if not blocker and not haveTool then blocker = getText(CUT_TEXT[method].needTool) end
    local hint = blocker or toolTooltip(playerObj, item, method)
    for _, kind in ipairs({ RPIM.KIND_IMAGE, RPIM.KIND_TEXT }) do
        local label = kind == RPIM.KIND_IMAGE and CUT_TEXT[method].image or CUT_TEXT[method].text
        local opt = sub:addOption(getText(label), item, Menu.onCut, playerNum, kind, method)
        opt.notAvailable = blocker ~= nil
        addTooltip(opt, hint)
    end
end

-- Scratch Out covers etchings or scorings and, on items that can be etched or scored, paintings.
-- method: the item's RPIM.cutMethod.
local function addScratchOptions(sub, playerObj, playerNum, item, worn, method)
    local indexes = RPIM.targets(item, RPIM.ACTION_SCRATCH)
    if #indexes == 0 then return end
    local menu = subMenu(sub, getText("ContextMenu_RPIM_ScratchOut"))
    local blocker = worn
    if not blocker and not RPIM.findTool(playerObj:getInventory(), item, method) then
        blocker = getText(CUT_TEXT[method].needTool)
    end
    addMarkList(menu, item, playerNum, indexes, Menu.onScratch, blocker, toolTooltip(playerObj, item, method))
end

-- Embroidery ------------------------------------------------------------------------------------------
local function queueEmbroider(playerObj, item, kind, text, index)
    local inv = playerObj:getInventory()
    local unpicking = kind == RPIM.ACTION_UNPICK
    local tool
    if unpicking then tool = RPIM.findUnpickTool(inv, item) else tool = RPIM.findNeedle(inv) end
    if not tool then
        HaloTextHelper.addBadText(playerObj, getText(unpicking and "IGUI_RPIM_NoUnpickTool" or "IGUI_RPIM_NoNeedle"))
        return
    end
    local thread
    if not unpicking then
        thread = RPIM.findThread(inv)
        if not thread then
            HaloTextHelper.addBadText(playerObj, getText("IGUI_RPIM_NoThread"))
            return
        end
    end
    transfer(playerObj, thread, item, tool)
    ISTimedActionQueue.add(RPItemManipulationEmbroiderAction:new(playerObj, item, tool, kind, text or "",
        index or 0, thread))
end

function Menu.onEmbroiderClick(_, button, playerObj, item, kind)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = RPIM.cleanText(button.parent.entry:getText(), RPIM.option("PersonalizationLength"))
        if text then queueEmbroider(playerObj, item, kind, text, 0) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onEmbroider(item, playerNum, kind)
    local title = kind == RPIM.KIND_IMAGE and getText("IGUI_RPIM_EmbroiderImageTitle")
        or getText("IGUI_RPIM_EmbroiderTextTitle")
    openTextBox(playerNum, title, "", RPIM.option("PersonalizationLength"), Menu.onEmbroiderClick, item, kind)
end

function Menu.onUnpick(item, playerNum, index, key)
    queueEmbroider(getSpecificPlayer(playerNum), item, RPIM.ACTION_UNPICK, key, index)
end

local function addEmbroideryOptions(sub, playerObj, playerNum, item, worn)
    local inv = playerObj:getInventory()
    local blocker = worn
    if not blocker and not RPIM.hasRoom(item) then blocker = noRoomText() end
    if not blocker and not RPIM.findNeedle(inv) then blocker = getText("Tooltip_RPIM_NeedNeedle") end
    if not blocker and not RPIM.findThread(inv) then blocker = getText("Tooltip_RPIM_NeedThread") end
    local hint = blocker or getText("Tooltip_RPIM_UsesThread")
    for _, kind in ipairs({ RPIM.KIND_IMAGE, RPIM.KIND_TEXT }) do
        local label = kind == RPIM.KIND_IMAGE and "ContextMenu_RPIM_EmbroiderImage" or "ContextMenu_RPIM_EmbroiderText"
        local opt = sub:addOption(getText(label), item, Menu.onEmbroider, playerNum, kind)
        opt.notAvailable = blocker ~= nil
        addTooltip(opt, hint)
    end

    local indexes = RPIM.targets(item, RPIM.ACTION_UNPICK)
    if #indexes == 0 then return end
    local menu = subMenu(sub, getText("ContextMenu_RPIM_Unpick"))
    local tool = RPIM.findUnpickTool(inv, item)
    local unpickBlocker = worn or (not tool and getText("Tooltip_RPIM_NeedUnpickTool")) or nil
    local unpickHint = tool and getText("Tooltip_RPIM_UsingTool", tool:getDisplayName())
    addMarkList(menu, item, playerNum, indexes, Menu.onUnpick, unpickBlocker, unpickHint)
end

-- Painting --------------------------------------------------------------------------------------------
local function queuePaint(playerObj, item, kind, text, index, paint)
    local inv = playerObj:getInventory()
    if not paint or not inv:containsRecursive(paint) or not RPIM.isUsablePaint(paint) then
        HaloTextHelper.addBadText(playerObj, getText("IGUI_RPIM_NoPaint"))
        return
    end
    local brush
    if RPIM.paintStyle(paint) == "can" then brush = RPIM.findBrush(inv, item) end
    transfer(playerObj, item, paint, brush)
    ISTimedActionQueue.add(RPItemManipulationPaintAction:new(playerObj, item, kind, text or "", index or 0, paint,
        brush))
end

function Menu.onPaintClick(_, button, playerObj, item, kind, paint)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = RPIM.cleanText(button.parent.entry:getText(), RPIM.option("PersonalizationLength"))
        if text then queuePaint(playerObj, item, kind, text, 0, paint) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onPaint(item, playerNum, kind, paint)
    local title = kind == RPIM.KIND_IMAGE and getText("IGUI_RPIM_PaintImageTitle") or getText("IGUI_RPIM_PaintTextTitle")
    openTextBox(playerNum, title, "", RPIM.option("PersonalizationLength"), Menu.onPaintClick, item, kind, paint)
end

function Menu.onPaintOver(item, playerNum, index, key, paint)
    queuePaint(getSpecificPlayer(playerNum), item, RPIM.ACTION_PAINT_OVER, key, index, paint)
end

function Menu.onScrub(item, playerNum, index, key)
    local playerObj = getSpecificPlayer(playerNum)
    local inv = playerObj:getInventory()
    local scrubber, water = RPIM.findScrubber(inv, item), RPIM.findWater(inv, item)
    if not scrubber or not water then
        HaloTextHelper.addBadText(playerObj, getText(scrubber and "IGUI_RPIM_NoWater" or "IGUI_RPIM_NoScrubber"))
        return
    end
    transfer(playerObj, item, scrubber, water)
    ISTimedActionQueue.add(RPItemManipulationPaintAction:new(playerObj, item, RPIM.ACTION_SCRUB, key, index, water,
        scrubber))
end

-- Tooltip for painting with this paint: what applies it, and what it costs.
local function paintHint(paint, brush)
    local method = RPIM.paintMethod(paint, brush)
    local text
    if method == "brush" then
        text = getText("Tooltip_RPIM_UsingTool", brush:getDisplayName())
    elseif method == "fingers" then
        text = getText("Tooltip_RPIM_FingerPaint")
    else
        text = getText("Tooltip_RPIM_UsingTool", paint:getDisplayName())
    end
    if RPIM.paintUsesUp(paint) then text = text .. " <LINE> " .. getText("Tooltip_RPIM_UsesPaint") end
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
        o.notAvailable = blocker ~= nil
        addTooltip(o, blocker or paintHint(paint, brush))
    end
end

local function addPaintingOptions(sub, playerObj, playerNum, item, worn)
    local inv = playerObj:getInventory()
    local paints = RPIM.findPaints(inv, item)
    local brush = RPIM.findBrush(inv, item)
    local blocker = worn
    if not blocker and not RPIM.hasRoom(item) then blocker = noRoomText() end

    for _, kind in ipairs({ RPIM.KIND_IMAGE, RPIM.KIND_TEXT }) do
        local label = getText(kind == RPIM.KIND_IMAGE and "ContextMenu_RPIM_PaintImage" or "ContextMenu_RPIM_PaintText")
        if #paints == 0 then
            local opt = sub:addOption(label)
            opt.notAvailable = true
            addTooltip(opt, blocker or getText("Tooltip_RPIM_NeedPaint"))
        else
            local menu = subMenu(sub, label)
            addPaintList(menu, paints, brush, blocker, item, Menu.onPaint, playerNum, kind)
        end
    end

    local overIndexes = RPIM.targets(item, RPIM.ACTION_PAINT_OVER)
    if #overIndexes > 0 then
        local menu = subMenu(sub, getText("ContextMenu_RPIM_PaintOver"))
        local covers = {}
        for _, p in ipairs(paints) do
            if RPIM.canCoverWith(p) then covers[#covers + 1] = p end
        end
        local marks = RPIM.getMarks(item)
        for _, i in ipairs(overIndexes) do
            local label = shorten(RPIM.formatMark(marks[i]), MENU_LABEL_MAX)
            if worn or #covers == 0 then
                local o = menu:addOption(label)
                o.notAvailable = true
                addTooltip(o, worn or getText("Tooltip_RPIM_NeedCoverPaint"))
            else
                local paintMenu = subMenu(menu, label)
                addPaintList(paintMenu, covers, brush, nil, item, Menu.onPaintOver, playerNum, i, RPIM.markKey(marks[i]))
            end
        end
    end

    local scrubIndexes = RPIM.targets(item, RPIM.ACTION_SCRUB)
    if #scrubIndexes > 0 then
        local menu = subMenu(sub, getText("ContextMenu_RPIM_ScrubOff"))
        local scrubber, water = RPIM.findScrubber(inv, item), RPIM.findWater(inv, item)
        local scrubBlocker = worn
        if not scrubBlocker and not scrubber then scrubBlocker = getText("Tooltip_RPIM_NeedScrubber") end
        if not scrubBlocker and not water then scrubBlocker = getText("Tooltip_RPIM_NeedWater") end
        local hint = scrubber and getText("Tooltip_RPIM_UsingTool", scrubber:getDisplayName())
        addMarkList(menu, item, playerNum, scrubIndexes, Menu.onScrub, scrubBlocker, hint)
    end
end

-- Menu ------------------------------------------------------------------------------------------------
function Menu.fill(playerNum, context, items)
    local renameOn, etchOn, embroiderOn, paintOn = RPIM.option("EnableRename"), RPIM.option("EnableEtching"),
        RPIM.option("EnableEmbroidery"), RPIM.option("EnablePainting")
    local scoreOn = RPIM.option("EnableScoring")
    if not renameOn and not etchOn and not embroiderOn and not paintOn and not scoreOn then return end

    local item = ISInventoryPane.getActualItems(items)[1]
    if not item then return end
    local playerObj = getSpecificPlayer(playerNum)
    if not playerObj or playerObj:isDead() then return end

    local cut = RPIM.cutMethod(item)
    local etchable = etchOn and cut == RPIM.METHOD_ETCH
    local scorable = scoreOn and cut == RPIM.METHOD_SCORE
    local embroiderable = embroiderOn and RPIM.isEmbroiderable(item)
    local paintable = paintOn and RPIM.isPaintable(item)
    if not renameOn and not etchable and not scorable and not embroiderable and not paintable then return end

    local parent = context:addOption(getText("ContextMenu_RPIM_Personalize"))
    local sub = ISContextMenu:getNew(context)
    context:addSubMenu(parent, sub)

    if renameOn then
        local opts = { sub:addOption(getText("ContextMenu_RPIM_Rename"), item, Menu.onRename, playerNum) }
        if item:isCustomName() and RPIM.originalName(item) then
            opts[2] = sub:addOption(getText("ContextMenu_RPIM_RestoreName"), item, Menu.onRestoreName, playerNum)
        end
        if RPIM.isLockedFor(item, playerObj) then
            for _, o in ipairs(opts) do
                o.notAvailable = true
                addTooltip(o, getText("Tooltip_RPIM_Locked"))
            end
        end
    end

    local worn = RPIM.isWorn(playerObj, item) and getText("Tooltip_RPIM_TakeOffFirst") or nil
    if etchable or scorable then
        addCutOptions(sub, playerObj, playerNum, item, worn, cut)
        addScratchOptions(sub, playerObj, playerNum, item, worn, cut)
    end
    if embroiderable then addEmbroideryOptions(sub, playerObj, playerNum, item, worn) end
    if paintable then addPaintingOptions(sub, playerObj, playerNum, item, worn) end
end

Events.OnFillInventoryObjectContextMenu.Add(Menu.fill)
