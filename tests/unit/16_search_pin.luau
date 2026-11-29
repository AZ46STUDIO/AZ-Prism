--!strict
-- Global search palette (3.20) + tab pinning.

local AZPrism = require("src/init")

test("Search: open, filter, navigate, activate, escape", function()
	local win = AZPrism.createWindow({ title = "s" })
	local tabA = win:addTab({ id = "home", label = "Home" })
	local g = tabA:addGroup({ id = "g1", title = "Allgemein" })
	g:addToggle({ id = "t1", label = "Schnellstart" })
	local tabB = win:addTab({ id = "settings", label = "Einstellungen" })

	win:openSearch()
	assert_true(win._searchOpen, "search open")
	local gui
	for _, child in ipairs(win.overlay:GetChildren()) do
		if child.Name == "azprism-search" then
			gui = child
		end
	end
	assert_not_nil(gui, "palette rendered")
	local panel = gui:FindFirstChild("panel")
	local box = panel:FindFirstChild("query")
	local results = panel:FindFirstChild("results")
	assert_not_nil(box)

	-- empty query lists tabs
	local function countRows()
		local n = 0
		for _, c in ipairs(results:GetChildren()) do
			if c.Name == "result" then
				n += 1
			end
		end
		return n
	end
	assert_eq(countRows(), 2, "empty query shows both tabs")

	-- filter by element label
	box.Text = "Schnell"
	assert_eq(countRows(), 1, "element match")

	-- filter by group title
	box.Text = "Allgemein"
	assert_eq(countRows(), 1, "group match")

	-- filter by tab
	box.Text = "Einstellungen"
	assert_eq(countRows(), 1, "tab match")

	-- activate first result via Enter
	local okEnter = false
	UserInputService.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.Return }, false)
	assert_false(win._searchOpen, "Enter closes palette")

	-- reopen + escape closes
	win:openSearch()
	assert_true(win._searchOpen)
	UserInputService.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.Escape }, false)
	assert_false(win._searchOpen, "Escape closes")

	-- outside click closes
	win:openSearch()
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.MouseButton1,
		Position = Vector2.new(10, 10),
		Target = win.overlay,
	}, false)
	assert_false(win._searchOpen, "outside click closes")

	-- window hide closes palette
	win:openSearch()
	win:hide()
	assert_false(win._searchOpen, "window hide closes palette")

	win:destroy()
end)

test("Search: activating a group result expands it and selects tab", function()
	local win = AZPrism.createWindow({ title = "s2" })
	local tabA = win:addTab({ id = "a", label = "Alpha" })
	local g = tabA:addGroup({ id = "grp", title = "Versteckt" })
	g:setCollapsed(true)
	local tabB = win:addTab({ id = "b", label = "Beta" })
	win:selectTab(tabB, true)

	win:openSearch()
	local gui
	for _, child in ipairs(win.overlay:GetChildren()) do
		if child.Name == "azprism-search" then
			gui = child
		end
	end
	local panel = gui:FindFirstChild("panel")
	local box = panel:FindFirstChild("query")
	local results = panel:FindFirstChild("results")
	box.Text = "Versteckt"

	local row
	for _, c in ipairs(results:GetChildren()) do
		if c.Name == "result" then
			row = c
		end
	end
	assert_not_nil(row, "group result row")
	row.MouseButton1Click:Fire()

	assert_false(win._searchOpen, "palette closed after activate")
	assert_false(g.collapsed, "group expanded")
	assert_eq(win._activeTab.id, "a", "tab switched to the group's tab")

	win:destroy()
end)

test("Tab pinning: LayoutOrder shift + marker + persistence of order", function()
	local win = AZPrism.createWindow({ title = "p" })
	local t1 = win:addTab({ id = "x", label = "X", order = 0 })
	local t2 = win:addTab({ id = "y", label = "Y", order = 1 })

	assert_false(t1:isPinned())
	t1:setPinned(true)
	assert_true(t1:isPinned())
	assert_true(t1.button.LayoutOrder < t2.button.LayoutOrder, "pinned sorts first")
	assert_not_nil(t1.button:FindFirstChild("pin-dot"), "pin marker shown")

	t2:setPinned(true)
	-- both pinned keep their original relative order (-1000 < -999)
	assert_true(t1.button.LayoutOrder < t2.button.LayoutOrder, "pinned tabs keep relative order")

	t1:setPinned(false)
	assert_false(t1:isPinned())
	assert_nil(t1.button:FindFirstChild("pin-dot"))
	assert_true(t1.button.LayoutOrder > t2.button.LayoutOrder, "unpinned goes after pinned")

	win:destroy()
end)

test("Search: Ctrl+K hotkey opens palette", function()
	local win = AZPrism.createWindow({ title = "hk" })
	win:addTab({ id = "a", label = "A" })

	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.LeftControl,
	}, false)
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.K,
	}, false)
	assert_true(win._searchOpen, "Ctrl+K opens search")

	-- release ctrl, K alone must not reopen
	UserInputService.InputEnded:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.LeftControl,
	})
	win:closeSearch()
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.K,
	}, false)
	assert_false(win._searchOpen, "K alone does not open search")

	win:destroy()
end)
