--!strict
-- ColorPicker element tests — API, popup lifecycle, text-field validation,
-- alpha/hue interactions, reset, hide/destroy cleanup.

local AZPrism = require("src/init")

local function makeCP(cfg: any)
	local win = AZPrism.createWindow({ title = "cp" })
	local tab = win:addTab({ id = "t", label = "T" })
	local group = tab:addGroup({ id = "g", title = "G" })
	local cp = group:addColorPicker(cfg)
	return win, cp
end

local function findPopup(win: any): Frame?
	local overlay = win.overlay
	if not overlay then
		return nil
	end
	for _, child in ipairs(overlay:GetChildren()) do
		if child.Name == "color-popup" then
			return child :: Frame
		end
	end
	return nil
end

local function findField(popup: Frame, placeholder: string): TextBox?
	for _, d in ipairs(popup:GetDescendants()) do
		if d.Name == "field" and d.PlaceholderText == placeholder then
			return d :: TextBox
		end
	end
	return nil
end

test("ColorPicker: label + default value + swatch", function()
	local win, cp = makeCP({ id = "primaryColor", label = "Primär", default = "#7C93FF" })
	assert_contains(cp.label.Text, "Primär")
	assert_eq(cp:getValue(), "#7C93FF")
	local swatch = cp.control:FindFirstChild("swatch-trigger")
	assert_not_nil(swatch, "swatch trigger exists")
	assert_eq(cp.type, "ColorPicker")
	win:destroy()
end)

test("ColorPicker: setValue silent, applyHex fires", function()
	local fired = 0
	local lastValue
	local win, cp = makeCP({
		id = "c1",
		label = "Farbe",
		default = "#112233",
		callback = function(v)
			fired += 1
			lastValue = v
		end,
	})

	cp:setValue("#FF0000")
	assert_eq(cp:getValue(), "#FF0000")
	assert_eq(fired, 0, "setValue must be silent")

	local ok, err = cp:applyHex("#00FF00")
	assert_true(ok, err)
	assert_eq(cp:getValue(), "#00FF00")
	assert_eq(fired, 1, "applyHex fires")
	assert_eq(lastValue, "#00FF00")

	local ok2, err2 = cp:applyHex("nope")
	assert_false(ok2)
	assert_not_nil(err2)
	assert_eq(cp:getValue(), "#00FF00", "invalid leaves value")
	assert_eq(fired, 1)

	win:destroy()
end)

test("ColorPicker: open builds SV/hue/alpha/HEX/RGB; close cleans", function()
	local win, cp = makeCP({ id = "c2", label = "Farbe", default = "#7C93FF" })
	assert_false(cp:isOpen())

	cp:open()
	assert_true(cp:isOpen())
	local popup = findPopup(win)
	assert_not_nil(popup, "popup in overlay")
	local sv = popup:FindFirstChild("sv")
	local hue = popup:FindFirstChild("hue")
	local alpha = popup:FindFirstChild("alpha")
	assert_not_nil(sv, "sv area")
	assert_not_nil(hue, "hue bar")
	assert_not_nil(alpha, "alpha bar")
	assert_not_nil(findField(popup, "#RRGGBB"), "hex field")
	assert_not_nil(findField(popup, "R"), "r field")
	assert_not_nil(findField(popup, "G"), "g field")
	assert_not_nil(findField(popup, "B"), "b field")

	cp:close()
	assert_false(cp:isOpen())
	assert_nil(findPopup(win), "popup removed")

	cp:open()
	-- outside click closes
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.MouseButton1,
		Position = Vector2.new(500, 500),
		Target = win.overlay,
	}, false)
	assert_false(cp:isOpen(), "outside click closes")

	cp:open()
	UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.Escape,
	}, false)
	assert_false(cp:isOpen(), "escape closes")

	win:destroy()
end)

