--!strict
-- AZ-Prism · Theme
-- Token-based theme engine (GUI-free core).
--
-- A theme is *data*: flat dotted tokens (colors as {r,g,b} tables, plus
-- numbers/strings/bools for radii, fonts, flags). Elements never hardcode
-- colors; they register property→token mappings and receive updates when the
-- active theme changes (application to GuiObjects lives in UI layer).

local Util = require(script.Parent.Util)
local Signal = require(script.Parent.Signal)

export type RGB = { r: number, g: number, b: number }
export type TokenValue = RGB | number | string | boolean

export type ThemeDef = {
	id: string,
	name: string,
	variant: string?, -- "dark" | "light" | custom
	author: string?,
	description: string?,
	-- Nested token table; keys use dotted paths when flattened (bg.base …)
	tokens: { [string]: any },
	-- Optional effect flags (all default off unless a theme opts in)
	effects: { [string]: boolean }?,
	-- Optional background definition
	background: {
		type: "color" | "image",
		color: RGB?,
		image: (string | number)?,
		transparency: number?,
		scope: "window" | "fullscreen",
	}?,
}

export type ThemeInstance = {
	name: string,
	def: ThemeDef,
	tokens: { [string]: TokenValue },
	effects: { [string]: boolean },
	background: any,
	onChanged: Signal.Signal<string, TokenValue>,
	get: (self: ThemeInstance, path: string) -> TokenValue?,
	getColor: (self: ThemeInstance, path: string) -> RGB?,
	set: (self: ThemeInstance, path: string, value: TokenValue) -> (),
	setColor: (self: ThemeInstance, path: string, color: RGB) -> (),
	applyOverrides: (self: ThemeInstance, overrides: { [string]: TokenValue }) -> (),
	isDark: (self: ThemeInstance) -> boolean,
	destroy: (self: ThemeInstance) -> (),
}

local Theme = {}

