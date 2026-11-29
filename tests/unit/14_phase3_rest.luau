--!strict
-- Phase 3 remainder: KeybindBox, Dialog, ContextMenu, Tooltip,
-- Progress, Segmented, RangeSlider, IconPicker.

local AZPrism = require("src/init")

local function makeGroup()
	local win = AZPrism.createWindow({ title = "p3" })
	local tab = win:addTab({ id = "t", label = "T" })
	local group = tab:addGroup({ id = "g", title = "G" })
	return win, group
end

--// KeybindBox --------------------------------------------------------------

test("KeybindBox: default parse, capture, clear, conflicts", function()
	local win, group = makeGroup()
	AZPrism.Keybind.resetRegistry()

	local fired = {}
	local kb = group:addKeybind({
		id = "kb1",
		label = "Key",
		default = "Ctrl+K",
		ownerLabel = "KB test 1",
		callback = function(v)
			table.insert(fired, v)
		end,
	})
	assert_eq(kb:getValue(), "Ctrl+K")
	local box = kb.control:FindFirstChild("keybind-box")
	assert_not_nil(box, "capture box exists")

	-- start capture, press a free key
	box.MouseButton1Click:Fire()
	assert_true(kb:isCapturing())
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.J,
	}, false)
	assert_false(kb:isCapturing(), "capture ends on key")
	assert_eq(kb:getValue(), "J")
	assert_eq(fired[#fired], "J", "capture fires callback")

	-- conflict: J is now owned; another box cannot steal it
	local kb2 = group:addKeybind({ id = "kb2", label = "Key2", ownerLabel = "KB test 2" })
	local box2 = kb2.control:FindFirstChild("keybind-box")
	box2.MouseButton1Click:Fire()
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.J,
	}, false)
	assert_nil(kb2:getValue(), "conflict: first-wins, no steal")
	-- warning shown on display
	local display = box2:FindFirstChild("binding")
	assert_contains(display.Text, "Belegt")

	-- escape cancels capture, keeps value
	box2.MouseButton1Click:Fire()
	assert_true(kb2:isCapturing())
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.Escape,
	}, false)
	assert_false(kb2:isCapturing())
	assert_nil(kb2:getValue())

	-- modifier alone never finalizes; then combo works
	box.MouseButton1Click:Fire()
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.LeftShift,
	}, false)
	assert_true(kb:isCapturing(), "modifier alone keeps capturing")
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.L,
	}, false)
	assert_eq(kb:getValue(), "Shift+L")

	-- clear via Backspace
	box.MouseButton1Click:Fire()
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.Backspace,
	}, false)
	assert_nil(kb:getValue(), "backspace clears")

	-- setValue validation
	local ok = kb:setValue("Ctrl+Alt+Q")
	assert_true(ok)
	assert_eq(kb:getValue(), "Ctrl+Alt+Q")
	local ok2 = kb:setValue("NotAKey+Combination")
	assert_false(ok2, "invalid string rejected")
	assert_eq(kb:getValue(), "Ctrl+Alt+Q", "invalid leaves value")

	-- destroy releases registry
	kb:destroy()
	AZPrism.Keybind.resetRegistry()
	win:destroy()
end)

test("KeybindBox: mouse button capture + disabled", function()
	local win, group = makeGroup()
	AZPrism.Keybind.resetRegistry()
	local kb = group:addKeybind({ id = "kb3", label = "Key", ownerLabel = "KB mouse" })
	local box = kb.control:FindFirstChild("keybind-box")

	box.MouseButton1Click:Fire()
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.MouseButton2,
	}, false)
	assert_eq(kb:getValue(), "MouseButton2")

	kb:setDisabled(true)
	box.MouseButton1Click:Fire()
	assert_false(kb:isCapturing(), "disabled cannot capture")

	kb:destroy()
	AZPrism.Keybind.resetRegistry()
	win:destroy()
end)

--// Dialog ------------------------------------------------------------------

