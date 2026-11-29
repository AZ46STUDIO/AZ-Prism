--!strict
-- AZ-Prism theme: Midnight
-- Tiefes Mitternachtsblau mit elektrischem Blau — klar und gebündelt.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "midnight",
	name = "Midnight",
	variant = "dark",
	author = "AZ-Prism",
	description = "Tiefes Mitternachtsblau mit elektrischem Blau — klar und gebündelt.",
	tokens = {
		bg = {
			window = rgb(11, 16, 32),
			base = rgb(16, 22, 42),
			surface = rgb(21, 29, 54),
			elevated = rgb(28, 37, 69),
			input = rgb(18, 26, 49),
		},
		outline = {
			subtle = rgb(37, 48, 84),
			strong = rgb(56, 71, 120),
		},
		text = {
			primary = rgb(230, 235, 255),
			secondary = rgb(159, 176, 217),
			muted = rgb(104, 120, 164),
			onAccent = rgb(8, 12, 28),
			subtle = rgb(78, 92, 138),
		},
		accent = {
			default = rgb(91, 140, 255),
			hover = rgb(122, 163, 255),
			subtle = rgb(91, 140, 255),
			subtleAlpha = 0.16,
			onAccent = rgb(8, 12, 28),
		},
		status = {
			success = rgb(64, 200, 140),
			warning = rgb(235, 180, 70),
			danger = rgb(240, 95, 110),
		},
		focus = {
			ring = rgb(91, 140, 255),
		},
		radius = {
			window = 10,
			panel = 8,
			control = 6,
			menu = 8,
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
