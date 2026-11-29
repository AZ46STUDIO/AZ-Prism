--!strict
-- Util module

local Util = require("src/Core/Util")

test("Util: deepCopy produces independent copy", function()
	local original = { a = 1, nested = { b = { 1, 2, 3 } } }
	local copy = Util.deepCopy(original)
	assert_eq(copy, original)
	copy.nested.b[1] = 99
	assert_eq(original.nested.b[1], 1, "deepCopy must not share tables")
end)

test("Util: deepMerge overrides without mutating base", function()
	local base = { a = 1, nested = { x = 1, y = 2 } }
	local merged = Util.deepMerge(base, { nested = { y = 20 }, extra = true })
	assert_eq(merged.a, 1)
	assert_eq(merged.nested.x, 1)
	assert_eq(merged.nested.y, 20)
	assert_eq(merged.extra, true)
	assert_eq(base.nested.y, 2, "base must be untouched")
end)

test("Util: deepEqual compares structurally", function()
	assert_true(Util.deepEqual({ a = { 1, 2 } }, { a = { 1, 2 } }))
	assert_false(Util.deepEqual({ a = 1 }, { a = 2 }))
	assert_false(Util.deepEqual({ a = 1 }, { a = 1, b = 2 }))
	assert_true(Util.deepEqual({ a = 1, b = 2 }, { b = 2, a = 1 }), "key order irrelevant")
end)

test("Util: clamp/round/lerp math", function()
	assert_eq(Util.clamp(5, 0, 3), 3)
	assert_eq(Util.clamp(-5, 0, 3), 0)
	assert_eq(Util.round(3.14159, 2), 3.14)
	assert_eq(Util.lerp(0, 10, 0.5), 5)
end)

test("Util: string helpers", function()
	assert_eq(Util.trim("  hi  "), "hi")
	assert_true(Util.startsWith("AZ-Prism", "AZ"))
	assert_true(Util.endsWith("AZ-Prism", "ism"))
	assert_true(Util.caseInsensitiveContains("Hello World", "world"))
	assert_eq(Util.padNumber(7, 3), "007")
end)

test("Util: safeCallback swallows handler errors", function()
	local called = false
	Util.safeCallback(function()
		error("boom")
	end)
	Util.safeCallback(function()
		called = true
	end)
	assert_true(called, "safe callback must still run valid handlers")
end)

test("Util: isExecutor returns boolean", function()
	assert_true(type(Util.isExecutor()) == "boolean")
end)
