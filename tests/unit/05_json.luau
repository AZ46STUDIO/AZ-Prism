--!strict
-- Json module (own encoder/decoder — no HttpService)

local Json = require("src/Core/Json")

test("Json: encode/decode roundtrip — scalars", function()
	for _, v in ipairs({ 0, 42, -7.5, true, false }) do
		local encoded, err = Json.encode(v)
		assert_nil(err, "encode failed: " .. tostring(err))
		local decoded, derr = Json.decode(encoded)
		assert_nil(derr, "decode failed: " .. tostring(derr))
		assert_eq(decoded, v)
	end
	local encoded = Json.encode("hello")
	local decoded = Json.decode(encoded)
	assert_eq(decoded, "hello")
end)

test("Json: encode/decode roundtrip — nested structure", function()
	local data = {
		name = "AZ-Prism",
		version = { major = 0, minor = 1, patch = 0 },
		tags = { "ui", "roblox", "theme" },
		settings = {
			quality = "full",
			speed = 1.5,
			enabled = true,
			nested = { deep = { 1, 2, { three = "3" } } },
		},
		empty = {},
	}
	local encoded, err = Json.encode(data)
	assert_nil(err)
	local decoded, derr = Json.decode(encoded)
	assert_nil(derr)
	assert_true(Json.encode ~= nil)
	assert_eq(decoded, data)
end)

test("Json: unicode escapes survive roundtrip", function()
	local text = "Grüße – 🎉 \"quoted\""
	local encoded = Json.encode(text)
	local decoded = Json.decode(encoded)
	assert_eq(decoded, text)
end)

test("Json: decode literal escapes", function()
	assert_eq(Json.decode('"a\\nb"'), "a\nb")
	assert_eq(Json.decode('"a\\tb"'), "a\tb")
	assert_eq(Json.decode('"a\\\\b"'), "a\\b")
	assert_eq(Json.decode('"\\u0041"'), "A")
end)

test("Json: decode numbers incl. exponent", function()
	assert_eq(Json.decode("3.14"), 3.14)
	assert_eq(Json.decode("-2"), -2)
	assert_eq(Json.decode("1e3"), 1000)
	assert_eq(Json.decode("1.5E-2"), 0.015)
end)

test("Json: decode rejects malformed input", function()
	local v, err = Json.decode("{bad json")
	assert_nil(v)
	assert_not_nil(err)
	local v2, err2 = Json.decode('{"a": }')
	assert_nil(v2)
	assert_not_nil(err2)
	local v3 = Json.decode("nonsense")
	assert_nil(v3)
end)

test("Json: encode returns error for unsupported values", function()
	local v, err = Json.encode(function() end)
	assert_nil(v)
	assert_not_nil(err)
end)

test("Json: array vs object distinction", function()
	local arr = Json.decode("[1, 2, 3]")
	assert_eq(arr, { 1, 2, 3 })
	local obj = Json.decode('{"1": "one"}')
	assert_eq(obj["1"], "one")
end)
