--!strict
-- AZ-Prism theme: Nightfall
-- Sanftes Violett-Blauschwarz — ruhiger Abend mit Lavendelakzent (Nacht).

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "nightfall",
	name = "Nightfall",
	variant = "dark",
	author = "AZ-Prism",
	description = "Sanftes Violett-Blauschwarz — ruhiger Abend mit Lavendelakzent (Nacht).",
	tokens = {
		bg = {
			window = rgb(13, 14, 18),
			base = rgb(18, 20, 25),
			surface = rgb(23, 26, 33),
			elevated = rgb(30, 34, 43),
			input = rgb(20, 22, 29),
		},
		outline = {
			subtle = rgb(40, 44, 56),
			strong = rgb(60, 66, 84),
		},
		text = {
			primary = rgb(232, 234, 240),
			secondary = rgb(162, 168, 184),
			muted = rgb(118, 124, 142),
			onAccent = rgb(14, 12, 22),
			subtle = rgb(90, 96, 116),
		},
		accent = {
			default = rgb(139, 124, 255),
			hover = rgb(164, 154, 255),
			subtle = rgb(139, 124, 255),
			subtleAlpha = 0.15,
			onAccent = rgb(14, 12, 22),
		},
		status = {
			success = rgb(96, 204, 152),
			warning = rgb(232, 186, 96),
			danger = rgb(238, 110, 124),
		},
		focus = {
			ring = rgb(139, 124, 255),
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
