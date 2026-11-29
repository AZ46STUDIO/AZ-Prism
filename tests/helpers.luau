--!strict
-- =====================================================================
--  AZ-Prism tests · minimal test framework
--  Prints "PASS <name>" / "FAIL <name> — <error>" lines; the JS runner
--  counts them.
-- =====================================================================

function assert_true(value: any, msg: string?)
	if not value then
		error((msg or "expected truthy value") .. " (got " .. tostring(value) .. ")", 2)
	end
end

function assert_false(value: any, msg: string?)
	if value then
		error((msg or "expected falsy value") .. " (got " .. tostring(value) .. ")", 2)
	end
end

function assert_nil(value: any, msg: string?)
	if value ~= nil then
		error((msg or "expected nil") .. " (got " .. tostring(value) .. ")", 2)
	end
end

function assert_not_nil(value: any, msg: string?)
	if value == nil then
		error(msg or "expected non-nil value", 2)
	end
end

local function deepEq(a: any, b: any, depth: number?): boolean
	depth = depth or 0
	if depth > 8 then
		return a == b
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in pairs(a) do
		if not deepEq(v, b[k], depth + 1) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

function assert_eq(actual: any, expected: any, msg: string?)
	if not deepEq(actual, expected) then
		error(
			(msg or "values not equal")
				.. "\n    expected: "
				.. tostring(expected)
				.. "\n    actual:   "
				.. tostring(actual),
			2
		)
	end
end

function assert_ne(actual: any, expected: any, msg: string?)
	if deepEq(actual, expected) then
		error((msg or "values unexpectedly equal") .. ": " .. tostring(actual), 2)
	end
end

function assert_near(actual: number, expected: number, tolerance: number?, msg: string?)
	local tol = tolerance or 1e-6
	if math.abs(actual - expected) > tol then
		error(
			(msg or "numbers not near")
				.. string.format("\n    expected: %s ± %s\n    actual:   %s", tostring(expected), tostring(tol), tostring(actual)),
			2
		)
	end
end

function assert_contains(haystack: string, needle: string, msg: string?)
	if not haystack:find(needle, 1, true) then
		error((msg or "string does not contain needle") .. '\n    needle: "' .. needle .. '"\n    haystack: "' .. haystack .. '"', 2)
	end
end

function assert_error(fn: () -> (), msg: string?)
	local ok, err = pcall(fn)
	if ok then
		error(msg or "expected function to raise an error", 2)
	end
	return err
end

function test(name: string, fn: () -> ())
	local ok, err = xpcall(fn, function(e)
		local tb = debug and debug.traceback and debug.traceback(tostring(e), 2) or tostring(e)
		return tb
	end)
	if ok then
		__emit("PASS  " .. name)
	else
		__emit("FAIL  " .. name .. " — " .. tostring(err))
	end
end
