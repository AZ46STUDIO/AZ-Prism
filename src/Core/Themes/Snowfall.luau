--!strict
-- AZ-Prism theme: Snowfall
-- Kühles Winterweiß mit Frostblau — ruhig und klar wie frischer Schnee.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "snowfall",
	name = "Snowfall",
	variant = "light",
	author = "AZ-Prism",
	description = "Kühles Winterweiß mit Frostblau — ruhig und klar wie frischer Schnee.",
	tokens = {
		bg = {
			window = rgb(246, 249, 252),
			base = rgb(238, 244, 250),
			surface = rgb(228, 237, 246),
			elevated = rgb(219, 231, 244),
			input = rgb(237, 243, 249),
		},
		outline = {
			subtle = rgb(203, 217, 232),
			strong = rgb(176, 196, 219),
		},
		text = {
			primary = rgb(30, 42, 56),
			secondary = rgb(90, 107, 128),
			muted = rgb(128, 146, 168),
			onAccent = rgb(255, 255, 255),
			subtle = rgb(154, 172, 192),
		},
		accent = {
			default = rgb(61, 126, 232),
			hover = rgb(91, 149, 240),
			subtle = rgb(61, 126, 232),
			subtleAlpha = 0.13,
			onAccent = rgb(255, 255, 255),
		},
		status = {
			success = rgb(46, 160, 110),
			warning = rgb(196, 138, 36),
			danger = rgb(210, 70, 70),
		},
		focus = {
			ring = rgb(61, 126, 232),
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
