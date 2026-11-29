--!strict
-- Signal module

local Signal = require("src/Core/Signal")

test("Signal: Connect + Fire delivers arguments", function()
	local s = Signal.new()
	local got = nil
	s:Connect(function(a, b)
		got = { a, b }
	end)
	s:Fire(1, "two")
	assert_eq(got, { 1, "two" })
	assert_eq(s:Count(), 1)
end)

test("Signal: Once fires exactly once", function()
	local s = Signal.new()
	local count = 0
	s:Once(function()
		count += 1
	end)
	s:Fire()
	s:Fire()
	assert_eq(count, 1)
end)

test("Signal: Disconnect stops delivery", function()
	local s = Signal.new()
	local count = 0
	local conn = s:Connect(function()
		count += 1
	end)
	s:Fire()
	conn:Disconnect()
	s:Fire()
	assert_eq(count, 1)
	assert_eq(s:Count(), 0)
end)

test("Signal: DisconnectAll clears every handler", function()
	local s = Signal.new()
	s:Connect(function() end)
	s:Connect(function() end)
	assert_eq(s:Count(), 2)
	s:DisconnectAll()
	assert_eq(s:Count(), 0)
end)

test("Signal: handler error does not break other handlers", function()
	local s = Signal.new()
	local reached = false
	s:Connect(function()
		error("handler boom")
	end)
	s:Connect(function()
		reached = true
	end)
	s:Fire()
	assert_true(reached, "second handler must still run after first errors")
end)

test("Signal: Wait resumes on Fire", function()
	local s = Signal.new()
	local got
	local co = coroutine.create(function()
		got = s:Wait()
	end)
	local ok = coroutine.resume(co)
	assert_true(ok, "coroutine must start")
	assert_true(coroutine.status(co) == "suspended", "Wait must yield until Fire")
	s:Fire("later")
	assert_eq(got, "later", "Wait must resume with Fire arguments")
	assert_true(coroutine.status(co) == "dead", "waiter coroutine finished")
end)

test("Signal: Destroy is idempotent and blocks further use", function()
	local s = Signal.new()
	local count = 0
	s:Connect(function()
		count += 1
	end)
	s:Destroy()
	s:Destroy() -- must not error
	s:Fire()
	assert_eq(count, 0, "no delivery after Destroy")
end)
