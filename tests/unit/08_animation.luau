--!strict
-- Animation module (policy engine — no TweenService in tests)

local Animation = require("src/Core/Animation")

local function reset()
	Animation.set({ quality = "full", speed = 1, strength = 1, reducedMotion = false })
end

test("Animation: defaults", function()
	reset()
	assert_eq(Animation.getQuality(), "full")
	assert_eq(Animation.getSpeed(), 1)
	assert_true(Animation.isMotionEnabled())
end)

test("Animation: set clamps speed and strength", function()
	reset()
	Animation.set({ speed = 99, strength = 5 })
	assert_eq(Animation.getSpeed(), 2, "speed clamped to 2")
	assert_eq(Animation.get().strength, 1, "strength clamped to 1")
	Animation.set({ speed = 0.01 })
	assert_eq(Animation.getSpeed(), 0.5, "speed clamped to 0.5")
	reset()
end)

test("Animation: quality off disables motion + instant duration", function()
	reset()
	Animation.setQuality("off")
	assert_eq(Animation.getQuality(), "off")
	assert_false(Animation.isMotionEnabled())
	assert_eq(Animation.duration(0.3), 0)
	reset()
end)

test("Animation: reduced quality halves durations", function()
	reset()
	Animation.setQuality("reduced")
	local d = Animation.duration(0.4)
	assert_near(d, 0.2, 0.001)
	reset()
end)

test("Animation: reducedMotion forces at least reduced", function()
	reset()
	Animation.setReducedMotion(true)
	assert_eq(Animation.currentQuality(), "reduced", "reducedMotion overrides 'full'")
	Animation.setQuality("off")
	assert_eq(Animation.currentQuality(), "off", "explicit off still wins")
	Animation.setReducedMotion(false)
	Animation.setQuality("full")
	reset()
end)

test("Animation: speed is playback rate (duration = base / speed)", function()
	reset()
	Animation.setSpeed(2) -- twice as fast → half the duration
	assert_near(Animation.duration(0.5), 0.25, 0.001)
	Animation.setSpeed(0.5) -- half speed → double the duration
	assert_near(Animation.duration(0.5), 1.0, 0.001)
	reset()
end)

test("Animation: onChanged fires on set", function()
	reset()
	local fired = false
	local unbind = Animation.onChanged(function()
		fired = true
	end)
	Animation.set({ speed = 1.25 })
	assert_true(fired, "onChanged must fire")
	unbind()
	fired = false
	Animation.set({ speed = 1 })
	assert_false(fired, "unbound callback must not fire")
	reset()
end)

test("Animation: to() with TweenService nil applies instantly", function()
	reset()
	local inst = Instance.new("Frame")
	local applied = false
	Animation.to(inst, { BackgroundTransparency = 0.5 }, {
		duration = 0.2,
		style = Enum.EasingStyle.Quad,
		direction = Enum.EasingDirection.Out,
	}, function()
		applied = true
	end)
	assert_near(inst.BackgroundTransparency, 0.5, 0.001, "props applied immediately without TweenService")
	assert_true(applied, "onDone must run")
	reset()
end)

test("Animation: off quality → to() still applies end state", function()
	Animation.setQuality("off")
	local inst = Instance.new("Frame")
	Animation.to(inst, { BackgroundTransparency = 0.25 })
	assert_near(inst.BackgroundTransparency, 0.25, 0.001)
	reset()
end)
