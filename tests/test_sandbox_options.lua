-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Checks the sandbox options: sandbox-options.txt, the defaults in Core.lua, and the texts agree, and the Reset to
-- Defaults button works on stubs of the game's three option screens. Run tests/run-tests.ps1.
local root = arg[1]
local repo = (arg[0]:gsub("\\", "/"):match("^(.*)/tests/[^/]+$")) or "."
package.path = root .. "/shared/?.lua;" .. root .. "/client/?.lua;" .. package.path

local count, fails = 0, 0
local function eq(name, got, want)
    count = count + 1
    if got == want then
        print("ok   " .. name)
    else
        fails = fails + 1
        print("FAIL " .. name .. ": got " .. tostring(got) .. ", want " .. tostring(want))
    end
end

local function read(path)
    local file = assert(io.open(repo .. "/Contents/mods/ItemPersonalization/42/media/" .. path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end

-- Stubs ---------------------------------------------------------------------
SandboxVars = {}
isDebugEnabled = function() return false end
getText = function(key, ...) return key end
for _, name in ipairs({ "ISUI/ISButton", "ISUI/AdminPanel/ISServerSandboxOptionsUI", "OptionScreens/SandboxOptions",
    "OptionScreens/ServerSettingsScreen" }) do
    package.preload[name] = function() return true end
end

local function widget(o)
    function o:getX() return self.x end
    function o:setX(x) self.x = x end
    function o:getWidth() return self.width end
    function o:getHeight() return self.height end
    return o
end

ISButton = { prerender = function(self) self.drawn = true end }
function ISButton:new(x, y, width, height, title, clicktarget, onclick)
    local o = widget({ x = x, y = y, width = width, height = height, title = title })
    function o:initialise() end
    function o:instantiate() end
    function o:setWidthToTitle(minWidth) self.width = math.max(minWidth, 90) end
    function o:click() onclick(clicktarget, self) end
    return o
end

-- The options and their defaults, as the game reads them.
local options, defaults = {}, {}
for name, body in read("sandbox-options.txt"):gmatch("option ItemPersonalization%.(%w+) = (%b{})") do
    local text = body:match("default = (%w+)")
    ---@type any
    local value = tonumber(text)
    if value == nil then value = text == "true" end
    defaults[name] = value
    options["ItemPersonalization." .. name] = { getDefaultValue = function() return value end }
end
options["Zombies"] = { getDefaultValue = function() return 3 end }
getSandboxOptions = function()
    return { getOptionByName = function(_, name) return options[name] end }
end

-- A page as the screens build it: a control per option, 30 px a row.
local function page(names)
    local panel = { settingNames = names, controls = {}, children = {}, lines = {}, scroll = 11 + 30 * #names }
    for _, name in ipairs(names) do
        local control = widget({ x = 300, width = 200, height = 20 })
        if type(options[name].getDefaultValue()) == "boolean" then
            control.isTickBox, control.selected, control.width = true, { "changed" }, 20
        else
            function control:setText(text) self.text = text end
        end
        panel.controls[name] = control
    end
    function panel:getScrollHeight() return self.scroll end
    function panel:setScrollHeight(h) self.scroll = h end
    function panel:addChild(child) self.children[#self.children + 1] = child end
    function panel:insertNewLineOfButtons(button) self.lines[#self.lines + 1] = button end
    return panel
end

local ourNames = { "ItemPersonalization.EnableRename" }
for name in pairs(defaults) do
    if name ~= "EnableRename" and name ~= "CraftSizeThreshold" then
        ourNames[#ourNames + 1] = "ItemPersonalization." .. name
    end
end
ourNames[#ourNames + 1] = "ItemPersonalization.CraftSizeThreshold" -- last, as in the file

-- Also a heading and a page of the screen's own, which have no options.
local function fill(screen)
    screen.ours, screen.vanilla = page(ourNames), page({ "Zombies" })
    screen.listbox = { items = { { item = { category = {} } }, { item = { page = {}, panel = {} } },
        { item = { page = {}, panel = screen.vanilla } }, { item = { page = {}, panel = screen.ours } } } }
end
ISServerSandboxOptionsUI = { createChildren = fill }
SandboxOptionsScreen = { create = fill }
ServerSettingsScreen = { create = function(self)
    self.pageEdit = {}
    fill(self.pageEdit)
end }

require "ItemPersonalization/SandboxReset"
local IPers = ItemPersonalization

-- The three places that list the options --------------------------------------------------
local texts = read("lua/shared/Translate/EN/Sandbox.json")
for name, value in pairs(defaults) do
    eq(name .. ": default in Core.lua", IPers.DEFAULTS[name], value)
    for _, suffix in ipairs({ "", "_tooltip" }) do
        eq(name .. suffix .. ": has a text",
            texts:find('"Sandbox_ItemPersonalization_' .. name .. suffix .. '"', 1, true) ~= nil, true)
    end
end
for name in pairs(IPers.DEFAULTS) do eq(name .. ": in sandbox-options.txt", defaults[name] ~= nil, true) end

-- The button ------------------------------------------------------------------------------
local function check(name, screen)
    local ours = screen.ours
    eq(name .. ": one button", #ours.children, 1)
    eq(name .. ": none on vanilla's page", #screen.vanilla.children, 0)
    local button = ours.children[1]
    eq(name .. ": label", button.title, "IGUI_IPers_ResetToDefaults")
    eq(name .. ": below the options", button.y, 11 + 30 * #ourNames)
    eq(name .. ": page scrolls to it", ours.scroll > button.y + button.height, true)
    eq(name .. ": reached by gamepad", ours.lines[1], button)
    ours.controls["ItemPersonalization.CraftSizeThreshold"].x = 555
    button:prerender()
    eq(name .. ": stays under the last control", button.x .. tostring(button.drawn), "555true")

    button:click()
    local wrong = {}
    for _, full in ipairs(ourNames) do
        local control, value = ours.controls[full], defaults[full:match("%.(%w+)$")]
        local shown = control.isTickBox and control.selected[1]
        if not control.isTickBox then shown, value = control.text, tostring(value) end
        if shown ~= value then wrong[#wrong + 1] = full end
    end
    eq(name .. ": all options reset", table.concat(wrong, " "), "")
    eq(name .. ": vanilla's left alone", screen.vanilla.controls.Zombies.text, nil)
end
local screen = {}
ISServerSandboxOptionsUI.createChildren(screen)
check("in game", screen)
screen = {}
SandboxOptionsScreen.create(screen)
check("new game", screen)
screen = {}
ServerSettingsScreen.create(screen)
check("server settings", screen.pageEdit)

print(string.format("%d/%d passed", count - fails, count))
os.exit(fails == 0 and 0 or 1)
