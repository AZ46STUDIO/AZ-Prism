--!strict
-- AZ-Prism theme: Cat Lounge
-- Warme Café-Brauntöne mit Pfirsichakzent — gemütlich wie eine Katzenmuffe.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "cat-lounge",
	name = "Cat Lounge",
	variant = "dark",
	author = "AZ-Prism",
	description = "Warme Café-Brauntöne mit Pfirsichakzent — gemütlich wie eine Katzenmuffe.",
	tokens = {
		bg = {
			window = rgb(22, 17, 15),
			base = rgb(29, 22, 20),
			surface = rgb(36, 27, 24),
			elevated = rgb(44, 33, 29),
			input = rgb(32, 24, 21),
		},
		outline = {
			subtle = rgb(54, 42, 37),
			strong = rgb(78, 61, 53),
		},
		text = {
			primary = rgb(242, 233, 228),
			secondary = rgb(196, 174, 165),
			muted = rgb(150, 128, 119),
			onAccent = rgb(30, 18, 10),
			subtle = rgb(122, 102, 94),
		},
		accent = {
			default = rgb(242, 166, 94),
			hover = rgb(247, 183, 120),
			subtle = rgb(242, 166, 94),
			subtleAlpha = 0.15,
			onAccent = rgb(30, 18, 10),
		},
		status = {
			success = rgb(128, 198, 136),
			warning = rgb(238, 190, 96),
			danger = rgb(238, 112, 104),
		},
		focus = {
			ring = rgb(242, 166, 94),
		},
		radius = {
			window = 14,
			panel = 12,
			control = 9,
			menu = 12,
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