-- Inverse of flatten(): dotted flat tokens → nested table (for saving
-- custom theme configs as proper ThemeDef data).
function Theme.nest(flat: { [string]: any }): { [string]: any }
	local out: { [string]: any } = {}
	for key, value in pairs(flat) do
		local node = out
		local parts = {}
		for part in key:gmatch("[^%.]+") do
			table.insert(parts, part)
		end
		for i = 1, #parts - 1 do
			local p = parts[i]
			if type(node[p]) ~= "table" then
				node[p] = {}
			end
			node = node[p]
		end
		node[parts[#parts]] = value
	end
	return out
end

--// Registry of built-in / registered definitions --------------------------

local definitions: { [string]: ThemeDef } = {}

function Theme.register(def: ThemeDef)
	assert(type(def) == "table" and type(def.id) == "string", "[AZ-Prism] Theme.register: def.id required")
	assert(type(def.tokens) == "table", "[AZ-Prism] Theme.register: def.tokens required")
	definitions[def.id] = def
end

function Theme.unregister(id: string)
	definitions[id] = nil
end

function Theme.get(id: string): ThemeDef?
	return definitions[id]
end

function Theme.list(): { string }
	local ids = {}
	for id in pairs(definitions) do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

--// Flattening / validation -----------------------------------------------

-- Flattens nested token tables into dotted paths.
-- Example: { bg = { base = rgb } } -> { ["bg.base"] = rgb }
function Theme.flatten(tokens: { [string]: any }, prefix: string?, out: { [string]: TokenValue }?): { [string]: TokenValue }
	local acc = out or {}
	local pfx = prefix or ""
	for k, v in pairs(tokens) do
		local path = if pfx ~= "" then pfx .. "." .. tostring(k) else tostring(k)
		if type(v) == "table" and v.r == nil and v.g == nil and v.b == nil then
			Theme.flatten(v :: any, path, acc)
		else
			acc[path] = v :: TokenValue
		end
	end
	return acc
end

function Theme.isColorValue(v: any): boolean
	return type(v) == "table" and type(v.r) == "number" and type(v.g) == "number" and type(v.b) == "number"
end

--// Instances --------------------------------------------------------------

-- Creates a live theme instance from a definition (or another instance's def).
function Theme.new(def: ThemeDef, overrides: { [string]: TokenValue }?): ThemeInstance
	local flat = Theme.flatten(def.tokens)
	if overrides then
		for k, v in pairs(overrides) do
			flat[k] = v
		end
	end

	local self: any = {
		name = def.name or def.id,
		def = def,
		tokens = flat,
		effects = table.clone(def.effects or {}),
		background = if def.background then table.clone(def.background) else nil,
		onChanged = Signal.new(),
	}

	-- Methods take an explicit first parameter so both colon calls
	-- (theme:get(...)) and internal colon calls work. Dot-calling them
	-- without self is a bug — Style uses colon exclusively.
	function self.get(self: any, path: string): TokenValue?
		return self.tokens[path]
	end

	function self.getColor(self: any, path: string): RGB?
		local v = self.tokens[path]
		if Theme.isColorValue(v) then
			return v
		end
		return nil
	end

	function self.set(self: any, path: string, value: TokenValue)
		if self.tokens[path] == value then
			return
		end
		self.tokens[path] = value
		self.onChanged:Fire(path, value)
	end

	function self.setColor(self: any, path: string, color: RGB)
		self:set(path, color)
	end

	function self.applyOverrides(self: any, overrides: { [string]: TokenValue })
		for k, v in pairs(overrides) do
			self:set(k, v)
		end
	end

	function self.isDark(self: any): boolean
		local bg = self:getColor("bg.base")
		if not bg then
			return true
		end
		-- luminance-based, cheap approximation
		local lum = 0.2126 * bg.r + 0.7152 * bg.g + 0.0722 * bg.b
		return lum < 0.5
	end

	function self.destroy(self: any)
		self.onChanged:Destroy()
	end

	return self :: ThemeInstance
end

--// Derivation helpers (for user tweaks / theme editor) --------------------

-- Returns a new token table with `path` adjusted: mix toward white/black.
function Theme.deriveColor(base: ThemeDef, path: string, mode: "lighter" | "darker", amount: number): RGB?
	local flat = Theme.flatten(base.tokens)
	local c = flat[path]
	if not Theme.isColorValue(c) then
		return nil
	end
	local target = if mode == "lighter" then { r = 1, g = 1, b = 1 } else { r = 0, g = 0, b = 0 }
	local k = Util.clamp(amount, 0, 1)
	return {
		r = (c :: RGB).r + (target.r - (c :: RGB).r) * k,
		g = (c :: RGB).g + (target.g - (c :: RGB).g) * k,
		b = (c :: RGB).b + (target.b - (c :: RGB).b) * k,
	}
end

-- Validates a user-supplied token override table against known value kinds
-- of the base theme. Returns (cleaned, issues).
function Theme.validateOverrides(base: ThemeDef, overrides: { [string]: any }): ({ [string]: TokenValue }, { string })
	local flat = Theme.flatten(base.tokens)
	local cleaned: { [string]: TokenValue } = {}
	local issues: { string } = {}
	for k, v in pairs(overrides) do
		local expected = flat[k]
		if expected == nil then
			table.insert(issues, "unknown token: " .. tostring(k))
		elseif type(expected) ~= type(v) or (Theme.isColorValue(expected) ~= Theme.isColorValue(v)) then
			table.insert(issues, string.format("type mismatch for %s", tostring(k)))
		elseif Theme.isColorValue(v) then
			cleaned[k] = {
				r = Util.clamp(v.r, 0, 1),
				g = Util.clamp(v.g, 0, 1),
				b = Util.clamp(v.b, 0, 1),
			}
		elseif type(v) == "number" then
			cleaned[k] = Util.clamp(v, -1e6, 1e6)
		else
			cleaned[k] = v
		end
	end
	return cleaned, issues
end

--// Active theme (module-level) ---------------------------------------------
-- One live instance is mutated in place when the active theme changes so
-- every ctx.theme reference stays valid. Style subscribes to onChanged and
-- re-applies registered tokens.

Theme.onChanged = Signal.new() -- fires (instance, id)

local current: ThemeInstance? = nil
local switching = false

--- Returns the process-wide active theme instance (lazily = Neutral Dark).
function Theme.currentTheme(): ThemeInstance
	if current == nil then
		local def = definitions["neutral-dark"]
		if def == nil then
			local firstId = next(definitions)
			def = if firstId then definitions[firstId] else nil
		end
		assert(def ~= nil, "[AZ-Prism] no themes registered")
		current = Theme.new(def)
		current.onChanged:Connect(function()
			if not switching then
				Theme.onChanged:Fire(current, current.def.id)
			end
		end)
	end
	return current
end

--- Switches the active theme by id. Rebuilds tokens in place, fires
--- per-path instance events, then Theme.onChanged. Returns false on
--- unknown id. `ctx` is accepted for API symmetry (refresh happens via
--- Theme.onChanged → Style.refreshAll), it is not dereferenced here.
function Theme.set(id: string, ctx: any?): boolean
	local def = definitions[id]
	if def == nil then
		return false
	end
	local inst = Theme.currentTheme()
	if inst.def == def then
		return true
	end

	inst.name = def.name or def.id
	inst.def = def
	inst.effects = table.clone(def.effects or {})
	inst.background = if def.background then table.clone(def.background) else nil

	switching = true
	local newFlat = Theme.flatten(def.tokens)
	local seen: { [string]: boolean } = {}
	for k, v in pairs(newFlat) do
		seen[k] = true
		inst:set(k, v)
	end
	for k in pairs(inst.tokens) do
		if not seen[k] then
			inst.tokens[k] = nil
		end
	end

	switching = false
	Theme.onChanged:Fire(inst, id)
	return true
end

--- Convenience: active theme id.
function Theme.currentId(): string
	return Theme.currentTheme().def.id
end

--// Built-in theme loading -------------------------------------------------

-- Static requires (bundler- and test-friendly). Custom themes are added at
-- runtime via AZPrism.registerTheme(def) / Theme.register(def).
Theme.register(require(script.Parent.Themes.NeutralDark))
Theme.register(require(script.Parent.Themes.Light))

-- Phase 4 theme pack (4.4): each with its own surface/accent identity.
Theme.register(require(script.Parent.Themes.NoirRouge))
Theme.register(require(script.Parent.Themes.Midnight))
Theme.register(require(script.Parent.Themes.Sakura))
Theme.register(require(script.Parent.Themes.Snowfall))
Theme.register(require(script.Parent.Themes.Rain))
Theme.register(require(script.Parent.Themes.Sunset))
Theme.register(require(script.Parent.Themes.Paper))
Theme.register(require(script.Parent.Themes.Glacier))
Theme.register(require(script.Parent.Themes.CatLounge))
Theme.register(require(script.Parent.Themes.Bear))
Theme.register(require(script.Parent.Themes.Matrix))
Theme.register(require(script.Parent.Themes.Daybreak))
Theme.register(require(script.Parent.Themes.Nightfall))

return Theme