test("ColorPicker: HEX field validation (FocusLost)", function()
	local win, cp = makeCP({ id = "c3", label = "Farbe", default = "#102030" })
	cp:open()
	local popup = findPopup(win)
	local hexBox = findField(popup, "#RRGGBB")

	-- valid edit
	hexBox.Text = "#AABBCC"
	hexBox.FocusLost:Fire(true)
	assert_eq(cp:getValue():lower(), "#aabbcc")

	-- invalid edit reverts
	hexBox.Text = "zzzzzz"
	hexBox.FocusLost:Fire(true)
	assert_eq(cp:getValue():lower(), "#aabbcc", "invalid hex reverted")
	assert_eq(hexBox.Text:lower(), "#aabbcc", "field shows last good value")

	-- RGB field edit
	local rBox = findField(popup, "R")
	rBox.Text = "0"
	rBox.FocusLost:Fire(true)
	assert_eq(cp:getValue():lower(), "#00bbcc", "r channel updated")

	-- invalid channel reverts
	rBox.Text = "abc"
	rBox.FocusLost:Fire(true)
	assert_eq(cp:getValue():lower(), "#00bbcc")

	win:destroy()
end)

test("ColorPicker: alpha drag + SV drag + hue keyboard", function()
	local win, cp = makeCP({ id = "c4", label = "Farbe", default = "#FF0000", alpha = 1 })
	cp:open()
	local popup = findPopup(win)
	local sv = popup:FindFirstChild("sv")
	local alpha = popup:FindFirstChild("alpha")
	local hue = popup:FindFirstChild("hue")

	-- stage drag geometry (writable in stubs)
	alpha.AbsoluteSize = Vector2.new(100, 14)
	alpha.AbsolutePosition = Vector2.new(0, 0)
	-- alpha drag: x=25 → alpha 0.25
	alpha.InputBegan:Fire({
		UserInputType = Enum.UserInputType.MouseButton1,
		Position = Vector2.new(25, 5),
	}, false)
	assert_near(cp:getAlpha(), 0.25, 0.001)

	sv.AbsoluteSize = Vector2.new(212, 130)
	sv.AbsolutePosition = Vector2.new(0, 0)
	-- SV drag: x=50 → s≈0.236; y=25 → fy≈0.192 → v≈0.808
	sv.InputBegan:Fire({
		UserInputType = Enum.UserInputType.MouseButton1,
		Position = Vector2.new(50, 25),
	}, false)
	local hsv = cp:getHSV()
	assert_near(hsv.s, 50 / 212, 0.01)
	assert_near(hsv.v, 1 - 25 / 130, 0.01)
	assert_near(cp:getAlpha(), 0.25, 0.001, "SV drag must not touch alpha")

	-- hue keyboard: ArrowRight → +4°
	local h0 = cp:getHSV().h
	hue.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = Enum.KeyCode.Right,
	}, false)
	assert_near(cp:getHSV().h, (h0 + 4) % 360, 0.01)

	-- swatch chip follows color
	local swatch = cp.control:FindFirstChild("swatch-trigger")
	assert_not_nil(swatch, "swatch trigger exists")
	local chipHolder = swatch:FindFirstChild("chip")
	assert_not_nil(chipHolder:FindFirstChild("color"), "chip color frame")

	win:destroy()
end)

test("ColorPicker: reset button restores default", function()
	local win, cp = makeCP({ id = "c5", label = "Farbe", default = "#7C93FF" })
	cp:open()
	local popup = findPopup(win)
	local reset
	for _, d in ipairs(popup:GetDescendants()) do
		if d.Name == "reset" then
			reset = d
		end
	end
	assert_not_nil(reset, "reset button exists")
	cp:setValue("#123456")
	reset.MouseButton1Click:Fire()
	assert_eq(cp:getValue(), "#7C93FF", "reset restores default")
	win:destroy()
end)

test("ColorPicker: window hide closes popup; disabled blocks open", function()
	local win, cp = makeCP({ id = "c6", label = "Farbe" })
	cp:open()
	assert_true(cp:isOpen())
	win:hide()
	assert_false(cp:isOpen(), "window hide closes popup")
	assert_nil(findPopup(win))

	cp:setDisabled(true)
	cp:open()
	assert_false(cp:isOpen(), "disabled cannot open")

	cp:setDisabled(false)
	cp:open()
	assert_true(cp:isOpen())
	cp:destroy()
	assert_nil(findPopup(win), "destroy removes popup")
	win:destroy()
end)
