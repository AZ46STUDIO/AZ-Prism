--!strict
-- AZ-Prism · Util
-- Pure-Lua helpers. No Roblox GUI dependencies, so this module is unit-testable
-- outside of Roblox. Anything Roblox-specific lives in Core/Roblox* wrappers.

local Util = {}

--// Type helpers -----------------------------------------------------------

function Util.deepCopy<T>(t: T): T
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in pairs(t :: any) do
		(out :: any)[k] = Util.deepCopy(v)
	end
	return out :: any
end

-- Recursively merge `overrides` into a copy of `base`.
-- Arrays (list-like tables) are replaced wholesale, not merged element-wise.
function Util.deepMerge<T>(base: T, overrides: any): T
	if type(base) ~= "table" or type(overrides) ~= "table" then
		return (overrides ~= nil and overrides or base) :: T
	end
	local out = Util.deepCopy(base) :: any
	for k, v in pairs(overrides) do
		if type(v) == "table" and type(out[k]) == "table" and not Util.isArray(v) and not Util.isArray(out[k]) then
			out[k] = Util.deepMerge(out[k], v)
		else
			out[k] = Util.deepCopy(v)
		end
	end
	return out :: T
end

function Util.isArray(t: any): boolean
	if type(t) ~= "table" then
		return false
	end
	local n = 0
	for k in pairs(t) do
		if type(k) ~= "number" then
			return false
		end
		n += 1
	end
	return n == #t
end

function Util.count(t: any): number
	local n = 0
	for _ in pairs(t) do
		n += 1
	end
	return n
end

--// Math -------------------------------------------------------------------

function Util.clamp(x: number, min: number, max: number): number
	if x < min then
		return min
	elseif x > max then
		return max
	end
	return x
end

function Util.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function Util.round(x: number, places: number?): number
	local p = places or 0
	local mult = 10 ^ p
	return math.floor(x * mult + 0.5) / mult
end

-- Maps value from [inMin,inMax] to [outMin,outMax], clamped.
function Util.remap(x: number, inMin: number, inMax: number, outMin: number, outMax: number): number
	if inMax == inMin then
		return outMin
	end
	local t = Util.clamp((x - inMin) / (inMax - inMin), 0, 1)
	return outMin + (outMax - outMin) * t
end

--// Strings ----------------------------------------------------------------

function Util.trim(s: string): string
	return (s:gsub("^%s*(.-)%s*$", "%1"))
end

function Util.startsWith(s: string, prefix: string): boolean
	return s:sub(1, #prefix) == prefix
end

function Util.endsWith(s: string, suffix: string): boolean
	return suffix == "" or s:sub(-#suffix) == suffix
end

function Util.caseInsensitiveContains(haystack: string, needle: string): boolean
	if needle == "" then
		return true
	end
	return haystack:lower():find(needle:lower(), 1, true) ~= nil
end

-- Pad a number with leading zeros: pad(7, 3) -> "007"
function Util.padNumber(n: number, width: number): string
	local s = tostring(math.floor(n))
	while #s < width do
		s = "0" .. s
	end
	return s
end

--// Tables -----------------------------------------------------------------

function Util.keys(t: any): { any }
	local out = {}
	for k in pairs(t) do
		table.insert(out, k)
	end
	return out
end

function Util.map(list: { any }, fn: (any, number) -> any): { any }
	local out = {}
	for i, v in ipairs(list) do
		out[i] = fn(v, i)
	end
	return out
end

function Util.filter(list: { any }, fn: (any, number) -> boolean): { any }
	local out = {}
	for i, v in ipairs(list) do
		if fn(v, i) then
			table.insert(out, v)
		end
	end
	return out
end

-- Stable sort copy (does not mutate input).
function Util.sortedCopy(list: { any }, cmp: ((any, any) -> boolean)?): { any }
	local out = table.clone(list)
	table.sort(out, cmp)
	return out
end

-- Remove first occurrence of value from array; returns whether removed.
function Util.removeFromArray(list: { any }, value: any): boolean
	for i, v in ipairs(list) do
		if v == value then
			table.remove(list, i)
			return true
		end
	end
	return false
end

-- Deep-equality for plain data (configs). Functions/userdata compare by identity.
function Util.deepEqual(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in pairs(a) do
		if not Util.deepEqual(v, b[k]) then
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

--// Error handling ---------------------------------------------------------

-- Runs fn with pcall; returns (ok, resultOrError).
function Util.try<T>(fn: () -> T): (boolean, T | string)
	local ok, res = pcall(fn)
	if ok then
		return true, res
	end
	return false, tostring(res)
end

-- Callback wrapper: never lets a user callback crash the library.
-- onError (optional) receives the error message.
function Util.safeCallback(fn: any, onError: ((string) -> ())?, ...: any): any
	if type(fn) ~= "function" then
		return nil
	end
	local ok, res = pcall(fn, ...)
	if not ok then
		local msg = tostring(res)
		if onError then
			onError(msg)
		else
			warn("[AZ-Prism] Callback error: " .. msg)
		end
		return nil
	end
	return res
end

--// Misc -------------------------------------------------------------------

function Util.defer(fn: (...any) -> ()): thread
	return task.spawn(fn)
end

function Util.isExecutor(): boolean
	-- Executors commonly expose writefile/readfile/isfile/isfolder as globals.
	local g = _G :: any
	return type(g.writefile) == "function" and type(g.readfile) == "function"
end

function Util.time(): number
	return os.clock()
end

return Util
