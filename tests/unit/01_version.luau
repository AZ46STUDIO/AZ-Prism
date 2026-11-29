--!strict
-- Version module

local Version = require("src/Version")

test("Version: Get() returns semver-like string", function()
	assert_eq(Version.Get(), "0.1.0-dev")
end)

test("Version: display() alias matches Get()", function()
	assert_eq(Version.display(), Version.Get())
end)

test("Version: numeric fields present", function()
	assert_true(type(Version.Major) == "number")
	assert_true(type(Version.Minor) == "number")
	assert_true(type(Version.Patch) == "number")
end)
