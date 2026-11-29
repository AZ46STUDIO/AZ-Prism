--!strict
-- AZ-Prism theme: Sunset
-- Warmes Abendrot über dunklem Braun — sonnig, aber nie laut.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "sunset",
	name = "Sunset",
	variant = "dark",
	author = "AZ-Prism",
	description = "Warmes Abendrot über dunklem Braun — sonnig, aber nie laut.",
	tokens = {
		bg = {
			window = rgb(23, 17, 13),
			base = rgb(30, 22, 17),
			surface = rgb(38, 28, 21),
			elevated = rgb(47, 36, 27),
			input = rgb(34, 25, 19),
		},
		outline = {
			subtle = rgb(58, 45, 35),
			strong = rgb(82, 64, 49),
		},
		text = {
			primary = rgb(245, 233, 224),
			secondary = rgb(201, 174, 156),
			muted = rgb(156, 132, 115),
			onAccent = rgb(24, 14, 8),
			subtle = rgb(124, 102, 87),
		},
		accent = {
			default = rgb(255, 138, 61),
			hover = rgb(255, 160, 95),
			subtle = rgb(255, 138, 61),
			subtleAlpha = 0.15,
			onAccent = rgb(24, 14, 8),
		},
		status = {
			success = rgb(122, 196, 122),
			warning = rgb(240, 190, 80),
			danger = rgb(240, 110, 96),
		},
		focus = {
			ring = rgb(255, 138, 61),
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
