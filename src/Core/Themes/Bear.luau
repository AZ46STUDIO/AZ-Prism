--!strict
-- AZ-Prism theme: Bear
-- Dunkle Schokolade mit Honigakzent — bodenständig und weich.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "bear",
	name = "Bear",
	variant = "dark",
	author = "AZ-Prism",
	description = "Dunkle Schokolade mit Honigakzent — bodenständig und weich.",
	tokens = {
		bg = {
			window = rgb(20, 16, 12),
			base = rgb(26, 21, 16),
			surface = rgb(33, 26, 20),
			elevated = rgb(42, 33, 26),
			input = rgb(28, 23, 17),
		},
		outline = {
			subtle = rgb(50, 41, 32),
			strong = rgb(74, 61, 47),
		},
		text = {
			primary = rgb(241, 234, 224),
			secondary = rgb(191, 176, 160),
			muted = rgb(146, 132, 116),
			onAccent = rgb(28, 20, 10),
			subtle = rgb(118, 106, 92),
		},
		accent = {
			default = rgb(224, 166, 60),
			hover = rgb(237, 182, 88),
			subtle = rgb(224, 166, 60),
			subtleAlpha = 0.15,
			onAccent = rgb(28, 20, 10),
		},
		status = {
			success = rgb(122, 192, 126),
			warning = rgb(236, 186, 92),
			danger = rgb(232, 110, 96),
		},
		focus = {
			ring = rgb(224, 166, 60),
		},
		radius = {
			window = 10,
			panel = 9,
			control = 7,
			menu = 9,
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