test("Dialog: open, button callbacks, escape, only one", function()
	local win = AZPrism.createWindow({ title = "dlg" })
	assert_false(AZPrism.Dialog.isOpen())

	local confirmed = 0
	local closed = 0
	local d = AZPrism.Dialog.open({
		title = "Löschen?",
		body = "Dieser Eintrag wird entfernt.",
		onClose = function()
			closed += 1
		end,
		buttons = {
			{ label = "Abbrechen", style = "ghost" },
			{ label = "Löschen", style = "danger", callback = function()
				confirmed += 1
			end },
		},
	})
	assert_not_nil(d, "dialog opened (window overlay present)")
	assert_true(AZPrism.Dialog.isOpen())

	-- overlay contains the dialog
	local found = false
	for _, child in ipairs(win.overlay:GetChildren()) do
		if child.Name == "azprism-dialog" then
			found = true
		end
	end
	assert_true(found, "dialog rendered in overlay")

	-- second open closes the first
	local d2 = AZPrism.Dialog.open({ title = "Zweite" })
	assert_not_nil(d2)

	-- escape closes without button callback
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.Escape,
	}, false)
	assert_false(AZPrism.Dialog.isOpen())
	assert_eq(confirmed, 0, "escape must not confirm")
	assert_eq(closed, 1, "onClose fired")

	-- confirm helper fires callback
	local ok = 0
	AZPrism.Dialog.confirm("Titel", "Text?", function()
		ok += 1
	end)
	local panel
	for _, child in ipairs(win.overlay:GetChildren()) do
		if child.Name == "azprism-dialog" then
			panel = child:FindFirstChild("panel")
		end
	end
	assert_not_nil(panel)
	-- press the confirm (primary) button: last non-ghost = index 2
	local btn = panel:FindFirstChild("btn-2")
	assert_not_nil(btn, "confirm button exists")
	btn.MouseButton1Click:Fire()
	assert_eq(ok, 1, "confirm callback fired")
	assert_false(AZPrism.Dialog.isOpen())

	-- no window overlay → returns nil (after destroy)
	win:destroy()
	local d3 = AZPrism.Dialog.open({ title = "X" })
	assert_nil(d3, "no overlay → no dialog")
end)

--// ContextMenu -------------------------------------------------------------

