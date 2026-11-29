--!strict
-- Color module

local Color = require("src/Core/Color")

local function approx3(c, r, g, b, tol)
	tol = tol or 0.01
	assert_near(c.r, r, tol, "r")
	assert_near(c.g, g, tol, "g")
	assert_near(c.b, b, tol, "b")
end

test("Color: rgbToHsv / hsvToRgb roundtrip", function()
	local rgb = { r = 0.2, g = 0.5, b = 0.9 }
	local hsv = Color.rgbToHsv(rgb)
	assert_true(hsv.h >= 0 and hsv.h <= 360, "hue in range")
	local back = Color.hsvToRgb(hsv)
	approx3(back, rgb.r, rgb.g, rgb.b)
end)

test("Color: known HSV values", function()
	local red = Color.hsvToRgb({ h = 0, s = 1, v = 1 })
	approx3(red, 1, 0, 0)
	local white = Color.hsvToRgb({ h = 0, s = 0, v = 1 })
	approx3(white, 1, 1, 1)
end)

test("Color: parseHex accepts #rgb and #rrggbb", function()
	local c = Color.parseHex("#ff8000")
	assert_not_nil(c)
	approx3(c, 1, 128 / 255, 0)
	local short = Color.parseHex("f00")
	assert_not_nil(short)
	approx3(short, 1, 0, 0)
end)

test("Color: parseHex rejects garbage", function()
	assert_nil(Color.parseHex("zzz"))
	assert_nil(Color.parseHex("#12345"))
end)

test("Color: parseRgb accepts 'r,g,b' and rgb() form", function()
	local a, errA = Color.parseRgb("255, 128, 0")
	assert_not_nil(a, errA)
	approx3(a, 1, 128 / 255, 0)
	local b = Color.parseRgb("rgb(10, 20, 30)")
	assert_not_nil(b)
	approx3(b, 10 / 255, 20 / 255, 30 / 255)
	local bad, errB = Color.parseRgb("hello")
	assert_nil(bad)
	assert_not_nil(errB)
	local tooMany = Color.parseRgb("1, 2, 3, 4")
	assert_nil(tooMany)
end)

test("Color: toHex roundtrip", function()
	-- default: uppercase, no hash; withHash=true adds '#'
	assert_eq(Color.toHex({ r = 1, g = 0.5, b = 0 }), "FF8000")
	local hex = Color.toHex({ r = 1, g = 0.5, b = 0 }, true)
	assert_eq(hex, "#FF8000")
	local parsed = Color.parseHex(hex)
	assert_not_nil(parsed)
	approx3(parsed, 1, 0.5, 0)
end)

test("Color: lighten/darken move luminance", function()
	local base = { r = 0.5, g = 0.5, b = 0.5 }
	local lighter = Color.lighten(base, 0.2)
	local darker = Color.darken(base, 0.2)
	assert_true(Color.luminance(lighter) > Color.luminance(base))
	assert_true(Color.luminance(darker) < Color.luminance(base))
end)

test("Color: contrast white/black ~21", function()
	local c = Color.contrast({ r = 1, g = 1, b = 1 }, { r = 0, g = 0, b = 0 })
	assert_near(c, 21, 0.5)
end)

test("Color: pickReadable chooses accessible option", function()
	local bg = { r = 0.05, g = 0.05, b = 0.05 }
	local chosen = Color.pickReadable(bg, { r = 1, g = 1, b = 1 }, { r = 0.2, g = 0.2, b = 0.2 })
	assert_eq(chosen.r, 1, "white text on near-black background")
end)

test("Color: toColor3/fromColor3 roundtrip", function()
	local rgb = { r = 0.25, g = 0.5, b = 0.75 }
	local c3 = Color.toColor3(rgb)
	assert_true(typeof(c3) == "Color3" or typeof(c3) == "table", "toColor3 must return a Color3")
	local back = Color.fromColor3(c3)
	approx3(back, rgb.r, rgb.g, rgb.b, 0.01)
end)
