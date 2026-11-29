--!strict
-- AZ-Prism · Color
-- Color math and parsing. GUI-free and Roblox-free so it can be unit tested
-- anywhere: works on plain {r,g,b} tables internally and converts to/from
-- Color3 only at the Roblox boundary (Color3 provided by the caller or by the
-- Roblox runtime).
--
-- Internal representation: { r = 0..1, g = 0..1, b = 0..1 }  (linear-free sRGB)

local Util = require(script.Parent.Util)

export type RGB = { r: number, g: number, b: number }
export type HSV = { h: number, s: number, v: number } -- h in 0..360, s/v in 0..1

local Color = {}

--// Conversions ------------------------------------------------------------

function Color.rgbToHsv(c: RGB): HSV
	local r, g, b = c.r, c.g, c.b
	local max = math.max(r, g, b)
	local min = math.min(r, g, b)
	local delta = max - min

	local h = 0
	if delta ~= 0 then
		if max == r then
			h = 60 * (((g - b) / delta) % 6)
		elseif max == g then
			h = 60 * (((b - r) / delta) + 2)
		else
			h = 60 * (((r - g) / delta) + 4)
		end
	end
	if h < 0 then
		h += 360
	end

	local s = 0
	if max ~= 0 then
		s = delta / max
	end

	return { h = h, s = s, v = max }
end

function Color.hsvToRgb(c: HSV): RGB
	local h = ((c.h % 360) + 360) % 360
	local s = Util.clamp(c.s, 0, 1)
	local v = Util.clamp(c.v, 0, 1)

	local i = math.floor(h / 60) % 6
	local f = h / 60 - math.floor(h / 60)
	local p = v * (1 - s)
	local q = v * (1 - f * s)
	local t = v * (1 - (1 - f) * s)

	local r, g, b = 0, 0, 0
	if i == 0 then
		r, g, b = v, t, p
	elseif i == 1 then
		r, g, b = q, v, p
	elseif i == 2 then
		r, g, b = p, v, t
	elseif i == 3 then
		r, g, b = p, q, v
	elseif i == 4 then
		r, g, b = t, p, v
	else
		r, g, b = v, p, q
	end
	return { r = r, g = g, b = b }
end

--// Parsing ----------------------------------------------------------------

-- Parses "#RRGGBB", "RRGGBB", "#RGB", "RGB" (case-insensitive).
-- Returns nil for invalid input — never throws.
function Color.parseHex(input: string): RGB?
	if type(input) ~= "string" then
		return nil
	end
	local s = Util.trim(input)
	if s:sub(1, 1) == "#" then
		s = s:sub(2)
	end
	if not s:match("^%x+$") then
		return nil
	end
	if #s == 3 then
		s = s:sub(1, 1) .. s:sub(1, 1) .. s:sub(2, 2) .. s:sub(2, 2) .. s:sub(3, 3) .. s:sub(3, 3)
	elseif #s ~= 6 then
		return nil
	end
	local n = tonumber(s, 16)
	if n == nil then
		return nil
	end
	return {
		r = bit32.rshift(n, 16) / 255,
		g = bit32.band(bit32.rshift(n, 8), 0xFF) / 255,
		b = bit32.band(n, 0xFF) / 255,
	}
end

-- Parses "r,g,b" (0-255) with optional surrounding spaces.
-- Accepts "255, 128, 0". Returns nil for invalid input.
function Color.parseRgb(input: string): (RGB?, string?)
	if type(input) ~= "string" then
		return nil, "invalid"
	end
	local s = Util.trim(input):lower()
	s = s:gsub("^rgba?%s*%(", ""):gsub("%)$", "")
	local parts = {}
	for part in s:gmatch("[^,]+") do
		table.insert(parts, Util.trim(part))
	end
	if #parts ~= 3 then
		return nil, "expected 3 components (0-255)"
	end
	local vals = {}
	for i, p in ipairs(parts) do
		local n = tonumber(p)
		if n == nil or n < 0 or n > 255 or n ~= math.floor(n) then
			return nil, string.format("component %d must be an integer 0-255", i)
		end
		vals[i] = n
	end
	return { r = vals[1] / 255, g = vals[2] / 255, b = vals[3] / 255 }, nil
