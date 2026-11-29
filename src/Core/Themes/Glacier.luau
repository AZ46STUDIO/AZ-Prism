--!strict
-- AZ-Prism theme: Ice
-- Glaciales Tiefsee-Cyan — eisig, scharf, fokussiert.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "glacier",
	name = "Ice",
	variant = "dark",
	author = "AZ-Prism",
	description = "Glaciales Tiefsee-Cyan — eisig, scharf, fokussiert.",
	tokens = {
		bg = {
			window = rgb(10, 18, 22),
			base = rgb(14, 25, 32),
			surface = rgb(18, 34, 43),
			elevated = rgb(23, 44, 55),
			input = rgb(16, 29, 37),
		},
		outline = {
			subtle = rgb(32, 52, 64),
			strong = rgb(48, 76, 92),
		},
		text = {
			primary = rgb(227, 244, 250),
			secondary = rgb(157, 190, 203),
			muted = rgb(112, 145, 160),
			onAccent = rgb(6, 18, 24),
			subtle = rgb(86, 117, 132),
		},
		accent = {
			default = rgb(102, 214, 242),
			hover = rgb(133, 225, 247),
			subtle = rgb(102, 214, 242),
			subtleAlpha = 0.15,
			onAccent = rgb(6, 18, 24),
		},
		status = {
			success = rgb(86, 214, 164),
			warning = rgb(230, 190, 90),
			danger = rgb(235, 110, 120),
		},
		focus = {
			ring = rgb(102, 214, 242),
		},
		radius = {
			window = 8,
			panel = 7,
			control = 6,
			menu = 7,
			pill = 999,
		},
		font = {
			title = "GothamSemibold",
			heading = "GothamSemibold",
			label = "GothamMedium",
			body = "GothamMedium",
			mono = "Code",
		},
		size = {
			textTitle = 17,
			textLabel = 14,
			textDescription = 12,
			textSmall = 12,
		},
		spacing = {
			base = 4,
			control = 8,
			group = 12,
			content = 16,
		},
	},
}
