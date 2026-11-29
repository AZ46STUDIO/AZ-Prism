--!strict
-- Keybind module

local Keybind = require("src/Core/Keybind")

test("Keybind: parse simple key", function()
	local spec, err = Keybind.parse("K")
	assert_nil(err)
	assert_eq(spec.key, "K")
	assert_eq(#spec.modifiers, 0)
end)

test("Keybind: parse modifier combo + canonical order", function()
	local spec, err = Keybind.parse("Shift+Ctrl+K")
	assert_nil(err)
	assert_eq(spec.modifiers, { "Ctrl", "Shift" })
	assert_eq(Keybind.format(spec), "Ctrl+Shift+K")
end)

test("Keybind: parse aliases (LeftControl → Ctrl)", function()
	local spec = Keybind.parse("LeftControl+P")
	assert_not_nil(spec)
	assert_eq(spec.modifiers, { "Ctrl" })
end)

test("Keybind: parse rejects invalid input", function()
	assert_nil(Keybind.parse(""))
	assert_nil(Keybind.parse("Ctrl+"))
	assert_nil(Keybind.parse("Ctrl+Shift"))
	local spec, err = Keybind.parse("A+B")
	assert_nil(spec)
	assert_eq(err, "multiple main keys")
end)

test("Keybind: format roundtrip is stable", function()
	local spec = Keybind.parse("Alt+Shift+F5")
	local text = Keybind.format(spec)
	assert_eq(text, "Shift+Alt+F5")
	local again = Keybind.parse(text)
	assert_eq(Keybind.format(again), text)
end)

test("Keybind: matches requires exact modifier set", function()
	local spec = Keybind.parse("Ctrl+K")
	assert_true(Keybind.matches(spec, "K", { "LeftControl" }))
	-- Ctrl+Shift+K must NOT trigger Ctrl+K
	assert_false(Keybind.matches(spec, "K", { "LeftControl", "LeftShift" }))
	-- plain K must NOT trigger while Ctrl held
	assert_false(Keybind.matches(spec, "K", {}))
	-- wrong key
	assert_false(Keybind.matches(spec, "J", { "LeftControl" }))
end)

test("Keybind: specFromInput rejects lone modifier", function()
	local spec, err = Keybind.specFromInput("LeftShift", {})
	assert_nil(spec)
	assert_eq(err, "modifier alone")
	local ok = Keybind.specFromInput("K", { "LeftControl" })
	assert_not_nil(ok)
	assert_eq(ok.modifiers, { "Ctrl" })
end)

test("Keybind: registry conflict detection", function()
	Keybind.resetRegistry()
	local spec = Keybind.parse("Ctrl+K")
	local conflicts = Keybind.register("Menu Toggle", spec)
	assert_eq(conflicts, {}, "first registration is conflict-free")
	local conflicts2 = Keybind.register("Other Action", spec)
	assert_eq(#conflicts2, 1)
	assert_contains(conflicts2[1], "Menu Toggle")
	-- same owner re-register replaces without conflict
	local conflicts3 = Keybind.register("Menu Toggle", spec)
	assert_eq(conflicts3, {})
	Keybind.unregister("Menu Toggle")
	assert_true(Keybind.isFree(spec))
	Keybind.resetRegistry()
end)

test("Keybind: isKnownKey accepts common keys", function()
	assert_true(Keybind.isKnownKey("K"))
	assert_true(Keybind.isKnownKey("F5"))
	assert_false(Keybind.isKnownKey("NotAKey"))
end)
