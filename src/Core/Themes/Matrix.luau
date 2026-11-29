--!strict
-- AZ-Prism theme: Matrix
-- Phosphorgrün auf pechschwarz — Terminal-Ästhetik mit Mono-Überschriften.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "matrix",
	name = "Matrix",
	variant = "dark",
	author = "AZ-Prism",
	description = "Phosphorgrün auf pechschwarz — Terminal-Ästhetik mit Mono-Überschriften.",
	tokens = {
		bg = {
			window = rgb(5, 8, 5),
			base = rgb(8, 16, 8),
			surface = rgb(11, 21, 12),
			elevated = rgb(15, 29, 16),
			input = rgb(10, 18, 10),
		},
		outline = {
			subtle = rgb(24, 44, 26),
			strong = rgb(38, 68, 42),
		},
		text = {
			primary = rgb(205, 239, 208),
			secondary = rgb(127, 174, 134),
			muted = rgb(88, 130, 96),
			onAccent = rgb(4, 10, 5),
			subtle = rgb(66, 102, 74),
		},
		accent = {
			default = rgb(61, 255, 122),
			hover = rgb(109, 255, 156),
			subtle = rgb(61, 255, 122),
			subtleAlpha = 0.13,
			onAccent = rgb(4, 10, 5),
		},
		status = {
			success = rgb(90, 235, 140),
			warning = rgb(210, 220, 80),
			danger = rgb(240, 90, 100),
		},
		focus = {
			ring = rgb(61, 255, 122),
		},
		radius = {
			window = 3,
			panel = 3,
			control = 2,
			menu = 3,
			pill = 999,
		},
		font = {
			title = "Code",
			heading = "Code",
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
