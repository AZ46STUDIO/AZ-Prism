--!strict
-- AZ-Prism theme: Rain
-- Schieferblaue Regenstimmung mit Cyan-Akzent — kühl und konzentriert.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "rain",
	name = "Rain",
	variant = "dark",
	author = "AZ-Prism",
	description = "Schieferblaue Regenstimmung mit Cyan-Akzent — kühl und konzentriert.",
	tokens = {
		bg = {
			window = rgb(16, 20, 24),
			base = rgb(21, 27, 33),
			surface = rgb(26, 34, 42),
			elevated = rgb(33, 43, 53),
			input = rgb(23, 30, 37),
		},
		outline = {
			subtle = rgb(43, 54, 66),
			strong = rgb(62, 77, 94),
		},
		text = {
			primary = rgb(215, 224, 232),
			secondary = rgb(147, 163, 179),
			muted = rgb(102, 118, 134),
			onAccent = rgb(8, 16, 20),
			subtle = rgb(78, 94, 110),
		},
		accent = {
			default = rgb(56, 182, 201),
			hover = rgb(85, 198, 216),
			subtle = rgb(56, 182, 201),
			subtleAlpha = 0.15,
			onAccent = rgb(8, 16, 20),
		},
		status = {
			success = rgb(74, 196, 142),
			warning = rgb(226, 172, 66),
			danger = rgb(232, 100, 108),
		},
		focus = {
			ring = rgb(56, 182, 201),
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
