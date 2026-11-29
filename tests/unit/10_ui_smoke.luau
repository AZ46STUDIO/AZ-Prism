--!strict
-- UI smoke test: constructs the full library against Roblox API stubs.
-- Catches runtime errors in Window/Tab/Group/Elements/Loading/Notify/Logo.

local AZPrism = require("src/init")

local function makeWindow()
	return AZPrism.createWindow({ title = "Smoke Test", width = 640, height = 420 })
end

test("AZPrism: public API surface exists", function()
	assert_not_nil(AZPrism.version)
	assert_true(type(AZPrism.createWindow) == "function")
	assert_true(type(AZPrism.createLoading) == "function")
	assert_true(type(AZPrism.setTheme) == "function")
	assert_true(type(AZPrism.notify) == "function")
	assert_true(type(AZPrism.unload) == "function")
	assert_true(type(AZPrism.onUnload) == "function")
	assert_true(type(AZPrism.setAnimationQuality) == "function")
	assert_true(#AZPrism.listThemes() >= 2)
	assert_true(type(AZPrism.Icons.render) == "function")
	assert_true(type(AZPrism.Color.parseHex) == "function")
end)

test("Window + tabs + groups + all elements construct", function()
	local win = makeWindow()
	assert_eq(win.type, "Window")

	local tab = win:addTab({ id = "main", label = "Home", icon = "media.home" })
	assert_eq(tab.type, "Tab")
	local tab2 = win:addTab({ id = "settings", label = "Settings" })
	assert_eq(win:getTab("settings"), tab2)

	local group = tab:addGroup({ id = "general", title = "Allgemein" })
	assert_eq(group.type, "Group")

	local label = group:addLabel({ id = "l1", text = "Hello World" })
	local button = group:addButton({ id = "b1", label = "Click me", callback = function() end })
	local toggle = group:addToggle({ id = "t1", label = "Toggle", default = true })
	local slider = group:addSlider({ id = "s1", label = "Speed", min = 0, max = 10, default = 5, rounding = 1 })
	local input = group:addInput({ id = "i1", label = "Name", default = "abc" })
	local divider = group:addDivider({})

	assert_eq(toggle.type, "Toggle")
	assert_eq(slider.type, "Slider")
	assert_eq(input.type, "Input")

	-- element handles: getters/setters
	toggle:setValue(false)
	assert_eq(toggle:getValue(), false)
	toggle:setValue(true)
	assert_eq(toggle:getValue(), true)

	slider:setValue(7.5)
	assert_eq(slider:getValue(), 7.5)
	slider:setRange(0, 100)
	assert_true(slider:getValue() <= 100)

	input:setValue("xyz")
	assert_eq(input:getValue(), "xyz")

	-- lookup through the window
	assert_not_nil(win:getElement("t1"))
	assert_not_nil(win:getElement("s1"))
	assert_not_nil(win:getElement("i1"))

	-- visibility / labels
	toggle:setDisabled(true)
	toggle:setDisabled(false)
	label:setLabel("Changed")
	button:setVisible(false)
	button:setVisible(true)

	-- window lifecycle (instant animations in tests)
	win:show(true)
	assert_false(win.closed)
	win:selectTab(tab2, true)
	win:selectTab(tab, true)
	win:minimize()
	assert_true(win.minimized)
	win:restore()
	assert_false(win.minimized)
	win:hide(true)
	assert_true(win.closed)

	-- destroy cleans up
	win:destroy()
	assert_true(win.destroyed)
end)

test("Sub-tabs construct and switch", function()
	local win = makeWindow()
	local tab = win:addTab({ id = "t", label = "T" })
	local st1 = tab:addSubTab({ id = "s1", label = "Sub One" })
	local st2 = tab:addSubTab({ id = "s2", label = "Sub Two" })
	local g1 = st1:addGroup({ id = "g", title = "Group" })
	g1:addToggle({ id = "tg", label = "X" })
	assert_not_nil(tab:getElement("tg"))
	tab:showSubTab(st2, true)
	assert_true(st2.active)
	assert_false(st1.active)
	tab:showSubTab(st1, true)
	win:destroy()
end)

test("Theme switch reaches registered Style instances", function()
	local win = makeWindow()
	local tab = win:addTab({ id = "t", label = "T" })
	local group = tab:addGroup({ id = "g", title = "G" })
	local toggle = group:addToggle({ id = "tg", label = "Toggle" })

	-- theme change must not error and must flip ctx.theme identity contents
	assert_true(AZPrism.setTheme("light"))
	assert_eq(AZPrism.getTheme(), "light")
	assert_true(AZPrism.setTheme("neutral-dark"))
	assert_eq(AZPrism.getTheme(), "neutral-dark")
	win:destroy()
end)

test("Loading screen lifecycle", function()
	local loading = AZPrism.createLoading({ steps = { "Schritt 1", "Schritt 2", "Schritt 3" } })
	assert_eq(loading.type, "Loading")
	loading:setStep(1)
	loading:setStatus("Lade…")
	loading:progress(0.5)
	loading:setStep(2, "Zweiter Schritt")
	loading:complete()
	loading:destroy()
end)

test("Loading error state", function()
	local loading = AZPrism.createLoading({ steps = { "A", "B" } })
	loading:setStep(1)
	loading:error("Testfehler")
	assert_true(loading.errored)
	loading:destroy()
end)

test("Notify pushes a toast (stubbed environment)", function()
	AZPrism.notify({ title = "Info", message = "Hello", type = "info", duration = 1 })
	AZPrism.notify({ message = "No title", type = "success" })
	AZPrism.notify({ title = "Err", message = "Bad", type = "error", duration = 0 })
	-- sticky toast: click-to-dismiss path exercised via Destroy in later unload
	assert_true(true)
end)

test("Keybind + Icons + Logo modules usable", function()
	local spec = AZPrism.Keybind.parse("Ctrl+Shift+P")
	assert_not_nil(spec)
	local icon = AZPrism.Icons.render("chrome.close", 14, Color3.fromRGB(255, 0, 0))
	assert_not_nil(icon)
	local holder = Instance.new("Frame")
	local logo = AZPrism.Logo.new({ parent = holder, size = 24 })
	assert_not_nil(logo)
	if logo.destroy then
		logo:destroy()
	end
	holder:Destroy()
end)

test("unload() is idempotent and runs callbacks", function()
	local win = makeWindow()
	local ran = false
	AZPrism.onUnload(function()
		ran = true
	end)
	AZPrism.unload()
	assert_true(ran)
	AZPrism.unload() -- second call must be a no-op
	assert_false(AZPrism.isLoaded())
	assert_true(win.destroyed, "unload must destroy tracked window")
end)
