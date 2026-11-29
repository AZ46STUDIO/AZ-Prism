--!strict
-- AZ-Prism · Core/ColorPickerState
-- Pure, GUI-free state machine for the self-developed color picker.
--
-- Sync contract (tested):
--   * HSV is the source of truth; HEX/RGB views are derived.
--   * setHex / setRgbString / setChannel with INVALID input change NOTHING
--     and return (false, error) — the UI keeps showing the last good value.
--   * Out-of-range numbers are clamped; hue wraps (370° → 10°).
--   * Alpha is independent of the color channels.
--   * onChanged fires only on real changes, with (hexWithHash, alpha).

local Color = require(script.Parent.Color)
local Signal = require(script.Parent.Signal)

export type RGB = Color.RGB
export type HSV = { h: number, s: number, v: number }

local ColorPickerState = {}

local function clamp01(n: number): number
	return math.clamp(n, 0, 1)
end

local function wrapHue(h: number): number
	local x = h % 360
	if x < 0 then
		x += 360
	end
	return x
end

-- opts: { hex?, rgb?, hsv?, alpha? } — defaults to white, alpha 1.
function ColorPickerState.new(opts: any?)
	opts = opts or {}
	local self: any = {
		h = 0,
		s = 0,
		v = 1,
		a = 1,
		onChanged = Signal.new(),
		_destroyed = false,
	}

	if type(opts.hsv) == "table" then
		self.h = wrapHue(opts.hsv.h or 0)
		self.s = clamp01(opts.hsv.s or 0)
		self.v = clamp01(opts.hsv.v or 1)
	elseif type(opts.rgb) == "table" then
		local hsv = Color.rgbToHsv({ r = clamp01(opts.rgb.r), g = clamp01(opts.rgb.g), b = clamp01(opts.rgb.b) })
		self.h, self.s, self.v = hsv.h, hsv.s, hsv.v
	elseif type(opts.hex) == "string" then
		local rgb = Color.parseHex(opts.hex)
		if rgb then
			local hsv = Color.rgbToHsv(rgb)
			self.h, self.s, self.v = hsv.h, hsv.s, hsv.v
		end
	end
	if type(opts.alpha) == "number" then
		self.a = clamp01(opts.alpha)
	end

	local function fire()
		if self._destroyed then
			return
		end
		self.onChanged:Fire(self:getHex(true), self.a)
	end

	--// Reads ---------------------------------------------------------------

	function self:getHSV(): HSV
		return { h = self.h, s = self.s, v = self.v }
	end

	function self:getRGB(): RGB
		return Color.hsvToRgb({ h = self.h, s = self.s, v = self.v })
	end

	-- `withHash` defaults to true: "#RRGGBB".
	function self:getHex(withHash: boolean?): string
		return Color.toHex(self:getRGB(), if withHash == nil then true else withHash)
	end

	function self:getRgbString(): string
		return Color.toRgbString(self:getRGB())
	end

	function self:getAlpha(): number
		return self.a
	end

	--// Color writes ---------------------------------------------------------

	function self:setHSV(h: number, s: number, v: number)
		local nh = wrapHue(h or 0)
		local ns = clamp01(s or 0)
		local nv = clamp01(v or 1)
		if nh == self.h and ns == self.s and nv == self.v then
			return
		end
		self.h, self.s, self.v = nh, ns, nv
		fire()
	end

	function self:setHue(h: number)
		self:setHSV(h, self.s, self.v)
	end

	function self:setSaturation(s: number)
		self:setHSV(self.h, s, self.v)
	end

	function self:setValue(v: number)
		self:setHSV(self.h, self.s, v)
	end

	-- RGB inputs are 0..1 floats (same convention as Core/Color).
	function self:setRGB(r: number, g: number, b: number)
		local hsv = Color.rgbToHsv({ r = clamp01(r), g = clamp01(g), b = clamp01(b) })
		self:setHSV(hsv.h, hsv.s, hsv.v)
	end

	function self:setAlpha(a: number)
		local na = clamp01(a)
		if na == self.a then
			return
		end
		self.a = na
		fire()
	end

	--// Text inputs (HEX / RGB string) ---------------------------------------

	-- Accepts "#RGB", "RGB", "#RRGGBB", "RRGGBB" (case-insensitive).
	-- Invalid input → (false, reason), state untouched.
	function self:setHex(input: string): (boolean, string?)
		if type(input) ~= "string" then
			return false, "invalid"
		end
		local cleaned = input:gsub("^#", ""):gsub("%s+", "")
		local rgb = Color.parseHex(cleaned)
		if not rgb then
			return false, "Ungültiger Hex-Wert (erwartet #RRGGBB oder #RGB)."
		end
		self:setRGB(rgb.r, rgb.g, rgb.b)
		return true, nil
	end

	-- Accepts "r, g, b" (also "rgb(...)" wrapper). Out-of-range numbers are
	-- CLAMPED to 0-255; input without three numbers → invalid, no change.
	function self:setRgbString(input: string): (boolean, string?)
		if type(input) ~= "string" then
			return false, "invalid"
		end
		local nums = {}
		for n in input:gmatch("%-?%d+%.?%d*") do
			table.insert(nums, tonumber(n) :: number)
		end
		if #nums < 3 then
			return false, "Ungültiges RGB-Format (erwartet r, g, b mit 0-255)."
		end
		local function c(n: number): number
			return math.floor(math.clamp(n, 0, 255) + 0.5)
		end
		local normalized = string.format("%d, %d, %d", c(nums[1]), c(nums[2]), c(nums[3]))
		local rgb, err = Color.parseRgb(normalized)
		if not rgb then
			return false, err or "Ungültiges RGB-Format."
		end
		self:setRGB(rgb.r, rgb.g, rgb.b)
		return true, nil
	end

	-- Single RGB channel from a 0-255 text field.
	function self:setChannel(channel: string, text: string): (boolean, string?)
		local n = tonumber(text)
		if n == nil then
			return false, "Zahl erwartet."
		end
		n = math.clamp(n, 0, 255)
		local cur = self:getRGB()
		if channel == "r" then
			self:setRGB(n / 255, cur.g, cur.b)
		elseif channel == "g" then
			self:setRGB(cur.r, n / 255, cur.b)
		elseif channel == "b" then
			self:setRGB(cur.r, cur.g, n / 255)
		else
			return false, "Unbekannter Kanal."
		end
		return true, nil
	end

	-- Text value for a single channel (0-255 integer string).
	function self:getChannelText(channel: string): string
		local c = self:getRGB()
		local n = if channel == "r" then c.r elseif channel == "g" then c.g elseif channel == "b" then c.b else 0
		return tostring(math.floor(n * 255 + 0.5))
	end

	function self:destroy()
		if self._destroyed then
			return
		end
		self._destroyed = true
		self.onChanged:Destroy()
	end

	return self
end

return ColorPickerState
