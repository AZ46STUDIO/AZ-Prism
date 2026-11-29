--!strict
-- Reset buttons, dependency boxes (visibleWhen-style), ImagePicker,
-- Button loading state.

local AZPrism = require("src/init")

local function makeGroup()
	local win = AZPrism.createWindow({ title = "bits" })
	local tab = win:addTab({ id = "t", label = "T" })
	local group = tab:addGroup({ id = "g", title = "G" })
	return win, group
end

function findReset(parent: Instance): TextButton?
	for _, d in ipairs(parent:GetDescendants()) do
		if d.Name == "reset" and d:IsA("TextButton") then
			return d :: TextButton
		end
	end
	return nil
end

test("Reset: setValue default via handle:reset + resettable button", function()
	local win, group = makeGroup()
	local fired = {}
	local sl = group:addSlider({
		id = "vol",
		label = "Lautstärke",
		min = 0,
		max = 100,
		default = 40,
		resettable = true,
		callback = function(v)
			table.insert(fired, v)
		end,
	})
	sl:setValue(90)
	assert_eq(sl:getValue(), 90)

	sl:reset()
	assert_eq(sl:getValue(), 40, "reset restores construction default")
	assert_eq(fired[#fired], 40, "reset fires callback (user action)")

	-- resettable button exists and works
	local rb = sl.row:FindFirstChild("reset") or findReset(sl.row)
	assert_not_nil(rb, "reset button rendered")
	rb.MouseButton1Click:Fire()
	assert_eq(sl:getValue(), 40, "button reset works (already default → still 40)")

	-- without resettable there is no button
	local plain = group:addSlider({ id = "x", label = "X", min = 0, max = 10, default = 5 })
	assert_nil(findReset(plain.row), "no reset button without resettable")

	sl:destroy()
	plain:destroy()
	win:destroy()
end)

test("Dependencies: dependsOn controls visibility", function()
	local win, group = makeGroup()
	local mode = group:addSegmented({
		id = "mode",
		label = "Modus",
		options = { "Einfach", "Erweitert" },
		default = "Einfach",
	})
	local extra = group:addInput({
		id = "extra",
		label = "Extra",
		default = "x",
		dependsOn = { id = "mode", value = "Erweitert" },
	})

	-- initial evaluation (deferred runs sync in stubs)
	assert_false(extra.row.Visible, "hidden while mode = Einfach")

	mode:setValue("Erweitert")
	group:refreshDependencies() -- programmatic setValue is silent by contract
	assert_true(extra.row.Visible, "shown when mode matches")

	mode:setValue("Einfach")
	group:refreshDependencies()
	assert_false(extra.row.Visible, "hidden again")

	-- multi-value dependency
	local multi = group:addSlider({
		id = "multi",
		label = "M",
		min = 0,
		max = 10,
		default = 3,
		dependsOn = { id = "mode", value = { "Einfach", "Erweitert" } },
	})
	assert_true(multi.row.Visible, "matches one of the values")

	-- user-driven change triggers re-eval automatically (fireChanged path)
	local container = mode.control:FindFirstChild("segments")
	container:FindFirstChild("seg-2").MouseButton1Click:Fire()
	assert_true(extra.row.Visible, "re-eval on user change")

	mode:destroy()
	extra:destroy()
	multi:destroy()
	win:destroy()
end)

test("ImagePicker: normalize, validate, preview, allowEmpty", function()
	local win, group = makeGroup()
	local fired = {}
	local ip = group:addImagePicker({
		id = "img",
		label = "Bild",
		default = "123456",
		callback = function(v)
			table.insert(fired, v)
		end,
	})
	assert_eq(ip:getValue(), "rbxassetid://123456")

	local control = ip.control
	local box = control:FindFirstChild("asset-id")
	local preview = control:FindFirstChild("preview")
	assert_not_nil(box)
	assert_not_nil(preview)
	assert_eq(preview.Image, "rbxassetid://123456", "preview shows default")

	-- valid edit via FocusLost
	box.Text = "rbxassetid://999"
	box.FocusLost:Fire(true)
	assert_eq(ip:getValue(), "rbxassetid://999")
	assert_eq(preview.Image, "rbxassetid://999")
	assert_eq(fired[#fired], "rbxassetid://999")

	-- plain number accepted + normalized
	box.Text = "  42  "
	box.FocusLost:Fire(true)
	assert_eq(ip:getValue(), "rbxassetid://42")

	-- invalid input reverts, no change, no fire
	local fires = #fired
	box.Text = "not-an-id"
	box.FocusLost:Fire(true)
	assert_eq(ip:getValue(), "rbxassetid://42", "invalid reverted")
	assert_eq(box.Text, "rbxassetid://42", "field reverted")
	assert_eq(#fired, fires, "invalid must not fire")

	-- apply() reports errors explicitly
	box.Text = "abc"
	local ok, err = ip:apply()
	assert_false(ok)
	assert_not_nil(err)

	-- allowEmpty
	local ip2 = group:addImagePicker({ id = "img2", label = "Leer", allowEmpty = true })
	local box2 = ip2.control:FindFirstChild("asset-id")
	box2.Text = ""
	box2.FocusLost:Fire(true)
	assert_nil(ip2:getValue())

	-- setValue silent
	local fires2 = #fired
	ip:setValue("777")
	assert_eq(ip:getValue(), "rbxassetid://777")
	assert_eq(#fired, fires2, "setValue silent")

	ip:destroy()
	ip2:destroy()
	win:destroy()
end)

test("Button: loading state blocks clicks, restores after", function()
	local win, group = makeGroup()
	local clicks = 0
	local btn = group:addButton({
		id = "go",
		label = "Los",
		callback = function()
			clicks += 1
		end,
	})
	local b = btn.control:FindFirstChild("button")
	b.MouseButton1Click:Fire()
	assert_eq(clicks, 1)

	btn:setLoading(true)
	assert_true(btn._loading)
	b.MouseButton1Click:Fire()
	assert_eq(clicks, 1, "loading button ignores clicks")

	btn:setLoading(false)
	b.MouseButton1Click:Fire()
	assert_eq(clicks, 2, "clicks work after loading ends")

	btn:destroy()
	win:destroy()
end)
