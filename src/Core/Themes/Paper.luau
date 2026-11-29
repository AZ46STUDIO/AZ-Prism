--!strict
-- AZ-Prism theme: Paper
-- Cremefarbenes Papier mit Tintenbraun — analog, ruhig, lesefreundlich.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "paper",
	name = "Paper",
	variant = "light",
	author = "AZ-Prism",
	description = "Cremefarbenes Papier mit Tintenbraun — analog, ruhig, lesefreundlich.",
	tokens = {
		bg = {
			window = rgb(247, 243, 234),
			base = rgb(241, 235, 223),
			surface = rgb(234, 226, 210),
			elevated = rgb(227, 217, 198),
			input = rgb(242, 237, 226),
		},
		outline = {
			subtle = rgb(214, 203, 184),
			strong = rgb(190, 176, 152),
		},
		text = {
			primary = rgb(46, 42, 34),
			secondary = rgb(107, 99, 85),
			muted = rgb(140, 130, 112),
			onAccent = rgb(255, 253, 248),
			subtle = rgb(166, 156, 138),
		},
		accent = {
			default = rgb(138, 107, 63),
			hover = rgb(160, 130, 83),
			subtle = rgb(138, 107, 63),
			subtleAlpha = 0.14,
			onAccent = rgb(255, 253, 248),
		},
		status = {
			success = rgb(74, 146, 96),
			warning = rgb(184, 132, 40),
			danger = rgb(190, 74, 62),
		},
		focus = {
			ring = rgb(138, 107, 63),
		},
		radius = {
			window = 4,
			panel = 4,
			control = 3,
			menu = 4,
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
