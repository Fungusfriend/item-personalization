-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    RP Item Manipulation: inventory right-click menu.

    Adds a "Personalize" submenu (OnFillInventoryObjectContextMenu) with:
      Rename...               any item; same mechanism as vanilla's Rename (client side + syncItemFields)
      Restore Original Name   when the item has a custom name
      Carve Image...          "Engraved with <description>."  (hard goods only, needs a carving tool)
      Carve Text...           "Engraving: <text>"
      Scratch Out >           one entry per carving still readable
      Embroider Image...      "Embroidered with <description>."  (clothing and soft goods, needle + thread)
      Embroider Text...       "Embroidery: <text>"
      Unpick >                one entry per embroidery; removes it (needle, scissors, razor, knife or awl)

    The item (and tool) are moved to the main inventory first, as vanilla does for its actions:
    the timed action and a client-side syncItemFields both need them there.
]]

require "ISUI/ISInventoryPaneContextMenu"
require "ISUI/ISTextBox"
require "RPItemManipulation/Core"
require "TimedActions/RPItemManipulationCarveAction"
require "TimedActions/RPItemManipulationEmbroiderAction"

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

local function openTextBox(playerNum, title, default, maxChars, onClick, item, kind)
    local playerObj = getSpecificPlayer(playerNum)
    local modal = ISTextBox:new(0, 0, 320, 180, title, default or "", nil, onClick, playerNum, playerObj, item, kind)
    modal.maxChars = maxChars
    modal.noEmpty = true
    modal:initialise()
    modal:addToUIManager()
    focusAfterModal(playerNum, modal)
end

-- Rename ----------------------------------------------------------------------------------------------
function Menu.onRenameClick(_, button, playerObj, item)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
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
    local script = item:getScriptItem()
    if script then item:setName(script:getDisplayName()) end
    item:setCustomName(false)
    item:syncItemFields()
    refreshInventories(playerNum)
end

function Menu.onRestoreName(item, playerNum)
    withItemInInventory(getSpecificPlayer(playerNum), item, playerNum, Menu.restoreName)
end

-- Carving ---------------------------------------------------------------------------------------------
local function queueCarve(playerObj, item, kind, text, index)
    local tool = RPIM.findTool(playerObj:getInventory(), item)
    if not tool then
        HaloTextHelper.addBadText(playerObj, getText("IGUI_RPIM_NoTool"))
        return
    end
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, tool)
    ISTimedActionQueue.add(RPItemManipulationCarveAction:new(playerObj, item, tool, kind, text or "", index or 0))
end

function Menu.onCarveClick(_, button, playerObj, item, kind)
    local playerNum = playerObj:getPlayerNum()
    if button.internal == "OK" then
        local text = RPIM.cleanText(button.parent.entry:getText(), RPIM.option("PersonalizationLength"))
        if text then queueCarve(playerObj, item, kind, text, 0) end
    end
    restoreInventoryFocus(playerNum)
end

function Menu.onCarve(item, playerNum, kind)
    local title = kind == RPIM.KIND_IMAGE and getText("IGUI_RPIM_CarveImageTitle") or getText("IGUI_RPIM_CarveTextTitle")
    openTextBox(playerNum, title, "", RPIM.option("PersonalizationLength"), Menu.onCarveClick, item, kind)
end

function Menu.onScratch(item, playerNum, index)
    queueCarve(getSpecificPlayer(playerNum), item, RPIM.ACTION_SCRATCH, "", index)
end

-- Builds the carve options' shared state: disabled with a tooltip when there is no tool or no room.
local function carveBlocker(playerObj, item)
    if not RPIM.hasRoom(item) then
        return getText("Tooltip_RPIM_NoRoom", RPIM.option("PersonalizationSlots"))
    end
    if not RPIM.findTool(playerObj:getInventory(), item) then
        return getText("Tooltip_RPIM_NeedTool")
    end
    return nil
end

local function toolTooltip(playerObj, item)
    local tool = RPIM.findTool(playerObj:getInventory(), item)
    if not tool then return getText("Tooltip_RPIM_NeedTool") end
    local text = getText("Tooltip_RPIM_UsingTool", tool:getDisplayName())
    if RPIM.toolGrade(tool) == "dull" then
        text = text .. " <LINE> " .. getText("Tooltip_RPIM_DullTool")
    end
    return text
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
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, thread)
    end
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, tool)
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

function Menu.onUnpick(item, playerNum, index, text)
    queueEmbroider(getSpecificPlayer(playerNum), item, RPIM.ACTION_UNPICK, text, index)
end

-- Why embroidering (unpicking = false) or unpicking (true) is blocked, or nil.
local function embroideryBlocker(playerObj, item, unpicking)
    if playerObj:isEquippedClothing(item) then return getText("Tooltip_RPIM_TakeOffFirst") end
    local inv = playerObj:getInventory()
    if unpicking then
        if not RPIM.findUnpickTool(inv, item) then return getText("Tooltip_RPIM_NeedUnpickTool") end
        return nil
    end
    if not RPIM.findNeedle(inv) then return getText("Tooltip_RPIM_NeedNeedle") end
    if not RPIM.findThread(inv) then return getText("Tooltip_RPIM_NeedThread") end
    return nil
