--!strict
-- Settings tab (4.2/4.7/4.8/4.10): configs, theme editor, animation,
-- background API (4.6), theme pack sanity (4.4).

local AZPrism = require("src/init")
local Theme = require("src/Core/Theme")
local Config = require("src/Core/Config")
local Animation = require("src/Core/Animation")

-- Mock executor filesystem (same pattern as 09_config) -----------------------

local fsStore = {}
local fsFolders = {}

_G.writefile = function(path, content)
	fsStore[path] = content
	return true
end
_G.readfile = function(path)
	local v = fsStore[path]
	if v == nil then
		error("readfile: no such file " .. path)
	end
	return v
end
_G.listfiles = function(folder)
	local out = {}
	for p in pairs(fsStore) do
		if p:sub(1, #folder + 1) == folder .. "/" then
			local rest = p:sub(#folder + 2)
			if not rest:find("/") then
				table.insert(out, rest)
			end
		end
	end
	return out
end
_G.makefolder = function(path)
	fsFolders[path] = true
	return true
end
_G.isfolder = function(path)
	return fsFolders[path] == true
end
_G.isfile = function(path)
	return fsStore[path] ~= nil
end
_G.delfile = function(path)
	fsStore[path] = nil
	return true
end

-- Tests -----------------------------------------------------------------------

test("Theme pack: all built-in themes register with complete tokens", function()
	local required = {
		"bg.window", "bg.base", "bg.surface", "bg.elevated", "bg.input",
		"outline.subtle", "outline.strong",
		"text.primary", "text.secondary", "text.muted", "text.onAccent", "text.subtle",
		"accent.default", "accent.hover", "accent.subtle", "accent.subtleAlpha",
		"status.success", "status.warning", "status.danger",
		"focus.ring",
		"radius.window", "radius.control",
		"font.heading", "font.body", "font.mono",
		"size.textTitle", "size.textSmall",
		"spacing.base",
	}
	local list = Theme.list()
	assert_true(#list >= 15, "expected ≥15 themes (2 base + 13 pack), got " .. #list)

	local flat = {}
	for _, id in ipairs(list) do
		local def = Theme.get(id)
		assert_not_nil(def, "theme exists: " .. id)
		assert_not_nil(def.name)
		assert_true(def.variant == "dark" or def.variant == "light", id .. " has variant")
		flat = Theme.flatten(def.tokens)
		for _, key in ipairs(required) do
			assert_not_nil(flat[key], id .. " missing token " .. key)
		end
		-- pack themes must not be identical to the default accent
		if id ~= "neutral-dark" and id ~= "light" then
			local a = flat["accent.default"]
			local b = Theme.flatten(Theme.get("neutral-dark").tokens)["accent.default"]
			local same = a and b and math.abs(a.r - b.r) < 0.001 and math.abs(a.g - b.g) < 0.001 and math.abs(a.b - b.b) < 0.001
			assert_false(same, id .. " must differ from default accent")
		end
	end
end)

test("Settings: builds tab with config/theme/animation groups", function()
	local win = AZPrism.createWindow({ title = "st" })
	local tab = AZPrism.Settings.build(win)
	assert_eq(tab.id, "settings")

	local ids = {
		"configName", "configList", "configSave", "configLoad", "configDelete", "configAutoload",
		"themeSelect", "themeAccent", "themeSaveCopy", "customThemeList",
		"animQuality", "animSpeed", "animReducedMotion", "animPreview",
	}
	for _, id in ipairs(ids) do
		assert_not_nil(win:getElement(id), "element " .. id .. " exists")
	end
	win:destroy()
end)

test("Settings: config save/load roundtrip through the UI", function()
	local win = AZPrism.createWindow({ title = "st2" })
	-- content window with a slider to persist
	local tabC = win:addTab({ id = "main", label = "Home" })
	local g = tabC:addGroup({ id = "g", title = "G" })
	local sl = g:addSlider({ id = "volume", label = "Vol", min = 0, max = 100, default = 10 })

	AZPrism.Settings.build(win)
	local nameInput = win:getElement("configName")
	local saveBtn = win:getElement("configSave")
	local loadBtn = win:getElement("configLoad")
	local listDd = win:getElement("configList")

	sl:setValue(77)
	nameInput:setValue("setup-a")
	saveBtn.control:FindFirstChild("button").MouseButton1Click:Fire()

	local names = Config.listConfigs() or {}
	local found = false
	for _, n in ipairs(names) do
		if n == "setup-a" then
			found = true
		end
	end
	assert_true(found, "config saved to mocked FS")

	-- change value, then load back
	sl:setValue(3)
	listDd:setValue("setup-a")
	loadBtn.control:FindFirstChild("button").MouseButton1Click:Fire()
	assert_eq(sl:getValue(), 77, "load restored element values")

	-- delete with confirmation dialog
	local delBtn = win:getElement("configDelete")
	delBtn.control:FindFirstChild("button").MouseButton1Click:Fire()
	assert_true(AZPrism.Dialog.isOpen(), "delete asks for confirmation")
	local panel
	for _, child in ipairs(win.overlay:GetChildren()) do
		if child.Name == "azprism-dialog" then
			panel = child:FindFirstChild("panel")
		end
	end
	panel:FindFirstChild("btn-2").MouseButton1Click:Fire() -- confirm
	local after = Config.listConfigs() or {}
	assert_true(#after == 0, "config deleted after confirm")

	win:destroy()
end)

test("Settings: theme dropdown switches; accent picker mutates live", function()
	local win = AZPrism.createWindow({ title = "st3" })
	AZPrism.Settings.build(win)

	local themeDd = win:getElement("themeSelect")
	themeDd:select("sakura")
	assert_eq(AZPrism.getTheme(), "sakura", "dropdown selection switches theme")

	local accent = win:getElement("themeAccent")
	local ok = accent:applyHex("#FF0000")
	assert_true(ok)
	local rgb = Theme.currentTheme():getColor("accent.default")
	assert_near(rgb.r, 1, 0.01)
	assert_near(rgb.g, 0, 0.01)
	assert_near(rgb.b, 0, 0.01)

	-- save a custom copy
	local nameInput = win:getElement("customThemeName")
	nameInput:setValue("Rotkäppchen")
	local saveBtn = win:getElement("themeSaveCopy")
	saveBtn.control:FindFirstChild("button").MouseButton1Click:Fire()
	assert_eq(AZPrism.getTheme(), "custom-rotkäppchen", "custom theme registered + active")
	local customs = Config.listThemeConfigs() or {}
	local found = false
	for _, n in ipairs(customs) do
		-- plain find: Lua patterns treat '-' as a quantifier
		if n:find("custom-rotk", 1, true) then
			found = true
		end
	end
	assert_true(found, "theme config persisted")

	-- switching back keeps the custom theme loadable
	themeDd:select("neutral-dark")
	assert_eq(AZPrism.getTheme(), "neutral-dark")
	local customDd = win:getElement("customThemeList")
	customDd:select("custom-rotkäppchen")
	assert_eq(AZPrism.getTheme(), "custom-rotkäppchen", "custom theme reload from config")

	-- restore default theme for other tests
	AZPrism.setTheme("neutral-dark")
	win:destroy()
end)

test("Settings: animation controls apply", function()
	local win = AZPrism.createWindow({ title = "st4" })
	AZPrism.Settings.build(win)

	local seg = win:getElement("animQuality")
	local container = seg.control:FindFirstChild("segments")
	container:FindFirstChild("seg-2").MouseButton1Click:Fire() -- "reduced"
	assert_eq(AZPrism.getAnimationQuality(), "reduced")

	local toggle = win:getElement("animReducedMotion")
	toggle.control:FindFirstChild("switch").MouseButton1Click:Fire()
	assert_true(Animation.get().reducedMotion, "reduced motion enabled via UI")

	-- preview button runs without error and cleans up
	local preview = win:getElement("animPreview")
	preview.control:FindFirstChild("button").MouseButton1Click:Fire()

	-- restore
	AZPrism.setAnimationQuality("full")
	AZPrism.setReducedMotion(false)
	win:destroy()
end)

test("Settings: collectValues / applyValues roundtrip", function()
	local win = AZPrism.createWindow({ title = "st5" })
	local tab = win:addTab({ id = "t", label = "T" })
	local g = tab:addGroup({ id = "g", title = "G" })
	local sl = g:addSlider({ id = "s1", label = "S", min = 0, max = 10, default = 2 })
	local tg = g:addToggle({ id = "t1", label = "T", default = false })

	sl:setValue(9)
	tg:setValue(true)
	local data = AZPrism.Settings.collectValues(win)
	assert_eq(data.s1, 9)
	assert_eq(data.t1, true)

	sl:setValue(1)
	tg:setValue(false)
	AZPrism.Settings.applyValues(win, data)
	assert_eq(sl:getValue(), 9, "slider restored")
	assert_eq(tg:getValue(), true, "toggle restored")

	win:destroy()
end)

test("Window background API (4.6): color, image, clear", function()
	local win = AZPrism.createWindow({ title = "bg" })

	win:setBackground({ color = Color3.fromRGB(10, 20, 30) })
	assert_eq(win.frame.BackgroundColor3, Color3.fromRGB(10, 20, 30), "color applied")

	win:setBackground({ image = "rbxassetid://12345", transparency = 0.4 })
	local img = win.frame:FindFirstChild("bg-image")
	assert_not_nil(img, "image layer created")
	assert_eq(img.Image, "rbxassetid://12345")

	win:setBackground({ scope = "fullscreen", color = Color3.new(0, 0, 0) })
	assert_not_nil(win._bgBackdrop, "fullscreen backdrop created")
	assert_true(win._bgBackdrop.Visible)

	win:clearBackground()
	assert_false(win._bgBackdrop.Visible, "backdrop hidden after clear")
	assert_eq(win.frame.BackgroundColor3, Color3.fromRGB(17, 19, 23), "token color restored after clear")

	win:destroy()
end)

test("Settings autoload applies saved values when built after application controls", function()
	assert_true(Config.saveConfig("autoload-test", { volume = 42 }).ok)
	assert_true(Config.saveAutoload("autoload-test").ok)
	local win = AZPrism.createWindow({ title = "autoload" })
	local group = win:addTab({ id = "main", label = "Main" }):addGroup({ id = "general", title = "G" })
	local slider = group:addSlider({ id = "volume", label = "Vol", min = 0, max = 100, default = 1 })
	AZPrism.Settings.build(win)
	assert_eq(slider:getValue(), 42)
	Config.deleteAutoload()
	win:destroy()
end)

test("Theme save reports unavailable filesystem without registering a copy", function()
	local oldWrite = _G.writefile
	_G.writefile = nil
	local ok, err = AZPrism.Settings.saveCurrentTheme("Unavailable Test")
	_G.writefile = oldWrite
	assert_false(ok)
	assert_not_nil(err)
	assert_eq(Theme.get("custom-unavailable-test"), nil)
end)
