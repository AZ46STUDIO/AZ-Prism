--!strict
-- AZ-Prism · Keybind
-- Parsing, formatting, matching and conflict detection for key combinations.
-- GUI-free: works with Enum.KeyCode / Enum.UserInputType values via duck typing
-- (only .Name needed), so tests can pass plain tables.
--
-- Supported syntax: "Ctrl+Shift+K", "RightControl + K", "F4", "MouseButton2".
-- Modifiers: Ctrl, Shift, Alt, Meta (aliases accepted).

export type KeySpec = {
	key: string, -- main key name, e.g. "K", "F4", "MouseButton2"
	modifiers: { string }, -- sorted unique subset of Ctrl/Shift/Alt/Meta
}

local function trim(s: string): string
	return (s:gsub("^%s*(.-)%s*$", "%1"))
end

local MODIFIER_ALIASES: { [string]: string } = {
	Control = "Ctrl",
	Ctrl = "Ctrl",
	LeftControl = "Ctrl",
	RightControl = "Ctrl",
	LeftShift = "Shift",
	RightShift = "Shift",
	Shift = "Shift",
	LeftAlt = "Alt",
	RightAlt = "Alt",
	Alt = "Alt",
	Meta = "Meta",
	Command = "Meta",
	LWin = "Meta",
	RWin = "Meta",
}

local MODIFIER_ORDER: { string } = { "Ctrl", "Shift", "Alt", "Meta" }

local Keybind = {}

--// Registry (conflict detection) ------------------------------------------

local registry: { [string]: { spec: KeySpec, owner: string } } = {}

function Keybind.resetRegistry()
	registry = {}
end

-- Parses a combination string. Returns nil + reason on failure.
function Keybind.parse(input: string): (KeySpec?, string?)
	if type(input) ~= "string" or trim(input) == "" then
		return nil, "empty"
	end
	local parts = {}
	for part in input:gmatch("[^+]+") do
		table.insert(parts, trim(part))
	end
	if #parts == 0 then
		return nil, "empty"
	end

	local modifiers: { [string]: boolean } = {}
	local key: string? = nil
	for _, part in ipairs(parts) do
		local canon = MODIFIER_ALIASES[part]
		if canon then
			modifiers[canon] = true
		elseif key ~= nil then
			return nil, "multiple main keys"
		else
			key = part
		end
	end
	if key == nil then
		return nil, "missing main key"
	end

	local mods = {}
	for _, m in ipairs(MODIFIER_ORDER) do
		if modifiers[m] then
			table.insert(mods, m)
		end
	end
	return { key = key :: string, modifiers = mods }, nil
end

-- Formats a spec back to a canonical string, e.g. "Ctrl+Shift+K".
function Keybind.format(spec: KeySpec): string
	local parts = table.clone(spec.modifiers)
	table.insert(parts, spec.key)
	return table.concat(parts, "+")
end

-- Formats an Enum.KeyCode / Enum.UserInputType-like value into a string.
-- Modifier keys themselves format as their modifier name.
function Keybind.keyToString(key: any): string
	local name: string
	if type(key) == "table" then
		name = tostring((key :: any).Name or key)
	else
		name = tostring(key)
	end
	local alias = MODIFIER_ALIASES[name]
	if alias then
		return alias
	end
	return name
end

-- Builds a spec from live input parts (e.g. from UserInputService).
function Keybind.specFromInput(keyName: string, heldModifiers: { string }): (KeySpec?, string?)
	local mods: { [string]: boolean } = {}
	for _, m in ipairs(heldModifiers) do
		local canon = MODIFIER_ALIASES[m]
		if canon then
			mods[canon] = true
		end
	end
	local alias = MODIFIER_ALIASES[keyName]
	if alias then
		-- Pressed a modifier as the main key: not a valid combo by itself.
		return nil, "modifier alone"
	end
	local sorted = {}
	for _, m in ipairs(MODIFIER_ORDER) do
		if mods[m] then
			table.insert(sorted, m)
		end
	end
	return { key = keyName, modifiers = sorted }, nil
