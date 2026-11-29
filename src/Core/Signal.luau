--!strict
-- AZ-Prism · Signal
-- Own minimal signal implementation (no external dependencies).
-- Semantics: connect() returns a connection with Disconnect/Once semantics,
-- handlers run in connection order, errors are contained (pcall) so one bad
-- handler cannot break the others, Destroy() disconnects everything.

export type Connection = {
	Connected: boolean,
	Once: boolean,
	Disconnect: (self: Connection) -> (),
	destroy: (self: Connection) -> (),
}

export type Signal<T...> = {
	Connect: (self: Signal<T...>, handler: (T...) -> ()) -> Connection,
	Once: (self: Signal<T...>, handler: (T...) -> ()) -> Connection,
	Wait: (self: Signal<T...>) -> T..., -- Luau coroutine based; only when used in Roblox
	Fire: (self: Signal<T...>, T...) -> (),
	DisconnectAll: (self: Signal<T...>) -> (),
	Destroy: (self: Signal<T...>) -> (),
	-- Number of live connections (diagnostics / tests)
	Count: (self: Signal<T...>) -> number,
}

local Signal = {}
Signal.__index = Signal

local Connection = {}
Connection.__index = Connection

function Connection.new(signal: any, handler: any, once: boolean): Connection
	local self = setmetatable({
		Connected = true,
		Once = once,
		_handler = handler,
		_signal = signal,
	}, Connection)
	return self :: any
end

function Connection.Disconnect(self: Connection)
	if not self.Connected then
		return
	end
	self.Connected = false
	local signal = self._signal
	if signal then
		local handlers = signal._handlers
		for i = #handlers, 1, -1 do
			if handlers[i] == self then
				table.remove(handlers, i)
				break
			end
		end
		self._signal = nil
		self._handler = nil
	end
end

-- Alias so elements can treat connections uniformly with instances.
Connection.destroy = Connection.Disconnect

local function new<T...>(): Signal<T...>
	local self = setmetatable({
		_handlers = {} :: { any },
		_destroyed = false,
	}, Signal)
	return self :: any
end

function Signal.Connect<T...>(self: Signal<T...>, handler: (T...) -> ()): Connection
	assert(not (self :: any)._destroyed, "[AZ-Prism] Signal:Connect on destroyed signal")
	local conn = Connection.new(self, handler, false)
	table.insert((self :: any)._handlers, conn)
	return conn
end

function Signal.Once<T...>(self: Signal<T...>, handler: (T...) -> ()): Connection
	assert(not (self :: any)._destroyed, "[AZ-Prism] Signal:Once on destroyed signal")
	local conn = Connection.new(self, handler, true)
	table.insert((self :: any)._handlers, conn)
	return conn
end

function Signal.Count<T...>(self: Signal<T...>): number
	return #(self :: any)._handlers
end

function Signal.Fire<T...>(self: Signal<T...>, ...: T...)
	local handlers = (self :: any)._handlers
	-- Snapshot so handlers that disconnect during fire don't skip others.
	local snapshot = table.clone(handlers)
	for _, conn in ipairs(snapshot) do
		if conn.Connected then
			local ok, err = pcall(conn._handler, ...)
			if not ok then
				warn("[AZ-Prism] Signal handler error: " .. tostring(err))
			end
			if conn.Once and conn.Connected then
				conn:Disconnect()
			end
		end
	end
end

function Signal.Wait<T...>(self: Signal<T...>): T...
	-- Coroutine-based wait; works in Roblox (and in tests when coroutines exist).
	local co = coroutine.running()
	local conn: Connection
	conn = (self :: any):Once(function(...)
		conn:Disconnect()
		task.spawn(co, ...)
	end)
	return coroutine.yield()
end

function Signal.DisconnectAll<T...>(self: Signal<T...>)
	local handlers = (self :: any)._handlers
	for i = #handlers, 1, -1 do
		handlers[i]:Disconnect()
	end
end

function Signal.Destroy<T...>(self: Signal<T...>)
	if (self :: any)._destroyed then
		return
	end
	;(self :: any)._destroyed = true
	self:DisconnectAll()
end

-- Convenience constructor
function Signal.new<T...>(): Signal<T...>
	return new()
end

return Signal