test("ContextMenu: items, click, outside, escape, submenu", function()
	local win = AZPrism.createWindow({ title = "ctx" })
	assert_false(AZPrism.ContextMenu.isOpen())

	local picked = {}
	local menu = AZPrism.ContextMenu.open({
		position = { x = 40, y = 60 },
		items = {
			{ label = "Öffnen", icon = "media.home", callback = function()
				table.insert(picked, "open")
			end },
			"-",
			{ label = "Deaktiviert", disabled = true, callback = function()
				table.insert(picked, "disabled")
			end },
			{ label = "Mehr", submenu = {
				{ label = "Unterpunkt", callback = function()
					table.insert(picked, "sub")
				end } ,
			} },
		},
	})
	assert_not_nil(menu)
	assert_true(AZPrism.ContextMenu.isOpen())

	local gui
	for _, child in ipairs(win.overlay:GetChildren()) do
		if child.Name == "azprism-contextmenu" then
			gui = child
		end
	end
	assert_not_nil(gui, "menu rendered")
	local menuFrame = gui:FindFirstChild("menu")
	local rows = {}
	for _, c in ipairs(menuFrame:GetChildren()) do
		if c.Name == "item" then
			table.insert(rows, c)
		end
	end
	assert_eq(#rows, 3, "3 item rows (separator is not an item row)")

	-- submenu opens on hover with its own row
	rows[3].MouseEnter:Fire()
	local sub = menuFrame:FindFirstChild("submenu")
	assert_not_nil(sub, "submenu opened on hover")
	local subRow
	for _, c in ipairs(sub:GetChildren()) do
		if c.Name == "item" then
			subRow = c
		end
	end
	assert_not_nil(subRow)
	subRow.MouseButton1Click:Fire()
	assert_eq(picked, { "sub" }, "submenu item callback + menu closed")
	assert_false(AZPrism.ContextMenu.isOpen())

	-- outside click closes
	AZPrism.ContextMenu.open({ items = { { label = "A" } } })
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.MouseButton1,
		Position = Vector2.new(999, 999),
		Target = win.overlay,
	}, false)
	assert_false(AZPrism.ContextMenu.isOpen(), "outside click closes")

	-- escape closes
	AZPrism.ContextMenu.open({ items = { { label = "A" } } })
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.Escape,
	}, false)
	assert_false(AZPrism.ContextMenu.isOpen(), "escape closes")

	-- normal item click fires + closes
	AZPrism.ContextMenu.open({ items = { { label = "A", callback = function()
		table.insert(picked, "a")
	end } } })
	local g2
	for _, child in ipairs(win.overlay:GetChildren()) do
		if child.Name == "azprism-contextmenu" then
			g2 = child
		end
	end
	local mf2 = g2:FindFirstChild("menu")
	for _, c in ipairs(mf2:GetChildren()) do
		if c.Name == "item" then
			c.MouseButton1Click:Fire()
			break
		end
	end
	assert_eq(picked[#picked], "a")
	assert_false(AZPrism.ContextMenu.isOpen())

	win:destroy()
end)

--// Tooltip -----------------------------------------------------------------

test("Tooltip: hover shows after delay, leave hides, destroy cleans", function()
	local win, group = makeGroup()
	local t = group:addToggle({ id = "tt", label = "Toggle", tooltip = "Das ist ein Tooltip" })
	local row = t.row

	-- not visible yet
	local function findTooltip()
		for _, child in ipairs(win.overlay:GetChildren()) do
			if child.Name == "azprism-tooltip" then
				return child
			end
		end
		return nil
	end
	assert_nil(findTooltip())

	row.MouseEnter:Fire()
	local tip = findTooltip()
	assert_not_nil(tip, "tooltip visible on hover (delay runs sync in stubs)")
	local text = tip:FindFirstChild("text")
	assert_not_nil(text)
	assert_eq(text.Text, "Das ist ein Tooltip")

	row.MouseLeave:Fire()
	assert_nil(findTooltip(), "tooltip hidden on leave")

	-- setTooltip("") detaches
	t:setTooltip("Neu")
	row.MouseEnter:Fire()
	assert_not_nil(findTooltip())
	t:setTooltip("")
	row.MouseEnter:Fire()
	assert_nil(findTooltip(), "empty tooltip detached")

	t:destroy()
	row.MouseEnter:Fire()
	assert_nil(findTooltip(), "destroyed element shows no tooltip")
	win:destroy()
end)

--// Progress ----------------------------------------------------------------

test("Progress: value/fraction/percent + silent set", function()
	local win, group = makeGroup()
	local p = group:addProgress({ id = "pr", label = "Fortschritt", value = 50, max = 100, showValue = true })
	assert_near(p:getValue(), 50, 0.001)
	assert_near(p:getFraction(), 0.5, 0.001)

	p:setValue(75)
	assert_near(p:getValue(), 75, 0.001)
	p:setValue(999)
	assert_near(p:getValue(), 100, 0.001, "clamped to max")
	p:setValue(-5)
	assert_near(p:getValue(), 0, 0.001, "clamped to 0")

	-- percent label present
	local found = false
	for _, d in ipairs(p.row:GetDescendants()) do
		if d.Name == "percent" then
			found = true
			assert_contains(d.Text, "%")
		end
	end
	assert_true(found, "percent label rendered")
	p:destroy()
	win:destroy()
end)

--// Segmented ---------------------------------------------------------------

test("Segmented: default, click select, setValue silent", function()
	local win, group = makeGroup()
	local fired = {}
	local seg = group:addSegmented({
		id = "sg",
		label = "Modus",
		options = { "Einfach", "Doppelt", "Professionell" },
		default = "Einfach",
		callback = function(v)
			table.insert(fired, v)
		end,
	})
	assert_eq(seg:getValue(), "Einfach")

	local container = seg.control:FindFirstChild("segments")
	assert_not_nil(container)
	local btn2 = container:FindFirstChild("seg-2")
	btn2.MouseButton1Click:Fire()
	assert_eq(seg:getValue(), "Doppelt")
	assert_eq(fired, { "Doppelt" })

	-- clicking the same value does not re-fire
	btn2.MouseButton1Click:Fire()
	assert_eq(#fired, 1)

	seg:setValue("Professionell")
	assert_eq(seg:getValue(), "Professionell")
	assert_eq(#fired, 1, "setValue is silent")

	seg:setValue("GibtEsNicht")
	assert_eq(seg:getValue(), "Professionell", "unknown value ignored")

	seg:destroy()
	win:destroy()
end)

--// RangeSlider -------------------------------------------------------------

test("RangeSlider: bounds, drag, keyboard, lo<=hi, setValue", function()
	local win, group = makeGroup()
	local fired = {}
	local rs = group:addRangeSlider({
		id = "rs",
		label = "Bereich",
		min = 0,
		max = 100,
		default = { 20, 80 },
		rounding = 0,
		callback = function(v)
			table.insert(fired, v)
		end,
	})
	local v = rs:getValue()
	assert_eq(v.min, 20)
	assert_eq(v.max, 80)

	local trackArea = rs.row:FindFirstChild("track")
	assert_not_nil(trackArea, "track exists")
	local handleLo = trackArea:FindFirstChild("handle-lo")
	local handleHi = trackArea:FindFirstChild("handle-hi")
	assert_not_nil(handleLo)
	assert_not_nil(handleHi)

	-- drag lo handle: stage geometry (100px wide at x=0) → x=50 → lo=50
	trackArea.AbsolutePosition = Vector2.new(0, 0)
	trackArea.AbsoluteSize = Vector2.new(100, 22)
	handleLo.InputBegan:Fire({
		UserInputType = Enum.UserInputType.MouseButton1,
		Position = Vector2.new(50, 10),
	}, false)
	v = rs:getValue()
	assert_near(v.min, 50, 0.5, "lo dragged to 50")
	assert_near(v.max, 80, 0.5, "hi unchanged")
	assert_eq(#fired, 1, "drag fires callback")

	-- drag lo beyond hi → they swap/push: x=95 → lo would be 95 > hi80
	handleLo.InputBegan:Fire({
		UserInputType = Enum.UserInputType.MouseButton1,
		Position = Vector2.new(95, 10),
	}, false)
	v = rs:getValue()
	assert_true(v.min <= v.max, "lo <= hi enforced")

	-- setValue silent with table forms (fires so far: 2 drags)
	local firesBefore = #fired
	rs:setValue({ 10, 30 })
	v = rs:getValue()
	assert_eq(v.min, 10)
	assert_eq(v.max, 30)
	assert_eq(#fired, firesBefore, "setValue silent")

	-- keyboard: focus lo handle, ArrowRight → +step
	GuiService.SelectedObject = handleLo
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.Right,
	}, false)
	v = rs:getValue()
	assert_eq(v.min, 11, "arrow moves lo by step 1")
	assert_eq(v.max, 30)

	-- focused hi handle moves hi
	GuiService.SelectedObject = handleHi
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.Left,
	}, false)
	v = rs:getValue()
	assert_eq(v.max, 29)
	GuiService.SelectedObject = nil

	rs:destroy()
	win:destroy()
end)

--// IconPicker --------------------------------------------------------------

test("IconPicker: registry list, search, select, setValue", function()
	local win, group = makeGroup()
	local names = {}
	for _, def in ipairs(AZPrism.Icons.list()) do
		table.insert(names, def.name)
	end
	assert_true(#names > 0, "icon registry non-empty")
	local first = names[1]

	local fired = {}
	local ip = group:addIconPicker({
		id = "ip",
		label = "Icon",
		default = first,
		callback = function(v)
			table.insert(fired, v)
		end,
	})
	assert_eq(ip:getValue(), first)

	ip:open()
	assert_true(ip:isOpen())
	local popup
	for _, child in ipairs(win.overlay:GetChildren()) do
		if child.Name == "icon-popup" then
			popup = child
		end
	end
	assert_not_nil(popup, "popup rendered")
	local search = popup:FindFirstChild("search")
	assert_not_nil(search, "search field present")

	-- search filter via property-changed (stub now fires it)
	local list = popup:FindFirstChild("list")
	local before = 0
	for _, c in ipairs(list:GetChildren()) do
		if c.Name == "row" then
			before += 1
		end
	end
	assert_true(before > 0, "rows rendered")
	search.Text = "zzz_not_an_icon"
	local after = 0
	for _, c in ipairs(list:GetChildren()) do
		if c.Name == "row" then
			after += 1
		end
	end
	assert_eq(after, 0, "no rows for empty filter result")

	-- clear filter, pick first row
	search.Text = ""
	local pickRow
	for _, c in ipairs(list:GetChildren()) do
		if c.Name == "row" then
			pickRow = c
			break
		end
	end
	assert_not_nil(pickRow)
	local rowName
	for _, c in ipairs(pickRow:GetChildren()) do
		if c.Name == "TextLabel" then
			rowName = c.Text
		end
	end
	pickRow.MouseButton1Click:Fire()
	assert_false(ip:isOpen(), "selecting closes popup")
	assert_eq(ip:getValue(), rowName)
	assert_eq(fired, { rowName })

	-- setValue silent
	ip:setValue(first)
	assert_eq(ip:getValue(), first)
	assert_eq(#fired, 1, "setValue silent")

	-- invalid name ignored
	ip:setValue("does.not.exist")
	assert_eq(ip:getValue(), first)

	ip:destroy()
	win:destroy()
end)
