-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

--[[
    Item Personalization: a "Reset to Defaults" button under the mod's sandbox options.

    Vanilla has no reset for a page of sandbox options. Three screens show them, and all three build their pages once,
    as panels in a list box:
      ISServerSandboxOptionsUI   in game: the admin panel and the debug menu
      SandboxOptionsScreen       a new single player game
      ServerSettingsScreen       the settings of a hosted server
    The button changes only what the page shows. Nothing is saved until the player applies or saves the page as usual,
    so closing it drops the reset.
]]

require "ISUI/ISButton"
require "ISUI/AdminPanel/ISServerSandboxOptionsUI"
require "OptionScreens/SandboxOptions"
require "OptionScreens/ServerSettingsScreen"
require "ItemPersonalization/Core"

local IPers = ItemPersonalization
IPers.SandboxReset = IPers.SandboxReset or {}
local SandboxReset = IPers.SandboxReset

local OPTION_PREFIX = "ItemPersonalization."
local SPACING = 10

local function isOurs(panel)
    local first = panel and panel.settingNames and panel.settingNames[1]
    return first ~= nil and first:sub(1, #OPTION_PREFIX) == OPTION_PREFIX
end

-- The mod's options are tick boxes and number boxes.
function SandboxReset.reset(panel)
    local options = getSandboxOptions()
    for _, name in ipairs(panel.settingNames) do
        local control, option = panel.controls[name], options:getOptionByName(name)
        if control and option then
            if control.isTickBox then
                control.selected[1] = option:getDefaultValue()
            else
                control:setText(tostring(option:getDefaultValue()))
            end
        end
    end
end

local function addButton(panel)
    local above = panel.controls[panel.settingNames[#panel.settingNames]]
    local y = panel:getScrollHeight()
    local button = ISButton:new(above:getX(), y, above:getWidth(), above:getHeight(),
        getText("IGUI_IPers_ResetToDefaults"), panel, SandboxReset.reset)
    button:initialise()
    button:instantiate()
    button:setWidthToTitle(above:getWidth())
    button.tooltip = getText("IGUI_IPers_ResetToDefaults_tooltip")
    -- Two of the screens move their controls when the page is shown or resized. Stay under the last one.
    button.prerender = function(self)
        self:setX(above:getX())
        ISButton.prerender(self)
    end
    panel:addChild(button)
    panel:insertNewLineOfButtons(button) -- for gamepads
    panel:setScrollHeight(y + button:getHeight() + SPACING)
end

-- screen: one with the pages in its list box.
function SandboxReset.addTo(screen)
    for _, row in ipairs(screen.listbox.items) do
        if isOurs(row.item.panel) then addButton(row.item.panel) end
    end
end

local createInGame = ISServerSandboxOptionsUI.createChildren
---@diagnostic disable-next-line: duplicate-set-field
function ISServerSandboxOptionsUI:createChildren()
    createInGame(self)
    SandboxReset.addTo(self)
end

local createNewGame = SandboxOptionsScreen.create
---@diagnostic disable-next-line: duplicate-set-field
function SandboxOptionsScreen:create()
    createNewGame(self)
    SandboxReset.addTo(self)
end

local createServer = ServerSettingsScreen.create
---@diagnostic disable-next-line: duplicate-set-field
function ServerSettingsScreen:create()
    createServer(self)
    SandboxReset.addTo(self.pageEdit)
end