end

--// Matching ---------------------------------------------------------------

function Keybind.matches(spec: KeySpec, keyName: string, heldModifiers: { string }): boolean
	if spec.key ~= keyName then
		return false
	end
	local held: { [string]: boolean } = {}
	for _, m in ipairs(heldModifiers) do
		local canon = MODIFIER_ALIASES[m] or m
		held[canon] = true
	end
	local expected: { [string]: boolean } = {}
	for _, m in ipairs(spec.modifiers) do
		expected[m] = true
	end
	-- Exact modifier-set match: Ctrl+K must not fire on Ctrl+Shift+K, and
	-- K must not fire while Ctrl is held.
	for m in pairs(expected) do
		if not held[m] then
			return false
		end
	end
	for m in pairs(held) do
		if not expected[m] then
			return false
		end
	end
	return true
end

--// Conflict detection -----------------------------------------------------

-- Registers a binding under `ownerLabel`. Returns list of conflict messages
-- (empty when fine). Re-registering the same owner replaces its old spec.
function Keybind.register(ownerLabel: string, spec: KeySpec): { string }
	local key = Keybind.format(spec)
	for k, entry in pairs(registry) do
		if entry.owner == ownerLabel then
			registry[k] = nil
		end
	end
	local conflicts = {}
	local existing = registry[key]
	if existing then
		-- First-wins: report the conflict and keep the existing binding so
		-- a new registration can never silently steal another action's key.
		table.insert(conflicts, string.format("'%s' is already bound to %s", key, existing.owner))
		return conflicts
	end
	registry[key] = { spec = spec, owner = ownerLabel }
	return conflicts
end

function Keybind.unregister(ownerLabel: string)
	for k, entry in pairs(registry) do
		if entry.owner == ownerLabel then
			registry[k] = nil
		end
	end
end

-- Which owner currently holds this combination (nil if free).
function Keybind.ownerOf(spec: KeySpec): string?
	local entry = registry[Keybind.format(spec)]
	return if entry then entry.owner else nil
end

function Keybind.isFree(spec: KeySpec): boolean
	return Keybind.ownerOf(spec) == nil
end

-- All current bindings, formatted key -> owner (for the keybind menu).
function Keybind.listBindings(): { [string]: string }
	local out = {}
	for k, entry in pairs(registry) do
		out[k] = entry.owner
	end
	return out
end

--// Known key names --------------------------------------------------------

local EXTRA_KEYS: { [string]: boolean } = {
	MouseButton1 = true,
	MouseButton2 = true,
	MouseButton3 = true,
	WheelUp = true,
	WheelDown = true,
	Thumbstick1 = true,
	Thumbstick2 = true,
	DPad1 = true,
	DPad2 = true,
	ButtonA = true,
	ButtonB = true,
	ButtonX = true,
	ButtonY = true,
	ButtonL1 = true,
	ButtonR1 = true,
	ButtonL2 = true,
	ButtonR2 = true,
	ButtonStart = true,
	ButtonSelect = true,
	Unknown = true,
}

-- True when `name` is a plausible main key for a hotkey.
function Keybind.isKnownKey(name: string): boolean
	if EXTRA_KEYS[name] then
		return true
	end
	if name:match("^%a$") ~= nil or name:match("^%d$") ~= nil or name:match("^F%d+$") ~= nil then
		return true
	end
	if Enum and Enum.KeyCode and Enum.KeyCode.GetEnumItems then
		for _, c in ipairs(Enum.KeyCode:GetEnumItems()) do
			if c.Name == name then
				return true
			end
		end
	end
	if Enum and Enum.UserInputType and Enum.UserInputType.GetEnumItems then
		for _, t in ipairs(Enum.UserInputType:GetEnumItems()) do
			if t.Name == name then
				return true
			end
		end
	end
	return false
end

-- Human readable label for a spec, for UI display.
function Keybind.display(spec: KeySpec): string
	return Keybind.format(spec)
end

return Keybind
