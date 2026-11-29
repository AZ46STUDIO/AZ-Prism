--!strict
-- Dropdown element tests (single/multi/search/setOptions/lifecycle)

local AZPrism = require("src/init")

local function makeDropdown(cfg)
	local win = AZPrism.createWindow({ title = "dd" })
	local tab = win:addTab({ id = "t", label = "T" })
	local group = tab:addGroup({ id = "g", title = "G" })
	local dd = group:addDropdown(cfg)
	return win, dd
end

test("Dropdown: single select — default, select, setValue, callback", function()
	local picked = {}
	local win, dd = makeDropdown({
		id = "map",
		label = "Map",
		options = { "Arena", "Desert", "Ice" },
		default = "Arena",
		callback = function(v)
			table.insert(picked, v)
		end,
	})
	assert_eq(dd.type, "Dropdown")
	assert_eq(dd:getValue(), "Arena")

	-- programmatic selection fires callback and closes popup
	dd:open()
	assert_true(dd:isOpen())
	dd:select("Desert")
	assert_eq(dd:getValue(), "Desert")
	assert_eq(picked, { "Desert" })
	assert_false(dd:isOpen(), "single select closes the popup")

	-- setValue is silent (no callback)
	dd:setValue("Ice")
	assert_eq(dd:getValue(), "Ice")
	assert_eq(#picked, 1, "setValue must not fire callback")

	win:destroy()
end)

test("Dropdown: search filter", function()
	local win, dd = makeDropdown({
		id = "s",
		label = "S",
		options = { "Alpha", "Beta", "Alpine" },
		searchable = true,
	})
	assert_eq(dd:filteredCount(), 3)
	dd:setFilter("alp")
	assert_eq(dd:filteredCount(), 2, "case-insensitive label filter")
	dd:setFilter("")
	assert_eq(dd:filteredCount(), 3)
	win:destroy()
end)

test("Dropdown: multi select — toggle, selectAll, clear, copies", function()
	local events = {}
	local win, dd = makeDropdown({
		id = "tags",
		label = "Tags",
		multi = true,
		default = { "a" },
		options = { "a", "b", "c" },
		callback = function(v)
			table.insert(events, v)
		end,
	})
	assert_eq(dd:getValue(), { "a" })

	dd:open()
	dd:select("b") -- add, stays open
	assert_true(dd:isOpen(), "multi keeps popup open")
	assert_eq(dd:getValue(), { "a", "b" })

	dd:select("a") -- remove
	assert_eq(dd:getValue(), { "b" })

	-- getValue returns a copy: mutating it must not affect the element
	local got = dd:getValue()
	table.insert(got, "zzz")
	assert_eq(dd:getValue(), { "b" })

	win:destroy()
end)

test("Dropdown: selectAll + clear (footer actions)", function()
	local last
	local win, dd = makeDropdown({
		id = "m2",
		label = "M",
		multi = true,
		options = { "x", "y", "z" },
		callback = function(v)
			last = v
		end,
	})
	dd:open()
	dd:select("x")
	dd:selectAll()
	assert_eq(dd:getValue(), { "x", "y", "z" })
	assert_eq(last, { "x", "y", "z" })
	assert_true(dd:isOpen(), "footer actions keep popup open")
	dd:clear()
	assert_eq(dd:getValue(), {})
	assert_eq(last, {})
	assert_true(dd:isOpen())
	win:destroy()
end)

test("Dropdown: setOptions drops stale multi values, keeps single", function()
	local win, dd = makeDropdown({
		id = "o",
		label = "O",
		multi = true,
		default = { "keep", "gone" },
		options = { "keep", "gone" },
	})
	dd:setOptions({ "keep", "new" })
	assert_eq(dd:getValue(), { "keep" }, "stale multi values are dropped")
	assert_eq(dd:filteredCount(), 2)
	win:destroy()
end)

test("Dropdown: structured options (value/label/description/category)", function()
	local picked
	local win, dd = makeDropdown({
		id = "players",
		label = "Spieler",
		options = {
			{ value = "p1", label = "Alice", description = "Freund", category = "Team" },
			{ value = "p2", label = "Bob", description = "Gegner", category = "Gegner" },
		},
		callback = function(v)
			picked = v
		end,
	})
	assert_eq(dd:getValue(), nil, "no default → nil")
	dd:select("p2")
	assert_eq(picked, "p2")
	win:destroy()
end)

test("Dropdown: disabled closes popup and blocks opening", function()
	local win, dd = makeDropdown({ id = "d", label = "D", options = { "1", "2" } })
	dd:open()
	assert_true(dd:isOpen())
	dd:setDisabled(true)
	assert_false(dd:isOpen(), "setDisabled must close an open popup")
	dd:open()
	assert_false(dd:isOpen(), "disabled dropdown must not open")
	dd:setDisabled(false)
	dd:open()
	assert_true(dd:isOpen())
	win:destroy()
end)

test("Dropdown: window hide closes popup; destroy cleans up", function()
	local win, dd = makeDropdown({ id = "w", label = "W", options = { "1" } })
	dd:open()
	assert_true(dd:isOpen())
	win:hide(true)
	assert_false(dd:isOpen(), "window hide must close popups")
	win:show(true)
	dd:open()
	win:destroy()
	assert_true(dd._destroyed)
	assert_false(dd:isOpen())
end)

test("Dropdown: destroy while open does not leak", function()
	local win, dd = makeDropdown({ id = "x", label = "X", options = { "1", "2" } })
	dd:open()
	assert_true(dd:isOpen())
	dd:destroy()
	assert_false(dd:isOpen())
	assert_true(dd._destroyed)
	win:destroy()
end)