end

local function addEmbroideryOptions(sub, playerObj, playerNum, item)
    local blocker
    if not RPIM.hasRoom(item) then
        blocker = getText("Tooltip_RPIM_NoRoom", RPIM.option("PersonalizationSlots"))
    else
        blocker = embroideryBlocker(playerObj, item, false)
    end
    local hint = blocker or getText("Tooltip_RPIM_UsesThread")
    local optImage = sub:addOption(getText("ContextMenu_RPIM_EmbroiderImage"), item, Menu.onEmbroider, playerNum,
        RPIM.KIND_IMAGE)
    local optText = sub:addOption(getText("ContextMenu_RPIM_EmbroiderText"), item, Menu.onEmbroider, playerNum,
        RPIM.KIND_TEXT)
    for _, opt in ipairs({ optImage, optText }) do
        opt.notAvailable = blocker ~= nil
        addTooltip(opt, hint)
    end

    local indexes = RPIM.unpickable(item)
    if #indexes == 0 then return end
    local unpickOpt = sub:addOption(getText("ContextMenu_RPIM_Unpick"))
    local unpickMenu = ISContextMenu:getNew(sub)
    sub:addSubMenu(unpickOpt, unpickMenu)
    local marks = RPIM.getCarvings(item)
    local unpickBlocker = embroideryBlocker(playerObj, item, true)
    local unpickTool = RPIM.findUnpickTool(playerObj:getInventory(), item)
    local unpickHint = unpickBlocker or getText("Tooltip_RPIM_UsingTool", unpickTool:getDisplayName())
    for _, i in ipairs(indexes) do
        local o = unpickMenu:addOption(shorten(RPIM.formatCarving(marks[i]), MENU_LABEL_MAX), item, Menu.onUnpick,
            playerNum, i, marks[i].text)
        o.notAvailable = unpickBlocker ~= nil
        addTooltip(o, unpickHint)
    end
end

function Menu.fill(playerNum, context, items)
    local renameOn, carveOn, embroiderOn = RPIM.option("EnableRename"), RPIM.option("EnableCarving"),
        RPIM.option("EnableEmbroidery")
    if not renameOn and not carveOn and not embroiderOn then return end

    local item = ISInventoryPane.getActualItems(items)[1]
    if not item then return end
    local playerObj = getSpecificPlayer(playerNum)
    if not playerObj or playerObj:isDead() then return end

    local carvable = carveOn and RPIM.isCarvable(item)
    local embroiderable = embroiderOn and RPIM.isEmbroiderable(item)
    if not renameOn and not carvable and not embroiderable then return end

    local parent = context:addOption(getText("ContextMenu_RPIM_Personalize"))
    local sub = ISContextMenu:getNew(context)
    context:addSubMenu(parent, sub)

    if renameOn then
        sub:addOption(getText("ContextMenu_RPIM_Rename"), item, Menu.onRename, playerNum)
        if item:isCustomName() then
            sub:addOption(getText("ContextMenu_RPIM_RestoreName"), item, Menu.onRestoreName, playerNum)
        end
    end

    if embroiderable then
        addEmbroideryOptions(sub, playerObj, playerNum, item)
        return
    end
    if not carvable then return end

    local blocker = carveBlocker(playerObj, item)
    local hint = blocker or toolTooltip(playerObj, item)
    local optImage = sub:addOption(getText("ContextMenu_RPIM_CarveImage"), item, Menu.onCarve, playerNum, RPIM.KIND_IMAGE)
    local optText = sub:addOption(getText("ContextMenu_RPIM_CarveText"), item, Menu.onCarve, playerNum, RPIM.KIND_TEXT)
    for _, opt in ipairs({ optImage, optText }) do
        opt.notAvailable = blocker ~= nil
        addTooltip(opt, hint)
    end

    local readable = RPIM.scratchable(item)
    if #readable > 0 then
        local scratchOpt = sub:addOption(getText("ContextMenu_RPIM_ScratchOut"))
        local scratchMenu = ISContextMenu:getNew(sub)
        sub:addSubMenu(scratchOpt, scratchMenu)
        local carvings = RPIM.getCarvings(item)
        local haveTool = RPIM.findTool(playerObj:getInventory(), item) ~= nil
        for _, i in ipairs(readable) do
            local o = scratchMenu:addOption(shorten(RPIM.formatCarving(carvings[i]), MENU_LABEL_MAX), item,
                Menu.onScratch, playerNum, i)
            o.notAvailable = not haveTool
            addTooltip(o, toolTooltip(playerObj, item))
        end
    end
end

Events.OnFillInventoryObjectContextMenu.Add(Menu.fill)
