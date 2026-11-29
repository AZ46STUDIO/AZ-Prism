--!strict
-- =====================================================================
--  AZ-Prism tests · Roblox environment stubs
--  Loaded into the Luau VM before any library module. Provides just
--  enough of the Roblox API for Core + UI modules to execute.
--  Deterministic: no real time, no real tweens, no real input.
-- =====================================================================

--// Logging ------------------------------------------------------------------

__prints = {}
__warnings = {}

function print(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[#parts + 1] = tostring((select(i, ...)))
	end
	local line = table.concat(parts, " ")
	__prints[#__prints + 1] = line
end

function warn(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[#parts + 1] = tostring((select(i, ...)))
	end
	local line = table.concat(parts, " ")
	__warnings[#__warnings + 1] = line
end

--// Time / task --------------------------------------------------------------

tick = os.clock

local __scheduled = {}

task = {}

function task.wait(seconds: number?): number
	return seconds or 0
end

function task.spawn(fn: (...any) -> (), ...)
	-- Accepts a function (spawn new coroutine) or a thread (resume it,
	-- matching Roblox semantics used by Signal.Wait).
	if type(fn) == "thread" then
		local ok, err = coroutine.resume(fn, ...)
		if not ok then
			error(err, 2)
		end
		return fn
	end
	local co = coroutine.create(fn)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		error(err, 2)
	end
	return co
end

function task.defer(fn: (...any) -> (), ...)
	-- run immediately (deterministic tests)
	task.spawn(fn, ...)
end

function task.delay(_seconds: number, fn: (...any) -> (), ...)
	-- run immediately: tests assert on end states, not timing
	task.spawn(fn, ...)
end

-- legacy aliases
function spawn(fn, ...)
	task.spawn(fn, ...)
end

function delay(seconds, fn, ...)
	task.delay(seconds, fn, ...)
end

function wait(seconds)
	return task.wait(seconds)
end

--// Enum ---------------------------------------------------------------------

-- Reject nonexistent Roblox enum items for the types that previously masked
-- real startup errors. Other enum types remain permissive in these stubs.
local strictEnumNames = {
	Font = { "Legacy", "Arial", "ArialBold", "SourceSans", "SourceSansBold", "SourceSansLight", "SourceSansItalic", "Bodoni", "Garamond", "Cartoon", "Code", "Highway", "SciFi", "Arcade", "Fantasy", "Antique", "SourceSansSemibold", "Gotham", "GothamMedium", "GothamBold", "GothamBlack", "AmaticSC", "Bangers", "Creepster", "DenkOne", "Fondamento", "FredokaOne", "GrenzeGotisch", "IndieFlower", "JosefinSans", "Jura", "Kalam", "LuckiestGuy", "Merriweather", "Michroma", "Nunito", "Oswald", "PatrickHand", "PermanentMarker", "Roboto", "RobotoCondensed", "RobotoMono", "Sarpanch", "SpecialElite", "TitilliumWeb", "Ubuntu", "BuilderSans", "BuilderSansMedium", "BuilderSansBold", "BuilderSansExtraBold", "Arimo", "ArimoBold", "Unknown" },
	UserInputType = { "MouseButton1", "MouseButton2", "MouseButton3", "MouseWheel", "MouseMovement", "Touch", "Keyboard", "Focus", "Accelerometer", "Gyro", "Gamepad1", "Gamepad2", "Gamepad3", "Gamepad4", "Gamepad5", "Gamepad6", "Gamepad7", "Gamepad8", "TextInput", "InputMethod", "None" },
}
local function makeEnumType(name: string)
	local allowed = nil
	if strictEnumNames[name] then
		allowed = {}
		for _, item in ipairs(strictEnumNames[name]) do allowed[item] = true end
	end
	local items = {}
	local enum = {}
	enum.__enumName = name
	-- Real method (must exist BEFORE the auto-item metatable, otherwise
	-- Enum.KeyCode.GetEnumItems would be created as a bogus enum item).
	function enum.GetEnumItems(self)
		local out = {}
		for _, v in pairs(items) do
			table.insert(out, v)
		end
		table.sort(out, function(a, b)
			return a.Name < b.Name
		end)
		return out
	end
	setmetatable(enum, {
		__index = function(_, key: string)
			if allowed and not allowed[key] then
				error(key .. " is not a valid member of Enum." .. name, 2)
			end
			if items[key] == nil then
				items[key] = { EnumType = name, Name = key }
			end
			return items[key]
		end,
		__tostring = function()
			return "Enum." .. name
		end,
	})
	enum._items = items
	return enum
end

Enum = setmetatable({ _types = {} }, {
	__index = function(_, key: string)
		local t = makeEnumType(key)
		rawset(_, key, t)
		return t
	end,
})

function Enum:GetEnumItems(enumName: string)
	local t = self[enumName]
	local out = {}
	for _, v in pairs(t._items) do
		out[#out + 1] = v
	end
	return out
end

-- Pre-populate commonly used items so equality checks are stable
for _, spec in ipairs({
	{ "KeyCode", { "W", "A", "S", "D", "Up", "Down", "Left", "Right", "Return", "Enter", "Escape", "Tab", "Space", "Backspace", "Delete", "LeftControl", "RightControl", "LeftShift", "RightShift", "LeftAlt", "RightAlt", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero", "F1", "F2", "F3", "F4", "F5" } },
	{ "UserInputType", { "MouseButton1", "MouseButton2", "MouseButton3", "MouseMovement", "Touch", "Keyboard", "Gamepad1", "Gamepad2", "TextInput", "None" } },
	{ "EasingStyle", { "Linear", "Quad", "Cubic", "Quart", "Quint", "Sine", "Exponential", "Circular", "Back", "Bounce", "Elastic" } },
	{ "EasingDirection", { "In", "Out", "InOut" } },
	{ "Font", { "Arial", "ArialBold", "Gotham", "GothamBold", "GothamMedium", "GothamBlack", "Code", "SourceSans", "SourceSansBold" } },
	{ "TextXAlignment", { "Left", "Center", "Right" } },
	{ "TextYAlignment", { "Top", "Center", "Bottom" } },
	{ "AutomaticSize", { "None", "X", "Y", "XY" } },
	{ "FillDirection", { "Horizontal", "Vertical" } },
	{ "SortOrder", { "Name", "LayoutOrder", "Custom" } },
	{ "ApplyStrokeMode", { "Contextual", "Border" } },
	{ "ScreenInsets", { "None", "CoreUISafeInsets", "DeviceSafeInsets", "TopbarSafeInsets" } },
	{ "ZIndexBehavior", { "Global", "Sibling" } },
	{ "ScrollingDirection", { "X", "Y", "XY" } },
	{ "VerticalAlignment", { "Top", "Center", "Bottom" } },
	{ "HorizontalAlignment", { "Left", "Center", "Right" } },
	{ "Corner", {} },
}) do
	local enumType = Enum[spec[1]]
	for _, item in ipairs(spec[2]) do
		local _ = enumType[item] -- triggers creation
	end
end

--// Color3 -------------------------------------------------------------------

Color3 = {}
Color3.__index = Color3

local function clamp01(n: number): number
	if n ~= n then
		return 0
	end
	if n < 0 then
		return 0
	end
	if n > 1 then
		return 1
	end
	return n
end

function Color3.new(r: number?, g: number?, b: number?)
	local self = setmetatable({}, Color3)
	self.R = clamp01(r or 0)
	self.G = clamp01(g or 0)
	self.B = clamp01(b or 0)
	self.r = self.R
	self.g = self.G
	self.b = self.B
	return self
end

function Color3.fromRGB(r: number?, g: number?, b: number?)
	return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end

function Color3.fromHSV(h: number, s: number, v: number)
	h = h % 1
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p = v * (1 - s)
	local q = v * (1 - f * s)
	local t = v * (1 - (1 - f) * s)
	if i == 0 then
		return Color3.new(v, t, p)
	elseif i == 1 then
		return Color3.new(q, v, p)
	elseif i == 2 then
		return Color3.new(p, v, t)
	elseif i == 3 then
		return Color3.new(p, q, v)
	elseif i == 4 then
		return Color3.new(t, p, v)
	end
	return Color3.new(v, p, q)
end

function Color3:Lerp(other: any, alpha: number)
	return Color3.new(
		self.R + (other.R - self.R) * alpha,
		self.G + (other.G - self.G) * alpha,
		self.B + (other.B - self.B) * alpha
	)
end

function Color3:ToHSV()
	local r, g, b = self.R, self.G, self.B
	local max, min = math.max(r, g, b), math.min(r, g, b)
	local h, s, v = 0, 0, max
	local d = max - min
	if max ~= 0 then
		s = d / max
	end
	if d ~= 0 then
		if max == r then
			h = (g - b) / d + (if g < b then 6 else 0)
		elseif max == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
		h = h / 6
	end
	return h, s, v
end

-- NOTE: instances use `setmetatable({}, Color3)`, so Color3 is their
-- metatable — __eq/__tostring must be RAW FIELDS on Color3 (placing them in
-- Color3's own metatable would only affect the Color3 table itself).
Color3.__eq = function(a, b)
	return a.R == b.R and a.G == b.G and a.B == b.B
end

function Color3.__tostring(c)
	return string.format("%d, %d, %d", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

setmetatable(Color3, {
	__call = function(_, r, g, b)
		return Color3.new(r, g, b)
	end,
})

--// ColorSequence / NumberSequence -------------------------------------------

ColorSequence = {}
function ColorSequence.new(a: any, b: any?)
	return setmetatable({ Color = a, Color2 = b or a }, {
		__tostring = function()
			return "ColorSequence"
		end,
	})
end

ColorSequenceKeypoint = {}
function ColorSequenceKeypoint.new(time: number, value: any)
	return { Time = time, Value = value }
end

TransparencySequence = {}
function TransparencySequence.new(a: any, b: any?)
	return setmetatable({ First = a, Second = b }, {
		__tostring = function()
			return "TransparencySequence"
		end,
	})
end

NumberSequenceKeypoint = {}
function NumberSequenceKeypoint.new(time: number, value: number)
	return { Time = time, Value = value }
end

NumberSequence = {}
function NumberSequence.new(a: any, b: any?)
	return setmetatable({ Min = a, Max = b or a }, {
		__tostring = function()
			return "NumberSequence"
		end,
	})
end

--// Vector2 ------------------------------------------------------------------

Vector2 = {}
Vector2.__index = Vector2

function Vector2.new(x: number?, y: number?)
	return setmetatable({ X = x or 0, Y = y or 0 }, Vector2)
end

Vector2.zero = Vector2.new(0, 0)
Vector2.one = Vector2.new(1, 1)

function Vector2.__add(a, b)
	return Vector2.new(a.X + b.X, a.Y + b.Y)
end

function Vector2.__sub(a, b)
	return Vector2.new(a.X - b.X, a.Y - b.Y)
end

function Vector2.__mul(a, b)
	if type(a) == "number" then
		return Vector2.new(a * b.X, a * b.Y)
	end
	return Vector2.new(a.X * b, a.Y * b)
end

function Vector2.__tostring(v)
	return string.format("%g, %g", v.X, v.Y)
end

--// UDim / UDim2 -------------------------------------------------------------

UDim = {}
UDim.__index = UDim

function UDim.new(scale: number?, offset: number?)
	return setmetatable({ Scale = scale or 0, Offset = offset or 0 }, UDim)
end

UDim2 = {}
UDim2.__index = UDim2

local function udim2(xs, xo, ys, yo)
	return setmetatable({
		X = UDim.new(xs, xo),
		Y = UDim.new(ys, yo),
	}, UDim2)
end

function UDim2.new(xs: number?, xo: number?, ys: number?, yo: number?)
	return udim2(xs or 0, xo or 0, ys or 0, yo or 0)
end

function UDim2.fromScale(xs: number, ys: number)
	return udim2(xs, 0, ys, 0)
end

function UDim2.fromOffset(xo: number, yo: number)
	return udim2(0, xo, 0, yo)
end

function UDim2.__add(a, b)
	return udim2(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset)
end

function UDim2.__sub(a, b)
	return udim2(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset)
end

function UDim2.__eq(a, b)
	return a.X.Scale == b.X.Scale and a.X.Offset == b.X.Offset and a.Y.Scale == b.Y.Scale and a.Y.Offset == b.Y.Offset
end

function UDim2.__tostring(u)
	return string.format("%g, %g, %g, %g", u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset)
end

--// Instance stub ------------------------------------------------------------

local CLASS_DEFAULTS = {}

Instance = {}

-- Common event names: return a dummy signal (Connect/Once) per instance.
local EVENT_NAMES: { [string]: boolean } = {
	MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true,
	MouseButton2Click = true, MouseButton2Down = true, MouseButton2Up = true,
	MouseEnter = true, MouseLeave = true, MouseMove = true,
	Activated = true, TouchTap = true,
	InputBegan = true, InputChanged = true, InputEnded = true,
	Focused = true, FocusLost = true,
	SelectionGained = true, SelectionLost = true, SelectionChanged = true,
	AncestryChanged = true, ChildAdded = true, ChildRemoved = true,
	DescendantAdded = true, DescendantRemoving = true, Changed = true,
	WheelUp = true, WheelDown = true,
}

-- Read-only property defaults (absolute metrics read during layout).
local PROP_DEFAULTS: { [string]: any } = {
	AbsoluteContentSize = Vector2.new(0, 0),
	AbsoluteSize = Vector2.new(0, 0),
	AbsolutePosition = Vector2.new(0, 0),
	AbsoluteCanvasSize = Vector2.new(0, 0),
	AbsoluteWindowSize = Vector2.new(0, 0),
	TextBounds = Vector2.new(0, 0),
}

local function dummySignalFor(inst: any, key: string)
	local events = rawget(inst, "__events")
	if events == nil then
		events = {}
		rawset(inst, "__events", events)
	end
	if events[key] == nil then
		local conns = {}
		events[key] = {
			Connect = function(_, fn)
				local conn = {
					Connected = true,
					Disconnect = function(c)
						c.Connected = false
						for i, e in ipairs(conns) do
							if e == conn then
								table.remove(conns, i)
								break
							end
						end
					end,
				}
				table.insert(conns, { fn = fn, conn = conn })
				return conn
			end,
			Once = function(_, fn)
				local c
				c = events[key]:Connect(function(...)
					fn(...)
					if c then
						c:Disconnect()
					end
				end)
				return c
			end,
			Fire = function(_, ...)
				for _, e in ipairs(conns) do
					if e.conn.Connected then
						task.spawn(e.fn, ...)
					end
				end
			end,
		}
	end
	return events[key]
end

local instanceMeta
instanceMeta = {
	__index = function(self, key)
		local raw = rawget(self, "__props")[key]
		if raw ~= nil then
			return raw
		end
		if EVENT_NAMES[key] then
			return dummySignalFor(self, key)
		end
		if PROP_DEFAULTS[key] ~= nil then
			local cached = rawget(self, "__propDefaults")
			if cached == nil then
				cached = {}
				rawset(self, "__propDefaults", cached)
			end
			if cached[key] == nil then
				cached[key] = PROP_DEFAULTS[key]
			end
			return cached[key]
		end
		local method = instanceMeta.methods[key]
		if method ~= nil then
			return method
		end
		local children: { any } = rawget(self, "__children")
		for _, child in ipairs(children) do
			if child.Name == key then
				return child
			end
		end
		return nil
	end,
	__newindex = function(self, key, value)
		local allowed = __ROBLOX_WRITABLE_PROPERTIES and __ROBLOX_WRITABLE_PROPERTIES[rawget(self, "__class")]
		if allowed and not allowed[key] then
			error(tostring(key) .. " is not a writable property of " .. rawget(self, "__class"), 2)
		end
		local props = rawget(self, "__props")
		if key == "Parent" then
			local old = props.Parent
			if old ~= nil and old ~= value then
				local oldKids = rawget(old, "__children")
				for i, c in ipairs(oldKids) do
					if c == self then
						table.remove(oldKids, i)
						break
					end
				end
			end
			props.Parent = value
			if value ~= nil then
				local kids = rawget(value, "__children")
				kids[#kids + 1] = self
			end
			return
		end
		props[key] = value
		-- fire GetPropertyChangedSignal listeners for this property
		local sigs = rawget(self, "__propSignals")
		local list = sigs and sigs[key]
		if list then
			for i = #list, 1, -1 do
				local c = list[i]
				if c.Connected and c.fn then
					c.fn()
				else
					table.remove(list, i)
				end
			end
		end
	end,
}

instanceMeta.methods = {}

function instanceMeta.methods.IsA(self, className: string)
	local own = rawget(self, "__class")
	if own == className then
		return true
	end
	local supers = {
		Frame = { "GuiObject", "Instance" },
		TextLabel = { "GuiObject", "Instance" },
		TextButton = { "GuiObject", "Instance", "GuiButton" },
		TextBox = { "GuiObject", "Instance", "GuiButton" },
		ImageLabel = { "GuiObject", "Instance" },
		ScrollingFrame = { "GuiObject", "Instance" },
		CanvasGroup = { "GuiObject", "Instance" },
		UICorner = { "Instance" },
		UIStroke = { "Instance" },
		UIScale = { "Instance" },
		UIPadding = { "Instance" },
		UIListLayout = { "Instance", "UIComponent" },
		UIGradient = { "Instance" },
		Frame = { "GuiObject", "Instance" },
		ScreenGui = { "LayerCollector", "Instance" },
		ModuleScript = { "Instance" },
		Folder = { "Instance" },
		Part = { "Instance", "PVInstance", "BasePart" },
		Sound = { "Instance" },
	}
	local list = supers[own]
	if list then
		for _, c in ipairs(list) do
			if c == className then
				return true
			end
		end
	end
	return false
end

function instanceMeta.methods.Destroy(self)
	local props = rawget(self, "__props")
	local parent = props.Parent
	props.Parent = nil
	if parent ~= nil then
		local kids = rawget(parent, "__children")
		for i, c in ipairs(kids) do
			if c == self then
				table.remove(kids, i)
				break
			end
		end
	end
	for _, child in ipairs(rawget(self, "__children")) do
		instanceMeta.methods.Destroy(child)
	end
	rawget(self, "__props").__destroyed = true
end

function instanceMeta.methods.FindFirstChild(self, name: string, _recursive: boolean?)
	for _, child in ipairs(rawget(self, "__children")) do
		if child.Name == name then
			return child
		end
	end
	return nil
end

function instanceMeta.methods.FindFirstChildOfClass(self, className: string)
	for _, child in ipairs(rawget(self, "__children")) do
		if rawget(child, "__class") == className then
			return child
		end
	end
	return nil
end

function instanceMeta.methods.GetChildren(self)
	local out = {}
	for _, child in ipairs(rawget(self, "__children")) do
		out[#out + 1] = child
	end
	return out
end

function instanceMeta.methods.GetDescendants(self)
	local out = {}
	local function walk(inst)
		for _, child in ipairs(rawget(inst, "__children")) do
			out[#out + 1] = child
			walk(child)
		end
	end
	walk(self)
	return out
end

function instanceMeta.methods.IsFocused(_self)
	return false -- real TextBox:IsFocused(); tests never focus fields
end

function instanceMeta.methods.CaptureFocus(_self)
	-- TextBox:CaptureFocus() no-op in tests
end

function instanceMeta.methods.ReleaseFocus(_self)
	-- TextBox:ReleaseFocus() no-op in tests
end

function instanceMeta.methods.IsDescendantOf(self, ancestor)
	local p = rawget(self, "__props").Parent
	while p ~= nil do
		if p == ancestor then
			return true
		end
		p = rawget(p, "__props").Parent
	end
	return false
end

function instanceMeta.methods.WaitForChild(self, name: string, _timeout: number?)
	local found = instanceMeta.methods.FindFirstChild(self, name)
	if found then
		return found
	end
	error("WaitForChild timeout: " .. name)
end

function instanceMeta.methods.GetPropertyChangedSignal(self, property: string)
	-- Per-instance, per-property connection lists; __newindex fires them
	-- (mirrors Roblox's GetPropertyChangedSignal).
	local all = rawget(self, "__propSignals")
	if all == nil then
		all = {}
		rawset(self, "__propSignals", all)
	end
	local list = all[property]
	if list == nil then
		list = {}
		all[property] = list
	end
	local function makeConn(fn)
		local conn = {
			Connected = true,
			fn = fn,
			Disconnect = function(c)
				c.Connected = false
			end,
		}
		return conn
	end
	return {
		Connect = function(_, fn)
			local conn = makeConn(fn)
			list[#list + 1] = conn
			return conn
		end,
		Once = function(_, fn)
			local conn
			conn = makeConn(function()
				conn.Connected = false
				fn()
			end)
			list[#list + 1] = conn
			return conn
		end,
	}
end

function instanceMeta.methods.Clone(self)
	local props = rawget(self, "__props")
	local copy = Instance.new(rawget(self, "__class"))
	for k, v in pairs(props) do
		if k ~= "Parent" and k ~= "__destroyed" then
			copy[k] = v
		end
	end
	for _, child in ipairs(rawget(self, "__children")) do
		local childCopy = instanceMeta.methods.Clone(child)
		childCopy.Parent = copy
	end
	return copy
end

function Instance.new(className: string)
	local inst = setmetatable({}, instanceMeta)
	rawset(inst, "__class", className)
	rawset(inst, "__props", { Name = className })
	rawset(inst, "__children", {})
	return inst
end

--// Services / game ----------------------------------------------------------

local services = {}
function __setService(name, value)
	services[name] = value
end

local function makeService(name: string)
	if services[name] then
		return services[name]
	end
	local svc = Instance.new(name)
	svc.Name = name
	services[name] = svc
	return svc
end

game = {
	GetService = function(_, name: string)
		if name == "Players" then
			local players = makeService("Players")
			if rawget(players, "__props").LocalPlayer == nil then
				local lp = Instance.new("Player")
				lp.Name = "TestPlayer"
				local pg = Instance.new("PlayerGui")
				pg.Name = "PlayerGui"
				pg.Parent = lp
				lp.Parent = players
				rawget(players, "__props").LocalPlayer = lp
			end
			return players
		end
		if name == "TweenService" or name == "RunService" then
			return services[name] -- normally unavailable → instant paths
		end
		if name == "UserInputService" or name == "GuiService" then
			return services[name]
		end
		return makeService(name)
	end,
	Workspace = nil,
	PlaceId = 0,
	GameId = 0,
	JobId = "test",
}

workspace = {
	CurrentCamera = nil,
}

--// Input services -----------------------------------------------------------

local function dummySignal()
	local conns = {}
	return {
		Connect = function(_, fn)
			local conn = {
				Connected = true,
				Disconnect = function(c)
					c.Connected = false
				end,
			}
			table.insert(conns, { conn = conn, fn = fn })
			return conn
		end,
		Once = function(_, fn)
			return dummySignal():Connect(fn)
		end,
		Fire = function(_, ...)
			for _, entry in ipairs(conns) do
				if entry.conn.Connected then
					task.spawn(entry.fn, ...)
				end
			end
		end,
	}
end

UserInputService = {
	MouseEnabled = true,
	KeyboardEnabled = true,
	TouchEnabled = false,
	GamepadEnabled = false,
	InputBegan = dummySignal(),
	InputChanged = dummySignal(),
	InputEnded = dummySignal(),
	WindowFocused = dummySignal(),
	WindowFocusReleased = dummySignal(),
	LastInputType = Enum.UserInputType.None,
	GetLastInputType = function()
		return Enum.UserInputType.None
	end,
	GetMouseLocation = function(_self)
		local p = rawget(_G, "__mouseLocation")
		if type(p) == "table" then
			return Vector2.new(tonumber(p.x) or 0, tonumber(p.y) or 0)
		end
		return Vector2.new(0, 0)
	end,
	IsKeyDown = function(_self, _keyCode)
		return false
	end,
	IsMouseButtonPressed = function(_self, _btn)
		return false
	end,
	IsGamepadButtonDown = function(_self, _gp, _btn)
		return false
	end,
	GetGamepadConnected = function(_self, _gp)
		return false
	end,
	Behavior = Enum.UserInputService and nil,
}

GuiService = {
	SelectedObject = nil,
	MenuIsOpen = false,
	GetSelectedObject = function()
		return nil
	end,
}

services.UserInputService = UserInputService
services.GuiService = GuiService
SoundService = makeService("SoundService")

--// Misc ---------------------------------------------------------------------

-- typeof: Luau ships typeof for primitives; extend for our stub instances
local baseTypeof = typeof
function typeof(value: any): string
	local t = baseTypeof(value)
	if t == "table" then
		local class = rawget(value, "__class")
		if class ~= nil then
			return "Instance"
		end
	end
	return t
end

-- Signal-like helper used by some Roblox APIs (RBXScriptConnection shape)
function __dummyConnection()
	return {
		Connected = true,
		Disconnect = function(self)
			self.Connected = false
		end,
		Wait = function()
			return nil
		end,
	}
end
