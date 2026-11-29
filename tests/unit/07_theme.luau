--!strict
-- Theme module

local Theme = require("src/Core/Theme")

test("Theme: built-in themes registered", function()
	local list = Theme.list()
	assert_true(#list >= 2, "expected at least neutral-dark + light")
	local found = false
	for _, id in ipairs(list) do
		if id == "neutral-dark" then
			found = true
		end
	end
	assert_true(found, "neutral-dark missing")
end)

test("Theme: get returns def with tokens", function()
	local def = Theme.get("neutral-dark")
	assert_not_nil(def)
	assert_eq(def.id, "neutral-dark")
	assert_true(type(def.tokens) == "table")
end)

test("Theme: flatten produces dotted paths", function()
	local flat = Theme.flatten({ bg = { base = { r = 0.1, g = 0.1, b = 0.1 } }, radius = 8 })
	assert_not_nil(flat["bg.base"])
	assert_eq(flat.radius, 8)
end)

test("Theme: currentTheme lazily returns Neutral Dark instance", function()
	local inst = Theme.currentTheme()
	assert_not_nil(inst)
	assert_eq(inst.def.id, "neutral-dark")
	assert_not_nil(inst.get("bg.base"))
	assert_true(inst.isDark())
end)

test("Theme: set switches theme and mutates instance in place", function()
	local inst = Theme.currentTheme()
	local sameRef = inst
	assert_true(Theme.set("light"))
	assert_eq(Theme.currentTheme(), sameRef, "instance must stay stable across set()")
	assert_eq(inst.def.id, "light")
	assert_false(inst.isDark(), "light theme should read as light")
	-- switch back
	assert_true(Theme.set("neutral-dark"))
	assert_eq(inst.def.id, "neutral-dark")
end)

test("Theme: set fires onChanged with instance", function()
	local fired = nil
	local conn = Theme.onChanged:Connect(function(inst, id)
		fired = { inst = inst, id = id }
	end)
	Theme.set("light")
	assert_not_nil(fired)
	assert_eq(fired.id, "light")
	Theme.set("neutral-dark")
	conn:Disconnect()
end)

test("Theme: set rejects unknown id", function()
	assert_false(Theme.set("does-not-exist"))
end)

test("Theme: validateOverrides flags unknown/mismatched tokens", function()
	local def = Theme.get("neutral-dark")
	local cleaned, issues = Theme.validateOverrides(def, {
		["bg.base"] = { r = 1, g = 0, b = 0 },
		["nope.token"] = 1,
		["radius.window"] = "not a number",
	})
	assert_not_nil(cleaned["bg.base"])
	local unknownFound, mismatchFound = false, false
	for _, issue in ipairs(issues) do
		if issue:find("nope.token") then
			unknownFound = true
		end
		if issue:find("radius.window") then
			mismatchFound = true
		end
	end
	assert_true(unknownFound, "unknown token must be reported")
	assert_true(mismatchFound, "type mismatch must be reported")
end)

test("Theme: register/unregister custom theme", function()
	Theme.register({
		id = "test-custom",
		name = "Test Custom",
		tokens = { bg = { base = { r = 0, g = 0, b = 0 } } },
	})
	assert_not_nil(Theme.get("test-custom"))
	assert_true(Theme.set("test-custom"))
	assert_eq(Theme.currentTheme().def.id, "test-custom")
	Theme.unregister("test-custom")
	-- after unregister, current instance still points at it (documented
	-- behaviour: unregister only removes it from the registry)
	assert_nil(Theme.get("test-custom"))
	Theme.set("neutral-dark")
end)
