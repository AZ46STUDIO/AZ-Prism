--!strict
-- AZ-Prism theme: Noir Rouge
-- Mattschwarzes Noir mit Signalrot — hart, präzise, keine Kompromisse.

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "noir-rouge",
	name = "Noir Rouge",
	variant = "dark",
	author = "AZ-Prism",
	description = "Mattschwarzes Noir mit Signalrot — hart, präzise, keine Kompromisse.",
	tokens = {
		bg = {
			window = rgb(12, 12, 14),
			base = rgb(16, 16, 18),
			surface = rgb(22, 22, 25),
			elevated = rgb(30, 30, 34),
			input = rgb(18, 18, 21),
		},
		outline = {
			subtle = rgb(40, 40, 46),
			strong = rgb(62, 62, 70),
		},
		text = {
			primary = rgb(237, 237, 239),
			secondary = rgb(170, 170, 176),
			muted = rgb(115, 115, 122),
			onAccent = rgb(255, 255, 255),
			subtle = rgb(80, 80, 88),
		},
		accent = {
			default = rgb(226, 62, 78),
			hover = rgb(240, 91, 105),
			subtle = rgb(226, 62, 78),
			subtleAlpha = 0.16,
			onAccent = rgb(255, 255, 255),
		},
		status = {
			success = rgb(79, 191, 139),
			warning = rgb(224, 166, 60),
			danger = rgb(255, 92, 106),
		},
		focus = {
			ring = rgb(226, 62, 78),
		},
		radius = {
			window = 6,
			panel = 5,
			control = 4,
			menu = 5,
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