end

--// Formatting -------------------------------------------------------------

function Color.toHex(c: RGB, withHash: boolean?): string
	local r = Util.clamp(math.floor(c.r * 255 + 0.5), 0, 255)
	local g = Util.clamp(math.floor(c.g * 255 + 0.5), 0, 255)
	local b = Util.clamp(math.floor(c.b * 255 + 0.5), 0, 255)
	local s = string.format("%02X%02X%02X", r, g, b)
	if withHash then
		return "#" .. s
	end
	return s
end

function Color.toRgbString(c: RGB): string
	local r = Util.clamp(math.floor(c.r * 255 + 0.5), 0, 255)
	local g = Util.clamp(math.floor(c.g * 255 + 0.5), 0, 255)
	local b = Util.clamp(math.floor(c.b * 255 + 0.5), 0, 255)
	return string.format("%d, %d, %d", r, g, b)
end

--// Manipulation -----------------------------------------------------------

function Color.clamp(c: RGB): RGB
	return {
		r = Util.clamp(c.r, 0, 1),
		g = Util.clamp(c.g, 0, 1),
		b = Util.clamp(c.b, 0, 1),
	}
end

function Color.mix(a: RGB, b: RGB, t: number): RGB
	local k = Util.clamp(t, 0, 1)
	return {
		r = Util.lerp(a.r, b.r, k),
		g = Util.lerp(a.g, b.g, k),
		b = Util.lerp(a.b, b.b, k),
	}
end

function Color.lighten(c: RGB, amount: number): RGB
	return Color.mix(c, { r = 1, g = 1, b = 1 }, amount)
end

function Color.darken(c: RGB, amount: number): RGB
	return Color.mix(c, { r = 0, g = 0, b = 0 }, amount)
end

function Color.withAlpha(c: RGB, alpha: number): RGB & { a: number }
	return { r = c.r, g = c.g, b = c.b, a = Util.clamp(alpha, 0, 1) }
end

-- WCAG relative luminance (0..1)
function Color.luminance(c: RGB): number
	local function chan(v: number): number
		if v <= 0.03928 then
			return v / 12.92
		end
		return ((v + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * chan(c.r) + 0.7152 * chan(c.g) + 0.0722 * chan(c.b)
end

-- WCAG contrast ratio between two colors (1..21)
function Color.contrast(a: RGB, b: RGB): number
	local la = Color.luminance(a)
	local lb = Color.luminance(b)
	local lighter = math.max(la, lb)
	local darker = math.min(la, lb)
	return (lighter + 0.05) / (darker + 0.05)
end

-- Picks whichever of two colors reads better on `background`.
function Color.pickReadable(background: RGB, optionA: RGB, optionB: RGB): RGB
	if Color.contrast(background, optionA) >= Color.contrast(background, optionB) then
		return optionA
	end
	return optionB
end

--// Roblox boundary --------------------------------------------------------

-- Only call inside Roblox (uses Color3 global). Kept here so the rest of the
-- library has one obvious conversion point.
function Color.toColor3(c: RGB): Color3
	return Color3.fromRGB(
		Util.clamp(math.floor(c.r * 255 + 0.5), 0, 255),
		Util.clamp(math.floor(c.g * 255 + 0.5), 0, 255),
		Util.clamp(math.floor(c.b * 255 + 0.5), 0, 255)
	)
end

function Color.fromColor3(c: Color3): RGB
	return { r = c.R, g = c.G, b = c.B }
end

-- Parses "#RRGGBB" / "r,g,b" and returns a Color3, or nil.
function Color.parseToColor3(input: string): Color3?
	local hex = Color.parseHex(input)
	if hex then
		return Color.toColor3(hex)
	end
	local rgb = Color.parseRgb(input)
	if rgb then
		return Color.toColor3(rgb)
	end
	return nil
end

return Color
