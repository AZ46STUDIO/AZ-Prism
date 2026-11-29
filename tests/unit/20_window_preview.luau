--!strict
local AZ = require("src/init")

test("Window minimize and restore preserve size with animation enabled", function()
	AZ.setAnimationQuality("full")
	local w = AZ.createWindow({ title = "window", width = 720, height = 480 })
	w:minimize()
	assert_eq(w.frame.Size.Y.Offset, 40)
	w:restore()
	assert_eq(w.frame.Size.Y.Offset, 480)
	w:destroy()
end)

test("Fullscreen toggle restores original anchor and position", function()
	local w = AZ.createWindow({ title = "window" })
	local anchor = w.frame.AnchorPoint
	local position = w.frame.Position
	w:toggleFullscreen()
	w:toggleFullscreen()
	assert_eq(w.frame.AnchorPoint, anchor)
	assert_eq(w.frame.Position, position)
	w:destroy()
end)
