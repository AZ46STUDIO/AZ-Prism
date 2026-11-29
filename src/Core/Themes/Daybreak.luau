--!strict
-- AZ-Prism theme: Daybreak
-- Helles Tageweiß mit ruhigem Grün — sachlich und frisch (Tag).

local function rgb(r: number, g: number, b: number): { r: number, g: number, b: number }
	return { r = r / 255, g = g / 255, b = b / 255 }
end

return {
	id = "daybreak",
	name = "Daybreak",
	variant = "light",
	author = "AZ-Prism",
	description = "Helles Tageweiß mit ruhigem Grün — sachlich und frisch (Tag).",
	tokens = {
		bg = {
			window = rgb(250, 250, 247),
			base = rgb(242, 242, 238),
			surface = rgb(233, 233, 227),
			elevated = rgb(223, 223, 216),
			input = rgb(240, 240, 235),
		},
		outline = {
			subtle = rgb(210, 210, 202),
			strong = rgb(184, 184, 174),
		},
		text = {
			primary = rgb(34, 34, 31),
			secondary = rgb(102, 102, 95),
			muted = rgb(134, 134, 125),
			onAccent = rgb(255, 255, 255),
			subtle = rgb(160, 160, 150),
		},
		accent = {
			default = rgb(47, 125, 79),
			hover = rgb(62, 148, 98),
			subtle = rgb(47, 125, 79),
			subtleAlpha = 0.13,
			onAccent = rgb(255, 255, 255),
		},
		status = {
			success = rgb(46, 150, 96),
			warning = rgb(186, 134, 40),
			danger = rgb(198, 72, 64),
		},
		focus = {
			ring = rgb(47, 125, 79),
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
